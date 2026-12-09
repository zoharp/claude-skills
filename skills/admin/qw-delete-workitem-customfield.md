---
name: qw-delete-workitem-customfield
description: Remove a custom field from a work item type and delete its stored values on that type. Two-step: IsForceDelete 0 = confirmation text (409), 1 = delete. Swagger only — not used by the Suite (no deletes, user 2026-12-08).
---

# QW_Delete_WorkItem_CustomField — remove a custom field from a type (DELETES its data)

`POST /api/v2/Json/QW_Delete_WorkItem_CustomField`
```json
{"WorkItem":"KB","FieldName":"System Feature List","IsForceDelete":1,"SectionName":"More Information","FieldCustomName":"System Feature List"}
```
- `FieldName` = the field label on that type (`ITEM_DATA.Item_data_name`), not the id.
- `IsForceDelete` `0` (default) deletes nothing → `HttpCode` 409 + the confirmation text to show; `1` deletes the field **and all its data** on that type.
- `SectionName` / `FieldCustomName` = admin history only.
- The field stays in the pool (Admin › Custom Fields).
- **Data loss** — always show Orcanos's confirmation text and ask the person. **Not used** in traceability-matrix (user: no remove for now).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-save-workitem-customfield](qw-save-workitem-customfield.md)
