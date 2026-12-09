---
name: systemtablevalue-get
description: Read one Orcanos selection-list value with every flag, colour and next/prev code. Body spells TabelName. Swagger only — not used by the Suite (GetSystemTableValues gives the same per row).
---

# SystemTableValue_Get — one list value in detail

`POST /api/v2/Json/SystemTableValue_Get`
```json
{"TabelName":"21_CFR_PART_820","Code":"CODE_1"}
```
→ `Data: {Code, Table_code, Description, Earned_value, Color ("16554839"), Next_code, Prev_code, Is_active, Is_complete, Is_default, Is_freeze, Show_grid, Is_edit}`

- ⚠️ Body property is misspelled **`TabelName`**.
- Flags come as `"0"`/`"1"` strings; `Color` BGR int as a string.
- Not needed when you already read the list with [getsystemtablevalues](getsystemtablevalues.md).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [getsystemtablevalues](getsystemtablevalues.md) · [systablevalue-save](systablevalue-save.md)
