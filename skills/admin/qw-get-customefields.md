---
name: qw-get-customefields
description: List Orcanos custom fields (Admin › Custom Fields), optionally with system fields: name, type, list (Ref_table), default, which work item types use each. Paged ≤500. Verified live orca60 2026-12-08 (459 rows, 47 system).
---

# QW_Get_CustomeFields — the field pool (custom + system fields)

`POST /api/v2/Json/QW_Get_CustomeFields` (note the spelling *Custome*)
```json
{"PageNo":1,"PageSize":500,"OrderBy":"Field_name asc","SearchString":"Field_name like N'%Jira%'","IsSystemField":"1"}
```
→ `Data: {TotalRecords, CurrentPage, PageSize, CustomFields:[…]}` — each row:
`ID` (0 for system fields), `Field_name`, `Field_type` (label: *Text Combo Box*, *Single Line Text Box*, *Multi Line Text Box*,
*Rich Editor*, *Numeric Box*, *Date Picker*, *Check Box*, *Multi Select*), `Ref_table` (list code), `Ref_table_name`,
`Ref_Val_Desc` (default, as its label), `Max_length`, `Column_name`, `work_items` = `"VULN@Software Vulnerability,RISK@Risk"`,
`is_system_field`.

- PageSize 1–500; walk pages until `TotalRecords`.
- `SearchString` takes only `{column} like N'%text%'` joined by `AND`; no quotes in the text.
- **Same name, many rows:** several types each have their own *Status*, *Category* … — pick the row whose `work_items` holds
  the current type (traceability-matrix `poolByName`).
- A field just created may be missing from the next read for a moment — merge what you created (the save returns a fresh pool).
- Code: `work_items_admin.read_pool` (cached 120 s).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [manageqpackcustomfield](manageqpackcustomfield.md) · [savecustomfields](savecustomfields.md) · [qw-save-workitem-customfield](qw-save-workitem-customfield.md) · [form-layout-read](form-layout-read.md)
