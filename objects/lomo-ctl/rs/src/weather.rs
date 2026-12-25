//! Open-Meteo forecasts for the clock panel. One request per place returns
//! current conditions, 72 hours and 7 days; the panel scrubs the hourly arrays
//! locally, so moving the chart never needs a new request. Forecasts are
//! cached in `~/.cache/lomo/weather/<place>.json` and considered fresh for
//! 30 minutes; when the network is down the stale cache is returned with an
//! `error`, never invented numbers.

use std::path::PathBuf;

use anyhow::{anyhow, Result};
use serde::{Deserialize, Serialize};
use serde_json::Value;

use crate::places::Place;
use crate::{civil, fsutil, http, paths};

/// A cached forecast younger than this is served without a request.
pub const FRESH_SECS: i64 = 30 * 60;
/// Hourly entries kept, starting at the current hour.
const HOURS: usize = 72;

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Current {
    pub temp: f64,
    pub feels: f64,
    pub humidity: f64,
    pub wind: f64,
    pub wind_dir: f64,
    pub pressure: f64,
    pub uv: f64,
    pub visibility_km: f64,
    pub code: u32,
    pub is_day: bool,
    pub condition: String,
    pub icon: String,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Hourly {
    /// Unix seconds (UTC) of each hour.
    pub t: Vec<i64>,
    pub temp: Vec<f64>,
    pub feels: Vec<f64>,
    pub rain: Vec<f64>,
    pub wind: Vec<f64>,
    pub humidity: Vec<f64>,
    pub uv: Vec<f64>,
    pub visibility_km: Vec<f64>,
    pub code: Vec<u32>,
    pub is_day: Vec<bool>,
    pub condition: Vec<String>,
    pub icon: Vec<String>,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Day {
    /// Unix seconds of local midnight of the day at the place.
    pub t: i64,
    pub code: u32,
    pub condition: String,
    pub icon: String,
    pub min: f64,
    pub max: f64,
    pub rain: f64,
    pub uv_max: f64,
    pub sunrise: i64,
    pub sunset: i64,
}

#[derive(Clone, Debug, Default, Serialize, Deserialize)]
#[serde(rename_all = "camelCase")]
pub struct Forecast {
    pub place: String,
    /// Unix seconds when this forecast was fetched.
    pub updated: i64,
    pub timezone: String,
    /// UTC offset of the place at fetch time (DST-aware), in seconds.
    pub utc_offset_seconds: i64,
    pub current: Current,
    pub hourly: Hourly,
    pub daily: Vec<Day>,
}

/// `weather` reply body.
#[derive(Debug, Serialize)]
#[serde(rename_all = "camelCase")]
pub struct WeatherBody {
    pub place: String,
    /// True when `forecast` is older than [`FRESH_SECS`] (a refresh failed).
    pub stale: bool,
    pub error: String,
    pub forecast: Option<Forecast>,
}

/// WMO weather code to (description, icon key). Icon keys are mapped to
/// glyphs by the shell: clear, partly, cloud, fog, drizzle, rain, snow, thunder.
pub fn describe(code: u32) -> (&'static str, &'static str) {
    match code {
        0 => ("Clear sky", "clear"),
        1 => ("Mainly clear", "clear"),
        2 => ("Partly cloudy", "partly"),
        3 => ("Overcast", "cloud"),
        45 | 48 => ("Fog", "fog"),
        51 | 53 | 55 => ("Drizzle", "drizzle"),
        56 | 57 => ("Freezing drizzle", "drizzle"),
        61 => ("Light rain", "rain"),
        63 => ("Rain", "rain"),
        65 => ("Heavy rain", "rain"),
        66 | 67 => ("Freezing rain", "rain"),
        71 => ("Light snow", "snow"),
        73 => ("Snow", "snow"),
        75 => ("Heavy snow", "snow"),
        77 => ("Snow grains", "snow"),
        80 => ("Light showers", "rain"),
        81 => ("Showers", "rain"),
        82 => ("Violent showers", "rain"),
        85 | 86 => ("Snow showers", "snow"),
        95 => ("Thunderstorm", "thunder"),
        96 | 99 => ("Thunderstorm with hail", "thunder"),
        _ => ("Unknown", "cloud"),
    }
}

fn cache_path(place_id: &str) -> Result<PathBuf> {
    Ok(paths::cache_dir()?
        .join("lomo")
        .join("weather")
        .join(format!("{place_id}.json")))
}

fn read_cache(place_id: &str) -> Option<Forecast> {
    let text = std::fs::read_to_string(cache_path(place_id).ok()?).ok()?;
    serde_json::from_str(&text).ok()
}

fn write_cache(forecast: &Forecast) {
    let result = cache_path(&forecast.place)
        .and_then(|p| fsutil::atomic_write_json(&p, forecast));
    if let Err(e) = result {
        eprintln!("lomo-ctl weather: cache write failed: {e}");
    }
}

/// Forget a removed place's cache file.
pub fn drop_cache(place_id: &str) {
    if let Ok(p) = cache_path(place_id) {
        let _ = std::fs::remove_file(p);
    }
}

fn fetch(place: &Place) -> Result<Forecast> {
    let url = format!(
        "https://api.open-meteo.com/v1/forecast?latitude={:.4}&longitude={:.4}\
&current=temperature_2m,apparent_temperature,relative_humidity_2m,weather_code,\
wind_speed_10m,wind_direction_10m,surface_pressure,is_day\
&hourly=temperature_2m,apparent_temperature,precipitation_probability,weather_code,\
wind_speed_10m,relative_humidity_2m,uv_index,visibility,is_day\
&daily=weather_code,temperature_2m_max,temperature_2m_min,sunrise,sunset,\
uv_index_max,precipitation_probability_max\
&timezone=auto&timeformat=unixtime&forecast_days=7",
        place.lat, place.lon
    );
    let body = http::get_json(&url)?;
    parse(&place.id, &body, civil::unix_now())
}

fn f(v: &Value) -> f64 {
    v.as_f64().unwrap_or(0.0)
}

fn series<'a>(v: &'a Value, key: &str) -> &'a [Value] {
    v.get(key).and_then(|a| a.as_array()).map(|a| a.as_slice()).unwrap_or(&[])
}

