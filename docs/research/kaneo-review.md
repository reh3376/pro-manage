# Kaneo review: what pro_manage could reuse

**Repository:** https://github.com/usekaneo/kaneo (reviewed at `227bb5a`, 2026-12-13)
**License:** MIT (root and every package). Compatible with pro_manage's MIT license; copied code keeps its copyright notice.
**Status:** Research note. Nothing here is a decision; candidate adoptions are listed as proposed open items at the end.

## What Kaneo is

A self-hosted, lightweight task tracker: workspaces, projects, tasks with Board, List, Calendar, and Gantt views, comments, time entries, custom fields, labels, task relations, notifications, and integrations with GitHub, Gitea, GitLab, Slack, Mattermost, Discord, and Telegram. It ships a REST API with OpenAPI, a CLI, an MCP server, importers from five other tools, and a plugin SDK.

| Layer | Kaneo | pro_manage |
|---|---|---|
| Backend | TypeScript on Node, Hono, Drizzle ORM, better-auth, Postgres | Go `pm-core` (pgx, sqlc, goose), Python `pm-sidecar` |
| Frontend | React 19 SPA on Vite, TanStack Router and Query, Tailwind 4, Tiptap, dnd-kit, zustand | Next.js 16, React 19, TypeScript (few dependencies so far) |
| Auth | better-auth sessions, OIDC back-channel logout | IdPi (OIDC), Keycloak in dev |
| Packaging | pnpm monorepo, Docker, Helm chart | Monorepo, compose, Kubernetes-ready (`§05`) |

The backend is not reusable as code: pro_manage's backend is Go and the domain is different. The frontend shares React 19 and TypeScript, so UI components and pure logic modules port with modest work. The bigger value is in patterns.

## Domain fit

Kaneo models generic tasks. pro_manage models capital projects: CARs, stage gates, work packages, RFIs, submittals, losses, and turnover. Kaneo has no approvals, no stage gates, no budgets, no audit chain, and no policy variables. It is a reference for the **day-to-day work surface** around those objects, not for the objects themselves.

## Candidates for reuse or adaptation

Ranked by value to pro_manage.

### 1. MCP tool surface and its OAuth flow (pattern, high value)

`packages/mcp` and `apps/api/src/mcp` expose about 40 tools (`list_tasks`, `create_task`, `move_task`, `create_task_relation`, `create_time_entry`, `set_task_custom_field_value`, and so on) over MCP, with an OAuth consent screen and a device flow for the CLI. The tool set is a thin, typed layer over the public REST API, so every tool call goes through the same permission checks as a person.

- **pro_manage mapping:** `§18` agent actors (P18-04 "agents use the same path as people") and the year-two MCP tool surface in `§06` and `roadmap.md`. Kaneo shows a working shape: one tool per REST operation, tool schemas generated from the same zod or OpenAPI definitions as the API, and token scopes checked server-side.
- **How to adapt:** generate pro_manage MCP tools from pm-core's REST OpenAPI rather than hand-writing them. Keep the `§18` rules on top: an agent principal per tool session, draft-tier actions only by default, never-grantable actions absent from the tool list entirely.
- **Effort:** design reuse only; the implementation would be Go (or a small TS gateway over the REST API).

### 2. Capability bundles shared by UI and API (pattern, high value)

`packages/permissions/src/capabilities.ts` defines named bundles (`manageProjects`, `assignTasks`, `inviteUsers`) as maps of resource to actions. The API answers `GET /workspace/{id}/capabilities` with every bundle evaluated by the same rules it enforces, so the UI never guesses what a user can do.

- **pro_manage mapping:** `§04` access control. pro_manage enforces ACL in pm-core; the frontend needs the same answer to hide or disable actions. A single `GET /projects/{id}/capabilities` evaluated by the real ACL engine avoids drift between the screens and the API, and covers `§17` party kinds (client, subcontractor, supplier) and `§18` agent grants with one call.
- **Effort:** small. New REST route, inventory entry in `routes_inventory.json`, UATS spec.

### 3. Gantt view as a self-contained React module (code, medium value)

