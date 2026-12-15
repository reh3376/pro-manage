# Roadmap: Meeting Prep Books and Customer Presentations

Status: **Proposed, not ratified** · Last updated: 2026-12-15

Companion to the [main roadmap](./roadmap.md) and the [contractor delivery roadmap](./roadmap-contractor-delivery.md). It sequences the design in [meeting-prep-books-integration.md](../research/meeting-prep-books-integration.md): pro_manage users prepare for customer meetings and build what they present, using prepdeck, from the project data pro_manage holds.

## Where this starts from

- `§09` already renders PPTX steering decks in pm-sidecar from bound project data.
- `§17` proposes `Meeting` and `ActionItem`; the contractor roadmap builds them in slice C1-1 with the `minutes.draft` agent.
- `§18` proposes the agent control plane (C0-2) and `pm-agents` with the model gateway (C0-3).
- prepdeck 0.1.1 works today as a CLI with Claude skills, outside pro_manage.

## Sequencing principle

Each phase delivers something a user can use on its own, and no phase needs an agent until the control plane exists. Phase 1 is useful before any AI work lands, because a user with the prepdeck skill can build a book from the brief on their own computer.

## Slices

### Phase M1: The meeting brief (no AI)

| Slice | Delivers | Specs | Depends on |
|---|---|---|---|
| M1-1 | `GET /projects/{id}/meetings/{mid}/brief` (JSON and Markdown): meeting, attendees and parties, project at a glance, open items by ball in court, last meeting's outcomes, top risks, Jiminy insights; each item tagged with data class and client visibility | UATS for the route; USTS that a contributor gets only what `§04` allows; route inventory entry | C1-1 (`Meeting`) |
| M1-2 | "Download brief" on the meeting page | `check-screens` walk | M1-1 |

**Exit:** a user downloads the brief and builds a book with the prepdeck skill on their own machine.

### Phase M2: Build in pro_manage

| Slice | Delivers | Specs | Depends on |
|---|---|---|---|
| M2-1 | pm-sidecar `BuildPrepBook` gRPC method wrapping `prepdeck check/build/test/pack/share`; Node and jsdom in the sidecar image; prepdeck version pinned | UDTS for the method with a fictional fixture book; sidecar pytest | none |
| M2-2 | Prep book as a derived artifact of the `Meeting` (sources, zip, SHA-256, as-of stamp, prepdeck version); upload sources, see check problems by file and line | UATS; object-store retention per `§11` | M1-1, M2-1 |
| M2-3 | Sandboxed preview origin with strict CSP; download of the private book | USTS: preview origin cannot read app cookies; client contributor cannot fetch a private book | M2-2 |

**Exit:** a user uploads or edits sources, builds, previews, and downloads inside pro_manage.

### Phase M3: Agent drafting

| Slice | Delivers | Specs | Depends on |
|---|---|---|---|
| M3-1 | `meeting.prep.draft` action kind at the `draft` tier; agent reads the brief, writes sources as an `AgentDraft`; prepdeck-book skill text pinned as instructions | Agent action inventory entry; ULTS prompt specs; edit-distance and review-time metrics (P18-08) | C0-2, C0-3, M2-2 |
| M3-2 | Source editor for reviewing the draft card by card, with check problems inline | `check-screens` walk | M3-1 |

**Exit:** a prep book draft appears for a scheduled meeting; a person edits and accepts it.

### Phase M4: Share copy and after the meeting

| Slice | Delivers | Specs | Depends on |
|---|---|---|---|
| M4-1 | Share copy with the leak check: every value must trace to a brief item visible to the client party; send through Commsi by a person | USTS: a private value blocks sending; no agent principal can send | M2-2 |
| M4-2 | Upload the book's notes to the `Meeting`; `minutes.draft` uses notes plus agenda; action items can escalate to RFI or PCO | UATS; extends C1-1 specs | C1-1, M2-2 |

**Exit:** the client receives a clean share copy; minutes and action items come from the notes taken during the meeting.

### Phase M5: Customer decks

| Slice | Delivers | Specs | Depends on |
|---|---|---|---|
| M5-1 | prepdeck decks (`prepdeck-deck`) from the same brief: kickoff, progress, closeout, bid interview templates; audience copy without speaker notes; PDF export | UDTS for the deck path; fixture deck | M2-1 |
| M5-2 | `meeting.deck.draft` agent action at the `draft` tier | Inventory entry; ULTS | M3-1, M5-1 |

**Exit:** a user builds a customer presentation from project data and presents it from the browser or as PDF.

## Dependency view

```
C1-1 Meeting ──▶ M1-1 brief ──▶ M2-2 artifact ──▶ M2-3 preview
                                  ▲      │
M2-1 sidecar build ───────────────┘      ├──▶ M4-1 share copy
                                         ├──▶ M4-2 notes to minutes
C0-2/C0-3 agents ──────────────────▶ M3-1 draft ──▶ M3-2 editor
M2-1 ──▶ M5-1 decks ──▶ M5-2 deck agent
```

## Outside the codebase

- Upstream asks to prepdeck (library entry point, `check --json`, share-copy manifest, Node-free test path). None block M1 to M3; the share manifest makes M4-1 simpler.
- Confirm the name: the design assumes the "meeting-prep-books bot" is prepdeck. If it is another bot, M1 still applies as the contract.

## Open items

See P-PB1 to P-PB5 in the [integration design](../research/meeting-prep-books-integration.md#proposed-open-items). They move to [open-items.md](./open-items.md) as OI numbers when the owner ratifies this roadmap.
