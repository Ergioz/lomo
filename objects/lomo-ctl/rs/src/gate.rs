//! The per-target hash gate: an expensive Theme Target is re-rendered only when its key changes.

use std::collections::HashMap;
use std::path::Path;

use anyhow::{Context, Result};
use serde::{Deserialize, Serialize};

/// Per-target hash gate (`~/.cache/theme/gate.json`): the last rendered
/// key of every expensive Theme Target. A target is re-rendered only when
/// its key (active polarity plus accent hex) changes.
#[derive(Debug, Default, Serialize, Deserialize)]
pub struct Gate {
    #[serde(flatten)]
    entries: HashMap<String, String>,
}

impl Gate {
    pub fn load(path: &Path) -> Self {
        std::fs::read_to_string(path)
            .ok()
            .and_then(|raw| serde_json::from_str(&raw).ok())
            .unwrap_or_default()
    }

    /// True when the target was already rendered with exactly this key.
    pub fn is_current(&self, target: &str, key: &str) -> bool {
        self.entries.get(target).is_some_and(|k| k == key)
    }

    pub fn set(&mut self, target: &str, key: &str) {
        self.entries.insert(target.to_string(), key.to_string());
    }

    /// Drop a target's gate entry (used when the target was skipped because
    /// its host prerequisites are missing, so the next apply retries).
    pub fn unset(&mut self, target: &str) {
        self.entries.remove(target);
    }

    pub fn save(&self, path: &Path) -> Result<()> {
        crate::fsutil::atomic_write_json(path, &self)
            .with_context(|| format!("failed to write gate file {}", path.display()))
    }
}
