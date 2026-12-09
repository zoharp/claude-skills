---
name: qw-delete-workitemsection
description: Delete a section of a work item type's form; its fields move to Overview, no data lost. Swagger only — not used by the Suite (no deletes, user 2026-12-08).
---

# QW_Delete_WorkItemSection — delete a form section

`POST /api/v2/Json/QW_Delete_WorkItemSection`
```json
{"SectionId":"41","selectedRadioLabelText":"Move all fields to Overview section"}
```
→ `{"IsSuccess":true,"Data":"Section 'Approval Info' deleted from CAPA."}`

- `SectionId` = `Work_Item_section.ID` > 0; the type comes from the section. `selectedRadioLabelText` = admin history text only (≤ 500).
- Fields move to Overview. To remove them too, delete the fields first.
- SOAP errors: `IsSuccess=false`, `HttpCode` 500, `Data` = XMLError (`ErrorInfo` also in `Message`).
- **Not used** in traceability-matrix Work Items Management — the user asked for no delete / remove (2026-12-08). An unsaved new
  section there is simply dropped from the draft (Undo).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-save-workitemsection](qw-save-workitemsection.md)
