---
title: pro_manage Onboarding Tutorial
---

# pro_manage

## Project management for owners, engineering and construction firms, and consultants in TPM-driven process industries

Onboarding tutorial · two tracks from one landing fork · software-dev / contributor onboarding and an end-user overview.

`Last verified: 2026-12-17` against the repository `reh3376/pro-manage` at commit `74d88c4` on branch `main` (thin spine through slice 12). Both tracks are reviewed against each change that alters a claim they make, and this date moves with each update.

**Companions**: [`README.md`](https://github.com/reh3376/pro-manage/blob/main/README.md) · [`FSD`](https://github.com/reh3376/pro-manage/blob/main/docs/fsd/README.md) · [`roadmap`](https://github.com/reh3376/pro-manage/blob/main/docs/fsd/roadmap.md) · [`open items`](https://github.com/reh3376/pro-manage/blob/main/docs/fsd/open-items.md) · [`backlog`](https://github.com/reh3376/pro-manage/blob/main/docs/backlog.md) · [`AGENT_WORKFLOW`](https://github.com/reh3376/pro-manage/blob/main/docs/AGENT_WORKFLOW.md)

note:
- Every substantive claim in this deck traces to the FSD in `docs/fsd/`, the README, the backlog, or the code on `main`; each slide's note names its sources.
- Where this deck says "today" it means `main` at the commit above. Where it says "layer", it means something the FSD describes that is pulled in when a pilot project needs it.
- The page is generated from `docs/tutorial.md` by tutorial-forge (`scripts/tutorial-forge/`); edit the source, not the HTML.

---

<!-- .slide: id="landing-fork" -->

## The Two Paths

Two walkthroughs branch from here.

| | **Software Dev / Contributor Onboarding** | **End User Overview** |
|---|---|---|
| **For** | engineers and AI coding agents who will build pro_manage: pm-core, the sidecar, the frontend, connector modules | the people who will run projects in it, at the plant owner or at an engineering, construction or consulting firm: project owners and managers, approvers, teammates, site operations and maintenance reps, platform admins |
| **Depth** | ~80 min, file, command and contract pointers throughout | ~35 min, plain language, no code |
| **Covers** | the domain, the governed CAR, identity and access, architecture, connectors, test governance, contributing | the idea behind it, getting capital approved, your role and screens, your other systems, what exists today |
| **Next** | Continue below ↓ (Contents → F1 Opening) | [Jump to the End User path →](#end-user-path) |

note:
- The dev path is the default: keep scrolling. The end-user path is complete on its own and never sends a user into the dev path for a topic.
- The left-margin sidebar lists every section and every diagram; acronyms are spelled out once and link to the glossary at the end, and "Return to Previous" brings you back.

---

<!-- .slide: id="table-of-contents" -->

## Table of Contents

**Software Dev Path**: **[F1 Opening](#f1--opening)** → **[F2 The Domain](#f2--domain)** → **[F3 The Governed CAR](#f3--governed-car)** → **[F4 Identity and Access](#f4--identity-and-access)** → **[F5 Architecture](#f5--architecture)** → **[F6 Connectors](#f6--connectors)** → **[F7 Quality Governance](#f7--quality-governance)** → **[F8 Contributing](#f8--contributing)** → **[F9 Conclusion](#f9--conclusion)**

**End User Path**: **[U1 Start Here](#end-user-path)** → **[U2 The Project as Equipment](#u2--project-as-equipment)** → **[U3 Getting Capital Approved](#u3--getting-capital-approved)** → **[U4 Your Role and What You See](#u4--your-role)** → **[U5 Your Other Systems](#u5--other-systems)** → **[U6 What Exists Today](#u6--what-exists-today)** → **[U7 Where to Go Next](#u7--where-to-go-next)**

| § | Section | Target | What the reader leaves with |
|---|---|---:|---|
| [F1](#f1--opening) | Opening: what pro_manage is, the thesis, the finished system, one CAR end to end, honest state, the key documents, the repository | ~12 min | the shape of the system and how to read its FSD |
| [F2](#f2--domain) | The domain: sites, projects, policy variables, the CAR and its estimate, the promises, the TPM loop | ~10 min | the entities every feature keys off |
| [F3](#f3--governed-car) | The governed CAR: preconditions, the chain, guidance and fail-closed tiers, the outbox, e-signature, budget release, the SLA tick | ~14 min | the one governed action, start to finish |
| [F4](#f4--identity-and-access) | Identity and access: single sign-on, sessions, the section ACL and its decision order, the identity re-key | ~8 min | who can see and do what, and why |
| [F5](#f5--architecture) | Architecture: pm-core, pm-workers, pm-sidecar, the frontend, the data stores, the audit chain, the monorepo | ~10 min | where each responsibility lives |
| [F6](#f6--connectors) | Connectors: the nine types, the two system-of-record profiles, the four modules built | ~8 min | how pro_manage reaches the ERP and the plant |
| [F7](#f7--quality-governance) | Quality governance: the UxTS families, hashes, inventories, what gates a merge | ~8 min | why a change passes or fails CI |
| [F8](#f8--contributing) | Contributing: the workstation, the branch and auto-PR rule, one slice per PR, the agent workflow | ~6 min | how to land a change |
| [F9](#f9--conclusion) | Conclusion: the build against the roadmap, the proposed sections, the open decisions, where to go | ~4 min | where the work is |
| [U1](#end-user-path) | Start Here: what pro_manage is for and who this track serves | ~3 min | whether it is for you |
| [U2](#u2--project-as-equipment) | The project as equipment, in plain words | ~6 min | the idea behind every screen |
| [U3](#u3--getting-capital-approved) | Getting capital approved: the request, guidance, the chain, signing, the budget | ~8 min | what happens to a request, and when |
| [U4](#u4--your-role) | Your role and what you see: roles, signing in, section access, the screens | ~8 min | where you work, and why some things are hidden |
| [U5](#u5--other-systems) | Your other systems: the ERP, maintenance and plant data | ~4 min | what still lives elsewhere |
| [U6](#u6--what-exists-today) | What exists today, and what is coming | ~4 min | what to rely on now |
| [U7](#u7--where-to-go-next) | Where to go next | ~2 min | where to read further |

Use the left-margin sidebar for section and diagram navigation.

note:
- F3 is the headline section for contributors: the CAR is the governed action every other part of the spine exists to serve.
- Natural pauses: after F3, and after F6.

---

<!-- SECTION F1, OPENING -->
<!-- .slide: id="f1--opening" -->

# F1 · Opening

**Nav**: [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F2 →](#f2--domain)

What pro_manage is and the question it is built around, the idea behind it, what the finished system looks like, one capital request followed end to end, where the build honestly stands, and how to find your way around the documents and the repository.

note:
- Source: `README.md` (What this is, Status); `docs/fsd/README.md`.

---

## What pro_manage Is

**pro_manage carries a project from Front-End Loading through Vertical Startup to Benefits Realization, and makes the TPM loop legible, auditable and inheritable from one project to the next.**

- It is for any team that runs engineering, construction or capital projects and needs project managers: the company that owns the plant and the engineering, construction, EPCM and consulting firms that design, build and manage projects for it.
- What is built today follows the owner's capital path, the governed CAR. Running pro_manage from the delivery side, as the firm doing the work, is the direction of record in FSD §01; how it works is proposed in §17 and not built yet ([F9](#f9--conclusion)).
- Each organization runs its own installation, hosted on its intranet in containers, sized for 100 to 500 users across 200 or more concurrent projects, from a $25,000 refurbishment to a $250,000,000 greenfield.
- Its lead vertical is distilling, bottling, food and beverage, chemicals and similar process industries where TPM is the operating language. That is the first and deepest target, not a limit.
- It is the system for TPM's EEM pillar and for capital-scale Focused Improvement. It integrates with the plant's operations TPM tools instead of rebuilding them.

> *"Did the asset start up clean, and did Operations and Maintenance inherit something they could run?"*

Every capability, workflow and metric ties back to that question.

note:
- Source: `README.md` What this is; `docs/fsd/01-vision-and-scope.md` (2026-12-18 audience decision); `docs/fsd/README.md` What pro_manage is; `docs/fsd/17-contractor-delivery-mode.md` (proposed delivery side).

---

## The Core Idea: The Project as Equipment

**pro_manage treats the project itself as a piece of equipment and manages it with TPM.**

A plant names, prices and eliminates the losses on its machines. Capital projects report two variances, cost and schedule, which say how far off a project is but not where the time and money went. pro_manage applies the same discipline to the project's own losses:

| OEE component | On the plant | On the project |
|---|---|---|
| Availability | run time over planned time | **work-front availability**: time a released package was workable, lost to waiting on information, approvals, materials, permits or safety stops |
| Performance | actual rate over design rate | **productivity**: earned quantities or hours over plan for the time worked |
| Quality | good first time over total | **first-time-right**: work, hold points and submittals accepted the first time |

Losses are meant to be captured as a by-product of normal work (RFIs, submittals, work packages, hold points) and priced in the same dollars, on the same Pareto, as the plant's losses.

note:
- Source: `docs/fsd/14-project-as-equipment.md` (The thesis, The analogy made concrete); `README.md` core idea.
- Wording discipline: the FSD's claim is "a first prior-art search found no source that combines these elements", never "first" or "novel". It builds on Lean Construction (Last Planner), Advanced Work Packaging, and earlier work adapting OEE to construction.

---

## The Finished System

**A Go core with a Python sidecar and a Next.js frontend, governed by MDEMG, reaching the company's systems through pluggable connector modules.**

```mermaid
flowchart TD
  FE["pm-frontend (Next.js, server-rendered)"] -->|REST and SSE| CORE["pm-core (Go): domain, workflows, policy, audit"]
  CORE -->|writes| PG["Postgres: entities, policy, audit chain, outbox, ERP mirror"]
  CORE -->|sessions, cache| R["Redis"]
  CORE -->|signed artifacts| S3["Object store"]
  CORE -->|guide, classify| MD["MDEMG governance substrate"]
  W["pm-workers (Go)"] -->|drains the outbox| PG
  W -->|feedback, observations| MD
  W -->|gRPC| MODS["Connector modules: ERPi, IdPi, Sigi, Commsi, ..."]
  SC["pm-sidecar (Python): render, spreadsheets, derived metrics"] --> CORE
```

| Part | Role |
|---|---|
| pm-core | the transactional heart: REST to the frontend, gRPC to modules, every mutation audited in the same transaction |
| pm-workers | the outbox drain, envelope reconciliation, the ERP mirror pull, the SLA tick |
| MDEMG | advisory guidance and institutional memory, on an isolated internal network with a local language model |
| connector modules | one container per `<Type>i_<CODE>`, each with a stable gRPC contract |

note:
- Source: `README.md` Technology at a glance; `docs/fsd/05-architecture.md`; `docs/fsd/06-mdemg-integration.md`.

---

## One Capital Request, End to End

**The thin spine is one governed action carried all the way through: a Capital Authorization Request.**

1. The project owner opens a CAR draft. pm-core asks MDEMG for guidance and shows cards from the capital policy and from earlier projects.
2. Deterministic preconditions run first: the estimate class, the basis of estimate, every business-case promise committed.
3. On submit, MDEMG classifies the request under the tier policy sets for that kind. The `AuditEvent` and the `GuidanceOutcome` are written in one transaction.
4. The approval chain is built from the policy snapshot; each stage goes to an approver pool, with a service level and notifications.
5. Above the e-signature threshold, every approver signs one envelope; the signed PDF's hash lands in the audit row.
6. On final approval, the budget is released in the ERP, once, keyed on the CAR id, and mirrored back.

`scripts/car_check.sh` (`make check-car`) walks exactly this in CI against the stub MDEMG and the stub ERP.

note:
- Source: `README.md` Getting started (the governed action); `docs/fsd/roadmap.md` (thin spine); `docs/fsd/08-approvals-and-workflows.md`; `scripts/car_check.sh`.

---

## Where pro_manage Is Today · Honest

| Works today, against development backends | Not built yet | Where it is recorded |
|---|---|---|
| sites, projects, policy, the hash-chained audit log, the outbox, the governed CAR end to end, SSO, the section ACL, e-signature, notifications with the SLA tick, the persona screens, the ERP mirror and budget release | the production modules `ERPi_IFS` and `Sigi_DS`, waiting on the IFS answers and the DocuSign account | `docs/backlog.md` B-13, B-17; `docs/fsd/open-items.md` |
| the first USTS security specs, merge-blocking | delegation chains, out-of-office, the empty-pool pause, the daily digest | `docs/backlog.md` B-15 |
| the CAR's estimate and business-case promises | MPInformation, design reviews, turnover packages, Benefits Realization, and the project losses at the heart of the core idea | `docs/fsd/roadmap.md` layer catalogue |

note:
- Source: `README.md` Status (slices 0a to 12); `docs/backlog.md`; pm-core migrations on `main` (no tables yet for MP information, design reviews, turnover packages, work packages or project losses).

---

## The Key Documents and How to Read Them

| To understand… | Read |
|---|---|
| everything, in order | `docs/fsd/README.md`, the hero document, then the section you need |
| the core idea, its prior art and open questions | `docs/fsd/14-project-as-equipment.md` |
| what is built, in what order, and why | `docs/fsd/roadmap.md` (the thin spine, delivery scenarios, the layer catalogue) |
| every decision only the owner can make | `docs/fsd/open-items.md` |
| engineering follow-ups | `docs/backlog.md` |
| how an AI coding agent works here | `docs/AGENT_WORKFLOW.md` |
| commands, ports and API examples | `README.md` |

Each FSD section ends with a **Decisions on record** block and an **Open items** list; the decisions are the contract the code is held to.

note:
- Source: `README.md` Where to find things; the Decisions on record blocks in `docs/fsd/*.md`.

---

## The Repository

**A monorepo: each service, app and connector module is its own unit with its own toolchain.**

| Path | What lives there |
|---|---|
| `services/pm-core/` | Go: `cmd/pm-core`, `cmd/pm-workers`, and `cmd/stub-mdemg` for CI |
| `services/pm-sidecar/` | Python (uv) |
| `apps/pm-frontend/` | Next.js (TypeScript, React) |
| `connectors/<type>/<code>/` | one Go module per connector: `idpi/oidc`, `sigi/stub`, `commsi/smtp`, `erpi/stub` |
| `proto/` | the gRPC contracts (buf) |
| `deploy/compose/` | the docker-compose stack and its dev environment |
| `docs/` | the FSD, test specs, inventories, research, backlog, this tutorial |

note:
- Source: `README.md` Layout paragraph; the repository tree on `main`.

---

## F1 Recap → F2

- pro_manage is a project-management system for plant owners and for the engineering, construction and consulting teams that deliver their projects, organized around one question: did the asset start up clean, and could Operations and Maintenance run it.
- What is built today is the owner's capital path; the delivery-side mode for those firms is designed, not built.
- Its core idea is to manage the project itself as equipment, with priced losses; that idea is designed, and its measurement is not built yet.
- The thin spine, one governed CAR end to end, runs today against development backends.
- The FSD is the contract; its Decisions on record are what the code is held to.

**Next**: the entities everything keys off.

---

<!-- SECTION F2, THE DOMAIN -->
<!-- .slide: id="f2--domain" -->

# F2 · The Domain

**Nav**: [← F1](#f1--opening) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F3 →](#f3--governed-car)

Sites and projects, the policy variables that turn the Delegation of Authority into behaviour, the CAR with its estimate and promises, and the TPM loop those entities serve.

note:
- Source: `docs/fsd/03-domain-model.md`.

---

## Sites and Projects

**Every project belongs to a site and has exactly one owner.**

- A **Site** carries a time zone, a currency, a regulatory regime and a business calendar. Stage clocks run through the site calendar's business days.
- A **Project** carries its lifecycle state mapped to the EEM stages (`initiate`, `plan`, `execute`, then startup and closeout), an FEL stage (`fel1`, `fel2`, `fel3`, or `n/a` once authorized), a project type, TPM pillar tags, a hazardous-area classification and regulatory stamps.
- A project also has an **onboarding level**: `registered` (it exists and is visible), `governed` (its approvals run here) or `full` (it uses everything), because a company with two hundred live projects cannot move them all at once.

note:
- Source: `docs/fsd/03-domain-model.md`; `docs/fsd/16-onboarding-migration-and-adoption.md` (onboarding levels); `README.md` Status, slice 12 (business-day clocks).

---

## Policy Variables

**The company's Delegation of Authority becomes behaviour through typed policy variables, without a code change.**

Each variable has a type, a global default, and the scopes where it may be overridden (project type, portfolio, site, project). A workflow snapshots the effective values when it starts, so a later policy change never rewrites a chain in flight.

| Variable | Starter default | Meaning |
|---|---|---|
| `car.threshold.finance_approver` | $0 | stage 2 always applies |
| `car.threshold.vp_finance` | $5,000,000 | stage 3, and the governance tier becomes A |
| `car.threshold.cfo` | $25,000,000 | stage 4 |
| `car.threshold.ceo` | $100,000,000 | stage 5 |
| `car.full.required_aace_class` | 3 | minimum estimate class behind a full CAR |
| `car.esign.required_above` | $1,000,000 | e-signature at or above; audited attestation below |
| `sla.car.<stage>` | 24 h to 168 h | the service level behind nudges, overdue and escalation |

note:
- Source: `docs/fsd/08-approvals-and-workflows.md` (configurable thresholds); the starter set loaded by `make db-seed`; `README.md` API example for `car.threshold.vp_finance`.

---

## The Capital Authorization Request

**The CAR is its own entity, not only a workflow, because Finance, the ERP budget, the promises and Benefits Realization all key off it.**

```mermaid
flowchart TD
  FEL["fel_funding CAR: Class 5 or 4 estimate, capped share, pays for FEL2 and FEL3"] --> FULL["full CAR: Class 3 estimate with a basis-of-estimate document, every promise committed"]
  FULL --> EXEC["Execution under the full CAR"]
  EXEC -->|cost growth above the reapproval share| SUP["supplemental CAR"]
  SUP --> EXEC
```

A CAR carries its kind, the amount and the basis it is measured on, its **EstimateArtifact** (AACE class, as-of date, preparer, basis-of-estimate document, accuracy range, contingency and method), its business case, and once approved the authorized amount, the signed artifact and the ERP budget reference.

note:
- Source: `docs/fsd/03-domain-model.md` (CapitalAuthorization, EstimateArtifact); pm-core tables `capital_authorizations` and `estimate_artifacts`.

---

## The TPM Loop the Domain Serves

**Running assets teach the design of the next asset; Benefits Realization checks the promises came true.**

```mermaid
flowchart TD
  MP["MP information from running assets"] --> DR["Design reviews with EEM lenses"]
  DR --> CAR["Capital authorization: estimate, promises, approval chain"]
  CAR --> EX["Execute: packages, hold points, commissioning"]
  EX --> VS["Vertical startup and turnover package"]
  VS --> BR["Benefits Realization: promised against delivered"]
  BR --> MP
```

| Entity | Role in the loop |
|---|---|
| **BusinessCasePromise** | one measurable commitment in a CAR's business case, stored with its baseline and measurement basis at CAR time |
| **MPInformation** | an observation keyed on the asset class (failure, operability, cleanability, changeover, safety) |
| **BenefitsRealization** | the window after closeout where promised recoverable losses are measured against what was delivered |

note:
- Source: `docs/fsd/03-domain-model.md`; `README.md` (the loop TPM is about); `docs/fsd/README.md` organizing idea.

---

## F2 · Honest State

| Gap | Where it is recorded |
|---|---|
| Of the loop, only the CAR side exists: `business_case_promises` and `estimate_artifacts` are tables; MPInformation, design reviews, turnover packages and Benefits Realization are not built | `docs/fsd/roadmap.md` layer catalogue |
| The project losses that make the project "equipment" (ProjectLoss, work packages, RFIs, hold points) are designed in §03 and §14, not built | `docs/fsd/14-project-as-equipment.md` Open questions |
| The policy editor for Policy Owners is a layer; values come from the seed and the API today | `docs/fsd/roadmap.md` |

**Next**: the governed CAR, start to finish.

---

<!-- SECTION F3, THE GOVERNED CAR -->
<!-- .slide: id="f3--governed-car" -->

# F3 · The Governed CAR

**Nav**: [← F2](#f2--domain) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F4 →](#f4--identity-and-access)

The preconditions, the chain built from policy, guidance and fail-closed governance, the outbox, the e-signature, the budget release, and the clock that keeps stages moving.

note:
- Source: `docs/fsd/08-approvals-and-workflows.md`; `docs/fsd/06-mdemg-integration.md`.

---

## Preconditions and the Chain

**Deterministic rules run before the governance system is ever asked; then a pure function builds the chain from the policy snapshot.**

- A full CAR needs a Class 3 estimate with a basis-of-estimate document and every BusinessCasePromise committed with a baseline and a measurement basis.
- An FEL-funding CAR needs a Class 5 estimate and stays under the cap; a supplemental names the CAR it adds to.
- A request that fails one is answered with a precondition code, in-process.
- The amount, on its configured basis and converted into the threshold currency at the policy rate when needed, is compared against the thresholds. Each stage that applies goes to an **approver pool** (`finance_approver_eligible`, `vp_finance`, `cfo`, `ceo`), filled from identity-provider claims at login. The project owner is always stage 1.

note:
- Source: `docs/fsd/08-approvals-and-workflows.md` (CAR chain); `README.md` Status, slice 12 (currency conversion in the snapshot); pm-core tables `approval_workflows`, `approval_stages`, `approver_pools`.

---

## Guidance, Tiers and the Outbox

**Guidance is shown, recorded and never silently bypassed; governance fails closed where policy says it must.**

```mermaid
sequenceDiagram
  participant O as Project owner
  participant PM as pm-core
  participant G as MDEMG
  O->>PM: Open the CAR
  PM->>G: Guide on open (both memory spaces)
  G-->>PM: Guidance cards and a routing preview
  O->>PM: Pre-classify, then submit (cards seen, any dismissal reason)
  PM->>G: Classify under the kind's tier
  G-->>PM: Verdict: pass, or deny with codes
  PM->>PM: AuditEvent and GuidanceOutcome in one transaction
  PM->>PM: Feedback and observations written to the outbox
```

| Tier | When MDEMG is unreachable |
|---|---|
| A | refuses: a $42,000,000 CAR waits |
| B | proceeds with a recorded warning |
| C | advisory only |

Pre-classification caches a verdict for a settled form in Redis, so the submit is instant on any pm-core replica.

note:
- Source: `docs/fsd/06-mdemg-integration.md` (tiers, guidance on open, classify on submit); `docs/fsd/08-approvals-and-workflows.md`; `README.md` Status, slice 12 (pre-classification cache in Redis); pm-core table `guidance_outcomes`.

---

## Signature and Budget Release

**The signature is a real artifact, and the only financial write is one budget release per approved CAR.**

- At or above `car.esign.required_above`, every approver signs one envelope in stage order through the `Sigi` module. pm-workers reconciles open envelopes, downloads the completed PDF, verifies the provider's hash, stores it in the object store, and writes the hash into the audit row. Below the threshold the audited approval is the attestation of record.
- On final approval, pm-workers calls `ReleaseBudget` on the `ERPi` module, idempotent on the CAR id; the ERP's budget reference lands on the CAR and in the audit log.
- A refused release leaves the CAR approved with a visible "release failed" flag. Nobody re-approves.

note:
- Source: `README.md` Status (slices 6 and 9); `docs/fsd/10-integrations.md` (ERP write-back scope); pm-core tables `signature_envelopes`, `budget_releases`.

---

## The SLA Tick

**Every stage has a clock, and the tick moves it once at each step.**

```mermaid
flowchart TD
  O["Stage opened: assignees notified"] -->|75% of the clock| N["Nudge the assignees"]
  N -->|100%| D["Overdue: the owner is told"]
  D -->|grace period| E["Escalation: clock extended once"]
  E -->|passes again| X["Workflow and CAR expire"]
```

Each step happens once, and each is a mail through `Commsi_SMTP` (every mail lands in Mailpit in development). Clocks run through the site calendar's business days.

note:
- Source: `README.md` Status (slice 7, slice 12); `docs/fsd/08-approvals-and-workflows.md` (service levels).

---

## F3 · Honest State

| Gap | Where it is recorded |
|---|---|
| Delegation chains, out-of-office routing, the empty-pool pause and the daily digest are not built; escalation extends the clock once instead of widening the assignees | `docs/backlog.md` B-15 |
| The admin override of a Tier A refusal is not built | `docs/backlog.md` B-09 |
| Cancelling an envelope when a CAR is cancelled, and the inbound webhook path, wait for `Sigi_DS` | `docs/backlog.md` B-13 |
| An operational alert when a budget release fails is not built: the audit row and the CAR page show it, nobody is notified | `docs/backlog.md` B-17 |

**Next**: who is allowed to do all this.

---

<!-- SECTION F4, IDENTITY AND ACCESS -->
<!-- .slide: id="f4--identity-and-access" -->

# F4 · Identity and Access

**Nav**: [← F3](#f3--governed-car) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F5 →](#f5--architecture)

Single sign-on through the company's identity provider, the session, the section-level access decision, and why the identity, not the login handle, is the key.

note:
- Source: `docs/fsd/04-access-control-and-identity.md`.

---

## Signing In

**pro_manage never holds a password: the `IdPi_OIDC` module runs the code flow with PKCE against the identity provider.**

```mermaid
flowchart TD
  B["Browser"] --> L["pm-core /auth/login"]
  L --> I["IdPi_OIDC module"]
  I --> K["Identity provider (Keycloak in dev)"]
  K --> C["pm-core /auth/callback"]
  C --> U["Just-in-time user; pools and platform roles from claims"]
  U --> S["Session cookie pm_session, backed by Redis"]
```

- Groups and roles in the provider's claims map to platform roles and approver pools through a mapping file.
- The session slides for eight hours with a twenty-four-hour cap.
- In development and CI, the `X-Dev-Actor` header names an acting user directly so scripts and tests can play any persona without a browser (`PM_DEV_ACTOR_HEADER`).

note:
- Source: `docs/fsd/04-access-control-and-identity.md`; `README.md` Status (slices 4a, 4b) and Getting started (dev header); `make check-login`.

---

## The Section ACL

**Access is decided per section of a project, and the decision order is fixed.**

Sections: overview, team, budget, schedule, scope, risk, issues, change requests, documents, metrics, approvals, audit, governance, settings.

1. The project owner is allowed everything.
2. Explicit grants apply, most specific first; a deny wins.
3. Then the base role's defaults.
4. Then platform roles (a portfolio executive reads across projects; a platform admin manages sites and pools but cannot read a project without membership).
5. Then the current-stage-assignee reads: the overview, budget, approvals and settings of a project, for as long as that stage is open.

Every project route names its section and the permission it needs. `GET /api/v1/projects/{id}/access` shows the caller's effective permission per section.

note:
- Source: `docs/fsd/04-access-control-and-identity.md` (decision order); `README.md` Getting started (access endpoint); pm-core tables `project_members`, `acl_grants`.

---

## The Identity Is the Key

**If the identity provider renames someone's handle, nothing they own is lost.**

The next login moves their memberships, grants, pool rows, ownerships and open stage assignments to the new handle and records the rename; history keeps the handle it recorded at the time. The actor's stable identity is signed into every audit row.

note:
- Source: `README.md` Status (slice 10, the identity re-key); `docs/fsd/04-access-control-and-identity.md`.

---

## F4 · Honest State

| Gap | Where it is recorded |
|---|---|
| Document grants, field grants with response projection, contributor scoping by contract, and Postgres row-level security are not built; enforcement is section-level | `docs/backlog.md` B-12 |
| The Keycloak realm's client secret and dev password still live in the realm JSON (dev-only values) | `docs/backlog.md` B-03 |

**Next**: where each responsibility lives.

---

<!-- SECTION F5, ARCHITECTURE -->
<!-- .slide: id="f5--architecture" -->

# F5 · Architecture

**Nav**: [← F4](#f4--identity-and-access) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F6 →](#f6--connectors)

The services, the data stores, the audit chain, and how the pieces talk.

note:
- Source: `docs/fsd/05-architecture.md`.

---

## Services and Responsibilities

**pm-core owns every decision; pm-workers owns everything that runs on a clock or leaves the building.**

```mermaid
flowchart TD
  FE["pm-frontend"] -->|REST, SSE, session cookie| CORE["pm-core :8080 REST, :8090 gRPC"]
  CORE --> OB["Postgres outbox"]
  OB --> W["pm-workers :8081"]
  W -->|gRPC| ERP["ERPi module"]
  W -->|gRPC| SIG["Sigi module"]
  W -->|gRPC| COM["Commsi module"]
  W --> MD["MDEMG"]
  CORE -->|gRPC| IDP["IdPi module"]
  SC["pm-sidecar :7070, :7071"] --> CORE
```

- **pm-core** serves REST and server-sent events to the frontend and gRPC between services. Every mutation writes its `AuditEvent` in the same transaction, the workflow engine resolves policy per project, and anything that must reach another system goes to the **outbox** first, so nothing is announced that did not commit.
- **pm-workers** drains the outbox (guidance feedback, envelopes, notifications, the budget release), reconciles envelopes, pulls the ERP mirror on an interval, and runs the SLA tick.
- **pm-sidecar** is Python for rendering, spreadsheets and derived-metric formulas.
- **pm-frontend** holds no token and no business logic: it forwards the session cookie and renders what the API returns, refreshing live from the project and inbox streams.

note:
- Source: `README.md` Technology at a glance, services and ports; `docs/fsd/05-architecture.md`.

---

## Data Stores and the Audit Chain

**Postgres is the source of truth, and its audit log cannot be rewritten.**

| Store | Holds |
|---|---|
| Postgres | entities, policy, the audit chain, the outbox, the ERP mirror |
| TimescaleDB | metric readings and loss events |
| Redis | sessions, the pre-classification cache |
| S3-compatible object store (RustFS in dev) | signed artifacts |

The audit log is append-only and hash-chained per tenant: the database refuses updates and deletes, and `GET /api/v1/audit/verify` recomputes every row. It is the evidence trail a compliance walkthrough reads.

Deployment is docker-compose on on-premises VMs, designed so a later move to Kubernetes is a lift-and-shift.

note:
- Source: `README.md` Technology at a glance (data stores, deployment) and Getting started (`/audit/verify`); `docs/fsd/05-architecture.md`; pm-core table `audit_events`.

---

## F5 · Honest State

| Gap | Where it is recorded |
|---|---|
| pm-sidecar exposes health only; its render gRPC contract waits for the first export | `docs/backlog.md` B-05 |
| TimescaleDB is in the stack, but loss events and metric harvest arrive with the Metrici and HSEi layers | `docs/fsd/roadmap.md` Phase 2 |
| Generated gRPC code lives in `services/pm-core/gen` until the Connector SDK exists | `README.md` Layout |

**Next**: how pro_manage reaches the company's other systems.

---

<!-- SECTION F6, CONNECTORS -->
<!-- .slide: id="f6--connectors" -->

# F6 · Connectors

**Nav**: [← F5](#f5--architecture) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F7 →](#f7--quality-governance)

The nine connector types, what the ERP's capabilities decide, and the four modules built so far.

note:
- Source: `docs/fsd/10-integrations.md`; `docs/fsd/15-connector-sdk.md`; `connectors/README.md`.

---

## Nine Types, One Contract Each

**Each connector is a container named `<Type>i_<CODE>` behind a stable gRPC contract, so changing vendors is a configuration change, not a rewrite.**

```mermaid
flowchart TD
  PM["pm-core and pm-workers"] --> ERPI["ERPi: budgets, actuals, commitments, budget release"]
  PM --> IDPI["IdPi: single sign-on, claims to roles"]
  PM --> SIGI["Sigi: e-signature"]
  PM --> SCHEDI["Schedulei: scheduling tools"]
  PM --> DOCI["Doci: document stores"]
  PM --> COMMSI["Commsi: notifications"]
  PM --> METRICI["Metrici: historians, OPC UA, databases"]
  PM --> HSEI["HSEi: MES, QMS, OEE and loss platforms"]
  PM --> CMMSI["CMMSi: the maintenance system"]
```

Examples of codes: `ERPi_IFS` for IFS Cloud, `ERPi_NS` for NetSuite, `CMMSi_MX` for MaintainX. Admins swap backends without a core release.

note:
- Source: `README.md` (Works with the systems the company already runs; Technology at a glance); `docs/fsd/10-integrations.md`.

---

## Who Owns the Money Records

**What the ERP can do decides which system is the record for budgets.**

| ERP profile | System of record | pro_manage's role |
|---|---|---|
| has a capital-projects module (IFS Cloud, the first target) | the ERP: budgets, forecasts, earned value, subcontracts, change orders | mirrors them and adds the TPM and governance layer |
| financials only | pro_manage | owns those records |

In both profiles the write-back is narrow: operational records plus one controlled budget release per approved CAR.

note:
- Source: `docs/fsd/03-domain-model.md` (System of record by deployment profile); `docs/fsd/10-integrations.md`.

---

## The Modules Built So Far

| Module | What it does |
|---|---|
| `IdPi_OIDC` | generic OIDC against the dev identity provider; claims-to-roles mapping from a YAML file |
| `Sigi_STUB` | development and CI e-signature: in-memory envelopes, a dev signing endpoint, a real PDF with a hash |
| `Commsi_SMTP` | notifications as email; in development every mail lands in Mailpit |
| `ERPi_STUB` | development and CI ERP: the Northfield ledger, budget versions, actuals, commitments, an idempotent budget release |

Each has a manifest and a conformance suite against its contract (UDTS). The Connector SDK is extracted from the first two production modules instead of designed up front.

note:
- Source: `connectors/README.md`; `README.md` Status (slices 4a, 6, 7, 9); `docs/fsd/15-connector-sdk.md`.

---

## F6 · Honest State

| Gap | Where it is recorded |
|---|---|
| No production module yet: `ERPi_IFS` waits on the IFS answers (licensed modules, the service account, projection names, the inbound path); `Sigi_DS` waits on the DocuSign account | `docs/fsd/open-items.md`; `docs/backlog.md` B-13, B-17 |
| Schedulei, Doci, Metrici, HSEi and CMMSi have contracts in the FSD and no module | `docs/fsd/10-integrations.md`; `docs/fsd/roadmap.md` |
| The Connector SDK does not exist yet | `docs/fsd/15-connector-sdk.md` |

**Next**: why a change passes or fails.

---

<!-- SECTION F7, QUALITY GOVERNANCE -->
<!-- .slide: id="f7--quality-governance" -->

# F7 · Quality Governance

**Nav**: [← F6](#f6--connectors) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F8 →](#f8--contributing)

UxTS, the hashed contract specs that make every named contract testable, and what gates a merge.

note:
- Source: `docs/fsd/12-test-governance-uxts.md`; `docs/tests/UXTS_FRAMEWORK_MATRIX.md`.

---

## The UxTS Families

**Every contract the FSD names gets a spec, a hash and a CI disposition, and no test step may soft-fail.**

| Family | What it pins | Gate |
|---|---|---|
| UATS | REST shapes, run against the live stack after the seed | merge-blocking; each spec hashed so a silent edit fails |
| UDTS | every gRPC method of pm-core and each module, pinned to its proto's hash | merge-blocking per module |
| UNTS | a registry of every governed artifact | merge-blocking |
| USTS | security: unauthenticated and wrong-role callers, the section ACL per endpoint, admin gates, webhook signatures, data exposure, injection, headers | merge-blocking since slice 10 |
| Inventories | every route, gRPC method, policy variable and connector capability, adjudicated | merge-blocking |

UOTS arrives before the pilot; UBTS, UOBS, UAMS and a pro_manage-specific UPMTS later.

note:
- Source: `README.md` Technology at a glance (test governance); `docs/fsd/12-test-governance-uxts.md`; `docs/tests/UXTS_FRAMEWORK_MATRIX.md`.

---

## What Gates a Merge

**CI proves the whole spine against the compose stack, not only unit tests.**

```mermaid
flowchart TD
  P["Push to a branch"] --> L["Lint and unit tests: Go, Python, frontend, buf"]
  L --> U["UxTS gates: spec hashes, UNTS, inventories, matrix"]
  U --> S["Compose stack with the stub MDEMG and seed"]
  S --> C["UATS, UDTS, USTS, check-car, check-login, check-screens"]
  C --> R["Draft PR opened or updated for the owner"]
```

`make hooks` installs a pre-commit gate with the same inventories, UNTS, spec-hash and gofmt checks, so most failures show up before a push.

note:
- Source: `README.md` Getting started (make targets); `docs/AGENT_WORKFLOW.md` step 3; `.github/workflows/ci.yml`; `.github/workflows/auto-pr.yml`.

---

## F7 · Honest State

| Gap | Where it is recorded |
|---|---|
| The live MDEMG UATS set has not been recorded against the dedicated stack | `docs/backlog.md` B-02 |
| Branch protection on `main`, secret-scanning validity checks and the merge-method restriction are admin settings still waiting | `docs/backlog.md` B-01 |

**Next**: how to land a change.

---

<!-- SECTION F8, CONTRIBUTING -->
<!-- .slide: id="f8--contributing" -->

# F8 · Contributing

**Nav**: [← F7](#f7--quality-governance) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [F9 →](#f9--conclusion)

The workstation, the branch rule, one slice per PR, and the rules every change, human or agent, is held to.

note:
- Source: `README.md` Development workflow; `docs/AGENT_WORKFLOW.md`.

---

## The Workstation

**Docker Desktop, Go, uv, Node 22 with pnpm, and buf; then the whole stack is a few make targets.**

```bash
make env          # deploy/compose/.env with generated dev keys
make dev-stub     # the whole stack against the stub MDEMG, as CI runs it
make db-seed      # Northfield Spirits Co.: two sites, five projects, policy, pools, one approved CAR
make check-car    # the toy CAR end to end
make check-login  # SSO end to end
make check-screens # the frontend walked as the project owner
make hooks        # the pre-commit gate
```

Open `http://localhost:3100` and sign in as `alice.owner` (password `northfield-dev`). The other dev users are `bob.finance`, `carol.admin`, `dana.policy`, `evan.exec`, `fay.ops`, `gus.maint` and `hana.epcm`, each placed to exercise one persona. Every credential in the repository is a throwaway dev value.

note:
- Source: `README.md` Getting started (prerequisites, make targets, ports); the dev users in the Keycloak realm under `deploy/compose/`; `deploy/compose/README.md`.

---

## The Rules That Bind

**Changes reach `main` only through a reviewed PR, one slice at a time.**

- Work happens on `pro-dev01`; nothing is committed to `main` directly.
- Pushing a branch opens or updates a draft PR automatically (`.github/workflows/auto-pr.yml`); PRs are never opened by hand. The owner reviews and merges every one.
- One slice per PR, small enough to review in one sitting, leaving `main` runnable after each merge.
- Commits use Conventional Commits and are attributed to the actual author; AI-assisted commits are authored as Claude with a co-author trailer.
- Before every push, a documentation sweep updates every Markdown file the change affects, and nothing carries an em-dash character.
- Repository settings, anything published outside the repository, and every FSD owner decision need the owner's explicit go-ahead.

note:
- Source: `README.md` Development workflow; `docs/AGENT_WORKFLOW.md` Standing rules and steps 4, 5 and 9.

---

## Changing This Tutorial

**The tutorial is a deck in the repository, held to a content standard and published on every merge.**

```bash
cd scripts/tutorial-forge && npm ci && cd ../..   # once
make check-tutorial                               # build, drift gate, build checks, content checks
make serve-tutorial                               # http://localhost:8000/
```

Edit `docs/tutorial.md`, keep every section opener pinned with its Nav line, keep sources in the speaker notes, and move the `Last verified` line. The builder, `scripts/tutorial-forge/`, is managed by the repo-tutorial skill: upgrade it with `tutorial.py upgrade`, never by hand.

note:
- Source: `Makefile` tutorial targets; `.github/workflows/deploy-tutorial.yml`; `scripts/tutorial-forge/VENDORED.json`.

---

## F8 Recap → F9

- `make dev-stub`, `make db-seed` and `make check-car` prove the spine on a workstation.
- Work lands on `pro-dev01`, one slice per PR, opened by the workflow and merged by the owner.
- Docs move with the code in the same PR, including this tutorial.

**Next**: where the work is.

---

<!-- SECTION F9, CONCLUSION -->
<!-- .slide: id="f9--conclusion" -->

# F9 · Conclusion

**Nav**: [← F8](#f8--contributing) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork)

The build against the roadmap, the proposed extensions, the decisions waiting on the owner, and where to go next.

note:
- Source: `docs/fsd/roadmap.md`; `docs/fsd/open-items.md`.

---

## The Build Against the Roadmap

**The thin spine is finished against development backends; Phase 1's real project waits on two production modules.**

| Phase | Theme | Where it stands |
|---|---|---|
| 0 | Foundation: dev environment, CI, UxTS, auth, connector contract, MDEMG adapter, first governed round-trip | done |
| 1 | MVP vertical slice: one real project with a full CAR, SSO, e-signature and one ERP backend | the spine exists; `ERPi_IFS` and `Sigi_DS` are next |
| 2 | Breadth: risk, scope, documents, procurement, Metrici, HSEi, CMMSi, dashboards, onboarding wave 1 | not started |
| 3 | Depth: capital plan, closeout and Benefits Realization, legal hold | not started |
| 4 | Harden and scale: load, DR drill, security review | started early with slice 10's USTS specs |

Pre-pilot hardening has started (slices 10 to 12): security specs, the identity re-key, live refresh, a content security policy, the Redis cache, currency conversion and business-day clocks.

note:
- Source: `docs/fsd/README.md` Roadmap at a glance; `README.md` Status; `docs/fsd/roadmap.md`.

---

## Proposed, Not Ratified

**Serving the firms that deliver projects is the direction of record (§01, 2026-12-18). Four FSD sections propose how; they are not ratified, and nothing in them is built.**

| Section | Proposes |
|---|---|
| §17 Contractor delivery mode | pro_manage run from the delivery side by engineering, construction, EPCM and engineering services or consulting firms |
| §18 Agent actors | AI agents with their own identities, draft-first tiers, an IT-owned kill switch, model placement by data class |
| §19 Small-firm installation | an installation profile for small firms |
| §20 Models, drawings and GIS | BIMi: models, drawings and GIS |

Their owner decisions are group F of the open items, which gates a contractor pilot.

note:
- Source: `README.md` Where to find things (the proposed rows); `docs/fsd/17-contractor-delivery-mode.md` to `docs/fsd/20-models-drawings-and-gis.md`; `docs/fsd/open-items.md` group F.

---

## Where to Go Next

| To… | Read |
|---|---|
| read the whole design | `docs/fsd/README.md` |
| see what is next and why | `docs/fsd/roadmap.md`, `docs/backlog.md` |
| see what only the owner can decide | `docs/fsd/open-items.md` |
| work as an AI coding agent here | `docs/AGENT_WORKFLOW.md` |
| see which test families gate what | `docs/tests/UXTS_FRAMEWORK_MATRIX.md` |
| build a connector | `connectors/README.md`, `docs/fsd/15-connector-sdk.md` |

End of the path. **[Return to the landing fork ↑](#landing-fork)** · **[Continue to the End User path ↓](#end-user-path)**

note:
- Natural final question time.

---
<!-- END USER PATH -->
<!-- .slide: id="end-user-path" -->

# U1 · Start Here · The End User Overview

**Nav**: [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [U2 →](#u2--project-as-equipment)

This track is for the people who will run projects in pro_manage, whether at the company that owns the plant or at an engineering, construction or consulting firm: project owners and managers, approvers, project teammates, site operations and maintenance reps, and platform admins. No code. Plain language. It is complete on its own.

| Section | What it gives |
|---|---|
| [U1 Start Here](#end-user-path) | what pro_manage is for |
| [U2 The Project as Equipment](#u2--project-as-equipment) | the idea behind every screen |
| [U3 Getting Capital Approved](#u3--getting-capital-approved) | what happens to a capital request, and when |
| [U4 Your Role and What You See](#u4--your-role) | where you work, and why some things are hidden |
| [U5 Your Other Systems](#u5--other-systems) | what still lives in the ERP and the plant systems |
| [U6 What Exists Today](#u6--what-exists-today) | what to rely on now |
| [U7 Where to Go Next](#u7--where-to-go-next) | where to read further |

note:
- The dev path (F1 to F9) covers the same system for the people who build it.

---

## What pro_manage Is For

**pro_manage is where your team runs its projects, from the first idea to proving the new equipment delivered what was promised, whether you own the plant or design, build or manage projects for the company that does.**

- It follows a project from early planning (Front-End Loading), through approval and construction, to a clean startup and the months after, when the business case is checked against reality.
- It keeps what your plants learn from running equipment, and puts it in front of the people designing the next project.
- It works alongside the systems you already use, such as the ERP and the maintenance system, instead of replacing them.
- Engineering, construction and consulting staff already work in an owner's projects on their own packages. Running your own projects in pro_manage as the delivering firm is designed but not built yet ([U6](#u6--what-exists-today)).

The question it is built to answer: *did the new equipment start up clean, and could Operations and Maintenance run what they were handed?*

note:
- Source: `README.md` What this is; `docs/fsd/01-vision-and-scope.md`; `docs/fsd/17-contractor-delivery-mode.md` (proposed).

---

<!-- .slide: id="u2--project-as-equipment" -->

# U2 · The Project as Equipment

**Nav**: [← U1](#end-user-path) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [U3 →](#u3--getting-capital-approved)

The idea that shapes the whole system, in plain words.

note:
- Source: `docs/fsd/14-project-as-equipment.md`.

---

## Treating a Project Like a Machine

**A good plant knows exactly where its machines lose time and money; pro_manage aims to give projects the same view.**

On the plant floor, nobody accepts "the line was slow this week". The line's lost time is measured, priced in dollars, ranked, and the biggest loss gets a team.

Projects usually report only that they are over budget or late. pro_manage is designed to see why: the days a crew waited for an answer to a question, the work redone after a failed inspection, the change that sat in an approval queue. Each of those is a loss that can be counted, priced and reduced.

The goal is one ranked list of losses, in dollars, covering both what the plants lose and what the projects lose.

note:
- Source: `docs/fsd/14-project-as-equipment.md` (The thesis); `README.md` core idea.

---

## What That Means for You

**The idea changes what gets recorded, not how much you have to type.**

- Losses are meant to be captured as a by-product of work you already do: questions to the designer, submittals, work packages, inspections. Nobody keeps a separate loss log.
- When a project's business case promises savings, those promises are written down with how they will be measured, so they can be checked after startup.
- What a plant learns about a kind of equipment (what failed, what was hard to clean or change over) is kept by equipment type, so the next project of that type sees it.
- For a firm delivering projects, every day lost to waiting for information or approval, and every piece of rework, comes out of its margin. The design for that side is proposed, not built.

note:
- Source: `docs/fsd/14-project-as-equipment.md` (How pro_manage implements version 1); `docs/fsd/03-domain-model.md` (BusinessCasePromise, MPInformation); `docs/fsd/17-contractor-delivery-mode.md` (Why a contractor mode).

---

<!-- .slide: id="u3--getting-capital-approved" -->

# U3 · Getting Capital Approved

**Nav**: [← U2](#u2--project-as-equipment) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [U4 →](#u4--your-role)

What happens to a request for capital, from the draft to the budget appearing in the ERP.

note:
- Source: `docs/fsd/08-approvals-and-workflows.md`.

---

## From Draft to Budget

**A capital request (CAR) moves through guidance, approvals and signing, and ends as a released budget.**

```mermaid
flowchart TD
  D["Project owner drafts the CAR"] --> G["Guidance cards appear: policy and lessons from earlier projects"]
  G --> S["Owner submits"]
  S --> A["Approvers decide in turn, each with a deadline"]
  A --> E["Large requests: every approver signs electronically"]
  E --> B["Budget released in the ERP"]
```

- **Before you submit**, pro_manage checks the basics: the estimate is the right class for the kind of request, and every promised benefit says how it will be measured.
- **Guidance cards** show what the company's policy and past projects say about this kind of request. You can dismiss a card, with a reason; that reason is recorded.
- **Who approves** depends on the amount and on your company's thresholds: always the project owner first, then Finance, and above set amounts the VP Finance, the CFO and the CEO.

note:
- Source: `docs/fsd/08-approvals-and-workflows.md`; `docs/fsd/06-mdemg-integration.md` (guidance); the starter policy thresholds loaded by the seed.

---

## Deadlines, Signatures and the Budget

**Every approval stage has a deadline, and every decision leaves a permanent record.**

- Approvers are reminded as their deadline nears, the project owner is told when a stage is overdue, and a request that sits too long expires.
- Above a set amount (by default $1,000,000), every approver signs one electronic document; the signed copy is kept with the request.
- When the last approval lands, the budget is released in the ERP automatically, once.
- Every step, every decision and every signature is written to an audit log that cannot be edited afterwards.

note:
- Source: `docs/fsd/08-approvals-and-workflows.md` (service levels, e-signature); `README.md` Status (slices 6, 7, 9); `car.esign.required_above` starter value.

---

<!-- .slide: id="u4--your-role" -->

# U4 · Your Role and What You See

**Nav**: [← U3](#u3--getting-capital-approved) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [U5 →](#u5--other-systems)

The roles, signing in, why some sections are hidden, and the screens.

note:
- Source: `docs/fsd/02-personas-and-use-cases.md`; `docs/fsd/04-access-control-and-identity.md`.

---

## Roles

**The design names eighteen roles; these are the ones most people meet first.**

| Role | What you do in pro_manage |
|---|---|
| Project Owner | own the project end to end: draft the CAR, invite the team, decide who sees what, approve stage 1 |
| Finance Approver, VP Finance, CFO, CEO | decide your stage of the approval chain before its deadline |
| Project Teammate (Editor or Viewer) | edit or read the parts of the project you were given |
| Engineering, construction or consulting contributor (EPCM, contractor, consultant) | work on your own packages under your contract |
| Site Operations and Maintenance reps | bring plant experience into design, and inherit what gets built |
| Portfolio Executive | read across projects and approve the largest requests |
| Platform Admin | manage sites and approver groups; cannot read a project without being on it |

note:
- Source: `docs/fsd/02-personas-and-use-cases.md` (Primary, Platform and External roles).

---

## Signing In and What You Can See

**You sign in with your company account, and each part of a project shows only if you are allowed to see it.**

- There is no separate pro_manage password: you use the same company sign-in as your other work systems.
- A project is split into sections (overview, team, budget, schedule, scope, risk, documents, approvals, audit and more). The project owner sees all of them; everyone else sees the sections their role and the owner's grants allow. A section you may not see is simply not on the page.
- While you have an approval waiting, you can read what you need to decide it; that access ends when the chain closes.

note:
- Source: `docs/fsd/04-access-control-and-identity.md`; `README.md` Status (slices 4b, 5).

---

## The Screens

| Screen | What it is for |
|---|---|
| Projects | every project you can see |
| Project page | the overview, your access per section, the budget from the ERP beside the authorized total, the CARs, the promised benefits, the team, the audit trail |
| New CAR | the request: kind, amount, business case, estimate |
| Approval screen | the request, the guidance cards, the approval chain with each deadline, the decision panel, the signature, the budget reference |
| Inbox | every approval waiting on you, with its deadline; a row clears when you decide |

A notification always opens the approval screen itself, because that is where the decision and its evidence live. Pages refresh by themselves when something changes.

note:
- Source: `apps/pm-frontend/app` routes (`/projects`, `/projects/[id]`, `/projects/[id]/cars/new`, `/cars/[id]`, `/inbox`); `README.md` Status (slices 8, 11).

---

<!-- .slide: id="u5--other-systems" -->

# U5 · Your Other Systems

**Nav**: [← U4](#u4--your-role) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [U6 →](#u6--what-exists-today)

What pro_manage connects to, and what stays where it is.

note:
- Source: `docs/fsd/10-integrations.md`.

---

## What Stays Where

**pro_manage connects to the systems your company already runs; it does not replace them.**

- **The ERP** keeps the money records when it has a capital-projects module; pro_manage shows a mirror of them and adds approvals and governance. The one thing pro_manage writes back is the budget release for each approved request.
- **The maintenance system and plant data systems** stay where they are; pro_manage is designed to read their losses and failure history and hand finished equipment back to them.
- **Sign-in, e-signature and email** use the company's own services.

note:
- Source: `README.md` (Works with the systems the company already runs); `docs/fsd/10-integrations.md`.

---

<!-- .slide: id="u6--what-exists-today" -->

# U6 · What Exists Today

**Nav**: [← U5](#u5--other-systems) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork) · [U7 →](#u7--where-to-go-next)

What you can rely on now, and what is coming.

note:
- Source: `README.md` Status; `docs/fsd/roadmap.md`.

---

## What Exists Today · Honest

| You might expect | Today |
|---|---|
| to run a real project in it | not yet: everything works end to end against test systems; the real ERP and e-signature connections come next |
| capital requests with guidance, approvals, deadlines, signatures and the budget release | built, on test systems |
| loss tracking on projects, design reviews, turnover packages, checking benefits after startup | designed, not built |
| dashboards, risk, schedule, documents and procurement | planned for the next phase |
| delegating approvals while away | not built yet |
| to run your own projects as an engineering, construction or consulting firm, a small-firm installation, and AI agents doing routine work | proposed in the design, not decided or built |

**Next**: where to read further.

note:
- Source: `README.md` Status; `docs/backlog.md` B-15; `docs/fsd/roadmap.md`; `docs/fsd/17-contractor-delivery-mode.md` to `docs/fsd/20-models-drawings-and-gis.md` (proposed).

---

<!-- .slide: id="u7--where-to-go-next" -->

# U7 · Where to Go Next

**Nav**: [← U6](#u6--what-exists-today) · [⇤ TOC](#table-of-contents) · [⇅ Landing fork](#landing-fork)

| To find… | Document |
|---|---|
| the whole design, starting with what pro_manage is | `docs/fsd/README.md` |
| the idea of the project as equipment | `docs/fsd/14-project-as-equipment.md` |
| the roles and how each one works | `docs/fsd/02-personas-and-use-cases.md` |
| how approvals work in detail | `docs/fsd/08-approvals-and-workflows.md` |
| what is planned and when | `docs/fsd/roadmap.md` |

End of the path. **[Return to the landing fork ↑](#landing-fork)** · **[Start the Software Dev path ↑](#f1--opening)**

note:
- The end-user path is complete by design: nothing above sends the reader into the dev path.
