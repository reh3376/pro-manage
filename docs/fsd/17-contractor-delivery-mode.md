# 17: Contractor Delivery Mode (Engineering and Construction Services)

**Status:** Proposed, not ratified (the direction is ratified in `§01`, 2026-12-18) · **Last updated:** 2026-12-18 · **Owner:** Roger Henley

This section adds a second way to run a project in pro_manage: from the side of the firm that designs and builds it, rather than the owner who pays for it. It is written for a first pilot at a design-build general contractor of about 30 staff with in-house civil and structural engineering, and is meant to hold for EPCM firms and engineering services companies as well.

The direction, pro_manage serving the firms that deliver projects as well as the owners who pay for them, is ratified in `§01` (2026-12-18). The design that follows is still a proposal. Nothing here changes a ratified decision in `§01` to `§16` until the owner moves it into a **Decisions on record** block. Where a pilot firm's systems are named, they are **assumptions** until the firm's IT lead confirms them; they are marked *(assumed)*.

Companion documents: [agent actors (§18)](./18-agent-actors.md), [small-firm installation profile (§19)](./19-small-firm-installation.md), [models, drawings and GIS (§20)](./20-models-drawings-and-gis.md), and the [contractor-delivery roadmap](./roadmap-contractor-delivery.md).

---

## Proposed decisions (for ratification)

- **P17-01: Delivery mode is a project attribute, not a fork.** `Project.delivery_mode ∈ {owner_capital, contractor_delivery}`, default `owner_capital`. The mode selects templates, gates, default sections, and dashboards. One codebase, one schema, one spine.
- **P17-02: One install per firm stays the rule.** A contractor that adopts pro_manage gets its own single-company deployment (`§19`). Multi-tenant hosting stays out of scope (`§01`). A contractor's clients are external parties on that install, not tenants.
- **P17-03: Reuse the EPCM delivery objects; do not build a second set.** `Contract`, `WorkPackage`, `RFI`, `Submittal`, `ChangeOrder`, `InspectionTestPlan` / `HoldPoint`, `ProjectDeviation`, `DocumentRegister` / `DocumentRevision` / `Transmittal`, and `ProjectLossEvent` (`§03`) are the core of contractor delivery. The mode adds direction fields and a small number of entities (below); it does not rename or duplicate them.
- **P17-04: The CAR is off in contractor mode.** The staged CAR is an owner's capital authorization. In contractor mode the equivalent gate is **award** (signed prime contract or notice to proceed). `car.*` policy variables resolve to disabled through the `project_type` scope for every contractor-mode template.
- **P17-05: The client is a contributor, scoped by the prime contract.** No fifth base role. `contributor` gains a `party_kind` (`client`, `subcontractor`, `supplier`, `designer_of_record`) that selects default grants (`§04` changes below).
- **P17-06: The firm's job cost and billing stay in its accounting system.** Small contractors run financials-only or construction-accounting systems *(assumed: Sage 100/300 Contractor, Foundation, Viewpoint Vista, or QuickBooks)*. pro_manage runs the **pro_manage-led profile** (`§03`) for project controls and mirrors actuals, commitments, and billed-to-date through `ERPi` at the `financials` tier. Pay applications are drafted in pro_manage and invoiced in accounting.
- **P17-07: Paperwork first.** The first slices serve the document flow that consumes a design-build firm's week: RFIs, submittals, transmittals, the weekly owner progress report, meeting minutes, and closeout. Models (`§20`) are off the pilot's critical path.
- **P17-08: Agents draft; people send.** Every contractor-mode workflow that an agent touches runs under `§18`: the agent prepares a draft, a named person reviews and sends. No agent decides a workflow stage.

---

## Why a contractor mode

pro_manage is tuned to the owner. Its loop is FEL, CAR, EEM, vertical startup, and benefits realization. The firms that deliver those projects run a different loop: pursue, award, design, procure, build, close out, warranty. Their daily work is the administrative flow the FSD already models for the EPCM partner (`§03`, `§08`): RFIs, submittals, transmittals, change orders, work packages, hold points.

