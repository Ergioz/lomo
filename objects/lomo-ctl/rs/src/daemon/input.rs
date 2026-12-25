//! Held modifier keys and mouse buttons, for the window box.
//!
//! Wayland never tells a client without keyboard focus which modifiers are down, and
//! Niri has no IPC event for it. `lomo-shell` needs exactly that (Super+Shift and
//! Super+mouse are Niri's move / resize gestures, and the window band hides while
//! they are held), so the daemon reads the kernel's evdev devices, which the user's
//! `input` group can already open (`objects/system/nix/core.nix`).
//!
//! Only six codes ever leave this module (Super, Shift, left and right mouse button);
//! everything else is dropped on the reader thread. Devices are found by their sysfs
//! capability bitmap (a device that has none of the six is never opened) and re-scanned
//! every couple of seconds, so a keyboard or mouse plugged in later is picked up.

use std::collections::{HashMap, HashSet};
use std::fs::File;
use std::io::Read;
use std::path::PathBuf;
use std::sync::{Arc, Mutex};
use std::thread;
use std::time::Duration;

use serde::Serialize;

use super::lock;

const KEY_LEFTSHIFT: u16 = 42;
const KEY_RIGHTSHIFT: u16 = 54;
const KEY_LEFTMETA: u16 = 125;
const KEY_RIGHTMETA: u16 = 126;
const BTN_LEFT: u16 = 0x110;
const BTN_RIGHT: u16 = 0x111;
const EV_KEY: u16 = 1;

/// The codes the window box cares about (also what a device's capability bitmap is
/// checked against).
const WATCHED: [u16; 6] = [KEY_LEFTMETA, KEY_RIGHTMETA, KEY_LEFTSHIFT, KEY_RIGHTSHIFT, BTN_LEFT, BTN_RIGHT];

// One bit per watched code in a device's held mask, named so nothing depends on the
// order of `WATCHED`.
const META_L: u8 = 1 << 0;
const META_R: u8 = 1 << 1;
const SHIFT_L: u8 = 1 << 2;
const SHIFT_R: u8 = 1 << 3;
const MOUSE_L: u8 = 1 << 4;
const MOUSE_R: u8 = 1 << 5;

/// `struct input_event` is `timeval` (two `long`s) + type + code + value: 24 bytes on a
/// 64-bit kernel.
#[cfg(not(target_pointer_width = "64"))]
compile_error!("daemon/input.rs reads the 64-bit `struct input_event` layout");
const EVENT_SIZE: usize = 24;
const TYPE_OFFSET: usize = 16;

/// How often `/dev/input` is re-scanned for devices plugged in after start.
const RESCAN: Duration = Duration::from_secs(2);

/// What is held right now, as the shell sees it (`{"type":"modifiers",...}`).
#[derive(Serialize, Clone, Copy, PartialEq, Eq, Default, Debug)]
#[serde(rename_all = "camelCase")]
pub struct Modifiers {
    #[serde(rename = "super")]
    pub logo: bool,
    pub shift: bool,
    pub mouse_left: bool,
    pub mouse_right: bool,
}

impl Modifiers {
    fn from_mask(mask: u8) -> Self {
        Modifiers {
            logo: mask & (META_L | META_R) != 0,
            shift: mask & (SHIFT_L | SHIFT_R) != 0,
            mouse_left: mask & MOUSE_L != 0,
            mouse_right: mask & MOUSE_R != 0,
        }
    }
}

/// Bit of a watched code in a device's mask, `None` for any other code.
fn bit_for(code: u16) -> Option<u8> {
    match code {
        KEY_LEFTMETA => Some(META_L),
        KEY_RIGHTMETA => Some(META_R),
        KEY_LEFTSHIFT => Some(SHIFT_L),
        KEY_RIGHTSHIFT => Some(SHIFT_R),
        BTN_LEFT => Some(MOUSE_L),
        BTN_RIGHT => Some(MOUSE_R),
        _ => None,
    }
}

/// The held state of every device, merged: a key held on one keyboard stays held
/// until that keyboard releases it or goes away, whatever other devices do.
#[derive(Default)]
pub struct Tracker {
    per_device: HashMap<usize, u8>,
    last: Modifiers,
}

pub type SharedInput = Arc<Mutex<Tracker>>;

impl Tracker {
    /// The merged state as of the last change.
    pub fn current(&self) -> Modifiers {
        self.last
    }

