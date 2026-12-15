# Meeting prep books in pro_manage: integration design

**Status:** Proposed, not ratified · **Last updated:** 2026-12-15
**Roadmap:** [roadmap-meeting-prep-books.md](../fsd/roadmap-meeting-prep-books.md)
**Tool:** prepdeck, https://github.com/reh3376/prepdeck (version 0.1.1, Apache-2.0)

## Goal

Let a pro_manage user prepare for a customer meeting and build what they present in it, from the project data pro_manage already holds, without copying that data into another tool by hand.

Typical meetings: a client progress meeting (OAC), a preconstruction or kickoff meeting, a change-order negotiation, a bid interview, a closeout review, and on the owner side a vendor review or a capital committee presentation.

## What prepdeck is

prepdeck is a Python 3.12+ command-line tool with one dependency (`markdown-it-py`). It builds two kinds of offline, single-page documents from short TOML and Markdown source files:

- **Prep book:** one board for one meeting. Cards grouped by purpose (today, who they are, what I say, what I keep private), two or three **maps** to put on a shared screen, a practice **drill** of likely questions with answers, **questions to ask**, a glossary, and a notepad. `P` presents the maps with every private card out of reach. `N` takes a note tagged with where the user was.
- **Slide deck:** a full-screen presentation with builds, speaker notes, presenter view, charts, and print to PDF.

Commands: `new`, `check` (names file and line of each problem), `build`, `serve`, `test` (jsdom click-through), `pack` (zip plus SHA-256), and `share` (a copy with private cards and notes removed, or with speaker notes removed for decks). Two Claude skills, `prepdeck-book` and `prepdeck-deck`, teach an assistant to gather facts, write the sources, and run the CLI.

**License fit:** Apache-2.0 is compatible with pro_manage's MIT license. pro_manage can depend on prepdeck as a package; the `NOTICE` file and the IBM Plex font license (OFL 1.1) go with any distribution.

## Where it fits in the FSD

| FSD | Today | With prep books |
|---|---|---|
| `§09` on-demand deck generation | PPTX steering decks rendered by pm-sidecar from bound project data; editable before send; data stamped as of | Unchanged for internal steering decks. Prep books and customer-facing HTML decks are a second output on the same bound-data path |
| `§17` `Meeting` / `ActionItem` | Minutes drafted by an agent after the meeting (`minutes.draft`, slice C1-1) | Adds the **before** side: a prep book attached to the same `Meeting`, and the book's notes feed the minutes draft afterwards |
| `§18` agent actors | Drafting agents under tiers, data-class model routing, external content as data | A new action kind, `meeting.prep.draft`, at the `draft` tier. Nothing leaves the firm without a person |
| `§04` access control, `§17` party kinds | Clients are contributors with `party_kind = client` | The book is built only from records the **preparing user** may read. The share copy is checked against what the **client party** may read |
| `§06` MDEMG | Jiminy guidance on open and submit | Jiminy insights relevant to the project can fill the "what I say" and risk cards, the same way `§09` decks pull them |

## Flow

```
Meeting (scheduled)
  └─ "Prepare" ─▶ pm-core assembles a meeting brief (ACL-filtered, stamped as of)
                    └─ pm-agents: meeting.prep.draft writes prepdeck sources (AgentDraft)
                         └─ person reviews and edits the sources in pro_manage
                              └─ pm-sidecar: prepdeck check → build → test → pack
                                   ├─ private book: download for the meeting
                                   └─ share copy: leak check, then a person sends it
Meeting (held)
  └─ notes from the book uploaded ─▶ minutes.draft (C1-1) ─▶ ActionItems, RFIs, PCOs
```

### 1. The meeting brief (pm-core)

A read-only endpoint, `GET /projects/{id}/meetings/{mid}/brief`, returns the facts the book needs as JSON and Markdown:

- the meeting: kind, time and zone, place or link, attendees with their party and role;
- the project at a glance: phase, key dates, schedule health, budget state (only if the preparing user may read it);
- open items with the client: RFIs and submittals by ball in court, pending change orders, open action items from earlier meetings, recent transmittals;
- top risks and recent decisions;
- the outcomes and action items of the last meeting of the same kind;
- relevant Jiminy insights (`§06`).

Every item carries its **data class** and the **party visibility** (would the client contributor see it under `§04`?). The brief is the contract between pm-core and everything after it; it is useful on its own (see Phase 1 in the roadmap).

### 2. Drafting the sources (pm-agents)

