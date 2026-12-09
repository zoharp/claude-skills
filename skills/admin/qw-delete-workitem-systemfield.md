---
name: qw-delete-workitem-systemfield
description: Hide a system field (e.g. Category) from a work item type's form by its label; no data lost. Swagger only — not used by the Suite.
---

# QW_Delete_WorkItem_SystemField — hide a system field

`POST /api/v2/Json/QW_Delete_WorkItem_SystemField`
```json
{"WorkItem":"REQ","FieldName":"Category","SectionName":"Overview","FieldCustomName":"Category"}
```
→ `{"IsSuccess":true,"Data":"System field 'Category' removed from REQ."}`

- `FieldName` = label (`SCREEN_CONTROLS.Label_CTRL_Name`). Name can't be removed. Values stay.
- Show it again with [qw-add-workitem-systemfield](qw-add-workitem-systemfield.md) (by `SCREEN_CONTROLS.ID`).
- **Not used** in traceability-matrix (no remove, user 2026-12-08).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-add-workitem-systemfield](qw-add-workitem-systemfield.md)
