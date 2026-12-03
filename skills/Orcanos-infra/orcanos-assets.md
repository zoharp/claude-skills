# Orcanos assets, equipment and calibration records

Learned live on orca60 (QMS E-Forms, project 12495, version 422), 2026-11-26, while building the traceability-matrix
**Asset Management** module (`design/docs/ASSETS.md`, Note #137 there). Read-only probes; nothing written.

## Types

| Type | Code | Label | Seen in |
|---|---|---|---|
| Asset / tool | `ASSET` | Asset | 10 projects incl. QMS E-Forms; a customer calls it **Equipment** (`EQ-` keys) |
| Calibration record | `CAL` | Calibration Task | 18 projects; a customer has `CALB` ("Calibration / PM Form Template") |
| Quality | `NCR` Non Conformance · `DEVI` Deviation · `CAPA` CAPA | | QMS projects |
| Parts | `PRT` Part | | Part Catalog project (13288) |

## Fields (orca60 filter 843 *Asset (Tools) List*)

Serial No · Tool Type (IMTE / Production Tool) · **Manufcturer** (sic) · Model · Location (`MFG, Instruments`) ·
Department · Cal Date · Due Date · Calibration Required (Yes/No) · Preventive Maintenance Required · Internal or
External Cal · Being Calibrated · Remark (rich text). No frequency field. Statuses: Active, Inactive, Repair, Ref. Only,
Retired (+ Approved / New / Under Review / Lost / Number Not Used in the status table).

A customer's Equipment form adds: Owner, Assigned To, Intended Use, Additional Suppliers, Related Supplier, PM /
Calibration justification, Routine Cleaning Required, Calibration Date / Frequency / Next Calibration Due Date,
PM Date / Frequency / Next PM Due. Its workflow: New → Active / Research Use Only → Inactive / Lost / Defective /
Quarantine / Retired.

## How a calibration record points at its asset — differs per tenant

- **orca60:** the CAL item's parent is the PROJECT; it names its asset in the list field **Asset List**, text
  `ASSET-26179-Agilent USB power meter U2004A` (key, dash, name). Filter 844 *Open Calibration Tasks* shows it.
- **Customer sample:** the record sits UNDER the asset (Path `…/EQ-32586 …/Calibration/ PM Form Template`).
- Match the asset KEY exactly (never a substring: `ASSET-2617` is inside `ASSET-26179`).
- **A trace is NOT always allowed (live, orca60, 2026-11-26):** creating CAL-27665 and tracing it to ASSET-26179 (and to
  a tool asset) answered `Traceability can not be added.<br/>… Failed Reason : Traceability from Calibration Task to Asset
  is not allowed.<br/>` — the tenant's trace rules decide. Both directions were refused. So the product owner chose:
  **create the run as a CHILD of the asset** — `QW_Add_Object` with `Insert_to_Pool: "N"` + `Parent_ID` = the asset's
  item id (see `orcanos-api/qw-add-item.md`; ⚠️ not yet verified live for CAL under ASSET). Fall back to pool + trace if
  refused. Errors come with `<br/>` markup — strip it before showing.

## Gotchas

- Dates on orca60 come `dd/mm/yyyy` (`27/01/2025 20:11:43`), but **writes must be `yyyy-MM-dd`**: an Asset's
  *Due Date* sent as `26/11/2026` was refused live ("Due Date field doesnot contain valid date format. please enter date
  in yyyy-MM-dd format", 2026-11-26). Read in the tenant's style, write ISO.
- `QW_Get_Object_Relations` echoes `Id` as `"26179 (81234)"` (display + internal) — compare both forms.
- Writing `Status` ignores the workflow (see `orcanos-api/qw-update-item.md`).

## Machines vs tools, and materials (2026-11-26, Asset Management design)

- **A tool is an asset.** Calibration systems keep ONE asset list and flag the ones used to calibrate / check others
  as **reference standards** (GAGEtrak, Qualer, Blue Mountain RAM "standards used"; Maximo keeps Tools apart). Orcanos
  has no such flag out of the box: pick an asset field (e.g. orca60 *Tool Type*, or add an *Asset role* field) and say
  per value Equipment / Reference standard / Both. Traceability Suite: settings `tool_rule`.
- **Spares and consumables are not BOM parts.** BOM parts = what the product is made of (revisions, ECO, RoHS);
  maintenance materials = filters, oil, fuses, calibration standards (unit, min / reorder, location, supplier, shelf
  life). Recommended: an own **Material** work item in the assets' QMS project. Any type works for the Suite's
  materials (it reads ID / key / name / status + the mapped fields; unmapped values are kept in the add-on).
- **Creating a material from the Suite** (2026-11-26, fakes only — not yet run live): `QW_Get_Item_Add_Edit` (item 0) of
  the Material type in its project → which mapped fields are on the Add form → `QW_Add_Object` in the pool with name,
  description and ONLY those fields (custom = `CS<n>_Name` + `CS<n>_value`), then read the item back. A *Preferred
  supplier* list field takes the option whose value / leading id is the Supplier item id exactly (label like
  `25937-Test supplier`; never a prefix match — `259370-…` is another supplier). Unverified live: whether the Material
  type's Add form on a tenant has required fields beyond Name.
- A plan's **procedure** is a DMS item (an SOP) — link it, don't type it.

## v2 in the Compliance Suite (2026-12-01)

Who may use an asset is decided by the Suite (`asset_ops_engine.use_state`): our holds, moves, commissioning, calibration and PM
state, then the Orcanos status. The run record's name ends with `[<run id>]` so a retry can find it before creating another.
A problem is a Suite **ticket**, created as the tenant's Ticket work item when one is set (orca60 `TKT`, read live 2026-12-01: fields
Name, Description, Status, Assigned_to = 12 user names as labels, Category; status table only *New*; writes not verified live), or linked
by key to an Orcanos Defect. See `design/docs/ASSETS.md` §0 and Note #141.
