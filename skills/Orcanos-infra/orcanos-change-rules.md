# When an Orcanos item may be added, edited or deleted — check ALL the rules, every time

**Rule (user, 2026-12-06):** whenever code **adds, edits or deletes** an Orcanos work item — any module, any screen —
it checks **every** rule below, on the server, read live right before the write. A button that hides itself is only a
hint; the route decides. Missing one rule is a silent bug: DHF Edit checked only U + the Freeze flag and let people edit
items In Work, Approved, frozen by status, or unreadable (found 2026-12-06).

Reference implementation (traceability-matrix): `src/backend/item_delete.py` — `edit_verdict()` (edit),
`verdict()` (delete), `in_routing()`, `approved_state()`, `view_freeze()`. **Call these; never write a partial copy.**
Used by Asset ✎ Edit, Supplier ✎ Edit, DHF Edit + ✨ Improve, matrix 🗑 / DHF Delete.

## Edit (`QW_Update_Object`, `QW_Update_Defect`, a status move, a step write)

Refuse when ANY is true — in this order, first reason wins:

| # | Rule | Read from |
|---|---|---|
| 1 | **No U** on the item's type in its project (or a Viewer licence `V`) | QW_Login letters (Edit = **U**, not E); unknown letters = allowed, Orcanos still enforces |
| 2 | **Item can't be read** | `QW_Get_Object_View` not `IsSuccess` → fail **closed** (no write) |
| 3 | **Routing In Work** — nothing on the item may change until the routing ends | form field *Routing State* or `Data.Dms_routing_state` = `IN_WORK` |
| 4 | **Routing state Approved / Released / Effective** | same two places |
| 5 | **Frozen** — the `Freeze` flag, `Status_is_freeze`, **or** the current status is an `IsFreeze` status of the type's status table | `QW_Get_Object_View` + `Get_Item_Statuses_Ex` (status-table fallback when the view has no flag) |
| 6 | **The container is frozen** — a heading / paragraph under a frozen DOC | the DOC's own view (rules 2–5 on the DOC) |

Also: re-read live right before the write (never a cached status — Orcanos moves the status a moment after the last
signature); a `Not Set` combo is empty (`orcanos-not-set.md`).

## Add (`QW_Add_Object`, `QW_Add_Defect`, create under a parent)

| # | Rule |
|---|---|
| 1 | **A** on the type in the target project (Viewer never) |
| 2 | The **parent / document** may change: not frozen, not In Work, not Approved (rules 2–5 above on the parent) |
| 3 | The type is **allowed under the parent** — a DOC's *Allowed type* (`allowed_obj_types`, `orcanos-documents.md`); empty = old rule |
| 4 | Mandatory fields filled (`Not Set` = empty) — read from `QW_Get_Item_Add_Edit` |
| 5 | A trace needs **A on both sides** and an allowed relation (Traceability setup) |

## Delete (`QW_Delete_Object`, `QW_Delete_Relation`)

**D** on the type · readable · not In Work · routing state (or status when there is no routing field) not Approved ·
not frozen. Headings holding items are not deleted. Success is trusted — a deleted item still answers
`QW_Get_Object_View` (recycle bin). Details: `orcanos-api/qw-delete-object.md`.

## Checklist for a new add / edit / delete route

- [ ] calls `item_delete.edit_verdict` / `verdict` (or the add checks above) with the **live** view
- [ ] passes the type's IsFreeze status labels (`frozen_labels`) — the view alone misses a status-only freeze
- [ ] unreadable item → refused, never "allowed by default"
- [ ] the UI hint (button hidden / disabled) uses the same reasons; the server still re-checks
- [ ] a test per refusal: no letter, In Work, Approved, frozen status, unreadable

## See also
- `orcanos-processes/orcanos-record-signing-process.md` — In Work = nothing changes
- `orcanos-api/qw-update-item.md`, `qw-add-item.md`, `qw-delete-object.md`, `qw-get-object-view.md`, `get-item-statuses.md`
- `orcanos-version-management.md` — freeze / lock of a version
- `orcanos-documents.md` — Allowed type, frozen DOC
