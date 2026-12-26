# Research: title and artist on the media hero cover: what our code does, what the sources say, and the question to prototype (living document, one section per round).

Came from the `media cover-art readability scrim` line of `data/backlog.md` (the no-gradient pass left a hard seam on covers).

## Round 1 (2026-12-26): census, sources, first question

### What our code does

- `objects/notch/notchmedia/qml/IslandMediaPanel.qml`: the hero is 348 x 124 (`r12` top corners), the cover fills it with `PreserveAspectCrop` (a square cover shows about 36 percent of its height: 124 of 348).
- A flat `rgba(0,0,0,0.58)` band starts 8 above the title and runs to the bottom: a hard horizontal edge across the photo. Title white 96 percent (16 bold), artist white 74 percent.
- The waveform sits in its own pill at the top right. With no cover the text is `fg` / `fgMuted` on `softAccent`.
- `docs/notch-ui-kit.md` decision 13 removed gradients and outlines (the user reads fades as glass, research `tab.md` rounds 19 and 20).

### What the sources say

- Material 1 (deprecated): a gradient scrim on the area under the text, not the whole image; dark scrims 20 to 40 percent; a long ramp (3 app bar heights, centre 3/10 towards the dark side) to avoid banding and a sharp edge. The only source that speaks about hard edges.
- NN/g "Ensure high contrast for text over images": 4.5:1 for body text, 3:1 for large; a floor fade, a solid or semi-transparent box behind the text (their 30 percent box failed over clouds, 50 percent passed), blur, or moving the text; the choice must hold for the worst-case image.
- Smashing Magazine (part 1): scrim, full overlay, solid or translucent strips, copy space (text on an empty area of the image).

### Measured (`lomo uidb contrast`, white cover as the worst case)

- Text over a 58 percent black layer on white: see the two `scrim` pairs of `contrast-pairs.txt`. The artist line at 74 percent white is under 4.5:1.

### Not verified

- Apple HIG: the search returned no HIG page.
- Material 3 guidance on scrims over imagery (only Material 1 was read).
- How often real covers are light in the lower third (no census of the user's library).

### Questions (one per prototype)

1. **Where the title and artist are read**: off the photo (cover square beside the text), on a solid plate inside the photo, on a gradient scrim (an exception to decision 13 for photographs), or today's flat band.
2. Only if the answer keeps text on the photo: whether the waveform pill takes the same surface.

### Candidates for prototype 1 (`cover-scrim`)

- **A: off the photo** (NN/g "move the text", copy space; `media-art` entry): a 112 square cover, `r6`, pad 6, text on the card. No hero height change, the whole cover is visible, contrast is the theme's. Cost: the wide banner is gone.
- **B: solid plate** (Smashing strips, NN/g box; radius rule 12 - 6 = 6): an opaque `softCard` box 6 from the edges, as wide as its text. Contrast is the theme's on any cover. Cost: covers part of the photo with a hard-edged box.
- **C: gradient scrim** (Material): black from 0 to 0.70, at least 0.58 where the text starts. No seam. Cost: an exception to decision 13; the contrast depends on the cover.
- **D: today**: the flat 58 percent band.

## Round 2 (2026-12-26): decision, B (opaque plate)

The user chose **B**: title and artist on an opaque `softCard` plate, `r6`, 6 from the edges, as wide as the text. Written as entry `cover-plate` with `UiCoverPlate` and the specimen `CoverPlates`; the `cover-scrim` prototype is deleted.

What it costs: a hard-edged box covers part of the photo. The wide crop (about 36 percent of a square cover) stays. No exception to the no-gradient rule.

## Round 3 (2026-12-26): the waveform over the cover

### What our code does

- A 28 high pill (`r6`), 12 from the top right, translucent: black 55 percent in dark, white 82 percent in light. It breaks the concentric rule (inset 12 inside `r12` gives 4) and the size scale (28).

### What the sources say

- American Express badge spec: over images, a persistent colour that keeps contrast in both modes.
- Adobe Spectrum: 3:1 for the visual information that identifies a component (WCAG 1.4.11).
- NN/g: choose for the worst-case image (a translucent backing changes with every cover).

### Not verified

- No guidance specific to a playing indicator on album art was found (Material 3 and Apple HIG included).
- The two badge specs were read only as search excerpts.

### Measured (`lomo uidb contrast "today's pill"`)

- Accent bars on today's pill over the worst cover: 2.53 to 3.05 in dark (white cover), 3.29 to 3.46 in light (black cover). On an opaque `softCard` plate: 5.02 to 11.85 (`accent line against the card`).

### Question

Which surface carries the waveform, now that the text has its plate?

- **A: its own plate**: opaque `softCard`, 26 high, `r6`, 6 from the top right. The same surface and inset as the text. Cost: two boxes on the cover.
- **B: inside the text plate**: after the two lines. One box, the top of the cover is free. Cost: the plate is wider and a long title elides sooner.
- **C: today**, with the 26 height: the translucent pill 12 from the top right. Cost: the look changes with the cover and differs from the text plate.

## Round 4 (2026-12-26): decision, B (the waveform inside the text plate)

The user chose **B**: one plate for title, artist and waveform. Entry `cover-plate` and `UiCoverPlate` updated, the `cover-pill` prototype deleted. What it costs: the plate is 33 wider and a long title elides sooner. The user then asked whether long titles can scroll.

## Round 5 (2026-12-26): a title wider than the plate

### What our code does

- The title elides (`IslandMediaPanel.qml`). Nothing in the shell scrolls text.

### What the sources say

- WCAG 2.2.2 (level A): moving or scrolling content that starts by itself, lasts more than five seconds and sits beside other content needs a way to pause, stop or hide it.
- Android `TextView` marquee: one way, about 30 dp per second, 1200 ms before it starts.
- Forum reports (not design guidance): scroll only when the title does not fit (Spotify users); a title that restarts from the beginning on every focus change hides its end (Sansa); a user prefers Plexamp's back and forth.

### Not verified

- The Android numbers come from a blog that quotes the source; the default repeat limit (3, from memory) was not confirmed.
- No design system page on marquee timing was found.
- Whether an ellipsis counts as the hidden state WCAG asks for.

### Question

What does a title wider than the plate do? All at 30 px per second; the plate and the artist do not change.

- **A: elide** (today): never moves, the end is never read.
- **B: back and forth**: rest 2 s, to the end, rest 2 s, back, as long as the panel is open. Cost: motion without end, against WCAG 2.2.2 (no pause control).
- **C: loop** (Android): rest 1.2 s, one way with a second copy 24 behind, again. Cost: as B, and the eye has to wait for the start to come back.
- **D: once, then rest**: one pass of C when the title appears, again on pointer over the plate, elided the rest of the time. Cost: whoever looks late must move the pointer; the keyboard has no replay yet.

## Round 6 (2026-12-26): decision, D (scroll once, then elide)

The user chose **D**: one pass at 30 px per second after 1.2 s, then elided; again on a new title, when the plate shows and on the pointer. Built into `UiCoverPlate`, the `cover-marquee` prototype deleted.

What it costs: who looks late needs the pointer to see the end; the keyboard has no replay. A long pass lasts more than the 5 seconds of WCAG 2.2.2 and has no pause control: it ends by itself, which was not verified to satisfy the criterion.
