//! Proleptic Gregorian calendar arithmetic on whole days, without a time-zone
//! database. Days are counted from 1970-01-01 (the Unix epoch). The clock
//! panel only needs civil-date math (month grids, recurrence expansion), and
//! all time-zone conversion stays in the shell, where Qt already knows the
//! local zone.

use std::time::{SystemTime, UNIX_EPOCH};

/// Days since 1970-01-01 for a civil date (Howard Hinnant's algorithm).
pub fn days_from_civil(y: i64, m: u32, d: u32) -> i64 {
    let y = if m <= 2 { y - 1 } else { y };
    let era = if y >= 0 { y } else { y - 399 } / 400;
    let yoe = y - era * 400;
    let mp = (m as i64 + 9) % 12;
    let doy = (153 * mp + 2) / 5 + d as i64 - 1;
    let doe = yoe * 365 + yoe / 4 - yoe / 100 + doy;
    era * 146_097 + doe - 719_468
}

/// Inverse of [`days_from_civil`].
pub fn civil_from_days(z: i64) -> (i64, u32, u32) {
    let z = z + 719_468;
    let era = if z >= 0 { z } else { z - 146_096 } / 146_097;
    let doe = z - era * 146_097;
    let yoe = (doe - doe / 1460 + doe / 36_524 - doe / 146_096) / 365;
    let y = yoe + era * 400;
    let doy = doe - (365 * yoe + yoe / 4 - yoe / 100);
    let mp = (5 * doy + 2) / 153;
    let d = (doy - (153 * mp + 2) / 5 + 1) as u32;
    let m = if mp < 10 { mp + 3 } else { mp - 9 } as u32;
    (if m <= 2 { y + 1 } else { y }, m, d)
}

/// Weekday of a day number: 0 = Monday … 6 = Sunday.
pub fn weekday(days: i64) -> u32 {
    // 1970-01-01 was a Thursday (3).
    (days + 3).rem_euclid(7) as u32
}

pub fn is_leap(y: i64) -> bool {
    (y % 4 == 0 && y % 100 != 0) || y % 400 == 0
}

pub fn days_in_month(y: i64, m: u32) -> u32 {
    match m {
        1 | 3 | 5 | 7 | 8 | 10 | 12 => 31,
        4 | 6 | 9 | 11 => 30,
        _ => {
            if is_leap(y) {
                29
            } else {
                28
            }
        }
    }
}

/// Parse `YYYY-MM-DD` or `YYYYMMDD` into a day number. Rejects impossible dates.
pub fn parse_date(s: &str) -> Option<i64> {
    let digits: String = s.chars().filter(|c| *c != '-').collect();
    if digits.len() != 8 || !digits.chars().all(|c| c.is_ascii_digit()) {
        return None;
    }
    let y: i64 = digits[0..4].parse().ok()?;
    let m: u32 = digits[4..6].parse().ok()?;
    let d: u32 = digits[6..8].parse().ok()?;
    if !(1..=12).contains(&m) || d < 1 || d > days_in_month(y, m) {
        return None;
    }
    Some(days_from_civil(y, m, d))
}

pub fn fmt_date(days: i64) -> String {
    let (y, m, d) = civil_from_days(days);
    format!("{y:04}-{m:02}-{d:02}")
}

pub fn unix_now() -> i64 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_secs() as i64)
        .unwrap_or(0)
}

pub fn unix_nanos() -> u128 {
    SystemTime::now()
        .duration_since(UNIX_EPOCH)
        .map(|d| d.as_nanos())
        .unwrap_or(0)
}

/// Add `n` months to a civil date; `None` when the day does not exist in the
/// target month (RFC 5545 skips such occurrences instead of clamping).
pub fn add_months(y: i64, m: u32, d: u32, n: i64) -> Option<i64> {
    let total = y * 12 + (m as i64 - 1) + n;
    let ny = total.div_euclid(12);
    let nm = (total.rem_euclid(12) + 1) as u32;
    if d > days_in_month(ny, nm) {
        None
    } else {
        Some(days_from_civil(ny, nm, d))
    }
}

#[cfg(test)]
mod tests {
    use super::*;

    #[test]
    fn epoch_is_thursday() {
        assert_eq!(days_from_civil(1970, 1, 1), 0);
        assert_eq!(weekday(0), 3);
    }

    #[test]
    fn round_trips_over_many_years() {
        for z in (-800_000..800_000).step_by(997) {
            let (y, m, d) = civil_from_days(z);
            assert_eq!(days_from_civil(y, m, d), z);
        }
    }

    #[test]
    fn known_dates() {
        // 2026-12-16 is a Wednesday.
        let d = parse_date("2026-12-16").unwrap();
        assert_eq!(weekday(d), 2);
        assert_eq!(fmt_date(d), "2026-12-16");
        assert_eq!(parse_date("20261216"), Some(d));
        // 2026-12-01 is a Tuesday.
        assert_eq!(weekday(parse_date("2026-12-01").unwrap()), 1);
    }

    #[test]
    fn rejects_impossible_dates() {
        assert_eq!(parse_date("2026-02-30"), None);
        assert_eq!(parse_date("2026-13-01"), None);
        assert_eq!(parse_date("26-01-01"), None);
        assert!(parse_date("2028-02-29").is_some());
        assert_eq!(parse_date("2027-02-29"), None);
    }

    #[test]
    fn month_arithmetic_skips_missing_days() {
        assert_eq!(add_months(2026, 1, 31, 1), None);
        assert_eq!(add_months(2026, 1, 31, 2), parse_date("2026-03-31"));
        assert_eq!(add_months(2026, 12, 15, 1), parse_date("2027-01-15"));
        assert_eq!(add_months(2026, 1, 15, -1), parse_date("2025-12-15"));
    }
}
