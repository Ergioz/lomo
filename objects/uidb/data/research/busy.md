# Research: the busy state of a button (waiting for an action to finish): what the code has, what the systems say, and the questions to prototype one by one (living document, one section per round).

Feeds the draft entry `button` (and later `list-row` and `icon-button`). Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-23): census, systems, first question

### What our code does

- `objects/uikit/qml/NotchButton.qml` has `property bool busy: false`:
  - `opacity: busy ? 0.65 : 1.0`
  - `MouseArea.enabled: !btn.busy` (blocks clicks, switches cursor to `Qt.ArrowCursor`)
  - No spinner, no progress indicator, no width lock, no label rule.
- The only call site is the gallery (`objects/uigallery/qml/UiKitComponentsControls.qml:249`): `NotchButton { theme: s.theme; kind: "primary"; text: "Saving…"; busy: true }`.
- `objects/uidb/qml/ui/UiButton.qml` has no `busy` property. It already implements `enabled: false` (0.5 opacity, skips keyboard) from entry `interaction-states`.
- Problem with the old 0.65 opacity: **disabled is now 0.5**, so a dimmed `busy` button at 0.65 reads almost identically to a disabled control.

### What the systems say

- **Material 3 / M3 Expressive**: shows a circular progress indicator (or morphing loading indicator in Expressive), keeps the button bounds, disables interaction while loading, and requires a meaningful accessibility label (e.g., "Uploading..."). Active indicator contrast must be at least 3:1 against its container.
- **Apple HIG / SwiftUI**: uses `ProgressView` (spinning lines / activity indicator) replacing the label or inline; preserves button width with fixed-size layout where needed; disables interaction to prevent duplicate submissions.
- **Microsoft Fluent 2**: uses an indeterminate spinner, often paired with an `-ing` verb ("Connecting..."). Advises that if an operation takes longer than 3 seconds, a text label should accompany the spinner. Locks container width to avoid shifting neighbours.
- **Atlassian Design System (`@atlaskit/button`)**: `isLoading` keeps the exact same width the button had with its label (hides text visually, centres the spinner inside the locked bounds) so forms and toolbars do not jump. Blocks interaction with `disabled` / `aria-disabled`.
- **GNOME / libadwaita (`AdwSpinner`)**: introduced in libadwaita 1.6 (replacing CSS-animated `GtkSpinner`, which froze when system animations were off). Either swaps the button child for `AdwSpinner` (16x16) or swaps only the icon inside `AdwButtonContent` while keeping the label ("Saving..."). Blocks interaction with `sensitive = false`.
- **IBM Carbon**: uses an Inline Loading component (`.bx--inline-loading`) that can replace or sit beside the button and uses `aria-live="polite"` to announce progress and completion.
- **Accessibility (`aria-busy`, `aria-disabled`)**:
  - `aria-busy="true"` is a global state mainly intended for updating regions/containers rather than replacing a button's accessible name.
  - Several accessibility guides (Bekk, Designsystemet) prefer `aria-disabled="true"` (keeps keyboard focus, prevents clicks in code) over native `disabled` (which drops focus and loses context for screen-reader users).
  - Visual-only spinners must be hidden from assistive tech (`aria-hidden="true"`), and the button text or live region should state the action in progress.

### Questions, in the order to prototype (one per prototype)

1. **Visual form of a busy button**: how does a busy button show it is working while staying clearly distinct from `disabled` (0.5 opacity)?
   - Spinner replacing the label (width locked) vs spinner at the left of the label (using the decided icon padding/gap: 6 / 4) vs baseline dimmed (0.65, no spinner) vs indeterminate bottom progress line (width locked, label readable).
2. **Interaction while busy** (follow-up, after the look is decided): does a busy button skip keyboard focus (like `disabled`) or stay focusable (`aria-disabled` style, blocks activation)? Should it keep `opacity: 1` or dim slightly?
3. **Busy on other atoms** (separate questions, only when a real case exists): `icon-button`, `list-row`, `tile`.

### Candidates for prototype 1 (`busy`)