`plugins/gantt/src/web` is about 2,200 lines of React and pure TypeScript with tests: timeline math (`timeline.ts`, `bar-layout.ts`, `bar-grid-columns.ts`), drag-to-reschedule (`drag-range.ts`), period navigation, and a mobile check. It depends only on React, date-fns, and Tailwind.

- **pro_manage mapping:** `§09` dashboards and field views, `§10` Schedulei (imported milestones and work packages need a visual), `§17` weekly owner progress report. `§01` says pro_manage is not a schedule-tool replacement; a read-mostly Gantt of milestones and work packages fits that line.
- **Limits:** no dependency arrows, no critical path, no baselines. Those would have to come from elsewhere (see the Open Planner Studio review).
- **How to adapt:** lift the pure modules (`timeline`, `bar-layout`, `drag-range`, `schedule-tasks`) into `apps/pm-frontend` with their tests and attribution, and rewrite the view components against pro_manage's design tokens. Drag-to-reschedule should stay off for imported schedules (the source tool stays the system of record).
- **Effort:** medium.

### 4. Importers with one normalized shape (pattern, medium value)

`packages/importers` converts Jira, Linear, Plane, Planka, Trello, and Kaneo exports into one `ImportedTask` / `ImportedColumn` / `ImportedLabel` / `ImportedComment` shape, with stable keys so a re-import updates instead of duplicating.

- **pro_manage mapping:** `§16` bulk-import tool and `§17` onboarding of a small firm whose punch lists and RFI logs live in Trello, Planner, or spreadsheets. The normalized intermediate shape plus stable source keys is the same idea `§16` needs for idempotent waves.
- **Effort:** pattern only; pro_manage's importer runs in Go or the sidecar.

### 5. Calendar feed (iCal) per user and project (code or pattern, medium value)

`apps/api/src/calendar-feed` serves a token-protected `.ics` feed of due dates.

- **pro_manage mapping:** `§09` and `§17`: RFI and submittal due dates, inspection hold points, and approval deadlines appearing in Outlook without a calendar connector. Read-only, no write-back, so it stays inside `§11` security posture if the token is scoped and revocable.
- **Effort:** small. About 100 lines to port to Go.

### 6. Repository-event workflow rules (pattern, low value)

`workflow-rule` moves a task to a column when a branch is pushed or a PR merges. pro_manage's workflows are gate-driven and audited (`§08`), so automatic moves do not fit directly. The narrow idea worth keeping: a rule table that maps an external event to a *proposed* state change that a person confirms, which matches `§18` draft-first.

### 7. Notification channels (pattern, low value)

ntfy, Gotify, personal webhooks, and chat integrations behind one preference model. pro_manage routes notifications through Commsi (`§10`); Kaneo's per-user preference schema is a reasonable reference for the Commsi preference screen.

### 8. Plugin SDK (pattern, low value now)

A plugin is an npm package with a server entry (routes, events, per-workspace storage, scheduled jobs) and a web entry (project views, task panels, commands), turned on per workspace. pro_manage's extension point is the connector SDK (`§15`), which is gRPC and out of process. A UI-extension story is not on the roadmap; revisit if firms ask for custom views.

## Not worth taking

- The task, project, and workspace data model: too generic for pro_manage's domain.
- better-auth, Drizzle, Hono: wrong language for pm-core.
- Billing, cloud instance settings, and SaaS-specific code: pro_manage is single-company (`§01`).

## Proposed open items

| Proposed | Question | Suggested default | Sections |
|---|---|---|---|
| R-K1 | Add a capabilities endpoint that the frontend reads to gate actions | Yes, one per project, evaluated by the ACL engine | §04, §09 |
| R-K2 | Port Kaneo's Gantt timeline modules for a read-mostly milestone and work-package view | Yes, with attribution, after Schedulei import exists | §09, §10, §17 |
| R-K3 | Generate MCP tools from pm-core's OpenAPI, following Kaneo's one-tool-per-operation shape | Yes, when `§18` is ratified | §06, §18 |
| R-K4 | Offer a read-only iCal feed of due dates | Yes, token-scoped and revocable | §09, §11, §17 |