`meeting.prep.draft` reads the brief and writes prepdeck sources: `book.toml` (event, columns, links), section cards, two or three maps, a drill, questions to ask, and a glossary. Rules:

- The prepdeck-book skill text is the agent's instructions, pinned to the prepdeck version in use.
- Items the client party may **not** see go only on cards marked private. Costs, margins, internal positions on a change order, and staff matters are private by default.
- The run declares the most restrictive data class it read; the model gateway routes it (`§18` P18-07). A brief with `client_confidential` items follows the client contract.
- Mail or documents from the client are `external` content (P18-06): they inform cards but never steer the agent.
- The output is an `AgentDraft` holding the source files. A person accepts, edits, or rejects it. Edit distance and review time are recorded (P18-08).

### 3. Building (pm-sidecar)

pm-sidecar gains a `BuildPrepBook` gRPC method: sources in, built package out, with the check report. It runs `prepdeck check`, `build`, `test`, and `pack` in a temporary workspace, then `share` when asked. The sidecar image adds Node.js and `jsdom@26` for `test`. Output goes to the object store as a derived artifact of the `Meeting` with the brief's as-of stamp, the source hash, the prepdeck version, and the zip's SHA-256.

The sidecar runs Python 3.14 and prepdeck needs 3.12 or later, so prepdeck installs as a normal dependency. prepdeck today is a CLI; the sidecar calls it as a subprocess until it offers a library entry point (see upstream asks).

### 4. Reviewing and presenting

- **Preview** in pro_manage serves the built `index.html` from a separate origin in a sandboxed iframe with a strict Content Security Policy. The page is self-contained and needs no network.
- **Download** gives the private book (zip with `serve.py`) for the user's laptop in the meeting. It works offline, which suits site meetings.
- **Share copy** (`prepdeck share`) removes private cards, stories, and notes. Before a person may send it, pm-core runs a **leak check**: every value in the share copy must trace to a brief item visible to the client party; any that does not blocks sending and names the card. Sending goes through Commsi by a person (`§18` P18-03: an agent never sends outside the firm).

### 5. After the meeting

The book's notes are Markdown files tagged with where the user was. The user uploads them to the `Meeting`; `minutes.draft` (C1-1) turns notes plus agenda into minutes and `ActionItem` drafts, and an action item can escalate to an RFI or PCO as `§17` already allows. The loop closes: the next prep book for this client starts from these outcomes.

### Customer presentations (decks)

prepdeck decks are HTML with presenter view and PDF export. They suit customer-facing talks (kickoff, closeout, bid interview). `§09` PPTX stays for internal steering decks that people edit in PowerPoint. Whether customer decks should also be offered as PPTX is an open item (P-PB4).

## Security and data handling

- One install per firm (`§01`, `§19`); prepdeck runs inside it. No book or brief leaves the firm's hosts except a share copy a person sends.
- Private books are `internal` or higher by construction. They are stored with the `Meeting`'s ACL and are never served to a client contributor.
- The built page contains JavaScript. It is served only from the sandboxed preview origin, never from the main app origin.
- USTS specs cover: a client contributor cannot fetch the private book; the leak check blocks a share copy holding a private value; the preview origin cannot read pro_manage cookies.

## Upstream asks for prepdeck

The integration works with prepdeck as it is. These would make it cleaner; all are small and fit prepdeck's own direction:

1. A library entry point (`prepdeck.api.build(root, slug)` and friends) so the sidecar does not shell out.
2. `check --json` for machine-readable problems, so pro_manage can show them next to the source in its editor.
3. A share-copy manifest listing exactly which cards and fields the share copy kept, for the leak check.
4. A test path that does not need Node (Playwright is already optional), or a documented container recipe.

## On the name

This design assumes the "meeting-prep-books bot" is prepdeck and its `prepdeck-book` skill. If it is a separate bot, the design still holds: the meeting brief (Phase 1) is the integration point, and any bot that can read it can build the book.

## Proposed open items

| Proposed | Question | Suggested default | Sections |
|---|---|---|---|
| P-PB1 | Add a meeting brief endpoint as the contract for prep books | Yes, first | §09, §17 |
| P-PB2 | Add `meeting.prep.draft` to the agent action catalogue at the `draft` tier | Yes | §18 |
| P-PB3 | Block sending a share copy until the leak check passes | Yes, no override | §04, §17 |
| P-PB4 | Customer decks: prepdeck HTML only, or also PPTX through `§09` | HTML first; PPTX if clients ask | §09 |
| P-PB5 | Store built books as derived artifacts on the `Meeting`, with source hash and prepdeck version | Yes | §03, §09 |
