# Research on displaying read-only systemd service statuses inside the Monitor `Services` card.

## Round 1 (2026-12-24): Capsule vs `UiNotice` (dot + text) vs rounded chip

### Why this question exists
While auditing `IslandBatteryMonitor.qml`, the `Services` card renders 4 read-only service statuses (`lomo-ctl`, `NetworkMgr`, `pipewire`, `docker`) as `22px` full capsules (`radius: height / 2`, `softDeep` fill, `6px` dot + label). The adopted `notice` entry (`objects/uidb/data/entries/atoms/notice.md`) forbids capsules and fills so non-interactive status indicators cannot be mistaken for buttons. In `temp-badge` (2026-12-24), the user chose `UiNotice` (`6px` dot + `fgMuted` text, no capsule) for CPU/GPU temperature readings in the same Monitor panel.

### Census of our own code
- `objects/notch/notchbattery/qml/IslandBatteryMonitor.qml`: `svcPill` (`height: 22`, `radius: height / 2`, `color: theme.softDeep`, `6px` dot in `success` / `fgMuted@0.45`, text in `fg` / `fgMuted`). Note the card itself is clickable (opens Services sub-view), while individual service items are NOT clickable.

### What design systems say
- **Carbon / DEHN / our `notice.md`**: a `6px` semantic dot + neutral text clearly communicates live state in dense rows/bars without heavy capsule blocks.
- **Atlassian / Radix**: capsules (`pill` / `lozenge`) carry higher visual weight and are best reserved for discrete workflow states or interactive chips; repeating multiple non-interactive capsules inside a clickable card makes them look like individual filter/toggle buttons.
- **Button vs Notice affordance**: our `button` entry uses `softDeep` fills; putting 4 `softDeep` capsules inside a `softCard` visually mimics a row of 4 small buttons even though none of them can be clicked individually.

### Not verified
- Exact spacing between 4 unboxed `UiNotice` items when service names are longer (e.g. localization or extra units).

### Questions for the next round
- Should `Services` reuse `UiNotice` directly with no capsules (B), keep the current `softDeep` capsule (A), or use a subtle `radius: 6` chip (C)?

## Round 2 (2026-12-24): Decision — Option B (`UiNotice`)

The user chose **B (Dot + text)**, reusing the already-adopted `UiNotice` atom (`6px` dot in `success` / `neutral` + `fgMuted` text, no capsule) in the Monitor `Services` card.

Applied to `objects/notch/notchbattery/qml/IslandBatteryMonitor.qml`, recorded in `objects/uidb/data/entries/atoms/notice.md`, removed from `objects/uidb/data/backlog.md`, and deleted the closed prototype (`service-status-pill.md` and `ServiceStatusPill.qml`).

What the choice costs:
- Slightly less visual grouping per unit than a capsule, traded for complete consistency with `notice.md` and `temp-badge` and zero fake button affordance inside a single-action card.

## Sources
- Carbon Design System — Status indicator pattern: https://www.carbondesignsystem.com/patterns/status-indicator-pattern
- Radix Themes — Badge: https://www.radix-ui.com/themes/docs/components/badge
- Atlassian Design System — Badge / Lozenge: https://atlassian.design/components/badge/examples
