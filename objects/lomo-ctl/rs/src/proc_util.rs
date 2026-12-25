//! Small shared helpers for the daemon's telemetry modules: bounded external
//! commands, typed file reads, a few libc calls (declared directly, `std`
//! already links libc) and a concurrency limiter for request threads.

use std::io::{self, Read};
use std::os::raw::{c_int, c_long};
use std::path::Path;
use std::process::{Command, ExitStatus, Output, Stdio};
use std::str::FromStr;
use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::{mpsc, Arc, OnceLock};
use std::time::{Duration, Instant};

#[repr(C)]
struct Timespec {
    tv_sec: c_long,
    tv_nsec: c_long,
}

extern "C" {
    fn clock_gettime(clk_id: c_int, tp: *mut Timespec) -> c_int;
    fn sysconf(name: c_int) -> c_long;
    fn kill(pid: c_int, sig: c_int) -> c_int;
}

const CLOCK_MONOTONIC: c_int = 1;
const SC_PAGESIZE: c_int = 30;
const SIGTERM: c_int = 15;

/// Run `cmd` to completion, killing it when `timeout` expires. Stdin is
/// closed; stdout and stderr are captured (drained concurrently so a chatty
/// child cannot deadlock on a full pipe).
pub fn run_with_timeout(cmd: &mut Command, timeout: Duration) -> io::Result<Output> {
    cmd.stdin(Stdio::null())
        .stdout(Stdio::piped())
        .stderr(Stdio::piped());
    let mut child = cmd.spawn()?;
    let (tx, rx) = mpsc::channel::<(bool, Vec<u8>)>();
    if let Some(mut out) = child.stdout.take() {
        let tx = tx.clone();
        std::thread::spawn(move || {
            let mut buf = Vec::new();
            let _ = out.read_to_end(&mut buf);
            let _ = tx.send((true, buf));
        });
    } else {
        let _ = tx.send((true, Vec::new()));
    }
    if let Some(mut err) = child.stderr.take() {
        let tx = tx.clone();
        std::thread::spawn(move || {
            let mut buf = Vec::new();
            let _ = err.read_to_end(&mut buf);
            let _ = tx.send((false, buf));
        });
    } else {
        let _ = tx.send((false, Vec::new()));
    }
    drop(tx);

    let deadline = Instant::now() + timeout;
    let status = loop {
        if let Some(status) = child.try_wait()? {
            break status;
        }
        if Instant::now() >= deadline {
            let _ = child.kill();
            let _ = child.wait();
            return Err(io::Error::new(
                io::ErrorKind::TimedOut,
                format!("command timed out after {}s", timeout.as_secs_f32()),
            ));
        }
        std::thread::sleep(Duration::from_millis(10));
    };

    let mut stdout = Vec::new();
    let mut stderr = Vec::new();
    for _ in 0..2 {
        match rx.recv_timeout(Duration::from_millis(500)) {
            Ok((true, buf)) => stdout = buf,
            Ok((false, buf)) => stderr = buf,
            Err(_) => break,
        }
    }
    Ok(Output {
        status,
        stdout,
        stderr,
    })
}

/// Like [`run_with_timeout`] but only the exit status is of interest.
pub fn status_with_timeout(cmd: &mut Command, timeout: Duration) -> io::Result<ExitStatus> {
    run_with_timeout(cmd, timeout).map(|o| o.status)
}

/// Read a whole file and parse its trimmed content.
pub fn read_parsed_file<T: FromStr>(path: &Path) -> Option<T> {
    std::fs::read_to_string(path).ok()?.trim().parse::<T>().ok()
}

/// Seconds on `CLOCK_MONOTONIC` (excludes system suspend, the clock systemd's
/// `*TimestampMonotonic` properties use).
pub fn monotonic_now_us() -> u64 {
    let mut ts = Timespec {
        tv_sec: 0,
        tv_nsec: 0,
    };
    // SAFETY: `ts` is a valid, writable `timespec` for the whole call.
    let rc = unsafe { clock_gettime(CLOCK_MONOTONIC, &mut ts) };
    if rc != 0 {
        return 0;
    }
    (ts.tv_sec.max(0) as u64)
        .saturating_mul(1_000_000)
        .saturating_add((ts.tv_nsec.max(0) as u64) / 1000)
}


