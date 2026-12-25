//! Parallel in-memory `$HOME` directory tree indexer for the notch Monitor Disk
//! drill-down. Warmed asynchronously at daemon startup so opening Disk and
//! drilling into any subfolder answers in <1ms without blocking on `du`.
//!
//! Every path in the index and in replies is a display path: `~` for the scan
//! root and `~/rel/path` below it. Client-requested paths are only ever used
//! as lookup keys into the prebuilt map, never to touch the filesystem.

use std::collections::{HashMap, HashSet};
use std::os::unix::fs::MetadataExt;
use std::panic::{catch_unwind, AssertUnwindSafe};
use std::path::{Path, PathBuf};
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{Arc, Mutex, MutexGuard};
use std::time::{Duration, Instant};

use crate::sysstats::{format_bytes, MonitorDetail, MonitorItem};

const TOP_LIMIT: usize = 15;
const STALE_AFTER: Duration = Duration::from_secs(120);
/// Directories nested deeper than this below the scan root are not indexed.
const MAX_DEPTH: usize = 24;
/// Upper bound on indexed directories per scan (memory and time cap).
const MAX_NODES: usize = 150_000;

#[derive(Clone, Debug)]
struct DiskEntry {
    name: String,
    /// Display path of the entry itself (`~/a/b`).
    disp: String,
    bytes: u64,
}

#[derive(Clone, Debug, Default)]
struct DirNode {
    total_bytes: u64,
    folders: Vec<DiskEntry>,
    files: Vec<DiskEntry>,
}

/// Shared background-warmed disk tree index.
#[derive(Debug, Default)]
pub struct DiskIndex {
    nodes: HashMap<String, DirNode>,
    built_at: Option<Instant>,
    scanning: bool,
}

/// Lock the index, recovering the data when a panicking thread poisoned it.
fn lock_index(index: &Mutex<DiskIndex>) -> MutexGuard<'_, DiskIndex> {
    index.lock().unwrap_or_else(|e| e.into_inner())
}

fn scan_root() -> PathBuf {
    std::env::var_os("LOMO_DISK_SCAN_DIR")
        .filter(|v| !v.is_empty())
        .map(PathBuf::from)
        .or_else(|| std::env::var_os("HOME").map(PathBuf::from))
        .unwrap_or_else(|| PathBuf::from("/"))
}

fn entry_disk_bytes(meta: &std::fs::Metadata) -> u64 {
    meta.blocks().saturating_mul(512).max(meta.len())
}

/// Largest first; ties by name then path so the order is deterministic.
fn cmp_entries(a: &DiskEntry, b: &DiskEntry) -> std::cmp::Ordering {
    b.bytes
        .cmp(&a.bytes)
        .then_with(|| a.name.cmp(&b.name))
        .then_with(|| a.disp.cmp(&b.disp))
}

fn sort_and_truncate(entries: &mut Vec<DiskEntry>) {
    entries.sort_by(cmp_entries);
    entries.truncate(TOP_LIMIT);
}

/// Insert into a list kept sorted and capped at `TOP_LIMIT`.
fn push_top_file(dst: &mut Vec<DiskEntry>, candidate: DiskEntry) {
    if dst.len() >= TOP_LIMIT {
        if let Some(last) = dst.last() {
            if cmp_entries(&candidate, last) != std::cmp::Ordering::Less {
                return;
            }
        }
    }
    dst.push(candidate);
    sort_and_truncate(dst);
}

/// Directories that are large, volatile or machine-generated: indexing them
/// costs scan time and drowns the folders a person can actually act on.
fn should_skip_dir(name: &str, parent: &Path) -> bool {
    match name {
        ".cache" | ".git" | "node_modules" | "__pycache__" => true,
        "Trash" => parent.ends_with(".local/share"),
        "target" => parent.join("Cargo.toml").exists(),
        _ => name.starts_with(".Trash-"),
    }
}

/// Reset the `scanning` flag when the scan thread ends, even by panic.
struct ScanningGuard(Arc<Mutex<DiskIndex>>);