Drawn in a real notch card (`softCard`, radius 12, padding 6, spacing 6) with two rows of real `UiButton`s:
- Row 1 (`dense: false`, 30 high): `Save` (`main: true`, shown **busy**) beside `Cancel` (secondary, normal) so any horizontal shift of `Cancel` is immediately visible.
- Row 2 (`dense: true`, 26 high): `Scan` (`icon: "refresh"`, shown **busy**) beside `Remove` (`enabled: false`, opacity 0.5) so `busy` can be compared directly against `disabled`.

- **A: spinner replaces label (width locked)** — Principle: Atlassian / Apple HIG / GNOME `AdwSpinner` (zero layout shift). The button keeps its exact normal width (`Save`, `Scan`) and full opacity (1.0); its content is hidden and a 16px `progress_activity` glyph rotates at the centre. Cost: while busy, the user no longer sees what action is running (on a single Save button it is obvious; on a row of buttons it is less so).
- **B: spinner at the left of the label** — Principle: Fluent 2 / GNOME `AdwButtonContent` (keeps the label readable alongside the spinner). Uses the already-decided icon-button spacing (`iconPad: 6`, `iconGap: 4`, `hPad: 8`, 16px `progress_activity`). Cost: on `Scan` (which already has an icon) the width does not change, but on a text-only button (`Save`) the button grows by 18px and pushes `Cancel` to the right.
- **C: today (dimmed 0.65, no spinner)** — Baseline from `NotchButton.qml`. Breaks the decided `interaction-states` opacity rule (0.65 is not on the scale and sits right next to `disabled` 0.5). Label unchanged (or manually replaced with `"Saving…"`), clicks blocked, no spinner. Cost: visually indistinguishable from disabled at a glance, especially on a small button.
- **D: bottom indeterminate line (width locked)** — Principle: echoes the repo's own line language (`interaction-states`, `tab`), keeps the label readable and guarantees zero layout shift. A 2px bar in `accent` (or `fg` muted) slides across the bottom edge of the button at full opacity. Cost: less universally recognised as "loading" than a spinner; could momentarily be confused with the tab's 2px selected line if seen outside context.

### Not verified

- Whether `Material Symbols Rounded` renders the `progress_activity` ligature cleanly at 16px in this checkout's font version (checked visually on the prototype snap).
- Exact Material 3 Expressive loading-button token specs (width, padding, spinner stroke width).
- Exact timing/speed of spinners in GNOME `AdwSpinner`, Apple `ProgressView`, and Atlassian (commonly 750 ms to 1000 ms per revolution; not verified against primary specs).
- Whether `NotchButton.busy` is ever paired with a keyboard shortcut in QML (currently only one gallery call site exists).

### Sources