/// Names from `tools` that are not executable anywhere on `path_var` (a
/// `PATH`-style value). The daemon logs these once at start-up, because a
/// missing helper otherwise only shows up as silently empty fields.
pub fn missing_tools<'a>(tools: &[&'a str], path_var: &std::ffi::OsStr) -> Vec<&'a str> {
    use std::os::unix::fs::PermissionsExt;
    let dirs: Vec<std::path::PathBuf> = std::env::split_paths(path_var).collect();
    tools
        .iter()
        .copied()
        .filter(|tool| {
            !dirs.iter().any(|dir| {
                std::fs::metadata(dir.join(tool))
                    .map(|m| m.is_file() && m.permissions().mode() & 0o111 != 0)
                    .unwrap_or(false)
            })
        })
        .collect()
}

/// Memory page size in bytes (cached `sysconf(_SC_PAGESIZE)`, 4096 on error).
pub fn page_size() -> u64 {
    static PAGE: OnceLock<u64> = OnceLock::new();
    *PAGE.get_or_init(|| {
        // SAFETY: `sysconf` has no memory-safety preconditions.
        let v = unsafe { sysconf(SC_PAGESIZE) };
        if v > 0 {
            v as u64
        } else {
            4096
        }
    })
}

/// Send `SIGTERM` to `pid`. Caller is responsible for validating the target.
pub fn terminate(pid: u32) -> io::Result<()> {
    let Ok(pid) = c_int::try_from(pid) else {
        return Err(io::Error::from(io::ErrorKind::InvalidInput));
    };
    if pid <= 1 {
        return Err(io::Error::from(io::ErrorKind::InvalidInput));
    }
    // SAFETY: plain syscall wrapper; `pid` is a validated positive pid.
    if unsafe { kill(pid, SIGTERM) } == 0 {
        Ok(())
    } else {
        Err(io::Error::last_os_error())
    }
}

/// Bounded counter of concurrently running request threads.
#[derive(Debug)]
pub struct Limiter {
    active: AtomicUsize,
    max: usize,
}

/// Slot held while a bounded task runs; released on drop.
pub struct Permit(Arc<Limiter>);

impl Limiter {
    pub fn new(max: usize) -> Arc<Self> {
        Arc::new(Limiter {
            active: AtomicUsize::new(0),
            max,
        })
    }

    pub fn try_acquire(self: &Arc<Self>) -> Option<Permit> {
        let mut cur = self.active.load(Ordering::Acquire);
        loop {
            if cur >= self.max {
                return None;
            }
            match self.active.compare_exchange_weak(
                cur,
                cur + 1,
                Ordering::AcqRel,
                Ordering::Acquire,
            ) {
                Ok(_) => return Some(Permit(Arc::clone(self))),
                Err(seen) => cur = seen,
            }
        }
    }

    /// Run `task` on a new thread when a slot is free, otherwise inline on
    /// the caller (back-pressure on that client's reader thread instead of an
    /// unbounded thread count).
    pub fn spawn_or_inline<F: FnOnce() + Send + 'static>(self: &Arc<Self>, task: F) {
        match self.try_acquire() {
            Some(permit) => {
                std::thread::spawn(move || {
                    let _permit = permit;
                    task();
                });
            }
            None => task(),
        }
    }
}

impl Drop for Permit {
    fn drop(&mut self) {
        self.0.active.fetch_sub(1, Ordering::AcqRel);
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn timeout_kills_slow_commands() {
        let started = Instant::now();
        let err = run_with_timeout(
            Command::new("sleep").arg("5"),
            Duration::from_millis(150),
        )
        .unwrap_err();
        assert_eq!(err.kind(), io::ErrorKind::TimedOut);
        assert!(started.elapsed() < Duration::from_secs(3));
    }

    #[test]
    fn captures_output_of_fast_commands() {
        let out = run_with_timeout(
            Command::new("sh").args(["-c", "echo hi; echo err >&2"]),
            Duration::from_secs(5),
        )
        .unwrap();
        assert!(out.status.success());
        assert_eq!(String::from_utf8_lossy(&out.stdout).trim(), "hi");
        assert_eq!(String::from_utf8_lossy(&out.stderr).trim(), "err");
    }

    #[test]
    fn limiter_caps_permits() {
        let l = Limiter::new(2);
        let a = l.try_acquire().unwrap();
        let _b = l.try_acquire().unwrap();
        assert!(l.try_acquire().is_none());
        drop(a);
        assert!(l.try_acquire().is_some());
    }


    #[test]
    fn missing_tools_reports_only_absent_binaries() {
        let path = std::env::var_os("PATH").expect("PATH is set");
        assert_eq!(
            missing_tools(&["sh", "lomo-no-such-tool"], &path),
            vec!["lomo-no-such-tool"]
        );
    }
    #[test]
    fn page_size_is_sane() {
        let p = page_size();
        assert!(p >= 4096 && p.is_power_of_two());
    }
}
