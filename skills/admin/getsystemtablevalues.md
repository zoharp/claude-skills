---
name: getsystemtablevalues
description: Read a selection list's values with their admin flags: Code, Description, IsDefault, IsActive, IsComplete, IsFreeze, Color (BGR int), ItemOrder, IsObjStatus. GET, not enveloped. Verified live orca60 2026-12-08.
---

# GetSystemTableValues — the values of one list (admin view)

`GET /api/v2/Json/GetSystemTableValues?TableName=YesNo&PageNo=1&PageSize=100`
→ **not enveloped**: `{TotalRecords, IsObjStatus, IsEdit, IsTableEdit, SystemValues:[{Code, Description, IsDefault, IsActive, IsComplete, IsFreeze, Color, ItemOrder, IsEdit, UserDefinitionCode}]}`

- `IsObjStatus` 1 = a **status list** → show Active / Complete / Freeze (Active = still open, Complete = done, Freeze = item locked in it).
- `Color` is an int drawn as **BGR**: `#RRGGBB` = (n & 255, n>>8 & 255, n>>16 & 255); `-1` / empty = none.
- Only visible values (`Show_ind` ≠ 0). `IsEdit` 0 on a value = Orcanos won't let it be renamed.
- Full reference (non-admin use, picklists): [get-system-table-values](../orcanos-api/get-system-table-values.md).
- Code: `work_items_admin.read_values`.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [systablevalue-save](systablevalue-save.md) · [systemtablevalue-get](systemtablevalue-get.md) · [getsystemtable](getsystemtable.md)
