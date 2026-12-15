# Open Planner Studio review: what pro_manage could reuse

**Repository:** https://github.com/OpenAEC-Foundation/open-planner-studio (reviewed at `9506b32`, 2026-12-14, version 2026.50.1)
**License:** LGPL-3.0-or-later (`LICENSE` plus `LICENSE.GPL`). The `.mpp` reader derives from MPXJ (LGPL-2.1).
**Status:** Research note. Nothing here is a decision; candidate adoptions are listed as proposed open items at the end.

## License consequence

LGPL lets pro_manage **use** Open Planner Studio (OPS) as a library or a separate service without pro_manage becoming LGPL, on two conditions: changes to OPS itself are published under LGPL, and users can replace the OPS part with their own build. In practice:

- **Run it as a separate container** (its headless server) and call it over HTTP. Cleanest; no linking question at all.
- **Use the headless npm package** (`@openaec/open-planner-core`) from a Node process, unmodified, as its own dependency. Fine.
- **Do not paste OPS source files into pro_manage's MIT code.** Any fixes we need go upstream or into a published fork.

## What OPS is

An open-source construction scheduler built for the trade: Critical Path Method with total, free, and negative float, all four relation types with lags, all eight constraint types, hammocks, calendars with trade holidays, resource levelling, baselines, progress against a status date, and eleven PDF report types including a **DCMA 14-point schedule-health check**. It reads MS Project (`.mpp` 2010 to 2021, MSPDI XML) and Primavera P6 (`.xer`, P6 XML) and saves in **IFC 4.3** as its native format. It ships as a browser app, a Tauri desktop app, a Docker image, a **headless calculation package and HTTP server**, and a local **MCP server** with 41 `planner_*` tools and read-only and pause switches. The test base is serious: 573 hand-worked CPM cases, a 216-file `.mpp` fidelity baseline, and nine P6-calculated `.xer` references.

| Layer | OPS | pro_manage |
|---|---|---|
| Core | TypeScript scheduling engine, zustand vanilla stores, no DOM in the headless build | Go `pm-core`, Python `pm-sidecar` |
| UI | React, Vite, Tailwind, Tauri for desktop | Next.js 16, React 19 |
| Exchange | IFC 4.3 native; MPP, XER, MSPDI, P6 XML, CSV adapters | `Schedulei_P6`, `Schedulei_MSP`, `Schedulei_SS` planned (`§10`) |

Of the four repositories reviewed, this one lines up most directly with a gap pro_manage has already named.

## Domain fit

`§01` says pro_manage is **not** a schedule-tool replacement: P6, MS Project, and Smartsheet stay the source, and pro_manage imports them. `§10` Schedulei plans exactly the readers OPS has (XER, MSP XML, with `.mpp` called hard), and leaves the round-trip question open. `§17` contractor mode adds small firms that often have no P6 licence and schedule in Excel or MS Project. OPS fills both ends: a tested reader and calculator for the files the big clients send, and a free scheduler for the small firms that have none.

## Candidates for reuse or adaptation

Ranked by value to pro_manage.

### 1. Schedule import and CPM as a sidecar service (use as is, high value)

Run the OPS headless server (`headless/server`, `/v1/schedule`, OpenAPI spec included) as its own container, `pm-schedule`, beside pm-sidecar. pro_manage sends a schedule file and gets back tasks with early and late dates, total float, critical flags, the critical path, and warnings.

- **pro_manage mapping:** `§10` Schedulei. The connectors `Schedulei_P6` and `Schedulei_MSP` become thin Go modules on the `§15` SDK that hand the file to `pm-schedule` and map the JSON summary to `Milestone`, activities, and `WorkPackage`. The original file stays attached as `§10` requires.
- **Gap to close:** today the headless package opens **IFC only**. The XER, MPP, and MSPDI readers live in the app (`src/services/xer`, `mpp`, `msproject`). Either (a) ask upstream to expose `openXer` / `openMpp` / `openMspdi` in the headless API, which fits their published "ecosystem readiness" work, or (b) maintain a small public LGPL fork that adds them. Option (a) is preferred.
- **Why not write our own readers:** `.mpp` is a binary format that `§10` already flags as needing an unofficial library; OPS has one with a 216-file fidelity gate. Rebuilding that in Go is months of work.
- **Effort:** medium (container, two connectors, mapping templates, UDTS specs with recorded fixtures per OI-65).

