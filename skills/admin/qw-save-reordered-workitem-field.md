---
name: qw-save-reordered-workitem-field
description: Save the order, columns, full width and section order of a work item type's fields (Orcanos Admin › Fields drag and drop). Replaces the WHOLE layout. Item format label@@flag$$section%%fw**TOP|BOTTOM|##. Verified live orca60 EPIC 2026-12-08.
---

# QW_Save_Reordered_WorkItem_Field — save the whole form layout

`POST /api/v2/Json/QW_Save_Reordered_WorkItem_Field`
```json
{"WorkItem":"EPIC",
 "OddFieldList":"Name@@0$$-1%%1**TOP##Assigned To@@0$$-1%%0**##Created By@@1$$263%%0**##",
 "EvenFieldList":"Status@@0$$-1%%0**##",
 "PanelOrder":"263,92"}
```
→ `{"IsSuccess":true,"Data":"Layout of EPIC saved.","HttpCode":200}`

- Item = `<label>@@<flag 0 system / 1 custom-info>$$<section id, -1 Overview>%%<full width 0|1>**<TOP|BOTTOM|empty>##`.
- **Build like the web page:** Odd = for each section in order: top rows (fw 1, `TOP`) · left column (fw 0) · bottom rows (fw 1, `BOTTOM`).
  Even = for each section: right column (fw 0). PanelOrder = section ids except -1, comma separated.
- Orcanos first removes every field from the type's sections, then places the listed ones → **send everything**. A field you
  leave out leaves the form. traceability-matrix keeps any field Orcanos has that the draft didn't place, and uses Orcanos's flag.
- **Section order = `PanelOrder`** (verified live orca60 EPIC 2026-12-08: `92,38` put Description above Statistics, read back in that order; Overview `-1` is never listed and stays first; the Description panel is in the list like any section).
- Live: an unchanged re-save reads back identical; fw `1`/`0` works (the web page sends `True`/`False`).
- **Refuses some field names** Orcanos allows: each item is checked against `Label@@1$$-1%%0**##` — `Coverage Completion (%)` on
  orca60 SRS → *must be like …*, nothing written (2026-12-08). Fall back to the admin page's own save:
  [saveqpackworkitemreorderedfield](saveqpackworkitemreorderedfield.md).
- Read back with [form-layout-read](form-layout-read.md) and compare.
- Code: `work_items_admin.build_save_strings`.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [saveqpackworkitemreorderedfield](saveqpackworkitemreorderedfield.md) · [form-layout-read](form-layout-read.md) · [qw-save-workitemsection](qw-save-workitemsection.md)
