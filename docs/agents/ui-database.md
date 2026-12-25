# The UI database: how an element gets a style (the procedure to repeat for every new element)

The UI database (`objects/uidb/`, window `lomo uidb window open`) is where the style of every UI element is decided and written down, for people to see and for agents to read. Nothing enters it by habit: an element is researched, prototyped, judged by the user and only then written as an entry. This file is the procedure. Decisions and history: `.scratch/style-registry/plan.md`. Format details: the header of `objects/uidb/qml/UiDbParse.qml`.

## Principles (decided with the user, 2026-12-21)

- **Analysis and prototyping are the work.** No time limit, no "one pass": cycle as many rounds as it takes until the user is convinced. Days are fine.
- **The user decides.** Never mark an entry `adopted`, delete candidates or migrate code before the user has chosen in that moment. A preference said in passing ("mi piace la B") is a choice only when it names a candidate; when two questions are coupled, say so and let them answer all.
- **Candidates come from named principles**, not from feel. Each candidate says what it is derived from.
- **Web informs, it does not decide.** Where the kit or the user's taste disagrees with a design system, the entry records it as a choice.
- **Real QML, in context.** A candidate is drawn with the real kit tokens (`NotchTheme`), inside a small window or panel, not isolated. Show the numbers that decide (a measured gap, a size) next to the picture.
- **A prototype follows every rule already decided** (a rule set by the user on 2026-12-23: otherwise what they see may confuse them for no reason). Everything in a prototype that is not the question is drawn with the adopted entries and the real components `objects/uidb/qml/ui/` (sizes from the size scale, radii, spacing, icon size and style, interaction states, the padding of a button or a tab, a list row's 30, a tile's 38...), never with the code's old values. Only the thing being decided varies between candidates. The one exception is the baseline "today", which may break the rules because it is the old state: label it as the code's current look (`D: today`), say in the prototype text which of its numbers break a rule, and keep the rest of the card on the rules. Before showing a prototype, check each number on it against the entries (`lomo uidb lint` does not do this yet); a surprising size or radius in a card that is not the question is a bug of the prototype.
- **Research is never skipped.** Every element and every follow-up question gets a research round with web sources (`WebSearch`) written in its research file, with its "Not verified" list, before any prototype. A question that comes up later (a new doubt after the user's answer) gets its own research round too, however small.
- **One question per prototype.** If the research or the user's answer shows several doubts about one element, list them in the research file, order them, and make one prototype per question, shown one at a time: the next prototype is built only after the previous question is decided. Never put two undecided questions in one prototype (the user rejected a prototype that mixed the segmented control and the list row). When two questions really depend on each other, say so and still prototype the first alone, with the other fixed to a value.
- **A decision can be withdrawn.** If the user changes their mind after a choice (they had read a word differently), put the entry back to undecided, note the withdrawal in the research file as a new round, and prototype the new idea.
- **Losers are deleted**, not parked: candidates, prototype specimens and their rows in the prototypes page.
- **Do not prototype a case nobody has.** An entry settles the cases that exist. A case that does not exist yet is not drawn in advance (a prototype of a mixed list that the shell never has was dropped on 2026-12-22); the entry says what it rules out, and the case becomes a prototype the day it appears.
- Work inline in the session; the one exception to "no subagents" is reading a cited web page: use the `web-fetch` agent with a cheaper model than the caller (`model: "haiku"`), which does not count as a subagent request. Search with `WebSearch` (load it through `ToolSearch` first). Never publish or commit unless asked.
- **One source is not a fact.** A number or a rule taken from a single search excerpt goes in the "Not verified" list until a second source or the page itself confirms it (an Apple claim from one snippet was wrong).

## The cycle for one element

1. **Queue.** The element is a line in `objects/uidb/data/backlog.md` (`- **name** (where it was found): what is open`). New components found while auditing an app (Thunar, Obsidian, LibreWolf...) go there. Remove the line when it becomes a prototype.
2. **Measure our own code first.** Census of what exists (`grep` over `objects/**/*.qml`, the Rust generators, the CSS), the kit's documented rule (`docs/notch-ui-kit.md`), the real numbers of nests and insets. The gap between rule and code is the "known drift" of the future entry.
3. **Research** in `objects/uidb/data/research/<id>.md`: one living file per element, one `## Round N (date): title` section per round, and a `## Sources` list with links. Search the main systems (Material 3, Apple HIG and SwiftUI, GNOME/libadwaita, Fluent 2, Radix, Atlassian...) and the principles (rules, trade-offs, rendering pitfalls in GTK, QML and Electron). Always write a **Not verified** list (what a search did not confirm) and **Questions for the next round**. Start the file with a `# ` line: it is its `lomo-map` entry.
4. **Candidates**: two to four, each stating its principle and its cost. Include the current state as the baseline.
5. **Prototype** as one file `objects/uidb/data/prototypes/<id>.md` (front matter `title`, `specimen`, `from`; a `# ` line; the question; under `## Candidates` one ```json block `[{ "label", "note", "props" }]`: the format is in `UiDbParse.qml`) and a specimen `objects/uidb/qml/prototypes/<Name>.qml` whose root takes `theme` and `ground` plus one property per candidate parameter (the candidate's `props` set them). The Prototypes tab shows every file of the folder: to open a question add the file, to close it delete the file and the specimen; never edit `UiDbPrototypes.qml` for it. `from` points to the research file. `UiDbNestZoom.qml` magnifies a nest and prints the corner gap; reuse or add a similar instrument for the new element (a measured number beats a description).
6. **Report to the user**: what the sources say, what is not verified, the candidates with their numbers and their costs. Ask the questions that decide. Wait.
7. **Iterate**: the user's answer may open new questions; each one gets its own research round (web included) and its own prototype, built only after the previous question is decided, with the coupling between them stated.
8. **Adopt** (only after the user chose): write `objects/uidb/data/entries/<tier>/<id>.md`, set `status = "adopted"`, add the specimen `objects/uidb/qml/specimens/<Name>.qml`, delete the prototype, its specimen and the losing candidates, append a `## Round N: decision` section (with what the choice costs) to the research file, update any existing entry that references or contradicts the superseded rule in the same pass, update the backlog and `.scratch/style-registry/plan.md`.
9. **Migrate** (a separate decision with the user, because it can touch the whole shell): code, `docs/notch-ui-kit.md`, `qml-lint`. Until then the entry lists it under `## Drift`.
   **What migration finds goes back to the queue.** When an app or a shell file is moved onto the database and a component or a behaviour cannot be written with what the entries decide (a row whose content has no natural icon, a control with a state nobody drew, a variant an entry rules out), do not improvise a look and do not stretch an entry: add a line to `objects/uidb/data/backlog.md` (`- **name** (where it was found): what does not fit`), and prototype it with the cycle above, one question at a time. The queue is how the database grows from real use.

## The database uses what it decides (a rule, set by the user on 2026-12-22)

The UI database describes the pieces the interface is made of and at the same time is built from the pieces already chosen. Every time an element is decided (adopted, or its look settled while the entry is still a draft), do all of this in the same pass:

1. **A real component** in `objects/uikit/qml/ui/` (`UiTabStrip.qml` is the first), taking a `theme` (a `NotchTheme`) so the window chrome can pass the system theme and a specimen the sample theme. Behaviour included (hover, keys, selection), not only the picture. It is the single source: both the shell and the UI database import it directly.
2. **The specimen of the entry uses that component** (the specimen is then the real thing, not a copy that drifts).
3. **The window uses it where it has the same job**: in `objects/UiDb.qml` and `objects/uidb/qml/UiDb*.qml` replace the matching chrome element with the component (the view switch of the top bar is the fixed tab strip). An element **not yet decided stays as it is**: the pills of the top bar, the cards and rows of the pages keep their old look until their own entry decides them.
4. Foundations (radius, spacing, size scale, interaction states) apply to the window the same way as it is touched: a new piece of chrome follows them; old chrome is not rewritten only to follow them.
5. Declare the component in the entry (`component = "UiX"` in the front matter, except for foundations): `lomo uidb lint` then checks that the file exists and that the specimen uses it, that the window uses only the spacing steps of the spacing entry and none of the superseded kit atoms. Run `lomo uidb check` (it runs the lint and the window check) and capture both tabs with `lomo uidb window snap`: the chrome must still work and read well.

## The entry

`objects/uidb/data/entries/<tier>/<id>.md`, tiers `foundations`, `atoms`, `controls`, `containers`, `patterns`:

```
---
id = "radius"
name = "Corner radius"
tier = "foundations"
status = "adopted"            # draft | adopted | deprecated
tokens = ["radius.root", ...]  # names other entries and the code use
specimen = "RadiusScale"       # qml/specimens/RadiusScale.qml: root takes `theme` and `ground`
component = "UiTabStrip"       # qml/ui/UiTabStrip.qml: the real component the specimen uses (required outside the foundations; `lomo uidb lint` checks it)
grounds = ["bg"]               # bg | softCard | softDeep: the surfaces the element is drawn on
---
# One line: what the file is for (this is its lomo-map entry).

Description paragraph(s).

## Follows      (bullets: the entries or tokens it consumes; "Nothing" for a foundation)
## Imposes      (bullets: the rules it sets for whoever uses it)
## Drift        (bullets: where the code does not follow it yet, with numbers)
## Snippet      (one fenced code block to copy)
```

Write for an agent that will copy it: concrete numbers, the formula when there is one, what never to do. A rule that can be checked by a script is written so that it can be.

## Commands and pitfalls

- `lomo uidb check` renders both tabs in dark and light offscreen, waits for every specimen to load (the window logs `UIDB-READY`) and fails on any QML error or warning, then runs `lomo uidb lint` (about 17 s): run it after every edit. (Before 2026-12-22 `check` ran only `shellcheck` on the scripts and a broken component passed.) `lomo uidb window snap <components|prototypes> <dark|light> <out.png> [entry-id]` captures in one call (open, wait, capture, close); `open` and `shot` leave the window open; `entry-id` scrolls the Components tab to that block; `LOMO_UIDB_SCROLL=<px>` scrolls either tab. `lomo uidb contrast [filter]` measures the WCAG contrast of the pairs in `data/contrast-pairs.txt` on the real theme tokens of the sample themes, dark and light: cite those numbers in entries, never a hand calculation (a hand calculation was wrong in light more than once). Add a pair to the file when an entry needs a new one.
- Files of `qml/specimens/` and `qml/prototypes/` are loaded by URL: a sibling QML type is not found by name. Use `import ".."` to reach a type in `qml/` (as the prototypes do for `UiDbNestZoom`), or an inline `component`.
- Text in a QML string cannot contain the same quote that delimits it (a stray `"` once blanked the whole tab); Markdown emphasis is not rendered in the database, write plain text.
- Entry files are Markdown that the window reads live: editing one updates the Components tab without a reload. A file with a `---` front matter still needs its `# ` line for the map.
- Use `snap` for every capture and `check` for every edit: both render offscreen and leave the user's screen and any open window alone. `open` and `shot` borrow the screen; use them only for what offscreen cannot show (the wallpaper behind the window, the Niri ring, scale 1.25, hover and key presses by hand).

## Making a prototype readable (a lesson from the spacing prototype)

- Draw it at **real size and with real content**, in a window or panel the user knows (a file manager, a notch panel), not as an abstract diagram.
- State in the question **what to look at** and **what the difference is**. If candidates differ by a few pixels, say so and say that "I cannot tell them apart" is a valid answer: the decision then rests on consistency, and the entry says so.
- Keep the picture clean by default; put instruments (painted gaps, corner-gap zooms) behind a switch (`Measures` in the top bar, `UiDbState.measures`, `LOMO_UIDB_MEASURES=1` for a capture) or a separate row. An instrument that needs explaining is a second prototype.
- Ask the user whether the prototype is clear before drawing conclusions from silence.
