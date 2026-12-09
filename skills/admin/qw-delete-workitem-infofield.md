---
name: qw-delete-workitem-infofield
description: Hide a built-in info field (e.g. Created By) from a work item type's form by its COLUMN name; no data lost. Swagger only — not used by the Suite.
---

# QW_Delete_WorkItem_InfoField — hide a built-in info field

`POST /api/v2/Json/QW_Delete_WorkItem_InfoField`
```json
{"FieldName":"Created_by","WorkItem":"REQ","SectionName":"System Data","FieldCustomName":"Created By"}
```
→ `{"IsSuccess":true,"Data":"Info field 'Created_by' removed from REQ."}`

- `FieldName` = **column name** (`ITEM_DATA.Column_name`, e.g. `Created_by`), not the label. Name (`obj_name` / `defect_name`) can't be removed.
- Stored values stay. Show it again with [qw-add-delete-workitem-infofield](qw-add-delete-workitem-infofield.md).
- **Not used** in traceability-matrix (no remove, user 2026-12-08).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-add-delete-workitem-infofield](qw-add-delete-workitem-infofield.md)