    /// Apply one key event; `Some` with the new merged state when it changed.
    /// A value of 2 is auto-repeat and changes nothing.
    fn key(&mut self, dev: usize, code: u16, value: i32) -> Option<Modifiers> {
        let bit = bit_for(code)?;
        let mask = self.per_device.entry(dev).or_insert(0);
        match value {
            0 => *mask &= !bit,
            1 => *mask |= bit,
            _ => return None,
        }
        self.merged()
    }

    /// A device went away: whatever it still held is released.
    fn drop_device(&mut self, dev: usize) -> Option<Modifiers> {
        self.per_device.remove(&dev)?;
        self.merged()
    }

    fn merged(&mut self) -> Option<Modifiers> {
        let mask = self.per_device.values().fold(0u8, |acc, m| acc | m);
        let now = Modifiers::from_mask(mask);
        if now == self.last {
            None
        } else {
            self.last = now;
            Some(now)
        }
    }
}

/// Decode one `struct input_event`: (type, code, value).
fn decode(buf: &[u8; EVENT_SIZE]) -> (u16, u16, i32) {
    let kind = u16::from_le_bytes([buf[TYPE_OFFSET], buf[TYPE_OFFSET + 1]]);
    let code = u16::from_le_bytes([buf[TYPE_OFFSET + 2], buf[TYPE_OFFSET + 3]]);
    let value = i32::from_le_bytes([
        buf[TYPE_OFFSET + 4],
        buf[TYPE_OFFSET + 5],
        buf[TYPE_OFFSET + 6],
        buf[TYPE_OFFSET + 7],
    ]);
    (kind, code, value)
}

/// Does a sysfs `capabilities/key` bitmap (hex words, most significant first, each as
/// wide as a C `long`) contain any watched code?
fn wants_device(caps: &str) -> bool {
    let words: Vec<u64> = caps
        .split_whitespace()
        .filter_map(|w| u64::from_str_radix(w, 16).ok())
        .collect();
    let width = usize::BITS as usize;
    WATCHED.iter().any(|&code| {
        let code = code as usize;
        let from_end = code / width;
        words
            .len()
            .checked_sub(from_end + 1)
            .map(|i| words[i] >> (code % width) & 1 == 1)
            .unwrap_or(false)
    })
}

/// Start watching: a scanner thread that adds a reader thread per interesting device.
/// `on_change` runs on a reader thread whenever the merged state changes; keep it short.
pub fn spawn<F>(tracker: SharedInput, on_change: F)
where
    F: Fn(Modifiers) + Send + Sync + 'static,
{
    let on_change: Arc<dyn Fn(Modifiers) + Send + Sync> = Arc::new(on_change);
    // Test hook: read evdev-format events from this file or FIFO instead of scanning
    // `/dev/input`, so a test (or an agent, which cannot press keys) can drive the tracker.
    if let Some(path) = std::env::var_os("LOMO_INPUT_DEVICE").filter(|p| !p.is_empty()) {
        thread::spawn(move || loop {
            // A FIFO reads EOF whenever its writer closes: open it again for the next one.
            match File::open(&path) {
                Ok(file) => read_device(file, 0, &tracker, &on_change),
                Err(e) => {
                    eprintln!("lomo-ctl daemon: LOMO_INPUT_DEVICE {}: {e}", path.to_string_lossy());
                    return;
                }
            }
        });
        return;
    }
    thread::spawn(move || scan_loop(&tracker, &on_change));
}

fn scan_loop(tracker: &SharedInput, on_change: &Arc<dyn Fn(Modifiers) + Send + Sync>) {
    let active: Arc<Mutex<HashSet<PathBuf>>> = Arc::default();
    let mut warned = HashSet::new();
    let mut next_id = 0usize;
    loop {
        if let Ok(entries) = std::fs::read_dir("/dev/input") {
            for entry in entries.flatten() {
                let path = entry.path();
                let Some(name) = path.file_name().and_then(|n| n.to_str()).map(str::to_owned) else {
                    continue;
                };
                if !name.starts_with("event") || lock(&active).contains(&path) {
                    continue;
                }
                let caps = std::fs::read_to_string(format!("/sys/class/input/{name}/device/capabilities/key"))
                    .unwrap_or_default();
                if !wants_device(&caps) {
                    continue;
                }
                match File::open(&path) {
                    Ok(file) => {
                        lock(&active).insert(path.clone());
                        next_id += 1;
                        let (tracker, on_change, active) =
                            (Arc::clone(tracker), Arc::clone(on_change), Arc::clone(&active));
                        let dev = next_id;
                        thread::spawn(move || {
                            read_device(file, dev, &tracker, &on_change);
                            lock(&active).remove(&path);
                        });
                    }
                    Err(e) => {
                        if warned.insert(path.clone()) {
                            eprintln!(
                                "lomo-ctl daemon: cannot read {} ({e}); is the user in the `input` group?",
                                path.display()
                            );
                        }
                    }
                }
            }
        }
        thread::sleep(RESCAN);
    }
}

