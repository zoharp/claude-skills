---
name: getsystemtable
description: List Orcanos system tables / selection lists (Admin › System Tables): TableName, Description, IsCustom, IsEdit, IsDelete. GET, paged ≤100, not enveloped. Verified live orca60 2026-12-08.
---

# GetSystemTable — list the selection lists (system tables)

`GET /api/v2/Json/GetSystemTable?PageNo=1&PageSize=100&OrderBy=description&Description=Status`
→ **not enveloped**: `{TotalRecords, CurrentPage, PageSize, SystemTables:[{TableName, UserTable, RelinkTableName, IsCustom, Description, IsDelete, IsEdit, IsView}]}`

- PageNo and PageSize 1–100 → walk pages (a big tenant has more than 100 lists; PageNo max 100).
- Live orca60 2026-12-08: `TotalRecords` 393 but the pages return 390 rows (100 / 99 / 100 / 91), with or without `OrderBy=description` — Orcanos's own gap, not a paging bug; stop on an empty page, not on the total. `OrderBy=TableName asc` returns nothing.
- System lists (`IsCustom` 0, e.g. `REF_REQ_CAT`) come back too — a screen that defaults to *custom only* looks like they are missing.
- `Code` filter must be an existing table name; `Description` = partial match.
- `REF_PROJECT_USERS` / `REF_ALL_USERS` are people lists — never offer *Values* on them.
- Code: `work_items_admin.read_lists`.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [getsystemtablevalues](getsystemtablevalues.md) · [savesystable-new-list](savesystable-new-list.md) · [get-system-table-values](../orcanos-api/get-system-table-values.md)
