# Open PDF Studio review: what pro_manage could reuse

**Repository:** https://github.com/OpenAEC-Foundation/open-pdf-studio (reviewed at `4659fcf`, 2026-12-15, version 2026.51.6)
**License:** LGPL-3.0-or-later for the application and most crates. **MIT** for `open-pdf-render` (pure Rust PDF page renderer), `open-pdf-security` (PDF 2.0 AES-256 security handler), and `open-pdf-printer`. `LICENSING.md` lists every component and is kept honest by a test.
**Status:** Research note. Nothing here is a decision; candidate adoptions are listed as proposed open items at the end.

## License consequence

- The **MIT crates** can be used or copied into pro_manage freely, keeping the notice.
- The **LGPL application** can be run beside pro_manage (self-hosted web build, desktop app, or its MCP server) without affecting pro_manage's license. Changes to it that we distribute go back out under LGPL.
- Do not paste LGPL source into pro_manage's MIT code. Port ideas; take code only from the MIT crates.

## What Open PDF Studio is

A PDF editor built for people who work with drawings: markup (clouds, callouts, stamps, symbol libraries), **measuring to the drawing's own scale**, quantity takeoff, floor-plan drawing, **review statuses and approval routing**, **revision compare** with a change list, drawing sets with sheet indexes, **BCF** import and export, DWG and DXF in and out, digital signatures, OCR, and 40 languages. It runs on Windows, macOS, Linux, Android, and in the browser, with a local **MCP server of 114 tools** and a Python client generated from that catalogue. A shared review server (Python, SQLite, S3 storage) is in progress and marked not deployable yet.

| Layer | Open PDF Studio | pro_manage |
|---|---|---|
| App | JavaScript and Solid UI, Tauri desktop shell, Rust crates, PDFium worker | Next.js 16 frontend, Go `pm-core`, Python `pm-sidecar` |
| Automation | MCP server, Python client (3.10+) | `§18` agent actors, sidecar in Python |

## Domain fit

Documents are where a design-build firm's week goes (`§17` P17-07: RFIs, submittals, transmittals, closeout). pro_manage already owns the **register** (`DocumentRegister`, `DocumentRevision`, `Transmittal`, revision codes IFR, IFA, IFC, as-built). It does not, and by `§01` should not, become a PDF editor. Open PDF Studio is the **editor that sits next to the register**: the reviewer opens a revision from pro_manage, marks it up, stamps it, and the result returns to the register as the next revision or a review record.

## Candidates for reuse or adaptation

Ranked by value to pro_manage.

### 1. Open PDF Studio as the companion markup tool (use as is, high value)

Self-host the web build (published per release as `open-pdf-studio-web-<version>.tar.gz`) as its own container, or let users run the desktop app. pro_manage adds a "Review in Open PDF Studio" action on a `DocumentRevision` and accepts the marked-up PDF back.

- **pro_manage mapping:** `§17` submittal and RFI review, `§20` drawings as register entries, `§08` submittal review and document IFC workflows. Markups stay inside the PDF as standard annotations, so any other PDF tool reads them and the record stays in open formats (`§19` P19-04).
- **Effort:** small for the hand-off (download, upload back with a hash check); medium if we want a deep link that opens the file in the hosted web build without a download.

### 2. Approval routing as a hash-chained event log (design, high value)

`js/approval-routing/model.js` stores each review or approval request as an immutable header plus a **SHA-256 hash chain of events**; the current state is always re-derived by replaying the chain, so there is no stored status that can drift from the history. Recipients have roles (review, approve, sign), routing is sequential or parallel, and a returned copy is matched to the sent version by hash (exact, incremental save, or reference).

- **pro_manage mapping:** `§08` audit. pro_manage already signs and verifies a hash-chained audit log; the useful extra is **matching a returned file to the exact sent revision by hash**, which closes a real gap in transmittals: "is the stamped copy the sub sent back the one we issued?" Add the sent hash to `Transmittal` lines and check it on receipt.
- **Effort:** small (design only; one column and a check).

