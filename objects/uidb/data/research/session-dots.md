# Research: the focus sessions of a cycle (the Wellbeing timer card): done, in progress, to come, one section per round.

Feeds a future entry. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`IslandClockWellbeing.qml`: beside the word Focus, one 8px dot per session of the cycle: done solid `accent`, in progress a 1.5px `accent` ring, to come a 1.5px `softTrack` ring. The ring gauge at the left already shows how far the running session is. In progress and done differ by fill against outline only.

### What the sources say (one search, excerpts)

- Progress steppers (eBay, Red Hat, Toyota design systems): a state must not depend on colour alone; the current step is marked for assistive technology and the count is exposed.
- A Mozilla bug: upcoming step dots at 2.2:1 were hard to see (3:1 is the minimum for a graphic).
- Our `carousel` entry: the active item is a 12px wide `accent` capsule among 4px dots, 6 apart.

### Candidates of prototype 1 (`session-dots`)

- A: the carousel's indicator: done 4px accent dots, the current a 12 x 4 accent capsule, to come 4px `softTrack` dots. Told by shape and colour.
- B: one short bar per session (14 x 6): done full, the current filled as far as it has run, to come `softTrack`. Cost: repeats the ring gauge.
- C: the words 2 of 4, no graphic. Cost: no glance.
- D: today.

### Not verified

- No source specific to a Pomodoro timer; the pages were not opened, only excerpts. The contrast of `softTrack` dots on the card is under 3:1 in every candidate that uses them (1.25 to 1.67, measured in `stacked-bar`).

## Sources

- eBay, [Progress stepper accessibility](https://opensource.ebay.com/evo-web/components/progress-stepper/accessibility)
- Red Hat, [Progress stepper accessibility](https://ux.redhat.com/elements/progress-stepper/accessibility/)
- Toyota Europe, [Stepper accessibility](https://dx-playbook.toyota-europe.com/cds/components/forms/stepper-pages/accessibility/)
- Mozilla, [Bug 1790387](https://bugzilla.mozilla.org/show_bug.cgi?id=1790387)

## Round 2 (2026-12-26): decision, A (dots and a capsule)

The user chose A: the entry `session-dots`, component `UiSessionDots`. The prototype and its specimen are deleted.

What it costs: done and in progress are both accent (told apart by length), and the dots to come are faint.
