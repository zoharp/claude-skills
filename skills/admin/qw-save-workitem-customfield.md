---
name: qw-save-workitem-customfield
description: Add an existing Orcanos custom field (from the pool) to a work item type's form. FieldId + WorkItem code. Verified live orca60 EPIC 2026-12-08.
---

# QW_Save_WorkItem_CustomField — put a pool custom field on a type

`POST /api/v2/Json/QW_Save_WorkItem_CustomField`
```json
{"FieldId":"1250","WorkItem":"EPIC"}
```
→ `{"IsSuccess":true,"Data":"Custom field 'Exploit Maturity' added to EPIC."}`

- `FieldId` = `CUSTOM_FIELDS.ID` (from [qw-get-customefields](qw-get-customefields.md) or `available-<ID>` stype custom).
- Refused when the field is already on the type, or is dedicated to another type.
- The field lands at a default spot; place it with the next [layout save](qw-save-reordered-workitem-field.md).
- Clears Orcanos's cached layout of the type.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [savecustomfields](savecustomfields.md) · [qw-save-reordered-workitem-field](qw-save-reordered-workitem-field.md) · [qw-delete-workitem-customfield](qw-delete-workitem-customfield.md)
