# 20: Models, Drawings, and GIS (BIMi)

**Status:** Proposed, not ratified · **Last updated:** 2026-12-15 · **Owner:** Roger Henley

This section specifies curated, project-scoped storage of building and plant models and drawings, fast web previews, element data linked to the domain, and geographic context. It serves both delivery modes: owners preview what their EPCM is designing, and contractors (`§17`) coordinate RFIs, packages, and client reporting against the same model.

**It is off the contractor pilot's critical path.** The pilot's value is in the paperwork (`§17`, P17-07). Models are pulled in when a pilot project's packages, RFIs, or client reports need them, following the roadmap's "layers are pulled, never scheduled" rule.

---

## Proposed decisions (for ratification)

- **P20-01: Open path first.** IFC as the exchange format, converted on our own hosts, viewed in the browser with xeokit. No vendor cloud is needed to store or view a model. Autodesk Platform Services (APS) is an optional later module for native RVT and Autodesk Construction Cloud sync.
- **P20-02: A model is a `DocumentRevision`, with a derived-artifact table.** No new top-level `Model` aggregate. A model file is a register entry of `document_type = model` and its revisions follow the existing IFR, IFA, IFC, as-built statuses, transmittals, and readiness checks. Derived artifacts (preview, thumbnail, extracted elements) hang off the revision in a `ModelArtifact` table.
- **P20-03: Element data before GIS overlays, but capture georeferencing from the first upload.** The first slice records the coordinate reference system and map conversion so models can be placed later without re-uploading; full map overlays come after element linkage, unless a civil or site-heavy pilot pulls them forward.
- **P20-04: One connector contract.** External model sources are `BIMi_<CODE>` modules on the `§15` pattern (`HealthCheck`, `Capabilities`, UDTS specs, stub first).

### Why `DocumentRevision` and not a new `Model` entity

The roadmap draft left this open. The case for reuse:

- Work-package readiness already asks "are the required register entries current at IFC?" A model that is a register entry joins that check for free; a separate `Model` entity would need a parallel check.
- Transmittals, revision codes, supersession, and as-built turnover already exist and are what a document controller expects to use for models too.
- ACL, audit, and Doci mirroring already work on documents.

What a model needs beyond a document (previews, element tables, georeferencing) is derived data, which fits a child table without changing the aggregate. If a later need appears that a revision cannot carry (for example federated models made of many files with independent revision cycles), a `ModelSet` grouping can be added over revisions without migration of existing rows.

## Domain additions (`§03`)

- `DocumentRegister.document_type` gains `model` and `drawing_set`.
- **`ModelArtifact`**: `artifact_id`, `revision_id`, `kind ∈ {source, preview_xkt, thumbnail, elements_extract, tiles_3d}`, `object_key`, `sha256`, `generator` (tool and version), `status ∈ {pending, ready, failed}`, `error?`, `created_at`.
- **`ModelGeoref`** (one per revision, optional): `crs` (EPSG code), `map_conversion` (eastings, northings, orthogonal height, rotation, scale; from `IfcMapConversion` where present), `source ∈ {ifc, manual}`.
- **`ModelElement`** (BIM-2): `element_id`, `revision_id`, `ifc_guid`, `ifc_class`, `name`, `level?`, `system?`, `properties` (JSONB, indexed paths), `asset_id?`, `package_ids[]`. Links to `Asset`, `WorkPackage`, `HoldPoint`, `RFI`, and `ProjectLossEvent` are join rows so a model revision change does not break them; links are re-pointed by `ifc_guid` on the next revision and orphans go to the same drift queue the ERP mirror uses (`§03`).

Storage layout in the object store: `projects/{project_id}/models/{revision_id}/{kind}/...`. ACL follows the register entry.

## Pipeline

1. Upload (REST) or sync (`BIMi`) creates the revision and the `source` artifact; audit row written.
2. `pm-workers` queues conversion in `pm-sidecar` (Python): IfcOpenShell parses; the xeokit converter produces XKT; a thumbnail is rendered; georeferencing is read.
3. Artifacts are stored with their hash; the revision shows "preview ready" or the failure. The original is always kept.
4. (BIM-2) Element extraction writes `ModelElement` rows in batches.

Targets: a typical building model (under 200 MB IFC) previews in the browser within 10 seconds of opening once converted; conversion completes within 10 minutes. Large models use XKT compression and lazy loading.

## Frontend

A viewer component in `apps/pm-frontend` (Next.js, TypeScript) wrapping xeokit: model tree, properties, section planes, measurement, and "show elements linked to this RFI or package". Lazy loaded; no external calls. The same component is used in the client view (`§17`) through the external-share path.

## Connector contract: `BIMi`

`pm.connector.v1.BimiService`: `ListModels`, `GetMetadata`, `FetchRevision`, `SubscribeChanges` (polling fallback), optional `ExtractElements`. Capabilities: `ifc_only`, `native_rvt`, `georef`, `elements`. Backends in order of pull: `BIMi_STUB`, `BIMi_DOCI` (models that live in SharePoint or a file share through an existing Doci instance), `BIMi_APS` (Autodesk Platform Services, only if a firm works in Autodesk Construction Cloud and accepts its cloud and rate limits).

## Phases

| Phase | Deliverable | Pulled by |
|---|---|---|
| BIM-0 | `BIMi` contract and stub with UDTS specs; `document_type = model`; object-store layout; upload endpoint with audit; `ModelArtifact` and `ModelGeoref` tables | A pilot project with models in its register |
| BIM-1 | IFC to XKT and thumbnail pipeline in pm-sidecar; viewer component; georef capture | Packages or RFIs that are easier to resolve with the model open |
| BIM-2 | Element extraction; links to assets, packages, hold points, RFIs; element search | Readiness or coordination needs at element level |
| BIM-3 | Map placement (MapLibre or Cesium with 3D Tiles); site context layers | Site or civil scope where location drives decisions |
| BIM-4 | `BIMi_APS`: native RVT translation and ACC sync | A firm whose models live in Autodesk's cloud |

## Test governance (`§12`)

UDTS for every `BIMi` RPC (stub first); UATS for upload and artifact endpoints with hashed fixture IFCs; USTS proving a contributor cannot fetch a model artifact outside their contract's packages; a render-fidelity reference set for the thumbnail generator, like the chart reference set in `§09`.

## Open items for Section 20

- Does the pilot firm author in Revit, Civil 3D, or both, and can it export IFC reliably? Decides whether BIM-1 is enough or BIM-4 is needed.
- Does the firm keep models in Autodesk Construction Cloud? If so, `BIMi_APS` moves up, and its cloud processing needs a data-class decision (`§18`).
- Element extraction depth for the first year: properties only (proposed) or quantities too.
- Whether GIS work should target open tools (MapLibre or Cesium, proposed) or an Esri environment the firm already licenses.