### 3. Revision compare with a change list (use as is, medium value)

Side-by-side and overlay compare of two drawing revisions, vector and raster change detection, and an exportable change report.

- **pro_manage mapping:** `§20` and `§17`: when revision C supersedes B, reviewers need to see what moved. pro_manage can call this through the app or MCP and store the change report as a derived artifact on the new `DocumentRevision` (the `§20` P20-02 derived-artifact table fits it).
- **Effort:** medium; depends on a headless path (see item 6).

### 4. Drawing sets and sheet indexes (design, medium value)

`js/drawing-sets/model.js` validates a sheet as number, title, discipline, revision, date, relative source path, content hash, page, size, and rotation.

- **pro_manage mapping:** `§03` `DocumentRegister`. A drawing set PDF often holds dozens of sheets that are separate register entries. This model is a good checklist for the fields pro_manage needs per sheet, and the content hash per page lets a re-issued set show which sheets actually changed.

### 5. Quantity takeoff and measuring to scale (use as is, medium value)

Measured lengths, areas, and counts with categories and unit conversion, exported as CSV schedules.

- **pro_manage mapping:** `§17` contractor estimating and change-order pricing, `§07` spreadsheet import. A takeoff CSV attached to a change order or estimate gives the number a source. pro_manage imports the CSV; it does not measure.

### 6. MCP server and Python client (use as is, medium value)

114 MCP tools and a typed Python client (`python/`, dependency-free, launches a headless instance under `xvfb` on Linux).

- **pro_manage mapping:** `§18` agent actors and pm-sidecar. An agent can prepare a submittal review package (stamp, cover sheet, combined PDF) as a **draft** for a person to send, which is exactly P18-02. The Python client fits the sidecar's language.
- **Caution:** the client drives a full desktop app instance. Run it on the agent host (`§19` P19-01), never on the application host, and treat every incoming PDF as `external` content (P18-06).

### 7. MIT crates (code, low to medium value)

- `open-pdf-render`: pure Rust PDF page renderer to RGBA bitmaps. Useful for server-side thumbnails and previews of `DocumentRevision` pages without PDFium.
- `open-pdf-security`: read and write PDF 2.0 AES-256 protection while keeping the original key. Useful if pro_manage must re-save a protected client PDF (for example adding a transmittal stamp) without stripping its protection.
- Both are Rust; pro_manage would call them from a small worker binary or the sidecar via bindings. Only worth it if PDFium or Python libraries fall short.

### 8. BCF import and export (design, low value now)

Same buildingSMART format noted in the OpenProject review (R-O2). If pro_manage adopts BCF for model issues in `§20`, Open PDF Studio can exchange the same issues from 2D drawings.

## Not worth taking

- The shared review server: in progress and not deployable; pro_manage's own ACL and audit already cover shared review.
- Floor-plan drawing, DWG/DXF conversion, printing: editor features, out of pro_manage's scope.

## Risks

- Very fast release cadence (weekly). Pin the hosted web build version.
- Internal documentation and code comments are largely in Dutch.

## Proposed open items

| Proposed | Question | Suggested default | Sections |
|---|---|---|---|
| R-D1 | Offer "Review in Open PDF Studio" on a document revision, with the marked-up file returned as a new revision or review record | Yes, hand-off by file first, hosted web build later | §17, §20 |
| R-D2 | Record the SHA-256 of each sent file on transmittal lines and check returned copies against it | Yes | §03, §08, §17 |
| R-D3 | Store revision-compare reports as derived artifacts on the superseding revision | Yes, after R-D1 | §20 |
| R-D4 | Accept quantity-takeoff CSVs as evidence on estimates and change orders | Yes | §07, §17 |
| R-D5 | Use the MIT `open-pdf-render` crate for server-side page previews | Only if the current preview path falls short | §20 |
