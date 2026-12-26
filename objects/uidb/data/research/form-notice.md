# Research: the message of a form beside its save buttons (the event form, quick add), one section per round.

Feeds a rule of `notice` or `info-bar`, or a new entry. Nothing here is a rule until the user adopts it.

## Round 1 (2026-12-26): census, sources, first question

### What our code does

`IslandClockEvent.qml` footer: `panel.notice` as a 10px caption in `warning` colour, one line, elided, left of the cancel and save buttons. It holds "Could not save" or the daemon's error; the Calendar's quick add writes "Write a title, e.g. dinner tomorrow 20:00".

### What the sources say (one search, excerpts)

- NN/g, CMS, Ontario: a message sits near what it is about; an icon beside it, never colour alone.
- CMS: do not use a warning alert for an error that must be fixed before going on.
- Our `notice` entry is for a state of one or two words; `info-bar` is for a persistent message above a content block.

### Contrast (`lomo uidb contrast "warning on the"`)

Warning text on the panel: 9.08 dark, 3.29 to 3.32 light: under the 4.5 of text. Today's caption fails in light; an icon or a dot needs only 3.

### Candidates of prototype 1 (`form-notice`)

- A: the `notice` shape (6px dot, muted 10px text). Cost: stretches `notice` beyond a short word.
- B: a 16px warning icon and the text in `fg` 11px, no box (`info-bar`'s language).
- C: an `info-bar` above the buttons. Cost: 38 more, the form grows when a message appears.
- D: today.

### Not verified

- GNOME, Carbon and Material guidance was not found; the pages were not opened.

## Sources

- NN/g, [Errors in forms](https://www.nngroup.com/articles/errors-forms-design-guidelines/)
- CMS, [Form validation](https://design.cms.gov/patterns/Forms/error-validation/)
- Ontario, [Error messaging](https://designsystem.ontario.ca/components/detail/error-messaging.html)

## Round 2 (2026-12-26): the user's idea, the buttons and the message inside the title field

The user proposed to put cancel and save inside the title field, with the message appearing there too: the footer row goes.

Sources (one search, excerpts): Apple and Primer allow a button at a field's trailing end (mostly to clear it); Visa asks for one icon button per field at most; Material and SAP put the error under the field, replacing the helper text, with an error icon inside at the right. Nothing found on two action buttons plus a message inside one field.

New candidates: E, the field grows a second line with the warning icon and the message; F, the field keeps its height, the warning icon leads and the message takes the placeholder's place (a filled title is hidden until the next key). Both keep the buttons on the title line. Cost of both: two icon buttons in a field (against Visa), and save sits above the rest of the form instead of after it. A and C are set aside; B (the previous recommendation) and D stay to compare.

## Round 3 (2026-12-26): decision, F (all in the field, same height)

The user chose F over E: the buttons sit in the title field and the warning takes the text's place. It became two rules of the `text-field` entry and the `message` property of `UiTextField`; the prototype and its specimen are deleted.

What it costs: the title is hidden while the message shows, a long message is cut, the warning is muted and easy to miss, save sits above the rest of the form, and the field holds two icon buttons (Visa asks for one).

Added the same day at the user's request: a long message scrolls (the `cover-plate` rule: once, then cut; again on the pointer), so it is no longer only cut. The keys cannot replay it.
