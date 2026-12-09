---
name: qw-add-delete-workitem-infofield
description: Show a hidden built-in info field (Created By, Updated Date …) on a work item type. Body {Id, Indication}; no swagger description — Indication meaning guessed (1 = add). Not run live.
---

# QW_Add_Delete_WorkItem_InfoField — show a hidden info field (undocumented)

`POST /api/v2/Json/QW_Add_Delete_WorkItem_InfoField`
```json
{"Id":"125483","Indication":"1"}
```
- Swagger has the body shape only (`Id`, `Indication`), no description, no response example.
- `Id` = the `available-<ID>` of an `stype="info"` field ([form-layout-read](form-layout-read.md)).
- `Indication` — **guessed**: `1` = add / show. A `0` may hide it (compare [qw-delete-workitem-infofield](qw-delete-workitem-infofield.md), which is documented).
- Flag in the layout save: `1`.
- Status: **never run live** — run once on a test type (orca60 EPIC) and record what `Indication` does here.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-delete-workitem-infofield](qw-delete-workitem-infofield.md) · [form-layout-read](form-layout-read.md)
