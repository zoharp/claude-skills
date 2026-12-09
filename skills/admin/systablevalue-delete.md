---
name: systablevalue-delete
description: Permanently delete an Orcanos selection-list value; ChangedCode moves existing items to another value. Body spells TabelName. Swagger only — not used by the Suite (no deletes, user 2026-12-08).
---

# SysTableValue_Delete — delete a list value (hard delete)

`POST /api/v2/Json/SysTableValue_Delete`
```json
{"TabelName":"SEVERITY","Code":"5","ChangedCode":"4","IPAddress":"192.168.1.10"}
```
→ `{"IsSuccess":true,"Data":"Value deleted successfully."}`

- ⚠️ `TabelName` misspelled. **Hard delete.**
- `ChangedCode` = items using the deleted value move to it; empty = not reassigned (items keep a dangling code).
- **Not used** in traceability-matrix: values already in Orcanos can't be removed there; only an unsaved new value can be
  dropped from the draft. To retire a value, untick **Active** instead.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [systablevalue-save](systablevalue-save.md)
