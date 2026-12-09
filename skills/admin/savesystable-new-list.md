---
name: savesystable-new-list
description: Create a new Orcanos selection list (system table) through the Selection Lists admin page: POST /web/admin/savesystable operation=add. No REST call exists. Returns the new list code. Verified live orca60 2026-12-08.
---

# Create a NEW selection list — admin web page savesystable (no REST call)

Web-form session (same as [form-layout-read](form-layout-read.md)), header `X-Requested-With: XMLHttpRequest`:
```
POST /web/admin/savesystable
operation=add&name=&description=Exploit Maturity
```
→ `{"success":true,"name":"WIM_TEST_MATURITY"}` — `name` = the new list code (`TableName`).

- Empty `name` → Orcanos makes the code from the description.
- `success:false` or an HTML page (signed out) = failed.
- Then add the values with [systablevalue-save](systablevalue-save.md) (`Operation ADD`), then the field with
  [savecustomfields](savecustomfields.md) (`RefTable` = the code).
- Before creating, look for a list with the same / a similar name ([getsystemtable](getsystemtable.md)) and offer it.
- Code: `work_items_admin.create_list`. Retry safety: remember the code (`done["list:<tmp>"]`) so a retry never makes it twice.
- Also used on its own (no field) by the Lists tab → *+ New list* (`POST /api/wim/lists`, 2026-12-08): check the name is
  not taken in `GetSystemTable` first (whether the page refuses a duplicate description is not checked live), then ADD each value.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [systablevalue-save](systablevalue-save.md) · [savecustomfields](savecustomfields.md) · [getsystemtable](getsystemtable.md)
