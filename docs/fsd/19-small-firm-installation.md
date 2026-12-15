# 19: Small-Firm Installation Profile

**Status:** Proposed, not ratified · **Last updated:** 2026-12-15 · **Owner:** Roger Henley

`§05` and `§11` size pro_manage for a company of 100 to 500 users and 200 or more concurrent projects, across several VMs with standbys. A design-build firm of about 30 staff running 10 to 25 jobs needs the same software on far less infrastructure, run by an IT lead who may be one person or a managed provider. This section defines that profile. It changes sizing and operations, not the architecture: the same images, the same services, the same compose files with a different overlay.

---

## Proposed decisions (for ratification)

- **P19-01: Two hosts plus the MDEMG host.** An application host runs every pro_manage service and its data stores in compose; an agent host runs `pm-agents` and the model gateway on its own segment (`§18`); MDEMG runs on its own host as `§06` requires. A firm that does not run agents in the first phase starts with the application host and the MDEMG host only.
- **P19-02: No hot standbys.** Availability comes from backups with tested restores, not replicas. The targets below reflect that.
- **P19-03: Use the firm's existing identity and monitoring.** No Keycloak; `IdPi_OIDC` against the firm's IdP *(assumed: Microsoft Entra ID)*. Logs and alerts forward to the monitoring the firm already runs where there is one; a minimal Prometheus, Grafana, and Loki stack on the application host otherwise.
- **P19-04: On-premises or the firm's own cloud tenancy, never a shared host.** Single-company deployment stays the rule (`§01`). The firm owns the hosts, the data, and the backups. Records stay in open formats (Postgres, S3-compatible objects, PDF) so the firm can leave without losing data.
- **P19-05: Same gates.** UxTS gates, USTS, audit chain verification, and the deployment checks of `§06` (no hosted key on the MDEMG host, model verify) are not relaxed for a small install.

## Topology

```
Host: pm-app-01 (application)                Host: pm-mdemg-01 (as §06)
  pm-proxy (TLS, IdPi callbacks)               mdemg, mdemg-neo4j, mdemg-tsdb
  pm-core x 2                                  llama-server (loopback; local LLM)
  pm-sidecar x 1                               local embedding server
  pm-workers x 1
  pm-frontend x 1                            Host: pm-agents-01 (agent segment, §18)
  connectors (one container per instance)      pm-agents
  postgres + timescaledb                       model gateway
  redis                                        (egress only through the proxy)
  rustfs or minio (single node)
  prometheus, grafana, loki (if no existing stack)

Off-host: encrypted backups (object storage or NAS the firm controls)
```

**Indicative sizing** (confirm with a load test at 1.5 times the pilot's peak before go-live):

| Host | vCPU | Memory | Disk | Notes |
|---|---|---|---|---|
| `pm-app-01` | 8 | 32 GB | 500 GB SSD plus object store | 30 users, 25 active projects, documents mostly in SharePoint through Doci |
| `pm-mdemg-01` | Apple Silicon (Mac mini or Mac Studio class) | 32 GB unified minimum | 500 GB | `§06` shape 1; or a GPU VM per `§06` shape 2 |
| `pm-agents-01` | 4 | 16 GB | 200 GB | No GPU if drafting models are hosted (OI-67); a GPU host if local |

If the firm cannot host an MDEMG model host in the first phase, every action kind runs at Tier B (`§06` resilience rules) and Jiminy guidance is advisory only. This is the documented fallback from the roadmap risk register, not a new mode.

## Service levels (relaxed from `§11`)

| Target | Site-wide profile (`§11`) | Small-firm profile (proposed) |
|---|---|---|
| Availability | As `§11` | 99.5 percent in business hours; maintenance windows outside them |
| RPO | As `§11` | 1 hour (Postgres WAL archiving to the backup target every 15 minutes, base backup nightly) |
| RTO | As `§11` | 1 business day to a rebuilt host from backups |
| Restore test | As `§11` | Quarterly, scored, recorded |
| SLO latency | As `§11` | Same targets; the load is smaller, so they should hold with margin |

## Operations

- **Patching:** monthly image refresh from the release; OS patching on the firm's normal cycle.
- **Secrets:** a vault where the firm has one; otherwise the provider interface's file-backed mode with host-level encryption, rotated on the schedule IT sets (`§04`).
- **Access review:** quarterly, covering people, contributor accounts, and agent identities together (`§18`).
- **Who runs it:** the firm's IT lead holds `platform_admin` and `agent_controller`; the project lead (pro_manage's owner) holds `policy_owner` for the pilot. Upgrades are delivered as tagged releases with a runbook.

## Connector defaults for this profile

| Type | Default backend | Notes |
|---|---|---|
| IdPi | `IdPi_OIDC` (Entra ID) *(assumed)* | Exists |
| Doci | `Doci_SP` (SharePoint and OneDrive) *(assumed)* | First backend |
| Commsi | `Commsi_M365` (mail send; inbound read tier for a shared project mailbox) | `Commsi_SMTP` as a fallback |
| ERPi | Construction accounting at the `financials` tier *(to be chosen)* | pro_manage-led profile (`§03`) |
| CPMi | Only if the firm runs a construction project tool (`§17`) | Otherwise pro_manage owns the logs |
| Schedulei | MS Project XML or P6 XER import | Read-only |
| Sigi, HSEi, CMMSi, Metrici | Off | Not needed by a contractor-mode pilot |

## Compose overlay

A new overlay `deploy/compose/profiles/small-firm.yml` (to be written with the first contractor slice) sets replica counts, memory limits, single-node object storage, disables Keycloak and the stub MDEMG, and points `MDEMG_BASE_URL` at the MDEMG host. Manifest pin tests (roadmap Phase 4) cover it like any other manifest.

## Open items for Section 19

- Confirm where the firm hosts servers today (on-premises, its own cloud tenancy, or a managed provider) and whether there is spare capacity or a GPU on site.
- Confirm the firm's monitoring and backup tooling, so pro_manage forwards to it rather than adding a stack.
- Confirm whether IT will operate an Apple Silicon host for MDEMG or prefers a GPU VM (`§06`).
- Decide whether the small-firm overlay is maintained in this repository or in a per-firm deployment repository. Proposed: the overlay here, the firm's values (hostnames, connector config) in the firm's own repository.