/// Turn an Open-Meteo response (`timeformat=unixtime`) into a [`Forecast`].
pub fn parse(place_id: &str, body: &Value, now: i64) -> Result<Forecast> {
    let cur = body.get("current").ok_or_else(|| anyhow!("reply has no current conditions"))?;
    let hourly = body.get("hourly").ok_or_else(|| anyhow!("reply has no hourly data"))?;
    let daily = body.get("daily").ok_or_else(|| anyhow!("reply has no daily data"))?;

    let code = f(&cur["weather_code"]) as u32;
    let is_day = f(&cur["is_day"]) >= 0.5;
    let (condition, icon) = describe(code);
    let hourly_t = series(hourly, "time");
    let uv_now = hourly_t
        .iter()
        .position(|t| t.as_i64().unwrap_or(0) > now - 3600)
        .map(|i| f(&series(hourly, "uv_index").get(i).cloned().unwrap_or(Value::Null)))
        .unwrap_or(0.0);
    let vis_now = hourly_t
        .iter()
        .position(|t| t.as_i64().unwrap_or(0) > now - 3600)
        .map(|i| f(&series(hourly, "visibility").get(i).cloned().unwrap_or(Value::Null)) / 1000.0)
        .unwrap_or(0.0);
    let current = Current {
        temp: f(&cur["temperature_2m"]),
        feels: f(&cur["apparent_temperature"]),
        humidity: f(&cur["relative_humidity_2m"]),
        wind: f(&cur["wind_speed_10m"]),
        wind_dir: f(&cur["wind_direction_10m"]),
        pressure: f(&cur["surface_pressure"]),
        uv: uv_now,
        visibility_km: vis_now,
        code,
        is_day,
        condition: condition.to_string(),
        icon: icon.to_string(),
    };

    // Hourly arrays, starting at the hour that contains `now`.
    let start = hourly_t
        .iter()
        .position(|t| t.as_i64().unwrap_or(0) > now - 3600)
        .unwrap_or(0);
    let take = |key: &str| -> Vec<f64> {
        series(hourly, key).iter().skip(start).take(HOURS).map(f).collect()
    };
    let t: Vec<i64> = hourly_t
        .iter()
        .skip(start)
        .take(HOURS)
        .map(|v| v.as_i64().unwrap_or(0))
        .collect();
    let codes: Vec<u32> = take("weather_code").into_iter().map(|c| c as u32).collect();
    let day_flags: Vec<bool> = take("is_day").into_iter().map(|d| d >= 0.5).collect();
    let described: Vec<(&str, &str)> = codes.iter().map(|c| describe(*c)).collect();
    let hourly_out = Hourly {
        temp: take("temperature_2m"),
        feels: take("apparent_temperature"),
        rain: take("precipitation_probability"),
        wind: take("wind_speed_10m"),
        humidity: take("relative_humidity_2m"),
        uv: take("uv_index"),
        visibility_km: take("visibility").into_iter().map(|m| m / 1000.0).collect(),
        condition: described.iter().map(|d| d.0.to_string()).collect(),
        icon: described.iter().map(|d| d.1.to_string()).collect(),
        code: codes,
        is_day: day_flags,
        t,
    };

    let days = series(daily, "time");
    let daily_out: Vec<Day> = days
        .iter()
        .enumerate()
        .map(|(i, t)| {
            let at = |key: &str| series(daily, key).get(i).cloned().unwrap_or(Value::Null);
            let code = f(&at("weather_code")) as u32;
            let (condition, icon) = describe(code);
            Day {
                t: t.as_i64().unwrap_or(0),
                code,
                condition: condition.to_string(),
                icon: icon.to_string(),
                min: f(&at("temperature_2m_min")),
                max: f(&at("temperature_2m_max")),
                rain: f(&at("precipitation_probability_max")),
                uv_max: f(&at("uv_index_max")),
                sunrise: at("sunrise").as_i64().unwrap_or(0),
                sunset: at("sunset").as_i64().unwrap_or(0),
            }
        })
        .collect();

    if hourly_out.t.is_empty() || daily_out.is_empty() {
        return Err(anyhow!("reply has empty forecast arrays"));
    }
    Ok(Forecast {
        place: place_id.to_string(),
        updated: now,
        timezone: body.get("timezone").and_then(|v| v.as_str()).unwrap_or("").to_string(),
        utc_offset_seconds: body.get("utc_offset_seconds").and_then(|v| v.as_i64()).unwrap_or(0),
        current,
        hourly: hourly_out,
        daily: daily_out,
    })
}

