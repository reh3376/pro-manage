# Roadmap: Contractor Delivery, Agent Actors, and Models

Status: **Proposed, not ratified** · Last updated: 2026-12-15

Companion to the [main roadmap](./roadmap.md). It sequences the work in [`§17`](./17-contractor-delivery-mode.md) (contractor delivery mode), [`§18`](./18-agent-actors.md) (agent actors), [`§19`](./19-small-firm-installation.md) (small-firm installation), and [`§20`](./20-models-drawings-and-gis.md) (models, drawings, and GIS) for a first pilot at a design-build firm of about 30 staff. It follows the main roadmap's rules: spine before layers, layers pulled by a real need, one slice per PR, UxTS specs with the code they govern.

## Where this starts from

The owner-side spine is largely in place (identity and SSO, membership and section ACL, policy variables, the staged CAR with SLA and nudges, audit chain, MDEMG adapter, ERP mirror against the stub, notifications, the first screens). The EPCM delivery objects (`Contract`, `WorkPackage`, `RFI`, `Submittal`, `ChangeOrder`, ITPs, deviations, project losses) and engineering document control are **Phase 2 layers that are not built yet**. A contractor pilot is the real need that pulls them; this roadmap is mostly the order in which to build them, from the contractor's side, with agents attached.

## How the pilot runs (outside the codebase)

The pilot firm's engagement has three stages, and the software work is placed to match them:

1. **Measure (about five weeks).** Map how RFIs, submittals, reports, and closeout run today; baseline the hours; score candidate workflows on hours saved, measurability, risk, data availability, and reuse; a go or no-go gate with a payback bar. No product work depends on this stage, but its baseline is what the pilot is measured against.
2. **Gate.** Only workflows that clear the payback bar are built.
3. **90-day pilot.** Agents start against the firm's **existing** mail, file store, and project tool through read-only connections; every output is a draft a person sends. pro_manage provides the agent control plane from day one and becomes the record for the paperwork only where the firm has no project tool, or after the pilot proves it.

That third point is the key sequencing choice: **the agent control plane (`§18`) comes before the contractor domain (`§17`)**, because agents can deliver value against existing tools while the domain is built, and because the firm's IT will not accept agents without identities, grants, audit, and an off switch.

## Slices

Each row is one PR-sized slice with its specs. "Pulled by" names the need that justifies it.

### Stage C0: Control plane and deployment (before the pilot starts)

| Slice | Delivers | Specs | Pulled by |
|---|---|---|---|
| C0-1 | Small-firm compose overlay; Entra ID config for `IdPi_OIDC`; backup and restore runbook with a first restore test (`§19`) | UOTS for backup manifests; manifest pins | The pilot needs a host |
| C0-2 | `AgentIdentity`, `AgentActionGrant`, kill switch in pm-core, `agent_controller` role, agent principal through IdPi client credentials, hard-prohibition deny list, audit fields (`§18`) | USTS (merge-blocking) for every prohibition and the kill switch; UATS for admin endpoints; inventory `agent_actions_inventory.json` | IT's condition for any agent on the network |
| C0-3 | `pm-agents` service skeleton (Python, uv, ruff); model gateway with the route table and data-class check; `AgentRun` and `AgentDraft`; draft review in the workflow inbox | UATS for draft review; ULTS scaffold for prompts | First agent |
| C0-4 | `Doci_SP` read-only and `Commsi_M365` with the inbound-read tier, stub first | UDTS per RPC | Agents read the firm's files and project mailbox |

### Stage C1: First agents on existing tools (pilot weeks 1 to 6)

| Slice | Delivers | Pulled by |
|---|---|---|
| C1-1 | `minutes.draft` agent: notes or transcript in, minutes and action items out as a draft; `Meeting` and `ActionItem` entities | Week-one quick win; lowest risk |
| C1-2 | `submittal.precheck` and `submittal.log`, against submittals arriving by mail or in the project tool; `SpecSection` entity and spec-section import from the project manual | Gate-approved workflow (assumed top scorer) |
| C1-3 | `rfi.draft` and `rfi.log_inbound`; RFI direction fields | Gate-approved workflow |
| C1-4 | Agent metrics: acceptance, edit distance, review time, refusals; a pilot dashboard comparing to the baseline | The pilot is judged on these numbers |

If the firm runs Procore or Autodesk Construction Cloud, insert **`CPMi` contract, stub, and first backend (read-only)** before C1-2. If it runs spreadsheets and email, C1-2 and C1-3 write their logs into pro_manage, which pulls the next stage forward.

### Stage C2: Contractor mode foundations (ECS-0 and ECS-1, pilot weeks 4 to 12)

