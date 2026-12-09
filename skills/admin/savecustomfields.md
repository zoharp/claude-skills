---
name: savecustomfields
description: Create a new Orcanos custom field (Admin › Field Management › Add new): name, FieldType code, list (RefTable), default (a value CODE for combos), max length, unique. Returns the field ID. Verified live orca60 2026-12-08.
---

# SaveCustomFields — create a new custom field in the pool

`POST /api/v2/Json/SaveCustomFields`
```json
{"FieldName":"Exploit Maturity","FieldType":"ComboString","RefTable":"WIM_TEST_MATURITY",
 "DefaultValue":"UNPROVEN","MaxLength":255,"UniqueValue":"0"}
```
→ `{"IsSuccess":true,"Data":1250,"Message":"Custom field saved successfully."}` — `Data` = the new field ID.

**FieldType codes** (from the web New field form; swagger shows `combostring`, case does not matter):

| Screen | Code | MaxLength we send |
|---|---|---|
| Single line text | `TextString` | 255 |
| Multi line text | `LargeText` | 1500 |
| Rich text | `RichEditor` | 1500 |
| Number | `TextNum` | 20 |
| Date | `Date` | 20 |
| Check box | `CheckBox` | 1 |
| Combo | `ComboString` | 255 |
| Multi select | `ListBox` | 1500 |

- `MaxLength` required, 1–1500. `UniqueValue` `0` not unique · `1` per work item · `2` unique.
- Our screen (2026-12-08, user): asks MaxLength only for Text / Multi-line / Number (the Orcanos window asks it for those three); sends `UniqueValue` only for a Combo (`ComboString`) — any other type 0; `DefaultValue` for a field on an EXISTING list = that list's value **code** (picked from `getsystemtablevalues`). Not yet created live with a custom MaxLength.
- `RefTable` = list code, for ComboString / ListBox. Make a new list first: [savesystable-new-list](savesystable-new-list.md) + [systablevalue-save](systablevalue-save.md).
- `DefaultValue` of a combo = the value **code** (live: `UNPROVEN` → Add form defaults to *Unproven*).
- Name: no `@@ $$ %% ## ** ' ,`; check the pool for the name first (same name = add it from the pool instead).
- The field is only in the pool → put it on a type with [qw-save-workitem-customfield](qw-save-workitem-customfield.md).
- No update / delete of a pool field through this call (create only, field ID 0). To CHANGE a field use the admin pages: [manageqpackcustomfield](manageqpackcustomfield.md).

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [manageqpackcustomfield](manageqpackcustomfield.md) · [qw-save-workitem-customfield](qw-save-workitem-customfield.md) · [savesystable-new-list](savesystable-new-list.md) · [qw-get-customefields](qw-get-customefields.md)
