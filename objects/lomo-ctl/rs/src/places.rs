//! Saved places for the clock panel: the user's list (with the selected one)
//! in `~/.config/lomo/places.json`, plus city search through the Open-Meteo
//! geocoding API. A place carries its coordinates and IANA timezone name;
//! the *current* UTC offset comes with each forecast (see [`crate::weather`]),
//! so no time-zone database is needed here.

use std::path::PathBuf;

use anyhow::{anyhow, bail, Result};
use serde::{Deserialize, Serialize};

use crate::{fsutil, http, paths};

/// Most saved places; keeps the panel list and the refresh traffic bounded.
pub const MAX_PLACES: usize = 8;

#[derive(Clone, Debug, PartialEq, Serialize, Deserialize)]
pub struct Place {
    pub id: String,
    pub name: String,
    #[serde(default)]
    pub country: String,
    #[serde(default)]
    pub region: String,
    pub lat: f64,
    pub lon: f64,
    #[serde(default)]
    pub timezone: String,
}

#[derive(Clone, Debug, Default, PartialEq, Serialize, Deserialize)]
pub struct PlacesFile {
    #[serde(default)]
    pub places: Vec<Place>,
    #[serde(default)]
    pub selected: String,
}

/// Input of `placesAdd` (what a geocoding result carries).
#[derive(Clone, Debug, Deserialize)]
pub struct NewPlace {
    pub name: String,
    #[serde(default)]
    pub country: String,
    #[serde(default)]
    pub region: String,
    pub lat: f64,
    pub lon: f64,
    #[serde(default)]
    pub timezone: String,
}

fn file_path() -> Result<PathBuf> {
    Ok(paths::config_dir()?.join("lomo").join("places.json"))
}

impl PlacesFile {
    pub fn load() -> Self {
        let Ok(path) = file_path() else {
            return Self::default();
        };
        let mut file: Self = std::fs::read_to_string(&path)
            .ok()
            .and_then(|s| serde_json::from_str(&s).ok())
            .unwrap_or_default();
        file.normalize();
        file
    }

    pub fn save(&self) -> Result<()> {
        fsutil::atomic_write_json(&file_path()?, self)
    }

    /// Keep `selected` pointing at an existing place.
    fn normalize(&mut self) {
        if !self.places.iter().any(|p| p.id == self.selected) {
            self.selected = self.places.first().map(|p| p.id.clone()).unwrap_or_default();
        }
    }

    pub fn selected_place(&self) -> Option<&Place> {
        self.places.iter().find(|p| p.id == self.selected)
    }

    pub fn find(&self, id: &str) -> Option<&Place> {
        self.places.iter().find(|p| p.id == id)
    }

    /// Add a place (the first one becomes selected). A place within ~0.05° of
    /// an existing one is the same city: it is selected instead of duplicated.
    pub fn add(&mut self, new: NewPlace) -> Result<String> {
        let name = new.name.trim();
        if name.is_empty() || name.chars().count() > 80 {
            bail!("invalid place name");
        }
        if !(-90.0..=90.0).contains(&new.lat) || !(-180.0..=180.0).contains(&new.lon) {
            bail!("coordinates out of range");
        }
        if let Some(p) = self
            .places
            .iter()
            .find(|p| (p.lat - new.lat).abs() < 0.05 && (p.lon - new.lon).abs() < 0.05)
        {
            self.selected = p.id.clone();
            return Ok(p.id.clone());
        }
        if self.places.len() >= MAX_PLACES {
            bail!("at most {MAX_PLACES} places can be saved");
        }
        let base = paths::slugify_palette_id(name);
        let base = if base == "custom-theme" { "place".to_string() } else { base };
        let mut id = base.clone();
        let mut n = 2;
        while self.places.iter().any(|p| p.id == id) {
            id = format!("{base}-{n}");
            n += 1;
        }
        self.places.push(Place {
            id: id.clone(),
            name: name.to_string(),
            country: new.country.trim().to_string(),
            region: new.region.trim().to_string(),
            lat: new.lat,
            lon: new.lon,
            timezone: new.timezone.trim().to_string(),
        });
        if self.selected.is_empty() {
            self.selected = id.clone();
        }
        Ok(id)
    }

    pub fn remove(&mut self, id: &str) -> Result<()> {
        let before = self.places.len();
        self.places.retain(|p| p.id != id);
        if self.places.len() == before {
            bail!("unknown place `{id}`");
        }
        self.normalize();
        Ok(())
    }

