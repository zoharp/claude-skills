---
name: qw-save-workitemsection
description: Create a new section on a work item type's form (SectionId 0), rename one (>0) or set the edit statuses of Overview (-1). Returns the section id. Rename verified live on orca60 2026-12-08 (EPIC); new section not yet run live.
---

# QW_Save_WorkItemSection — create / rename a form section

`POST /api/v2/Json/QW_Save_WorkItemSection`
```json
{"SectionId":"0","SectionName":"Approval Info","WorkItem":"CAPA","StatusList":"READY_FOR_VERIFICATION,ROOT_CAUSE_ANALYSIS"}
```
→ `{"IsSuccess":true,"Data":41,"Message":"Section saved."}` — `Data` = section id.

- `SectionId` `0` new · `-1` Overview (statuses only, no name) · `>0` rename an existing section of that type.
- `SectionName` ≤ 200, unique per type; `Overview`, `FMEA`, `Description` reserved. traceability-matrix also refuses `@@ $$ %% ## ** ' ,`
  (they break the layout string).
- `StatusList` = status codes in which the section can be edited; `orcanos_on_create` = on create; empty = always.
- A new section is empty until a [layout save](qw-save-reordered-workitem-field.md) puts fields in it; add its id to `PanelOrder`.
- **Rename keeps nothing by itself** — `StatusList` is written every call, so a rename with `""` would make an
  "edit only in statuses X" section *Always Enabled*. Read the current statuses first from the admin page
  [managesection](managesection.md) and send them back (traceability-matrix `read_section_statuses`; unreadable → no rename).
- Orcanos's own ✎ dialog refuses a rename of Overview (-1), Description and FMEA (the name box is disabled) — do the same.
- Status: **rename live ✓** (orca60 EPIC 2026-12-08: *Statistics* → *Statistics test* → back, read back each time via
  `reloadfieldsleftpanel`, statuses unchanged; `tools/wim_live/live.py rename`). **New section: swagger only** (the
  traceability-matrix screen offers *+ Section*; first live use still to record).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [managesection](managesection.md) · [qw-delete-workitemsection](qw-delete-workitemsection.md) · [qw-save-reordered-workitem-field](qw-save-reordered-workitem-field.md)