impl Drop for ScanningGuard {
    fn drop(&mut self) {
        lock_index(&self.0).scanning = false;
    }
}

/// Trigger an asynchronous rebuild of the `$HOME` disk tree index if one is not
/// already running.
pub fn trigger_scan(index: Arc<Mutex<DiskIndex>>) {
    {
        let mut guard = lock_index(&index);
        if guard.scanning {
            return;
        }
        guard.scanning = true;
    }
    let thread_index = Arc::clone(&index);
    let spawned = std::thread::Builder::new()
        .name("disk-index".into())
        .spawn(move || {
            let _reset = ScanningGuard(Arc::clone(&thread_index));
            let root = scan_root();
            match catch_unwind(AssertUnwindSafe(|| scan_tree(&root))) {
                Ok(nodes) => {
                    let mut guard = lock_index(&thread_index);
                    guard.nodes = nodes;
                    guard.built_at = Some(Instant::now());
                }
                Err(_) => eprintln!("lomo-ctl daemon: disk index scan panicked; keeping old index"),
            }
        });
    if spawned.is_err() {
        lock_index(&index).scanning = false;
    }
}

/// State shared by all workers of one scan.
struct ScanCtx {
    root_dev: u64,
    /// `(dev, ino)` of multi-link files already counted.
    seen_links: Mutex<HashSet<(u64, u64)>>,
    nodes: AtomicUsize,
}

impl ScanCtx {
    fn new(root_dev: u64) -> Self {
        ScanCtx {
            root_dev,
            seen_links: Mutex::new(HashSet::new()),
            nodes: AtomicUsize::new(0),
        }
    }

    /// Whether this file's bytes still need counting (hard links count once).
    fn first_link(&self, meta: &std::fs::Metadata) -> bool {
        if meta.nlink() <= 1 {
            return true;
        }
        self.seen_links
            .lock()
            .unwrap_or_else(|e| e.into_inner())
            .insert((meta.dev(), meta.ino()))
    }
}

fn child_disp(parent_disp: &str, name: &str) -> String {
    format!("{parent_disp}/{name}")
}

fn walk_dir(
    dir: &Path,
    disp: &str,
    depth: usize,
    ctx: &ScanCtx,
    out: &mut HashMap<String, DirNode>,
) -> (u64, Vec<DiskEntry>) {
    if depth > MAX_DEPTH || ctx.nodes.fetch_add(1, Ordering::Relaxed) >= MAX_NODES {
        return (0, Vec::new());
    }
    let Ok(entries) = std::fs::read_dir(dir) else {
        return (0, Vec::new());
    };
    let mut total: u64 = 0;
    let mut folders: Vec<DiskEntry> = Vec::new();
    let mut top_files: Vec<DiskEntry> = Vec::new();

    for entry in entries.flatten() {
        let path = entry.path();
        let Ok(meta) = std::fs::symlink_metadata(&path) else {
            continue;
        };
        if meta.dev() != ctx.root_dev || meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().to_string();
        let entry_disp = child_disp(disp, &name);
        if meta.file_type().is_dir() {
            if should_skip_dir(&name, dir) {
                continue;
            }
            let (sub_total, sub_files) = walk_dir(&path, &entry_disp, depth + 1, ctx, out);
            total = total.saturating_add(sub_total);
            if sub_total > 0 {
                folders.push(DiskEntry {
                    name,
                    disp: entry_disp,
                    bytes: sub_total,
                });
            }
            for f in sub_files {
                push_top_file(&mut top_files, f);
            }
        } else if meta.file_type().is_file() {
            if !ctx.first_link(&meta) {
                continue;
            }
            let size = entry_disk_bytes(&meta);
            total = total.saturating_add(size);
            if size > 0 {
                push_top_file(
                    &mut top_files,
                    DiskEntry {
                        name,
                        disp: entry_disp,
                        bytes: size,
                    },
                );
            }
        }
    }

    sort_and_truncate(&mut folders);
    sort_and_truncate(&mut top_files);

    out.insert(
        disp.to_string(),
        DirNode {
            total_bytes: total,
            folders,
            files: top_files.clone(),
        },
    );
    (total, top_files)
}

