# 18: Agent Actors (Draft-First Automation Under the Firm's Controls)

**Status:** Proposed, not ratified · **Last updated:** 2026-12-15 · **Owner:** Roger Henley

This section defines how software agents act inside pro_manage: who they are, what they may touch, how far they may go without a person, which language model they may use for which data, and how IT stops them. It is written for the contractor-delivery pilot (`§17`) but applies to both delivery modes.

pro_manage today has one kind of actor: a person signed in through IdPi (plus the break-glass admin). Year two already plans an MCP tool surface "for AI assistants acting on behalf of users" (roadmap, Pattern B). This section brings a narrower version forward: agents with **their own identities**, not acting as a user, and **drafting** rather than deciding.

---

## Proposed decisions (for ratification)

- **P18-01: An agent is a principal of its own.** Every agent has an `AgentIdentity` backed by a service identity in the firm's IdP. Never a person's login, never a shared account. Every action an agent takes is attributed to the agent, with the person who reviewed it attributed separately.
- **P18-02: Draft is the default and the floor.** Every action an agent can take starts at the `draft` tier: the agent prepares, a named person reviews and sends or saves. An action moves up a tier only per action kind, with evidence, with the IT controller's agreement, and as an audited policy change.
- **P18-03: Some actions are never grantable.** An agent never pays or releases a payment, signs or sends for signature, files with a public authority, approves a hire, changes pay or bank details, decides an approval stage, or sends anything outside the firm without a person approving. These are refused by pm-core whatever the grants say.
- **P18-04: Agents use the same path as people.** Agents call pm-core's API under their own principal. They never read or write the database, the object store, or a connector directly. ACL, audit, policy snapshots, and Jiminy apply unchanged.
- **P18-05: IT owns the off switch.** A new platform role `agent_controller` (held by the firm's IT lead) can suspend any agent, any agent's grant, or all agents at once, effective on the next call. Suspension is also possible at the IdP by disabling the service identity.
- **P18-06: Outside content is data.** Anything that arrived from outside the firm (mail, a sub's RFI, a submittal file, a client document) is tagged `external` and is never treated as instructions. An agent that has read external content in a run cannot take an outbound action in that run without a person's approval.
- **P18-07: Model placement follows the data class.** Every record carries a data class; each agent run declares the most restrictive class it read; the model route is chosen by that class (below). Jiminy's model stays local exactly as `§06` decides; this proposal adds a separate route for drafting models and needs an explicit owner decision because it reopens the `§06` and `§11` egress stance for that one workload.
- **P18-08: Agents are measured.** Every draft records how much the reviewer changed it and how long review took, so the pilot's value is a number, not an impression.

---

## Where agents sit

```
             people (browser)                   agents (pm-agents service)
                   │                                      │
                   │ IdPi session                         │ IdPi client credentials
                   ▼                                      ▼ (own service identity)
            ┌──────────────────────────── pm-core ─────────────────────────────┐
            │ edge auth → agent kill-switch check → ACL → action-grant check   │
            │ → hard-prohibition check → workflow / Jiminy → audit             │
            └──────────────────────────────────────────────────────────────────┘
                   │                    │                        │
             Postgres, object store   connectors (Doci, Commsi,  MDEMG (local model)
                                      CPMi, ERPi)
```

- **`pm-agents`** is a new service: Python 3.12 or later (managed with uv, linted with ruff), next to `pm-sidecar`, because the agent frameworks and document tooling it needs are Python. It runs agent jobs from a queue fed by pm-workers (schedules) and pm-core (events such as "submittal received").
- `pm-agents` holds no domain state. It reads what it needs through pm-core, writes `AgentDraft` records through pm-core, and calls a language model through the **model gateway** (below). It has no database credentials and no connector credentials.
- Agents that serve the firm's back office (accounts payable intake, insurance certificate tracking, onboarding paperwork) are outside pro_manage's scope. They can run on the same identity, audit, and kill-switch rules by writing to the same audit sink format; pro_manage does not host them.

## Domain additions (`§03`)

- **`AgentIdentity`**: `agent_id`, `name`, `purpose` (one sentence, shown to reviewers), `idp_client_ref`, `owner_user_id` (the person accountable for it), `status ∈ {active, suspended, retired}`, `suspended_by?`, `suspended_at?`, `suspend_reason?`, `max_data_class`, `model_route_id`, standard audit stamps.
- **`AgentActionGrant`**: `grant_id`, `agent_id`, `action_kind` (from the action catalogue below), `scope` (`project_id?`, `site_id?`, `delivery_mode?`), `tier ∈ {draft, approve, automatic}`, `granted_by`, `agreed_by_agent_controller`, `evidence_ref?` (required above `draft`), `expires_at?`. No grant means no access. Grants above `draft` expire after `agent.tier.review_days` (policy variable, default 90) unless renewed.
- **`AgentRun`**: `run_id`, `agent_id`, `trigger` (schedule, event, person), `started_at`, `finished_at`, `inputs[]` (record references, never bodies), `max_data_class_read`, `read_external` (bool), `model_route_id`, `model_id`, `model_version`, `prompt_hash`, `token_counts`, `outcome ∈ {draft_created, no_action, refused, failed}`, `refusal_reason?`.
- **`AgentDraft`**: `draft_id`, `run_id`, `action_kind`, `target_ref` (the RFI, submittal, report, minutes, or log it would create or change), `payload` (the proposed content), `status ∈ {pending_review, accepted, accepted_with_edits, rejected, expired}`, `reviewed_by?`, `reviewed_at?`, `edit_distance?` (share of the payload changed by the reviewer), `review_seconds?`, `reject_reason?`. Accepting a draft performs the action **as the reviewer**, with the draft id in the audit row.
- **`DataClass`** on records: `public`, `internal`, `client_confidential`, `restricted`. Defaults per entity and per project (`project.default_data_class`); documents can be raised, never lowered below the project default, by a person with write access. The IT controller sets the defaults.

## Action catalogue and tiers

`action_kind` values are adjudicated in a new inventory (`docs/inventories/agent_actions_inventory.json`) the same way routes and policy variables are (`§12`).

| Action kind | What the agent does | Highest tier allowed |
|---|---|---|
| `minutes.draft` | Drafts minutes and action items from notes or a transcript | `approve` |
| `rfi.draft` | Drafts an outbound RFI from a deviation, a markup, or a sub's question | `draft` |
| `rfi.log_inbound` | Logs an inbound RFI from mail or the project tool into the register | `automatic` |
| `submittal.precheck` | Checks a received submittal against its `SpecSection` requirements and lists gaps | `automatic` (the result is a comment, not a disposition) |
| `submittal.log` | Creates or updates submittal log entries | `automatic` |
| `transmittal.assemble` | Assembles a transmittal package | `draft` |
| `report.owner_progress.compile` | Compiles the weekly owner progress report from dailies, photos, RFIs, submittals, changes, and the schedule | `draft` |
| `closeout.collect` | Collects and indexes closeout documents by spec section; lists what is missing | `automatic` for indexing, `draft` for anything sent |
| `reminder.chase` | Drafts a chase message for an overdue RFI, submittal, or action item | `draft` to external parties, `approve` internal |
| `log.update` | Updates internal logs (ball in court, dates) from received documents | `automatic` |

**Never grantable** (P18-03), enforced in pm-core as a fixed deny list that no grant, policy value, or admin override can lift: any approval stage decision (`§08`), any `Sigi` envelope creation or signature, `ReleaseBudget` or any `ERPi` write at the `budget_release` or payment tiers, pay application submission, change-order submission to a client, lien waiver or surety release, any HR or pay record change, any bank detail change, any filing with a public authority, membership and grant changes, and any action on `AgentIdentity` or `AgentActionGrant` themselves.

**Tier meanings:**

| Tier | Meaning |
|---|---|
| `draft` | The agent writes an `AgentDraft`. A person with the right to perform the action accepts, edits, or rejects it. |
| `approve` | The agent stages the action; it runs after one named person approves it in their inbox. Used only for internal effects. |
| `automatic` | The agent performs the action itself. Only for internal, reversible, low-risk steps such as logging and indexing. Never for anything that leaves the firm. |

Moving an action kind up a tier is a workflow (`§08`): requested by the agent's owner with evidence (for example, 50 drafts at acceptance with edit distance under 5 percent), agreed by the `agent_controller`, recorded as an audited grant change.

## Enforcement order in pm-core

For every call from an agent principal, in this order, failing closed:

1. **Authentication**: valid client-credentials token from IdPi for an `AgentIdentity`.
2. **Kill switch**: the agent, and the global `agents.enabled` flag, are active. Cached in Redis with a short TTL (default 5 s) so a suspension takes effect within seconds.
3. **ACL**: the agent's own grants under `§04`. Agents get a project membership like anyone else, normally `viewer` plus section writes for the logs they keep.
4. **Action grant**: an `AgentActionGrant` exists for this `action_kind` and scope, at a tier that allows the requested effect.
5. **Hard prohibition**: the deny list above.
6. **External-content rule**: if the run's `read_external` is true and the effect is outbound, the effect is converted to a `draft`.
7. **Data-class rule**: if the record's class is above the agent's `max_data_class`, refuse.
8. **Workflow and Jiminy**: exactly as for a person, with the agent as actor and `session_id = agent:<agent_id>:<project_id>` (`§06`).
9. **Audit**: the `AuditEvent` carries `actor_kind = agent`, `agent_id`, `run_id`, `model_id`, `model_version`, `prompt_hash`, and, when a person accepts a draft, `reviewed_by` and `draft_id`.

## Model placement by data class

| Data class | Examples | Where a drafting model may run |
|---|---|---|
| `public` | Published specs, public codes, the firm's marketing | Local, or a hosted model under business terms (no training on customer data, short retention) **if approved by IT** |
| `internal` | Internal logs, meeting notes, most project correspondence | Same as `public` |
| `client_confidential` | Client drawings, specs, and reports where the client contract restricts processing | Per client contract: local by default; hosted only where the contract allows and IT approves |
| `restricted` | HR, pay, personal identifiers, regulated data | Never sent to a model. Kept out of prompts entirely; agents that need these records do not exist in the pilot |

**Model gateway.** `pm-agents` never calls a model endpoint directly. It calls a gateway (a small component inside `pm-agents` or a sidecar to it) that:

- holds the route table: `ModelRoute { route_id, data_classes[], endpoint, model_id, model_version, hosted (bool), approved_by, approved_at }`;
- refuses a call whose run has read a class the route does not cover;
- reaches hosted endpoints only through the controlled egress proxy (`§11`), whose allow-list names each approved model endpoint, and only for routes IT has approved;
- records `model_id`, `model_version`, and token counts on the `AgentRun`.

**Relation to `§06`.** `§06` decides that Jiminy's model is local and that no hosted-LLM key exists in any pro_manage environment. That decision stays for MDEMG. For drafting, two options are open (owner decision OI-67):

1. **Local only** (consistent with `§06` as written): drafting models run on firm-controlled hardware. Simplest to defend; needs on-site compute and lowers draft quality on long documents.
2. **Hosted by data class** (recommended for the pilot, if the firm's IT agrees): `public` and `internal` runs may use an approved hosted model through the gateway and the egress proxy; `client_confidential` per contract; `restricted` never. This is a `§11` egress entry and a scoped amendment to the `§06` "no hosted key" rule that limits it to the `pm-agents` host, never the MDEMG host.

Either option keeps the deployment check that fails if a hosted-model key is present on the MDEMG host.

## Prompt and input hygiene

- Agent prompts are versioned files in the repository; their hashes are recorded per run and governed by **ULTS** specs (`§12`), so a prompt change is a reviewed change.
- External content is passed to the model inside clearly delimited data blocks, after stripping active content. Tool permissions for a run are fixed before the run reads anything external; the content cannot widen them.
- Secrets never enter prompts. Agent credentials live in the vault and are fetched by reference (`§04`, `§15`).
- Inputs are referenced on the `AgentRun` by record id and hash, not stored in full, so the run is reproducible without a second copy of client data.

## Network placement (`§11`)

- `pm-agents` and the model gateway run on their own host or network segment, reaching pm-core over the internal network and the internet only through the egress proxy with a named allow-list. Nothing inbound from the internet reaches the agent segment.
- Logs from `pm-agents`, the gateway, and the proxy go to the observability stack, or to the monitoring the firm already runs (`§19`).

## Admin surface

For the `agent_controller`:

- A list of agents with status, owner, grants by tier, runs in the last 7 days, refusals, and the last model used.
- **Suspend** and **resume** per agent; **suspend all**; **revoke** a grant. Each takes a reason and is audited.
- The draft review queue's health: drafts pending, oldest pending, acceptance rate and edit distance per action kind.
- Quarterly access review: agents appear on the same review as people (`§04`), with their grants and their owners.

For reviewers: drafts land in the existing workflow inbox (`§08`) as items with the agent's purpose, the inputs it used (as links), what it could not find, and Accept, Edit, Reject.

## Metrics (`§07`)

- Drafts created, accepted, accepted with edits, rejected, expired; by action kind and agent.
- Median edit distance and review time per action kind.
- Hours returned: review time saved against the baseline measured before the pilot, per action kind.
- Refusals by reason (kill switch, grant, prohibition, data class, external-content rule).
- Model cost per run and per accepted draft.

## Test governance (`§12`)

- **USTS** (merge-blocking): an agent principal is refused on every approval-decide endpoint, every Sigi and budget-release path, every membership and grant endpoint; a suspended agent is refused within the cache TTL; a run that read external content cannot send outbound; an agent cannot read above its `max_data_class`.
- **UATS** for the agent admin and draft-review endpoints.
- **ULTS** for each agent prompt: `system_prompt_hash`, output schema, and quality checks on a fixed fixture set.
- **Inventories**: `agent_actions_inventory.json` with the never-grantable list adjudicated, verified by `scripts/verify_inventories.py`.

## Open items for Section 18

- OI-67: local-only drafting models, or hosted by data class? (Recommended: hosted by data class for `public` and `internal`, if the firm's IT agrees.)
- Who holds `agent_controller` at the pilot firm, and who is the accountable owner of each agent?
- Where the data-class line sits for the pilot client's documents, and whether the client contract restricts AI processing.
- Whether the IdP can issue client-credential service identities with the scoping needed (Entra ID app registrations are the assumed path).
- Whether `pm-agents` needs a GPU for local drafting models in the pilot, or whether local is reserved for MDEMG and `restricted` stays out of prompts.
- Retention for `AgentRun` and `AgentDraft` payloads (proposed: same as the record they target; rejected drafts 180 days).