- Material Design 3, [Progress indicators](https://m3.material.io/components/progress-indicators/overview)
- Apple HIG, [Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)
- Microsoft Fluent 2, [Spinner](https://fluent2.microsoft.design/components/web/react/spinner/usage)
- Atlassian Design System, [Button (isLoading)](https://atlassian.design/components/button/usage)
- GNOME libadwaita, [AdwSpinner](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.Spinner.html)
- IBM Carbon, [Inline loading](https://carbondesignsystem.com/components/inline-loading/usage/)
- MDN, [aria-busy](https://developer.mozilla.org/en-US/docs/Web/Accessibility/ARIA/Attributes/aria-busy)
- Bekk Christmas, [Why you shouldn't disable buttons when loading](https://www.bekk.christmas/post/2023/9/why-you-shouldnt-disable-buttons-when-loading)
- Designsystemet, [Loading button accessibility](https://designsystemet.no/en/components/docs/button/overview)

## Round 2 (2026-12-23): decision on the busy look, A (with tooltip)

The user chose **A**: while a button is `busy`, a rotating 16px `progress_activity` glyph replaces its content at the **exact same width** and **full opacity (1.0)** (so adjacent controls like Cancel never shift and busy stays clearly distinct from `disabled` at 0.5). Clicks and key activation are blocked. Condition added by the user: **a tooltip must describe what the button is while busy**, since the label is hidden.

Implemented in `UiButton.qml` with `busy` and optional `busyText` (defaults to `text`), reusing `UiTooltip` (500 ms hover delay, immediate on keyboard focus). `ButtonRow.qml` shows a busy `Save` button next to `Save` and `Remove` (disabled). The prototype (`data/prototypes/busy.md`) and its specimen (`qml/prototypes/BusyButton.qml`) were deleted, and the rule is written into `data/entries/controls/button.md`.

What it costs: the button no longer shows its label directly at rest during the wait (hover or focus is required to read it); a short-lived action may briefly flash the spinner; keyboard focus currently stays on a busy button (so the keyboard tooltip works), and whether a busy button should stay focusable or skip focus like `disabled` remains an open follow-up if needed.

## Round 3 (2026-12-23): decision on keyboard focus while busy, B

The user chose **B**: a `busy` button **skips keyboard focus** (`activeFocusOnTab: false`, same rule as `disabled` in `interaction-states`). Clicks and key activation remain blocked, opacity stays `1.0`, and hovering still shows `UiTooltip` (`busyText` or `text`) after 500 ms. Updated in `UiButton.qml` and `data/entries/controls/button.md`.

What it costs: a keyboard-only user cannot focus the busy button to trigger its tooltip while it is spinning. The `button` entry has no open design question left.

## Round 4 (2026-12-23): busy state on a list row

Real cases found in the notch:
- `NotchControlBluetooth.qml:316`: `Connecting...` while a Bluetooth device is connecting.
- `NotchControlWifi.qml:992,1153`: `Connecting...` while joining a Wi-Fi network.
- `NotchMonitorDisk.qml`: `diskScanning` while indexing `$HOME`.

Web (Apple HIG, Material 3, GNOME/libadwaita, Fluent 2):
- **Apple HIG**: `UIActivityIndicatorView` / `ProgressView` replaces the trailing accessory view on the right; optionally updates subtitle/state text to `"Connecting…"`.
- **Material 3**: indeterminate circular progress indicator in the trailing slot of the list item, paired with active state text if longer than ~1 s.
- **GNOME / libadwaita**: `AdwActionRow` packs a spinner into the trailing suffix widget area and makes the row temporarily insensitive.
- **Fluent 2**: inline or trailing compact spinner, avoiding flashes under 1 s and using an `-ing` verb with ellipsis (`"Connecting…"`) when text accompanies it.

Candidates (one question; everything else follows `list-row`, `icon-size`, `icon-style`, `radius`, `spacing`):
- **A: trailing spinner** — `16px` `progress_activity` rotates in the trailing slot at full opacity (`1.0`), replacing any chevron or action; the leading icon well keeps the device/network glyph. Cost: says it is busy, without spelling out the verb (`Connecting…` / `Scanning…`).
- **B: spinner in icon well** — replaces the leading glyph inside the `22x22` well while keeping the trailing slot unchanged. Cost: temporarily hides what kind of device/network the row represents.
- **C: trailing spinner + muted label** — `16px` `progress_activity` paired with `10px` `fgMuted` `"Connecting…"` in the trailing slot (Apple / Fluent pattern). Cost: widest trailing slot, leaves less room for long titles inside a narrow notch panel.

### Not verified in round 4

- Exact spinner diameter in `AdwActionRow` / iOS Settings Wi-Fi rows; contrast of `accent` spinner on `softCard` in all 6 sample palettes.

### Sources for round 4

- Microsoft Fluent 2, [Spinner](https://fluent2.microsoft.design/components/web/react/spinner/usage)
- GNOME libadwaita, [AdwSpinner](https://gnome.pages.gitlab.gnome.org/libadwaita/doc/main/class.Spinner.html)
- Apple HIG, [Progress indicators](https://developer.apple.com/design/human-interface-guidelines/progress-indicators)

## Round 5 (2026-12-23): decision on busy state for a list row, C

The user chose **C**: trailing `10px` `fgMuted` label (`busyText`, e.g. `"Connecting…"`) beside a rotating `16px` `accent` `progress_activity` spinner (`gap: 4`, `rightMargin: 8`) in the trailing slot, replacing the normal state/chevron while `busy: true`. The row keeps full opacity (`1.0`), blocks duplicate clicks, and preserves the leading `22×22` icon well. Implemented in `UiListRow.qml` (`busy`, `busyText`), documented in `data/entries/atoms/list-row.md`, prototype deleted, and backlog line removed. What it costs: the trailing slot is wider than a bare spinner, leaving slightly less space for very long titles inside narrow notch panels.
