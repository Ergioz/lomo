# Research on displaying semantic numeric metric readings (CPU/GPU temperature) inside Monitor cards.

## Round 1 (2026-12-24): Tinted chip vs dot + muted text vs quiet semantic text

### Why this question exists
While auditing `IslandBatteryMonitor.qml`, the `40°C` badge on the `CPU` and `GPU` cards uses a `15px` `radius: 4` tinted capsule (`tempBadgeBg` / `tempBadgeFg`). The adopted `notice` entry (`objects/uidb/data/entries/atoms/notice.md`) forbids capsules and fills, reserving `UiNotice` (`6px` dot + `fgMuted` text) for row status words. Right below CPU/GPU, the `RAM` and `Disk` cards show their numeric reading (`11%`, `29%`) as plain `fgMuted` text with no chip.

### Census of our own code
- `objects/notch/notchbattery/qml/IslandBatteryMonitor.qml`: CPU and GPU temperature badges (`height: 15`, `radius: 4`, `host.tempBadgeBg(tempVal)` / `host.tempBadgeFg(tempVal)`).
- `objects/notch/notchbattery/qml/IslandBatteryPanel.qml`: `tempBadgeBg` / `tempBadgeFg` color thresholds (cool `< 60°C`, warm `60–79°C`, hot `>= 80°C`).
- `RAM` / `Disk` cards in the same view: plain `10px` `fgMuted` semibold text (`11%`, `29%`).

### What design systems say
- **Fluent 2 (`Badge`)**: subtle tint badges use low-intensity background tints paired with high-contrast semantic foreground tokens (`>= 4.5:1` for small text) plus shape/text independence (WCAG 1.4.1 / 1.4.3).
- **Radix Themes (`Badge`) & Atlassian (`Lozenge` / `Badge`)**: Atlassian restricts tinted badges specifically to numeric counts/metrics and lozenges to discrete workflow states, warning that too many tinted pills create visual clutter.
- **Carbon / DEHN (`Indicator`)**: a `6px` semantic dot paired with neutral text conveys status at a glance without heavy capsule blocks.
- **Our own `notice.md`**: already chose dot + `fgMuted` text (no capsule) for non-interactive status information, and noted that `warning` as plain text on light palettes drops to `3.66:1` (below `4.5:1` WCAG AA for small text).

### Not verified
- Exact WCAG contrast of `tempBadgeFg` on `tempBadgeBg` across all 6 sample palettes (Ocean, Ember, Forest — dark and light).
- Whether users actually want cool/idle temperatures (`40°C`) highlighted in green at all, or quiet until `>= 60°C` / `>= 70°C`.

### Questions for the next round
- Which look fits the Monitor `CPU` / `GPU` cards best: tinted chip (A), `UiNotice` dot + muted text (B), semantic text only (C), or quiet `fgMuted` text that only colours on warm/hot thresholds (D)?
- Should the other two backlog items (`service status capsule` and `inline linear progress bar`) follow as separate prototypes right after this decision?

## Round 2 (2026-12-24): Decision — Option B (`UiNotice`)

The user chose **B (Dot + muted text)**, reusing the already-adopted `UiNotice` atom (`6px` semantic dot + `fgMuted` text, no capsule) for CPU/GPU temperature readings in Monitor.

Applied to `objects/notch/notchbattery/qml/IslandBatteryMonitor.qml` (thresholds: `< 65°C` `success`, `65–79°C` `warning`, `>= 80°C` `danger`), recorded in `objects/uidb/data/entries/atoms/notice.md`, removed from `objects/uidb/data/backlog.md`, and deleted the closed prototype (`temp-badge.md` and `TempBadge.qml`).

What the choice costs:
- Idle temperatures (`40°C`) show a green dot, slightly busier than D (`quiet until warm`), but consistent with all other status notices in the kit and completely capsule-free.

## Sources
- Microsoft Fluent 2 — Badge: https://fluent2.microsoft.design/components/web/react/core/badge/usage
- Radix Themes — Badge: https://www.radix-ui.com/themes/docs/components/badge
- Atlassian Design System — Badge: https://atlassian.design/components/badge/examples
- Carbon Design System — Status indicator pattern: https://www.carbondesignsystem.com/patterns/status-indicator-pattern
