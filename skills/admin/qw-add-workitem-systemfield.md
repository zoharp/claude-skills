---
name: qw-add-workitem-systemfield
description: Put a hidden Orcanos system field (e.g. Priority, Category) back on its work item type's form. Id = SCREEN_CONTROLS.ID from the available-fields page (stype system). Swagger only — not yet run live.
---

# QW_Add_WorkItem_SystemField — show a hidden system field again

`POST /api/v2/Json/QW_Add_WorkItem_SystemField`
```json
{"Id":"573"}
```
→ `{"IsSuccess":true,"Data":"System field 'Priority' added to REQ."}`

- `Id` = `SCREEN_CONTROLS.ID`, whole number > 0 — from `getqpackworkitemavailablefieldlist` `<li id="available-573" stype="system">` ([form-layout-read](form-layout-read.md)).
- The type comes from the field itself — no WorkItem in the body. The field must be hidden now.
- Its flag in the layout save is `0`.
- Status: **swagger only** (traceability-matrix calls it for *Show* on a hidden system field; no live run recorded yet).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-delete-workitem-systemfield](qw-delete-workitem-systemfield.md) · [form-layout-read](form-layout-read.md)
