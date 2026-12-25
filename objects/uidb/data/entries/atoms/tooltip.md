---
id = "tooltip"
name = "Tooltip"
tier = "atoms"
status = "adopted"
tokens = ["size.22", "space.8", "radius.8", "color.softHover"]
component = "UiTooltip"
specimen = "TooltipShapes"
grounds = ["softCard"]
---
# Tooltip: a one-line label that names a control, 22 high, radius 8, the `softHover` tone as its surface, with no outline, shadow or arrow (adopted 2026-12-22, research tooltip.md rounds 1 to 13).

A tooltip names what a control does (an icon tab, an icon button, a window line) and, optionally, its key. It is not clickable and never takes the pointer.

## Follows
- Size scale: 22 (compact, for things the user does not click).
- Spacing: 8 on each side of the text, 6 between the label and a key.
- Radius: 8.
- Interaction states: its surface is the tone of the current item, `softHover`.

## Imposes
- One line, 22 high, radius 8, padding 8, no maximum width (chosen 2026-12-22, option A of the long-label prototype: a long label stays on one line and is never cut; the placement rule keeps it in the window); the label 11px `fg`; the keys after the label, one 16 high cap per key (radius 4, `softDeep`, 9px bold `fgMuted`, 3 apart; chosen 2026-12-22, option B of the keys prototype: "Mod" "Shift" "F", never one cap for the whole combination; radius aligned from 5 to 4 on 2026-12-24 to match `hint-footer` and the notch scale). No outline, no shadow, no arrow.
- The surface is `softHover` (chosen by the user over the notch surface, an inverse surface and a shadow). It separates only weakly from a card (about 1.1:1): this is accepted; do not add an outline or a shadow to fix it.
- Show timing (chosen 2026-12-22, option C of the delay prototype): the pointer waits 500 ms; a tooltip reached within 300 ms after another one closed, or while another is open, appears at once; keyboard focus shows it at once. The owner of a group of controls keeps the time the last tooltip closed (`UiTabStrip` does).
- Always on top: while it is shown the tooltip raises its own z and that of each ancestor (and puts them back when it hides), so that what the owner's siblings draw later never covers it. It is still cut by an ancestor that clips (a Flickable or a clipped card); an owner whose tooltip must leave such a clip has to be placed outside it.
- Opening and closing (decided by the user 2026-12-22): the tooltip opens and closes by itself when the pointer or the keys move to or away from the control; it stays while the pointer is on the control or the keys are on it; it has no timeout; the keyboard shows it. Escape does not close it: this is a chosen deviation from WCAG 1.4.13 (dismissible without moving), so a user who needs it out of the way moves the pointer or the focus.
- Placement is dynamic (the user, 2026-12-22): the tooltip goes below or above the control, and starts at the control's left edge or ends at its right edge, according to whether it fits in the window the control is in; it never leaves the window. **Bounds must also intersect every clipping ancestor** (`clip: true`, e.g. `notchBody` on the live layer-shell notch, a panel pane, or a `ListView`), not only `Window.width`/`Window.height`, because a layer-shell window can be full-screen while the visible container is much narrower (added 2026-12-24 after header/footer tooltips overflowed under the notch border). It takes the preferred side if it fits, the other if not; it grows to the right, and to the left when there is no room on the right. The preferred side is below (chosen 2026-12-22, option A of the side prototype); the gap is 4 (chosen, the common default of Spectrum, Carbon and others). `UiTooltip` does this itself from the control's rectangle (`anchorX`, `anchorY`, `anchorW`, `anchorH`, `prefer`, `gap`, `bounds`).
- The owner sets `shown` and either the rectangle of the control or x and y; it takes no input.
- Every icon-only control has one (the icon tab: on hover and on keyboard focus).
- Disabled icon controls show no tooltip (decided 2026-12-23, option A of the tooltip-disabled prototype): follows `interaction-states` (disabled takes hover and keyboard focus away), Atlassian, Material 3 and WCAG 1.4.13.

## Drift
- `NotchTooltip` (kit, one user: the window band) uses `theme.bg` as its surface and the compact `NotchKeycap`; Obsidian's `.tooltip` CSS does the same. Both change to the `softHover` surface when migrated. Thunar shows the stock GTK tooltip.
- Layer-shell / clipping-ancestor bounds are now enforced inside `UiTooltip.refreshBounds()` (verified on `Control Center` header tabs, `Minimize`, and `Performance` segment, 2026-12-24). The tab strip uses the component for its icon tabs.
- Observed on `Control Center` (2026-12-24): header tooltips (`Control Center`, `Monitor`, `Power`, `Minimize`) straddle the notch background and the top edge of the `Bluetooth` card (`softCard`) with `softHover` and no outline/shadow — consistent with the accepted weak-separation decision above.
- The key text (`fgMuted` 9px on the `softDeep` cap) is 7.97:1 dark and 5.45:1 light (Ocean; it was 3.78 before the light muted colour became `fg` at 0.68, muted-text research round 2), both above the 4.5 of small text.
- Over a tab that is the current item the tooltip has the same tone as the tab's pill (both `softHover`); the tooltip sits below the tab, never over it.
- The component is `objects/uidb/qml/ui/UiTooltip.qml`; it moves to the kit at migration.

## Snippet
```qml
UiTooltip { theme: theme; label: "Close"; keys: "Mod C"; x: 12; y: 44 }
UiTooltip { theme: theme; label: "Files"; anchorX: tab.x; anchorY: tab.y; anchorW: tab.width; anchorH: tab.height }
```