    pub fn select(&mut self, id: &str) -> Result<()> {
        if self.find(id).is_none() {
            bail!("unknown place `{id}`");
        }
        self.selected = id.to_string();
        Ok(())
    }
}

/// One geocoding hit, shaped like [`NewPlace`] so the client can pass it back.
#[derive(Clone, Debug, PartialEq, Serialize)]
pub struct GeoResult {
    pub name: String,
    pub country: String,
    pub region: String,
    pub lat: f64,
    pub lon: f64,
    pub timezone: String,
}

pub fn search(query: &str) -> Result<Vec<GeoResult>> {
    let query = query.trim();
    if query.chars().count() < 2 {
        return Ok(Vec::new());
    }
    let url = format!(
        "https://geocoding-api.open-meteo.com/v1/search?name={}&count=6&language=en&format=json",
        http::encode(query)
    );
    parse_search(&http::get_json(&url).map_err(|e| anyhow!("search failed: {e}"))?)
}

fn parse_search(body: &serde_json::Value) -> Result<Vec<GeoResult>> {
    let Some(results) = body.get("results").and_then(|r| r.as_array()) else {
        return Ok(Vec::new());
    };
    let text = |v: &serde_json::Value, k: &str| {
        v.get(k).and_then(|x| x.as_str()).unwrap_or("").to_string()
    };
    Ok(results
        .iter()
        .filter_map(|r| {
            Some(GeoResult {
                name: text(r, "name"),
                country: text(r, "country"),
                region: text(r, "admin1"),
                lat: r.get("latitude")?.as_f64()?,
                lon: r.get("longitude")?.as_f64()?,
                timezone: text(r, "timezone"),
            })
        })
        .filter(|r| !r.name.is_empty())
        .collect())
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn new_place(name: &str, lat: f64, lon: f64) -> NewPlace {
        NewPlace {
            name: name.into(),
            country: "X".into(),
            region: String::new(),
            lat,
            lon,
            timezone: "Europe/Rome".into(),
        }
    }

    #[test]
    fn first_place_becomes_selected_and_ids_are_unique() {
        let mut f = PlacesFile::default();
        let a = f.add(new_place("Milan", 45.46, 9.19)).unwrap();
        assert_eq!(f.selected, a);
        // Same name, different city: a distinct id.
        let b = f.add(new_place("Milan", 40.0, -80.0)).unwrap();
        assert_ne!(a, b);
        assert_eq!(f.places.len(), 2);
    }

    #[test]
    fn nearby_duplicate_selects_existing() {
        let mut f = PlacesFile::default();
        let a = f.add(new_place("Milan", 45.46, 9.19)).unwrap();
        f.add(new_place("Tokyo", 35.68, 139.69)).unwrap();
        let again = f.add(new_place("Milano", 45.47, 9.2)).unwrap();
        assert_eq!(again, a);
        assert_eq!(f.selected, a);
        assert_eq!(f.places.len(), 2);
    }

    #[test]
    fn remove_reselects_and_unknown_ids_fail() {
        let mut f = PlacesFile::default();
        let a = f.add(new_place("Milan", 45.46, 9.19)).unwrap();
        let b = f.add(new_place("Tokyo", 35.68, 139.69)).unwrap();
        f.select(&b).unwrap();
        f.remove(&b).unwrap();
        assert_eq!(f.selected, a);
        f.remove(&a).unwrap();
        assert_eq!(f.selected, "");
        assert!(f.remove("nope").is_err());
        assert!(f.select("nope").is_err());
    }

    #[test]
    fn rejects_bad_input_and_caps_the_list() {
        let mut f = PlacesFile::default();
        assert!(f.add(new_place("  ", 1.0, 1.0)).is_err());
        assert!(f.add(new_place("Pole", 91.0, 0.0)).is_err());
        for i in 0..MAX_PLACES {
            f.add(new_place(&format!("City {i}"), i as f64 * 10.0 - 40.0, 0.0)).unwrap();
        }
        assert!(f.add(new_place("One more", 80.0, 80.0)).is_err());
    }

    #[test]
    fn parses_geocoding_results() {
        let body = json!({"results": [
            {"name": "Lisbon", "latitude": 38.72, "longitude": -9.14,
             "country": "Portugal", "admin1": "Lisbon", "timezone": "Europe/Lisbon"},
            {"name": "", "latitude": 1.0, "longitude": 2.0},
            {"name": "Broken"}
        ]});
        let r = parse_search(&body).unwrap();
        assert_eq!(r.len(), 1);
        assert_eq!(r[0].timezone, "Europe/Lisbon");
        assert!(parse_search(&json!({})).unwrap().is_empty());
    }
}
