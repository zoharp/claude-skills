---
name: systablevalue-save
description: Add (Operation ADD) or update a value of an Orcanos selection list: Description, IsDefault, IsActive, IsComplete, IsFreeze, Color. Colour trap: send #RRGGBB BYTE-SWAPPED (Orcanos stores RGB, draws BGR). Verified live orca60 2026-12-08.
---

# SysTableValue_Save — add or change a list value (flags + colour)

`POST /api/v2/Json/SysTableValue_Save`
```json
{"TableName":"WIM_TEST_MATURITY","Code":"UNPROVEN","Description":"Unproven","IsDefault":"1","IsActive":"1",
 "IsComplete":"0","IsFreeze":"0","Color":"#23A6F5","Operation":"ADD"}
```
- `Operation` `ADD` = new value; empty / anything else = update value `Code`.
- `Code`: letters, digits, `- _ > < = .`, no quotes; unique in the list. traceability-matrix makes it from the label
  (`value_code`: upper-case, non-alphanumerics → `_`, `_2` on a clash).
- `Description`: required, **no `< > ,`**, unique in the list (case ignored — refuse duplicates before sending).
- **Never send an empty Description.** Check the whole list first (`values_problem`) so a bad row never leaves half a list.
- **Colour trap (live 2026-12-08):** Orcanos draws a value from a BGR int, but this call stores `#RRGGBB` as 0xRRGGBB →
  orange `#F5A623` showed **blue**. Send bytes swapped: `#F5A623` → `#23A6F5` (`work_items_admin._hex`). Without `#` →
  refused (*must be a hex color in #RRGGBB format*). No colour = `-1`; empty = keep.
- Default: setting `IsDefault 1` on one value — send `0` on the old default too.
- Only send changed values (compare with [getsystemtablevalues](getsystemtablevalues.md)).
- A change applies to **every** work item type that uses the list — say so on screen.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [getsystemtablevalues](getsystemtablevalues.md) · [savesystable-new-list](savesystable-new-list.md) · [systablevalue-delete](systablevalue-delete.md)

## Used by (traceability-matrix)
- Work Items Management → form draft *Values* panel (written in `POST /api/wim/save`, step 3) and, since 2026-12-08,
  the **Fields pool → Values from** window: `POST /api/wim/lists/{table}` saves one list on its own, at once
  (`work_items_admin.apply_list_edit`: re-reads the list, sends only changed values, ADDs new ones with a code made from
  the name, then reads back). People lists (`REF_PROJECT_USERS`, `REF_ALL_USERS`) are refused. Not run live yet.