Two things make the extension cheap:

1. **The objects exist.** The owner-side design already treats contractors as first-class contributors under `Contract`, with readiness, losses, and cycle-time metrics on every RFI and submittal.
2. **The project-as-equipment model (`§14`) is more valuable to a contractor than to an owner.** A contractor carries the cost of every day lost to `waiting_information`, `waiting_approval`, and `rework`. Priced project losses are the contractor's margin.

What changes is whose side the system is on: the firm is now the one holding the prime contract, issuing subcontracts, answering the client, and reporting progress outward.

## Differences from owner-side operation

| Aspect | `owner_capital` (today) | `contractor_delivery` (proposed) |
|---|---|---|
| Primary user | Owner's capital team | The firm's PMs, project engineers, superintendents, engineers |
| Authorization gate | Staged CAR | Award (prime contract or notice to proceed) |
| Contracts | Owner holds all contracts | Firm holds one prime contract (client to firm) and many subcontracts and purchase orders (firm to others) |
| External parties | EPCM partner and contractors | Client (owner and owner's rep), designer of record when not in-house, subcontractors, suppliers |
| RFIs | Contractor raises, EPCM or owner answers | Raised by subs to the firm, by the firm to the designer of record or client; in-house engineering answers most on design-build |
| Submittals | Owner reviews | Firm receives from subs, reviews against spec, forwards to designer of record and client |
| Reporting | Internal health reviews, steering decks | Weekly owner progress report to the client, internal job review |
| Commercial | Budget released on CAR | Schedule of values, pay applications, retention, change orders both directions |
| Handover | Turnover to Operations and Maintenance through CMMSi | Closeout package to the client (O&M manuals, warranties, as-builts, test records) |
| Lifecycle end | Benefits realization | Warranty period expiry |

## Lifecycle mapping

The six lifecycle states stay (`§03`). Contractor-mode templates bind different gates and artifacts to them.

| State | Contractor meaning | Gate to leave (proposed) | Primary artifacts |
|---|---|---|---|
| `Initiate` | Pursuit and preconstruction | **Award**: prime contract recorded, notice to proceed or signed contract attached | Proposal, estimate, preconstruction schedule, risk register |
| `Plan` | Design (design-build) or submittal and mobilization (bid-build) | **Design release**: required register entries for the first construction packages at `ifc` | Basis of design, design reviews (constructability lens), submittal register |
| `Execute` | Construction | **Substantial completion**: punchlist issued, closeout package `under_review` | Work packages, RFIs, submittals, daily reports, ITPs, change orders, pay applications, owner progress reports |
| `Monitor` | Closeout and punch | **Final completion**: punchlist closed, closeout package `delivered`, final pay application issued | Closeout package, retention release request |
| `Close` | Warranty period | **Warranty expiry**: open warranty items closed | Warranty items, lessons learned to the next pursuit |
| `Archived` | Retained record | n/a | n/a |

`project_type` gains contractor values: `building_new`, `building_renovation`, `site_civil`, `industrial_process`, `facility_maintenance`. The owner-side values stay. `fel_stage` is `n/a` in contractor mode.

## Domain changes (`§03`)

All changes are additive. Existing rows default to owner-side behaviour.

### Changed entities

| Entity | Change | Why |
|---|---|---|
| `Project` | `delivery_mode` (P17-01); `client_org_ref?` (the client party on the prime contract); `contract_value?` mirrored from the prime contract | Mode selects templates and gates; the client is shown on every report |
| `Contract` | `direction ∈ {owner_held, prime, subcontract, purchase_order}` (existing rows: `owner_held`); `retention_pct?`; `schedule_of_values_id?` | The firm holds one prime and many subcontracts; retention and SOV drive pay applications |
| `ProjectMember` | For `contributor`: `party_kind ∈ {client, subcontractor, supplier, designer_of_record}` | Selects default grants (P17-05) |
| `RFI` | `direction ∈ {inbound, outbound}`; `addressed_to_org?`; `spec_section_ref?`; `drawing_refs[]`; `cost_impact_flag`, `schedule_impact_flag`; `drafted_by_agent?` (`§18`) | Contractors both receive RFIs from subs and raise them to the designer or client |
| `Submittal` | `spec_section_ref` (required in contractor mode); `review_chain[]` (internal review, designer of record, client); `ball_in_court_org`; `drafted_by_agent?` | Submittal logs are kept by spec section; cycle time is measured per reviewer so `waiting_approval` lands on the right party |
| `ChangeOrder` | `direction ∈ {prime, subcontract}`; `pco_id?` (the potential change order it came from); `markup_pct?` | Change flows both ways; a client change usually spawns subcontract changes |
| `TurnoverPackage` | `recipient ∈ {operations_maintenance, client}`; contractor-mode template sections (below); `cmms_delivery` optional | The closeout package is the contractor's turnover |
| `DocumentRegister` | `document_type` gains `specification_section`, `shop_drawing`, `om_manual`, `warranty`, `test_record`, `photo_set` | Closeout and submittals key off these |

### New entities

- **`SpecSection`**: `spec_section_id`, `project_id`, `number` (CSI MasterFormat, for example `03 30 00`), `title`, `register_id` (the specification document in the register), `submittal_requirements[]` (kind, description, required before which package), `closeout_requirements[]` (O&M manual, warranty, attic stock, training). The submittal register and the closeout package are both generated from this table, which is the main reason it exists.
- **`PotentialChangeOrder`** (PCO): `pco_id`, `project_id`, `source_ref` (RFI, deviation, client directive, unforeseen condition), `description`, `estimated_cost`, `estimated_days`, `status ∈ {identified, priced, submitted, approved, rejected, void}`, `change_order_ids[]`. Captures exposure before it becomes a contractual change, which is where contractors lose money.
- **`DailyReport`**: `daily_report_id`, `project_id`, `date`, `author_user_id`, `weather`, `crew_counts[]` (by contract), `work_performed[]` (by package), `delays[]` (each with a project-loss category), `visitors[]`, `photos[]`, `safety_observations[]`, `status ∈ {draft, submitted}`. Delays with a category create `ProjectLossEvent` rows automatically. Dailies are the evidence base for the owner progress report and for disputes.
- **`Meeting` / `ActionItem`**: `meeting_id`, `project_id`, `kind ∈ {oac, subcontractor, internal, preconstruction, safety}`, `held_at`, `attendees[]`, `minutes_document_id?`, `status ∈ {draft, issued}`; `ActionItem`: `action_id`, `meeting_id`, `description`, `owner_party`, `due_at`, `status`, `escalated_to?` (RFI, PCO, issue). Minutes are a week-one agent quick win (`§18`).
- **`ScheduleOfValues` / `PayApplication`**: SOV lines per prime or subcontract (`line_id`, `description`, `scheduled_value`, `wbs_id?`, `package_id?`); a pay application per period with `work_completed_this_period`, `materials_stored`, `retention_held`, `previous_certified`, `status ∈ {draft, internal_review, submitted, certified, paid}`, `accounting_invoice_ref?`. pro_manage prepares and tracks; the invoice and payment are in accounting (P17-06). An agent may draft line percentages from package progress; it never submits.
- **`OwnerProgressReport`**: a scheduled export (`§09`) with its own template and a review step: `report_id`, `project_id`, `period_start`, `period_end`, `status ∈ {drafting, in_review, issued}`, `issued_by`, `issued_at`, `artifact_id` (the PDF), `sources[]` (the dailies, photos, RFIs, submittals, schedule snapshot, and changes it was compiled from). Issued reports are immutable.
- **`WarrantyItem`**: `warranty_item_id`, `project_id`, `asset_id?`, `spec_section_ref?`, `contract_id` (responsible sub), `description`, `reported_at`, `due_at`, `resolved_at?`.

### Closeout package template (contractor mode)

Generated from `SpecSection.closeout_requirements` plus project-level items:

- O&M manuals by spec section
- Warranties and guarantees, with start dates and responsible subcontractor
- As-built drawings (register entries with `required_for_turnover`)
- Test, inspection, and commissioning records (ITP evidence, CQV records where used)
- Attic stock and spare parts transmittals
- Training records for the client's staff
- Final lien waivers and consent of surety *(tracked as received or missing; never signed or released by an agent)*
- Certificate of occupancy and permits closeout

`completeness_score` keeps its `§03` meaning. The package is delivered to the client as an indexed PDF bundle and, optionally, as a folder in the client's document store through Doci.

## Access control changes (`§04`)

| `party_kind` | Default grants (scoped by the contracts they are party to) |
|---|---|
| `client` | `read` on the project overview, schedule milestones, published owner progress reports, RFIs and submittals addressed to them or marked client-visible, change orders and PCOs on the prime contract, the closeout package. `write` to answer RFIs addressed to them and to record submittal dispositions where they are in the review chain. **Deny** on subcontract values, the firm's cost and margin, internal reviews, dailies (unless published), and losses. |
| `subcontractor` | Today's `contributor` defaults (`§04`), scoped by subcontract. |
| `supplier` | `read` on the purchase order's submittals and delivery dates; `write` on their submittals. |
| `designer_of_record` | `read` on the register, RFIs and submittals routed to them; `write` on answers and dispositions. |

New workflow roles for contractor mode: `project_manager` (the firm's PM; owner of the project record), `project_engineer` (logs RFIs and submittals; usually the `document_controller` too), `superintendent` (dailies, package release, hold points), `estimator` (PCO pricing). They resolve the same way as `§04` workflow roles.

Field-level deny defaults add `contract.value` for `subcontract` rows when the viewer is a `client`, and `pay_application.*` for every party except the owning contract's counterparty.

## Workflows (`§08`)

Proposed stage chains. Every SLA is a policy variable with the `project_type` scope, so a client contract that says "RFIs answered in 7 days" is a per-project override, not code.

| Workflow | Stages (proposed defaults) | SLA variable |
|---|---|---|
| RFI (outbound) | draft (`project_engineer` or agent) → internal review (`discipline_engineer`) → issued to addressee → answered → closed, with PCO spawn if cost or schedule impact | `rfi.response_sla_days` |
| RFI (inbound from sub) | received → triage (`project_engineer`) → answered in house, or re-issued outbound → closed | `rfi.internal_answer_sla_days` |
| Submittal | received from sub → completeness check against `SpecSection` (agent may pre-check) → internal review → designer of record → client (if required) → disposition returned to sub | `submittal.review_sla_days` per reviewer |
| Owner progress report | compile (agent draft) → PM review and edit → issued to client | `report.owner_progress.cadence` |
| Meeting minutes | draft (agent) → chair review → issued to attendees | `minutes.issue_within_hours` |
| PCO to change order | identified → priced (`estimator`) → PM approval → submitted to client → client decision → change order (prime) and subcontract change orders | `pco.pricing_sla_days` |
| Pay application | draft from progress → PM review → submitted to client → certified → invoiced in accounting | `payapp.submit_day_of_month` |
| Closeout | assemble (agent collects and indexes) → PM review → client review → delivered | none; tracked against substantial completion |

Agents appear only in the first stage of a chain or as a pre-check. `§18` makes that a hard rule: an agent principal is never in an eligibility pool.

Jiminy coupling (`§06`) stays the same: guidance on open, classify on submit, at the tier the action kind is set to. Contractor-mode constraints come from a different governance corpus: safety (OSHA construction standards), quality (spec compliance and hold points), and contract terms (notice periods, change-order time bars). The time-bar constraints are the highest-value ones: a change that is not noticed within the contract's window is unrecoverable.

## Metrics and dashboards (`§07`, `§09`)

Reuse the project-loss family as is. Add:

- **RFI cycle time** by direction and by ball-in-court party; RFIs open past SLA.
- **Submittal cycle time** per reviewer; resubmittal rate per sub and spec section.
- **PCO exposure**: identified but not yet submitted, in dollars and days, aged.
- **Change-order recovery rate**: approved value over submitted value, prime contract.
- **Billing position**: earned (progress) vs billed vs paid, retention held.
- **Report on time**: owner progress reports issued by their due date.
- **Agent draft acceptance** (from `§18`): share of agent drafts sent with no or light edits, by workflow. This is the pilot's main productivity signal next to hours saved.

Dashboard presets: **Job overview** (PM), **Paperwork board** (RFIs, submittals, PCOs by ball in court), **Client view** (the published subset; served through the external-share path in `§09`), **Project reliability** (unchanged from `§14`).

## Integrations (`§10`)

| Need | Connector | Notes |
|---|---|---|
| Sign-in | `IdPi_OIDC` against the firm's IdP *(assumed: Microsoft Entra ID)* | Configuration only; the module exists |
| Project files | `Doci_SP` (SharePoint and OneDrive through Microsoft Graph) *(assumed)* | Already planned in `§10`; first backend for this profile |
| Mail in and out | `Commsi_M365`: outbound mail as today, plus a proposed `inbound_read` capability tier for a shared project mailbox | Inbound content is data, never instructions (`§18`) |
| Construction project tool | Proposed new type **`CPMi`** (construction project management): `FetchRFIs`, `FetchSubmittals`, `FetchDailyLogs`, `FetchDrawingSets`, `FetchChangeEvents`, later write-back tiers. Backends `CPMi_PROCORE`, `CPMi_ACC` *(conditional: only if the firm runs one)* | If the firm runs Procore or Autodesk Construction Cloud, that tool stays the system of record for those logs and pro_manage mirrors them, as `ERPi` does for an ERP-led profile. If the firm runs spreadsheets and email, pro_manage owns the logs and no connector is needed |
| Accounting and job cost | `ERPi` at the `financials` tier: candidate backends `ERPi_SAGE300CRE`, `ERPi_FOUNDATION`, `ERPi_VISTA`, `ERPi_QBO` *(assumed; pick one after the IT meeting)* | Pulls actuals, commitments, billed-to-date; no budget release in contractor mode |
| Schedule | `Schedulei` (MS Project XML or P6 XER), already planned | Read-only |
| Models and drawings | `BIMi` (`§20`) | Off the pilot's critical path |
| E-signature | None in the pilot | Agents never sign; people sign in their existing tools |

A `CPMi` contract follows `§15`: per-type gRPC contract, `HealthCheck` and `Capabilities`, UDTS conformance specs, a stub backend first (`CPMi_STUB`).

## Test governance (`§12`)

Each contractor-mode slice lands with its specs:

- **UATS** for every new endpoint (dailies, meetings, PCOs, SOV and pay applications, owner progress reports, spec sections).
- **UDTS** for `CPMi` and the `Commsi` inbound tier, stub first.
- **USTS** for the `party_kind` scoping: a `client` cannot read a subcontract value, a sub cannot read another sub's RFIs, a `client` cannot read dailies before publication.
- **Inventories**: new routes, the `CPMi` capabilities, and the new policy variables adjudicated in `docs/inventories/`.

## Out of scope for the pilot

- Estimating and bid management (takeoff, bid leveling). The estimate is an attached artifact.
- Resource leveling and crew scheduling beyond counts on the daily.
- Payroll, certified payroll, and time cards.
- Field offline sync (online mobile first, as `§09` already sequences it).
- Any agent action that pays, signs, files, approves, or releases (`§18`).

## Open items for Section 17

- Confirm the pilot firm's project tool (Procore, Autodesk Construction Cloud, or spreadsheets and email). Decides whether `CPMi` is built and whether pro_manage owns or mirrors the RFI and submittal logs.
- Confirm the accounting system and its API or export path. Decides the `ERPi` backend.
- Confirm the client report format (the client's template, or the firm's) and cadence.
- Confirm whether the pilot project's client allows its documents to be processed by agents, and under which data class (`§18`).
- Decide whether `PayApplication` is in the pilot or follows it. Proposed: follows it; it touches money and needs the accounting connector first.
- Decide whether `DailyReport` is authored in pro_manage or mirrored from the project tool.