/// Forecast for `place`: the cache when fresh (unless `force`), otherwise a
/// request; on failure the stale cache plus the error.
pub fn get(place: &Place, force: bool) -> WeatherBody {
    let now = civil::unix_now();
    let cached = read_cache(&place.id);
    if let Some(c) = &cached {
        if !force && now - c.updated < FRESH_SECS {
            return WeatherBody { place: place.id.clone(), stale: false, error: String::new(), forecast: cached };
        }
    }
    match fetch(place) {
        Ok(fresh) => {
            write_cache(&fresh);
            WeatherBody { place: place.id.clone(), stale: false, error: String::new(), forecast: Some(fresh) }
        }
        Err(e) => WeatherBody {
            place: place.id.clone(),
            stale: cached.is_some(),
            error: e.to_string(),
            forecast: cached,
        },
    }
}

#[cfg(test)]
mod tests {
    use super::*;
    use serde_json::json;

    fn sample(now: i64) -> Value {
        let hours: Vec<i64> = (0..96).map(|i| now - now % 3600 + i * 3600).collect();
        let n = hours.len();
        json!({
            "timezone": "Europe/Rome",
            "utc_offset_seconds": 3600,
            "current": {
                "temperature_2m": 2.4, "apparent_temperature": -0.5, "relative_humidity_2m": 93,
                "weather_code": 45, "wind_speed_10m": 6.0, "wind_direction_10m": 45,
                "surface_pressure": 1021.0, "is_day": 1
            },
            "hourly": {
                "time": hours,
                "temperature_2m": vec![2.0; n],
                "apparent_temperature": vec![-1.0; n],
                "precipitation_probability": vec![30; n],
                "weather_code": vec![3; n],
                "wind_speed_10m": vec![8.0; n],
                "relative_humidity_2m": vec![90; n],
                "uv_index": vec![1.5; n],
                "visibility": vec![2000.0; n],
                "is_day": vec![1; n]
            },
            "daily": {
                "time": [now - 40000, now + 46400],
                "weather_code": [45, 0],
                "temperature_2m_max": [6.0, 7.0],
                "temperature_2m_min": [-1.0, 0.0],
                "sunrise": [now - 20000, now + 66400],
                "sunset": [now + 8000, now + 94400],
                "uv_index_max": [1.0, 2.0],
                "precipitation_probability_max": [20, 5]
            }
        })
    }

