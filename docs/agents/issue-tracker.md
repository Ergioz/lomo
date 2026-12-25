# Issue tracker: Local Markdown

Issues and specs for this repo live as markdown files in `.scratch/`.

## Conventions

- One feature per directory: `.scratch/<feature-slug>/`
- The spec is `.scratch/<feature-slug>/spec.md`
- Implementation issues are one file per ticket at `.scratch/<feature-slug>/issues/<NN>-<slug>.md`, numbered from `01`, never a single combined tickets file
- Triage state is recorded as a `Status:` line near the top of each issue file (see `triage-labels.md` for the role strings)
- Comments and conversation history append to the bottom of the file under a `## Comments` heading
- A spec is deleted once its work has shipped, and a spec a later one overrides gets a `Superseded by: <feature-slug>` line near the top, so two specs never disagree on the same behaviour

## When a skill says "publish to the issue tracker"

Create a new file under `.scratch/<feature-slug>/` (creating the directory if needed).

## When a skill says "fetch the relevant ticket"

Read the file at the referenced path. The user will normally pass the path or the issue number directly.

## Wayfinding operations

Used by `/wayfinder`. The **map** is a file with one **child** file per ticket.

- **Map**: `.scratch/<effort>/map.md` (the Notes / Decisions-so-far / Fog body).
- **Child ticket**: `.scratch/<effort>/issues/NN-<slug>.md`, numbered from `01`, with the question in the body. A `Type:` line records the ticket type (`research`/`prototype`/`grilling`/`task`); a `Status:` line records `claimed`/`resolved`.
- **Blocking**: a `Blocked by: NN, NN` line near the top. A ticket is unblocked when every file it lists is `resolved`.
- **Frontier**: scan `.scratch/<effort>/issues/` for files that are open, unblocked, and unclaimed; first by number wins.
- **Claim**: set `Status: claimed` and save before any work.
- **Resolve**: append the answer under an `## Answer` heading, set `Status: resolved`, then append a context pointer (gist + link) to the map's Decisions-so-far in `map.md`.

## Ready for an AFK agent

A ticket gets `Status: ready-for-agent` only when all of this holds (a pilot run showed each of them costing a question or a wrong result):

- **Closed scope.** It lists every file, script or object that is in, and names what is out with a reason. "Decide per item" is a question for the user, not for the agent.
- **Self-contained.** It names the docs the agent must read and the acceptance commands; it does not rely on the conversation that produced it.
- **Verifiable by the gate.** Acceptance ends with `lomo core gate` printing `gate: all steps passed`. A change the gate cannot judge (visual taste, a style choice, a live-system action) is not ready: it stops at a proposal for the user.
- **No `switch`.** The agent never changes the live system; the ticket says what the user runs afterwards.
- **Tracked.** `lomo core factory <ticket>` commits the spec and tickets onto the factory branch itself, so an untracked ticket is fine.
