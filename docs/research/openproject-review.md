# OpenProject review: what pro_manage could reuse

**Repository:** https://github.com/opf/openproject (reviewed at `19e2dee`, 2026-12-15)
**License:** GNU GPL v3 (with the Redmine and ChiliProject copyright lineage). Enterprise features sit behind a token in the same codebase.
**Status:** Research note. Nothing here is a decision; candidate adoptions are listed as proposed open items at the end.

## License consequence (read first)

pro_manage is MIT. Copying OpenProject source code into pro_manage would make the combined work GPL v3, which would change pro_manage's license. So the rule for this repository is:

- **Do not copy code.** Take ideas, data-model shapes, and workflow designs, written fresh.
- **Talking to a running OpenProject over its API is fine.** A connector that calls OpenProject's REST API v3 is a separate program, not a derivative work.
- **Shared third-party libraries are fine on their own licenses.** OpenProject uses `@xeokit/xeokit-bim-viewer` (AGPL v3, with a commercial license from its vendor; `§20` picks xeokit but does not yet record this license, see R-O6) and IfcOpenShell's `IfcConvert` (LGPL). pro_manage would take these from their upstreams, not from OpenProject.

## What OpenProject is

A mature, full-featured project management server: work packages with types, statuses, role-based workflows, relations and automatic scheduling, Gantt, boards, team planner, backlogs, budgets and costs, time tracking, meetings with agendas and outcomes, wikis, documents, file storages (Nextcloud, OneDrive, SharePoint), BIM (IFC viewer and BCF issues), project phases with gates, an LLM module, and a HAL REST API v3 with an OpenAPI spec.

| Layer | OpenProject | pro_manage |
|---|---|---|
| Backend | Ruby on Rails, Postgres, background workers | Go `pm-core`, Python `pm-sidecar` |
| Frontend | Angular plus Hotwire and Primer view components | Next.js 16, React 19, TypeScript |
| API | REST v3 (HAL+JSON), OpenAPI spec in `docs/api/apiv3` | REST and gRPC (`§05`) |

Neither the code nor the frontend framework transfers. OpenProject is the most complete reference for how a PM system handles the hard parts, and pro_manage should borrow its designs.

## Candidates for adaptation (design only)

Ranked by value to pro_manage.

### 1. Project phases with gates (design, high value)

`Project::PhaseDefinition` defines a phase once for the instance, with an optional **start gate** and **finish gate**, each named. `Project::Phase` attaches the definition to a project with dates, and work packages can belong to a phase. A rescheduling service shifts later phases when one moves.

- **pro_manage mapping:** `§08` stage model and `§01` EEM lifecycle (Initiate, Plan, Execute, Monitor, Close). pro_manage already has richer gates (CAR, design review, CQV, Early Management exit), so this is a check, not a gap. Two details worth taking: gates as **named points that belong to the phase definition** rather than to each project, and the **cascade reschedule** when an earlier phase slips. `§17` contractor mode (award gate instead of CAR) fits the same shape: a different phase definition set per `delivery_mode`.

### 2. Meetings with agenda items linked to work and recorded outcomes (design, high value)

The meeting module has `Meeting`, `RecurringMeeting`, `MeetingSection`, `MeetingAgendaItem` (types include a plain item or a linked work package, with a presenter and duration), and `MeetingOutcome` (kinds include information and a linked work package, so a decision can spawn a task). Meetings export to PDF and send iCal invitations.

- **pro_manage mapping:** `§17` P17-07 names meeting minutes as a first-slice paperwork flow. `§02` already has a health-review agenda pre-filled from live data. `§18` agents draft minutes for a person to send. `§17` already proposes `Meeting` and `ActionItem`, with minutes as a document. OpenProject adds two things worth taking: **agenda items that point at real records** (an RFI, a change order, a risk) so the agenda is built from the register, and **outcomes typed as information or a linked record**, so a decision recorded in the meeting creates or updates the record it is about instead of living only in the minutes text.
- **Link to prep books:** the customer-meeting prep work in [meeting-prep-books integration](./meeting-prep-books-integration.md) would hang off the same `Meeting` entity: a prep book is prepared before the meeting, minutes and outcomes are recorded after it.

### 3. Relation-based automatic scheduling (design, medium value)

Work packages have `follows` and `precedes` relations with a lag in working days, a per-package **manual or automatic** scheduling mode, and a scheduling service that pushes successors when a predecessor moves, honoring a working-days calendar.