struct SubtreeResult {
    entry: DiskEntry,
    files: Vec<DiskEntry>,
    nodes: HashMap<String, DirNode>,
}

fn scan_tree(root: &Path) -> HashMap<String, DirNode> {
    let Ok(root_meta) = std::fs::symlink_metadata(root) else {
        return HashMap::new();
    };
    let ctx = ScanCtx::new(root_meta.dev());
    let Ok(entries) = std::fs::read_dir(root) else {
        return HashMap::new();
    };

    let mut top_dirs: Vec<(String, PathBuf)> = Vec::new();
    let mut root_files: Vec<DiskEntry> = Vec::new();
    let mut root_total: u64 = 0;

    for entry in entries.flatten() {
        let path = entry.path();
        let Ok(meta) = std::fs::symlink_metadata(&path) else {
            continue;
        };
        if meta.dev() != ctx.root_dev || meta.file_type().is_symlink() {
            continue;
        }
        let name = entry.file_name().to_string_lossy().to_string();
        if meta.file_type().is_dir() {
            if !should_skip_dir(&name, root) {
                top_dirs.push((name, path));
            }
        } else if meta.file_type().is_file() && ctx.first_link(&meta) {
            let size = entry_disk_bytes(&meta);
            root_total = root_total.saturating_add(size);
            if size > 0 {
                push_top_file(
                    &mut root_files,
                    DiskEntry {
                        disp: child_disp("~", &name),
                        name,
                        bytes: size,
                    },
                );
            }
        }
    }

    let workers = std::thread::available_parallelism()
        .map(|n| n.get().clamp(2, 8))
        .unwrap_or(4)
        .min(top_dirs.len().max(1));
    let next_idx = AtomicUsize::new(0);
    let results: Mutex<Vec<SubtreeResult>> = Mutex::new(Vec::new());

    std::thread::scope(|s| {
        for _ in 0..workers {
            s.spawn(|| {
                let mut local_map = HashMap::new();
                loop {
                    let i = next_idx.fetch_add(1, Ordering::Relaxed);
                    let Some((name, path)) = top_dirs.get(i) else {
                        break;
                    };
                    let disp = child_disp("~", name);
                    let (sub_total, sub_files) = walk_dir(path, &disp, 1, &ctx, &mut local_map);
                    results
                        .lock()
                        .unwrap_or_else(|e| e.into_inner())
                        .push(SubtreeResult {
                            entry: DiskEntry {
                                name: name.clone(),
                                disp,
                                bytes: sub_total,
                            },
                            files: sub_files,
                            nodes: std::mem::take(&mut local_map),
                        });
                }
            });
        }
    });

    let mut merged: HashMap<String, DirNode> = HashMap::new();
    let mut root_folders: Vec<DiskEntry> = Vec::new();
    for res in results.into_inner().unwrap_or_else(|e| e.into_inner()) {
        root_total = root_total.saturating_add(res.entry.bytes);
        if res.entry.bytes > 0 {
            root_folders.push(res.entry);
        }
        for f in res.files {
            push_top_file(&mut root_files, f);
        }
        merged.extend(res.nodes);
    }

    sort_and_truncate(&mut root_folders);
    sort_and_truncate(&mut root_files);

    merged.insert(
        "~".to_string(),
        DirNode {
            total_bytes: root_total,
            folders: root_folders,
            files: root_files,
        },
    );
    merged
}

/// Normalize a client path into an index key: `""`/`~` is the root, `~/x/`
/// loses its trailing slash. Anything else yields a key that simply misses.
fn normalize_key(req_path: Option<&str>) -> String {
    match req_path.map(str::trim) {
        None | Some("") | Some("~") => "~".to_string(),
        Some(p) => p.trim_end_matches('/').to_string(),
    }
}

fn parent_disp(disp: &str) -> String {
    disp.rsplit_once('/')
        .map(|(p, _)| p.to_string())
        .unwrap_or_else(|| "~".to_string())
}