### 2. Schedule-health metrics (use as is or adapt, high value)

The DCMA 14-point check (`src/engine/reports/dcmaAssessment.ts`), near-critical paths, and float paths are exactly the leading indicators a project owner wants when a contractor submits a schedule.

- **pro_manage mapping:** `§07` metrics (schedule family) and `§14` project-as-equipment: a schedule with open ends, hard constraints, and negative float is a predictor of "waiting" losses. Each DCMA check becomes a `MetricDefinition`; readings come from `pm-schedule` on every import. `§17` contractor mode can run the same check on its own schedule before it goes to the client.
- **Effort:** small once item 1 exists.

### 3. IFC 4.3 as the schedule exchange format (design, medium value)

OPS writes the schedule as IFC 4.3 (`IfcWorkSchedule`, `IfcTask`, `IfcRelSequence`), and can keep a building model in the same file byte for byte (`openIfcBytes`, foreign-content route).

- **pro_manage mapping:** `§20` BIMi picks IFC as the model exchange format. If schedules also arrive as IFC, a task can be linked to model elements (`IfcRelAssignsToProduct`), which is 4D scheduling without a vendor. Worth recording as a direction in `§20`, not a year-one build.

### 4. MCP server with safety switches (pattern, medium value)

41 tools over the open schedule, with **pause**, **read-only mode**, automatic backups before writes, and an activity log, all visible to the user on an AI tab. Off by default.

- **pro_manage mapping:** `§18` agent actors. The switches map well: pause equals P18-05 suspension by `agent_controller`; read-only equals the draft-only floor; backups before writes equal the audit trail; the activity log equals agent run records. A pro_manage planner agent could use the OPS MCP tools against a draft copy of a schedule, never the system of record.

### 5. Calculation profiles (design, low value)

OPS calculates with P6, MS Project, or OPS conventions per project, because the two commercial tools disagree in edge cases. When pro_manage recomputes float for an imported schedule, it should use the profile of the source tool so its numbers match what the scheduler sees. Record the source tool on the imported schedule.

### 6. Progress through a spreadsheet (pattern, low value)

Export a progress sheet (`.xlsx`), fill it on site, read it back. Matches `§07` spreadsheet import and `§09` field flows for crews without app access.

## Not worth taking

- The React UI: pro_manage shows schedules read-mostly (see the Kaneo review for a lighter Gantt); a full scheduler UI is out of scope by `§01`.
- Tauri desktop packaging.

## Risks

- Young project with a fast release cadence (version 2026.50.x). Pin a version and run our own UDTS fixtures against it on upgrade.
- Much of the internal documentation is in Dutch.
- A single foundation maintains it; if upstream stalls, the LGPL fork path still works.

## Proposed open items

| Proposed | Question | Suggested default | Sections |
|---|---|---|---|
| R-P1 | Run OPS headless as a `pm-schedule` container behind `Schedulei_P6` and `Schedulei_MSP` | Yes; pin a version | §05, §10, §15 |
| R-P2 | Ask upstream to expose XER, MPP, and MSPDI readers in the headless API | Yes, before building our own readers | §10 |
| R-P3 | Add DCMA 14-point checks as schedule-family metrics | Yes, after R-P1 | §07, §14, §17 |
| R-P4 | Record IFC 4.3 schedules linked to model elements as the 4D direction | Note in `§20`, no year-one build | §20 |
| R-P5 | Answer the Schedulei round-trip question: import only, with OPS export to MSPDI or P6 XML for hand-back | Import only in year one | §10 |