- **pro_manage mapping:** `§10` Schedulei says pro_manage summarizes imported schedules to milestones and top-level dependencies and is not a schedule tool (`§01`). The useful idea is narrow: when a pro_manage-owned milestone (for example a gate date) moves, show the downstream impact using the same relation and lag rules, flagged as a forecast, not an edit to P6. The algorithm is textbook (forward pass on a DAG with lags); write it in Go from the description, not from OpenProject's code.

### 4. IFC to XKT viewer pipeline (design confirmation, medium value)

`Bim::IfcModels::ViewConverterService` runs `IfcConvert` to COLLADA, `COLLADA2GLTF` to glTF, `gltf2xkt` to XKT, plus `web-ifc-xeokit-metadata` for element properties, and the frontend shows the result in the xeokit BIM viewer. BCF issues with viewpoints link model locations to work packages.

- **pro_manage mapping:** `§20` P20-01 (IFC, converted on our own hosts, viewed in xeokit) is the same architecture, which is useful validation that it works at scale. Two takeaways: newer xeokit tooling converts IFC to XKT directly (`xeokit-convert` with web-ifc), which removes two steps; and **BCF** (an open buildingSMART format) is the right way to express "an RFI or issue pinned to a model location", which `§20` should name for issues raised against models.

### 5. LLM module: connections, models, and per-feature bindings (design, medium value)

`modules/llm` separates an **inference provider** (base URL and API format), an **LLM connection**, the **models** that connection offers, and a **feature binding** that maps each AI feature key to a connection and model, with a fallback to the connection's default. It also builds a semantic index of work-package embeddings.

- **pro_manage mapping:** `§18` P18-07 (model placement by data class) and OI-67 (hosted vs local drafting models). A feature-binding table is a clean way for the IT controller to route each agent action to a local or hosted model, with the data-class check from `§18` on top. pro_manage would add the rule OpenProject lacks: the binding is refused if the feature can read a data class the model is not cleared for.

### 6. File storages as links, not copies (design, medium value)

`modules/storages` connects a project to a Nextcloud, OneDrive, or SharePoint folder, stores **file links** (storage plus file id) on work packages, and can create a managed project folder with permissions synced from project roles.

- **pro_manage mapping:** `§10` Doci and `§19` small-firm profile (most small firms already keep drawings in SharePoint or OneDrive). Linking a `DocumentRevision` to a file in the firm's store, with project-role-synced folder permissions, avoids duplicating storage while keeping the register in pro_manage.

### 7. Role-by-type status workflows (design, low value)

OpenProject's workflow table says which role may move which type from which status to which status. pro_manage's `§08` workflows are richer (policy variables, stage gates, approvals, audit). No change suggested; noted as prior art.

### 8. Budgets, costs, and baselines (design, low value)

Budgets with labor and material cost types, and a baseline comparison that shows what changed in a query between two dates. `§07` baselines and variance already cover this; the "compare any list to a past date" UX is worth a look when the variance screens are built.

## An integration option: `Schedulei_OP`

Some small firms (the `§19` profile) may already run OpenProject. A `Schedulei_OP` connector on the `§15` SDK could import work packages, phases, and relations through API v3, the same way `Schedulei_P6` reads XER. This keeps OpenProject at arm's length under its own license and gives those firms a path in. Not a year-one item.

## Not worth taking

- The Rails and Angular code (license and stack).
- The generic work-package model: pro_manage's domain objects are specific on purpose.
- Enterprise-token gating: pro_manage is single-company and has no editions.

## Proposed open items

| Proposed | Question | Suggested default | Sections |
|---|---|---|---|
| R-O1 | Extend the `§17` `Meeting` with agenda items linked to records and typed outcomes that can create or update records | Yes, as part of the `§17` paperwork slices | §03, §17, §18 |
| R-O2 | Name BCF as the format for issues pinned to model locations | Yes, in `§20` | §20 |
| R-O3 | Route each agent feature to a model through a feature-binding table checked against data class | Yes, as the mechanism for P18-07 and OI-67 | §18 |
| R-O4 | Link document revisions to files in the firm's SharePoint or OneDrive instead of copying | Yes for the `§19` profile | §10, §19 |
| R-O5 | `Schedulei_OP` connector for firms already on OpenProject | Later, on request | §10, §15 |
| R-O6 | Record xeokit's AGPL v3 license in `§20` and decide: serve the viewer unmodified with source offered, or buy the commercial license | Decide before the `§20` viewer slice | §20 |
