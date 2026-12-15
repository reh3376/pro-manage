# Research notes

Reviews of outside projects and tools that pro_manage might borrow from or integrate with. Nothing here is ratified. A proposal moves into the FSD (`docs/fsd/`) and gets an OI number in [open-items.md](../fsd/open-items.md) only when the owner accepts it.

## Open-source project reviews (2026-12-15)

The question for each: **which parts could pro_manage reuse or adapt?** Not whether to replace pro_manage.

| Review | License | Best use for pro_manage | Top proposals |
|---|---|---|---|
| [Kaneo](./kaneo-review.md) | MIT | Code and patterns: Gantt timeline modules, capabilities endpoint, MCP tool shape, iCal feed | R-K1 to R-K4 |
| [OpenProject](./openproject-review.md) | GPL v3 | Designs only (no code): phases with gates, meetings with linked agenda and outcomes, LLM feature bindings, file-storage links, BCF | R-O1 to R-O6 |
| [Open Planner Studio](./open-planner-studio-review.md) | LGPL v3 | Run as a service: schedule import (XER, MPP, MSPDI) and CPM behind Schedulei; DCMA schedule-health metrics | R-P1 to R-P5 |
| [Open PDF Studio](./open-pdf-studio-review.md) | LGPL v3 (some crates MIT) | Companion markup tool beside the document register; hash-matched returns; revision compare | R-D1 to R-D5 |

### License rule of thumb

- **MIT** (Kaneo, two Open PDF Studio crates): code may be copied with its notice.
- **LGPL** (Open Planner Studio, Open PDF Studio): run unmodified as a separate service or dependency; changes to it go upstream or to a public fork; never paste its source into pro_manage.
- **GPL** (OpenProject): ideas only, written fresh, or talk to a running instance over its API.

### Suggested order

1. **Open Planner Studio as `pm-schedule`** (R-P1, R-P2, R-P3). Fills the `§10` Schedulei gap that already blocks schedule metrics, and is the largest saving.
2. **Hash-matched transmittals and the PDF hand-off** (R-D2, R-D1). Small, and lands with the `§17` paperwork slices.
3. **Meeting agenda and outcomes** (R-O1). Lands with C1-1 and is the base for the prep-book work below.
4. **Capabilities endpoint and model feature bindings** (R-K1, R-O3). Land with `§04` screens and `§18` C0-3.
5. **Read-only Gantt and iCal** (R-K2, R-K4). After schedules import.
6. **BCF and xeokit license** (R-O2, R-O6). Before the `§20` viewer slice.

## Integration designs

| Design | Roadmap |
|---|---|
| [Meeting prep books (prepdeck)](./meeting-prep-books-integration.md) | [roadmap-meeting-prep-books.md](../fsd/roadmap-meeting-prep-books.md) |
