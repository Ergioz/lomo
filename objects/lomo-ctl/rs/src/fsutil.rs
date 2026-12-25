//! Atomic file writes (temp file, fsync, rename), for one file or several as one pass.

use std::io::Write;
use std::path::{Path, PathBuf};

use anyhow::{Context, Result};
use serde::Serialize;

/// Atomically replace `path` with `contents`: write a sibling temp file,
/// fsync it, then rename over the destination. Readers observe either the
/// old or the new file, never a partial write.
pub fn atomic_write(path: &Path, contents: &str) -> Result<()> {
    atomic_write_all(&[(path.to_path_buf(), contents.to_string())])
}

/// Atomically replace several files as one pass: every temp file is written
/// and fsynced first, then all renames run. A failure before the rename
/// phase leaves every destination untouched, and the rename window is a
/// handful of near-instant metadata operations.
pub fn atomic_write_all(files: &[(PathBuf, String)]) -> Result<()> {
    let mut temps = Vec::with_capacity(files.len());
    for (path, contents) in files {
        temps.push((path, write_temp(path, contents)?));
    }
    for (path, tmp) in temps {
        std::fs::rename(&tmp, path).with_context(|| {
            format!("failed to move {} into place", path.display())
        })?;
    }
    Ok(())
}

pub fn atomic_write_json<T: Serialize>(path: &Path, value: &T) -> Result<()> {
    let mut json = serde_json::to_string_pretty(value)
        .with_context(|| format!("failed to serialize {}", path.display()))?;
    json.push('\n');
    atomic_write(path, &json)
}

/// Atomically replace `path` with binary `contents` (same temp-then-rename
/// discipline as `atomic_write`).
pub fn atomic_write_bytes(path: &Path, contents: &[u8]) -> Result<()> {
    let parent = ensure_parent(path)?;
    let tmp = temp_path(parent, path);
    std::fs::write(&tmp, contents)
        .and_then(|_| {
            std::fs::File::open(&tmp)?.sync_all()
        })
        .with_context(|| format!("failed to write {}", tmp.display()))?;
    std::fs::rename(&tmp, path)
        .with_context(|| format!("failed to move {} into place", path.display()))
}

/// Resolve the parent directory of `path`, creating it if needed.
fn ensure_parent(path: &Path) -> Result<&Path> {
    let parent = path
        .parent()
        .ok_or_else(|| anyhow::anyhow!("{} has no parent directory", path.display()))?;
    std::fs::create_dir_all(parent)
        .with_context(|| format!("failed to create {}", parent.display()))?;
    Ok(parent)
}

/// Sibling temp path for `path`, used by the atomic write discipline.
fn temp_path(parent: &Path, path: &Path) -> PathBuf {
    parent.join(format!(
        ".{}.tmp-{}",
        path.file_name()
            .map(|n| n.to_string_lossy().to_string())
            .unwrap_or_else(|| "file".to_string()),
        std::process::id(),
    ))
}

fn write_temp(path: &Path, contents: &str) -> Result<PathBuf> {
    let parent = ensure_parent(path)?;
    let tmp = temp_path(parent, path);
    let mut file = std::fs::File::create(&tmp)
        .with_context(|| format!("failed to create {}", tmp.display()))?;
    file.write_all(contents.as_bytes())
        .and_then(|_| file.sync_all())
        .with_context(|| format!("failed to write {}", tmp.display()))?;
    Ok(tmp)
}