    #[test]
    fn describes_codes() {
        assert_eq!(describe(45), ("Fog", "fog"));
        assert_eq!(describe(95).1, "thunder");
        assert_eq!(describe(61).1, "rain");
        assert_eq!(describe(1234).0, "Unknown");
    }

    #[test]
    fn parses_a_response() {
        let now = 1_800_000_000;
        let f = parse("milan", &sample(now), now).unwrap();
        assert_eq!(f.place, "milan");
        assert_eq!(f.utc_offset_seconds, 3600);
        assert_eq!(f.current.condition, "Fog");
        assert_eq!(f.current.icon, "fog");
        assert!(f.current.is_day);
        assert_eq!(f.current.visibility_km, 2.0);
        assert_eq!(f.hourly.t.len(), 72);
        assert_eq!(f.hourly.temp.len(), 72);
        assert_eq!(f.hourly.icon[0], "cloud");
        // Hourly starts at (or just before) now, never in the past hour+.
        assert!(f.hourly.t[0] > now - 3600);
        assert_eq!(f.daily.len(), 2);
        assert_eq!(f.daily[1].icon, "clear");
        assert_eq!(f.daily[0].max, 6.0);
    }

    #[test]
    fn rejects_incomplete_replies() {
        assert!(parse("x", &json!({}), 0).is_err());
        let mut s = sample(1_800_000_000);
        s["daily"]["time"] = json!([]);
        assert!(parse("x", &s, 1_800_000_000).is_err());
    }

    /// Run against a saved real reply:
    /// `LOMO_LIVE_WEATHER_JSON=reply.json cargo test live -- --ignored`.
    #[test]
    #[ignore]
    fn parses_a_live_reply() {
        let path = std::env::var("LOMO_LIVE_WEATHER_JSON").expect("set LOMO_LIVE_WEATHER_JSON");
        let body: Value = serde_json::from_str(&std::fs::read_to_string(path).unwrap()).unwrap();
        let now = body["current"]["time"].as_i64().unwrap();
        let f = parse("live", &body, now).unwrap();
        assert_eq!(f.hourly.t.len(), 72);
        assert_eq!(f.daily.len(), 7);
        assert!(f.daily.iter().all(|d| d.sunset > d.sunrise));
        assert!(f.hourly.t.windows(2).all(|w| w[1] - w[0] == 3600));
        eprintln!("{} {}° {} offset {}", f.timezone, f.current.temp, f.current.condition, f.utc_offset_seconds);
    }

    #[test]
    fn forecast_round_trips_through_json() {
        let now = 1_800_000_000;
        let f = parse("milan", &sample(now), now).unwrap();
        let text = serde_json::to_string(&f).unwrap();
        assert!(text.contains("\"utcOffsetSeconds\""));
        let back: Forecast = serde_json::from_str(&text).unwrap();
        assert_eq!(back.hourly.t, f.hourly.t);
    }
}