| Slice | Delivers | Pulled by |
|---|---|---|
| C2-1 | `Project.delivery_mode`, contractor templates and lifecycle gates (award, design release, substantial and final completion); CAR off by policy scope | The pilot project needs a home in pro_manage |
| C2-2 | `Contract.direction`, prime and subcontracts, `party_kind` on contributors with default grants | Client and subs see their part |
| C2-3 | Document register, revisions, transmittals (the Phase 2 document-control layer), with contractor document types | Submittals and RFIs reference drawings and spec sections |
| C2-4 | RFI, submittal, and change-order workflows with SLA policy variables, ball in court, cycle-time metrics, and `waiting_*` project losses; `PotentialChangeOrder` | The paperwork board; losses priced |
| C2-5 | `DailyReport` (or the `CPMi` mirror of the project tool's dailies) with delay categories feeding project losses | Evidence base for the weekly report |
| C2-6 | `report.owner_progress.compile` agent and the `OwnerProgressReport` template and review step | Gate-approved workflow (assumed) |

### Stage C3: Commercial and closeout (ECS-2, after the pilot readout)

| Slice | Delivers | Pulled by |
|---|---|---|
| C3-1 | `ERPi` construction-accounting backend at the `financials` tier (actuals, commitments, billed-to-date) | Billing position on the job overview |
| C3-2 | `ScheduleOfValues`, `PayApplication` drafting from progress; invoice stays in accounting | Monthly billing effort |
| C3-3 | Contractor closeout package template from `SpecSection.closeout_requirements`; `closeout.collect` agent; `WarrantyItem` | First pilot project nearing substantial completion |
| C3-4 | Client view dashboard through the external-share path | Client asks for live status |

### Stage C4: Models and coordination (ECS-3 with BIM-0 to BIM-2, pulled)

BIM-0 and BIM-1 (`§20`) when a pilot project's RFIs or packages are easier to resolve with the model open; BIM-2 when readiness or coordination needs element links; BIM-3 (GIS) when site or civil scope drives it; BIM-4 (`BIMi_APS`) only if the firm's models live in Autodesk's cloud.

### Later (ECS-4 and beyond)

Portfolio views across a firm's jobs; field mobile flows (online first); more `CPMi` and `ERPi` backends per demand.

## Dependency graph

```
Small-firm installation (C0-1)
        │
Agent control plane (C0-2) ──▶ pm-agents + gateway (C0-3) ──▶ Doci / Commsi inbound (C0-4)
        │                                                          │
        │                                   first agents on existing tools (C1-1 … C1-4)
        ▼                                                          │
Contractor mode (C2-1) ──▶ contracts + party kinds (C2-2) ──▶ document control (C2-3)
                                                                   │
                                        RFI / submittal / CO / PCO workflows (C2-4) ◀── CPMi (if needed)
                                                                   │
                                     dailies (C2-5) ──▶ owner progress report agent (C2-6)
                                                                   │
                     accounting ERPi (C3-1) ──▶ SOV + pay apps (C3-2)     closeout (C3-3)
                                                                   │
                                                 BIM-0 ──▶ BIM-1 ──▶ BIM-2 ──▶ BIM-3 (pulled)
```

## Recommendations on the open decisions

| Decision | Recommendation | Why | Where |
|---|---|---|---|
| IFC open path vs APS | IFC open path first; `BIMi_APS` only if the firm lives in Autodesk Construction Cloud | No vendor cloud to store or view; on-prem control; the contract supports adding APS later | `§20` P20-01 |
| New `Model` entity vs extend `DocumentRevision` | Extend `DocumentRevision` with a `ModelArtifact` child table | Readiness, transmittals, ACL, and turnover already work on revisions | `§20` P20-02 |
| GIS vs element extraction | Element extraction first; capture georeferencing from the first upload | Elements link models to RFIs and packages, which is the pilot's work; georef capture costs little and avoids re-upload | `§20` P20-03 |
| First pilot type: owner capital or contractor delivery | Contractor delivery | The pilot firm is a contractor; its paperwork is the measured value | `§17` |
| Hosted or local drafting models | Hosted by data class for `public` and `internal`, if IT agrees; MDEMG stays local | Draft quality and no GPU purchase for the pilot; the data boundary for restricted data is unchanged | `§18` P18-07, OI-67 |
| Own the RFI and submittal logs or mirror the project tool | Mirror if the firm runs Procore or ACC; own them if it runs spreadsheets and email | Do not ask a 30-person firm to change its system of record during a pilot | `§17` |

## Success criteria

- **Control plane:** an agent can be suspended by IT and is refused within seconds; every prohibited action is refused in CI (USTS); every agent action has an audit row naming the agent, the model, and the reviewer.
- **Pilot agents:** drafts accepted with light or no edits on at least the agreed share for each gate-approved workflow; hours returned measured against the baseline; no agent output left the firm without a person sending it.
- **Contractor mode:** one live project runs its RFI and submittal logs, weekly owner report, and minutes through pro_manage (or its mirror), with cycle times and `waiting_*` losses visible by ball in court.
- **No duplicate implementations:** one document control, one viewer, one ACL model, one audit chain across both delivery modes.

## Risks

| Risk | Probability | Impact | Mitigation |
|---|---|---|---|
| The firm's IT will not accept hosted models for any class | Medium | Medium | Local drafting models on a GPU or Apple Silicon host; narrow the pilot to `minutes.draft` and logging until hardware exists |
| The client contract forbids AI processing of its documents | Medium | High | Pick a pilot project whose client agrees in writing; data class `client_confidential` routes to local only |
| Prompt injection through a sub's or client's document | Medium | High | External-content rule, fixed tool permissions per run, draft tier for anything outbound, USTS cases with hostile fixtures |
| Building the domain and the agents at once overloads one developer | High | High | Control plane and agents on existing tools first (C0, C1); domain slices only as the pilot pulls them |
| The firm runs a project tool with a weak API | Medium | Medium | `CPMi` read-only first; file export polling as the fallback backend |
| Contractor mode leaks into owner-side behaviour | Low | Medium | Mode is a project attribute with templates and policy scopes; owner-side UATS and USTS stay green on every slice |

## Open items for this roadmap

- Which workflows clear the gate (the slice order in C1 and C2 assumes RFIs, submittals, the weekly owner report, and minutes).
- The pilot project, its client's consent, and its data class.
- The firm's project tool, accounting system, IdP, and hosting (see `§17`, `§19` open items).
- Who builds and who runs: the firm's IT as builder or as monitor and approver.