/// Read the cached `MonitorDetail` for `req_path` (triggering an async rebuild
/// if the index is empty, stale, or `force_refresh` is requested; a scan
/// already running is never doubled, and nothing rescans while nobody reads).
pub fn read_detail(
    req_path: Option<&str>,
    force_refresh: bool,
    index: &Arc<Mutex<DiskIndex>>,
) -> MonitorDetail {
    let stale_or_empty = {
        let guard = lock_index(index);
        force_refresh
            || guard
                .built_at
                .map(|t| t.elapsed() > STALE_AFTER)
                .unwrap_or(true)
    };
    if stale_or_empty {
        trigger_scan(Arc::clone(index));
    }

    let guard = lock_index(index);
    let key = normalize_key(req_path);

    let Some(node) = guard.nodes.get(&key) else {
        return MonitorDetail {
            metric: "disk".to_string(),
            path: key,
            total_label: String::new(),
            scanning: guard.scanning,
            items: Vec::new(),
            files: Vec::new(),
        };
    };

    let max_folder = node.folders.first().map(|f| f.bytes).unwrap_or(1).max(1);
    let folders: Vec<MonitorItem> = node
        .folders
        .iter()
        .map(|f| MonitorItem {
            name: f.name.clone(),
            detail: format!("{}/", f.disp),
            value: format_bytes(f.bytes),
            bytes: f.bytes,
            ratio: (f.bytes as f64 / max_folder as f64).clamp(0.05, 1.0),
            pid: None,
            path: Some(f.disp.clone()),
            is_dir: true,
        })
        .collect();

    let max_file = node.files.first().map(|f| f.bytes).unwrap_or(1).max(1);
    let files: Vec<MonitorItem> = node
        .files
        .iter()
        .map(|f| MonitorItem {
            name: f.name.clone(),
            detail: parent_disp(&f.disp),
            value: format_bytes(f.bytes),
            bytes: f.bytes,
            ratio: (f.bytes as f64 / max_file as f64).clamp(0.05, 1.0),
            pid: None,
            path: Some(f.disp.clone()),
            is_dir: false,
        })
        .collect();

    MonitorDetail {
        metric: "disk".to_string(),
        path: key,
        total_label: format_bytes(node.total_bytes),
        scanning: guard.scanning,
        items: folders,
        files,
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use std::io::Write;

    fn write(path: &Path, bytes: usize) {
        std::fs::create_dir_all(path.parent().unwrap()).unwrap();
        let mut f = std::fs::File::create(path).unwrap();
        f.write_all(&vec![7u8; bytes]).unwrap();
    }

    fn fixture() -> (tempfile::TempDir, HashMap<String, DirNode>) {
        let dir = tempfile::tempdir().unwrap();
        let r = dir.path();
        write(&r.join("big/huge.bin"), 200_000);
        write(&r.join("big/inner/mid.bin"), 50_000);
        write(&r.join("small/tiny.txt"), 100);
        write(&r.join("top.txt"), 10_000);
        let nodes = scan_tree(r);
        (dir, nodes)
    }

    #[test]
    fn sorts_largest_first_and_uses_display_paths() {
        let (_d, nodes) = fixture();
        let root = &nodes["~"];
        let names: Vec<&str> = root.folders.iter().map(|f| f.name.as_str()).collect();
        assert_eq!(names, ["big", "small"]);
        assert_eq!(root.folders[0].disp, "~/big");
        let files: Vec<&str> = root.files.iter().map(|f| f.disp.as_str()).collect();
        assert_eq!(files[0], "~/big/huge.bin");
        assert!(files.contains(&"~/top.txt"));
        assert!(nodes.contains_key("~/big/inner"));
        assert!(root.total_bytes >= 260_000);
    }

    #[test]
    fn skips_symlinks_other_devices_and_heavy_dirs() {
        let dir = tempfile::tempdir().unwrap();
        let r = dir.path();
        write(&r.join("real/data.bin"), 8192);
        write(&r.join(".cache/junk.bin"), 1_000_000);
        write(&r.join(".git/obj"), 1_000_000);
        write(&r.join("proj/node_modules/x.js"), 1_000_000);
        write(&r.join("proj/Cargo.toml"), 10);
        write(&r.join("proj/target/debug/out"), 1_000_000);
        write(&r.join("plain/target/keep.bin"), 8192);
        write(&r.join(".local/share/Trash/files/old"), 1_000_000);
        std::os::unix::fs::symlink(r.join("real"), r.join("link")).unwrap();
        let nodes = scan_tree(r);
        assert!(!nodes.contains_key("~/link"));
        for skipped in [
            "~/.cache",
            "~/.git",
            "~/proj/node_modules",
            "~/proj/target",
            "~/.local/share/Trash",
        ] {
            assert!(!nodes.contains_key(skipped), "{skipped}");
        }
        assert!(nodes.contains_key("~/plain/target"));
        assert!(nodes["~"].total_bytes < 100_000);

        // A scan whose root device differs from every entry's counts nothing.
        let ctx = ScanCtx::new(u64::MAX);
        let mut out = HashMap::new();
        let (total, files) = walk_dir(r, "~", 1, &ctx, &mut out);
        assert_eq!(total, 0);
        assert!(files.is_empty());
    }

    #[test]
    fn hard_links_count_once() {
        let dir = tempfile::tempdir().unwrap();
        let r = dir.path();
        write(&r.join("a/orig.bin"), 40_000);
        std::fs::hard_link(r.join("a/orig.bin"), r.join("a/link1.bin")).unwrap();
        std::fs::hard_link(r.join("a/orig.bin"), r.join("a/link2.bin")).unwrap();
        let nodes = scan_tree(r);
        let single = std::fs::metadata(r.join("a/orig.bin")).unwrap();
        assert_eq!(nodes["~/a"].total_bytes, entry_disk_bytes(&single));
        assert_eq!(nodes["~/a"].files.len(), 1);
    }

    #[test]
    fn depth_and_node_caps_bound_the_walk() {
        let dir = tempfile::tempdir().unwrap();
        let mut p = dir.path().to_path_buf();
        for i in 0..(MAX_DEPTH + 5) {
            p = p.join(format!("d{i}"));
        }
        write(&p.join("deep.bin"), 4096);
        let nodes = scan_tree(dir.path());
        assert!(nodes.len() <= MAX_DEPTH + 2);
        assert!(!nodes.keys().any(|k| k.ends_with(&format!("d{}", MAX_DEPTH + 4))));
    }

    #[test]
    fn read_detail_serves_index_without_rescan_and_survives_poison() {
        let (_d, nodes) = fixture();
        let index = Arc::new(Mutex::new(DiskIndex {
            nodes,
            built_at: Some(Instant::now()),
            scanning: false,
        }));
        let detail = read_detail(Some("~/big/"), false, &index);
        assert_eq!(detail.path, "~/big");
        assert!(!detail.scanning, "a fresh index must not trigger a rescan");
        assert_eq!(detail.files[0].path.as_deref(), Some("~/big/huge.bin"));
        assert_eq!(detail.files[0].detail, "~/big");
        assert_eq!(detail.items[0].path.as_deref(), Some("~/big/inner"));

        // Absolute or traversal-looking paths are plain misses.
        assert!(read_detail(Some("/etc"), false, &index).items.is_empty());
        assert!(read_detail(Some("~/../.."), false, &index).items.is_empty());

        // A poisoned lock is recovered instead of panicking the daemon.
        let poisoner = Arc::clone(&index);
        let _ = std::thread::spawn(move || {
            let _g = poisoner.lock().unwrap();
            panic!("poison");
        })
        .join();
        assert!(!read_detail(None, false, &index).items.is_empty());
    }

    #[test]
    fn scanning_flag_resets_after_guard_drop() {
        let index = Arc::new(Mutex::new(DiskIndex {
            scanning: true,
            ..DiskIndex::default()
        }));
        drop(ScanningGuard(Arc::clone(&index)));
        assert!(!lock_index(&index).scanning);
    }
}