/// Read events until the device disappears, then release anything it still held.
fn read_device(
    mut file: File,
    dev: usize,
    tracker: &SharedInput,
    on_change: &Arc<dyn Fn(Modifiers) + Send + Sync>,
) {
    let mut buf = [0u8; EVENT_SIZE];
    while file.read_exact(&mut buf).is_ok() {
        let (kind, code, value) = decode(&buf);
        if kind != EV_KEY {
            continue;
        }
        let changed = lock(tracker).key(dev, code, value);
        if let Some(now) = changed {
            on_change(now);
        }
    }
    let changed = lock(tracker).drop_device(dev);
    if let Some(now) = changed {
        on_change(now);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn super_and_shift_merge_across_devices() {
        let mut t = Tracker::default();
        assert_eq!(t.key(1, KEY_LEFTMETA, 1), Some(Modifiers { logo: true, ..Default::default() }));
        // Auto-repeat changes nothing.
        assert_eq!(t.key(1, KEY_LEFTMETA, 2), None);
        let both = t.key(2, KEY_RIGHTSHIFT, 1).unwrap();
        assert!(both.logo && both.shift);
        // Releasing on another device does not release what device 1 holds.
        assert_eq!(t.key(2, KEY_LEFTMETA, 0), None);
        assert_eq!(t.key(1, KEY_LEFTMETA, 0), Some(Modifiers { shift: true, ..Default::default() }));
    }

    #[test]
    fn left_and_right_super_are_one_key() {
        let mut t = Tracker::default();
        t.key(1, KEY_LEFTMETA, 1);
        assert_eq!(t.key(1, KEY_RIGHTMETA, 1), None);
        assert_eq!(t.key(1, KEY_LEFTMETA, 0), None);
        assert_eq!(t.key(1, KEY_RIGHTMETA, 0), Some(Modifiers::default()));
    }

    #[test]
    fn mouse_buttons_are_tracked() {
        let mut t = Tracker::default();
        assert!(t.key(3, BTN_LEFT, 1).unwrap().mouse_left);
        assert!(t.key(3, BTN_RIGHT, 1).unwrap().mouse_right);
        assert_eq!(t.key(3, 30, 1), None, "an unwatched key is ignored");
    }

    #[test]
    fn a_vanished_device_releases_its_keys() {
        let mut t = Tracker::default();
        t.key(4, KEY_LEFTSHIFT, 1);
        assert_eq!(t.drop_device(4), Some(Modifiers::default()));
        assert_eq!(t.drop_device(4), None);
    }

    #[test]
    fn decodes_an_input_event() {
        let mut buf = [0u8; EVENT_SIZE];
        buf[TYPE_OFFSET..TYPE_OFFSET + 2].copy_from_slice(&EV_KEY.to_le_bytes());
        buf[TYPE_OFFSET + 2..TYPE_OFFSET + 4].copy_from_slice(&KEY_LEFTMETA.to_le_bytes());
        buf[TYPE_OFFSET + 4..TYPE_OFFSET + 8].copy_from_slice(&1i32.to_le_bytes());
        assert_eq!(decode(&buf), (EV_KEY, KEY_LEFTMETA, 1));
    }

    #[test]
    fn capability_bitmap_selects_keyboards_and_mice() {
        // A keyboard: KEY_LEFTSHIFT (42) and KEY_LEFTMETA (125) set; words most significant first.
        if usize::BITS == 64 {
            let keyboard = format!("{:x} {:x}", 1u64 << (125 - 64), 1u64 << 42);
            assert!(wants_device(&keyboard));
            // A mouse: BTN_LEFT (0x110 = 272 = 4 * 64 + 16).
            let mouse = format!("{:x} 0 0 0 {:x}", 1u64 << 16, 0);
            assert!(wants_device(&mouse));
            // A power button: KEY_POWER (116) only.
            let power = format!("{:x} 0", 1u64 << (116 - 64));
            assert!(!wants_device(&power));
        }
        assert!(!wants_device(""));
    }
}
