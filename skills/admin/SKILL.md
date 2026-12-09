---
name: admin
description: Orcanos ADMIN APIs — design a work item type's eForm (layout read + save, sections), the custom-field pool (list, create, put on a type, show hidden system / info fields, remove), and selection lists (list, values, add / change / delete values with Default / Active / Complete / Freeze / Colour, create a new list). The general model, the order of calls, and one skill per call. Use when writing or debugging code that changes Orcanos configuration (Admin › Fields, Custom Fields, System Tables / Selection Lists). Verified live on orca60 2026-12-08 (test type EPIC).
---

# Orcanos Admin APIs — forms, fields, selection lists

What an Orcanos administrator does in **Admin › Fields** (form layout), **Admin › Custom Fields** (the pool) and
**Admin › System Tables / Selection Lists**, done through the API. First user: traceability-matrix **Admin → Work Items
Management** (`src/backend/work_items_admin.py`, as built `design/docs/WORK_ITEMS_ADMIN.md`).

## The model in one picture

```
Selection list (system table, e.g. YesNo)          ← GetSystemTable / savesystable (new)
  └─ values: Code, Description, Default, Active, Complete, Freeze, Colour   ← GetSystemTableValues / SysTableValue_Save
Field pool (Admin › Custom Fields)                 ← QW_Get_CustomeFields / SaveCustomFields
  └─ custom field: name, type, list (RefTable), default (a value CODE), max length, unique
Work item type form (e.g. EPIC)                    ← admin web page (read) / QW_Save_Reordered_WorkItem_Field (save)
  └─ sections (Overview -1, then ids)              ← QW_Save_WorkItemSection
      └─ zones: top (full width) · left · right · bottom (full width)
          └─ fields: system (flag 0) · custom or info (flag 1)
```
- A **list** is shared: changing its values changes every type and field that uses it.
- A **custom field** lives in the pool once and can sit on many types. System fields belong to their type (hidden / shown). A system field is **never renamed or changed** through these calls — only shown / hidden / moved (product rule, 2026-12-08; the custom-field edit page `manageqpackcustomfield` answers only for custom fields). Also refuse a new or edited field name that any field already has, system or custom.
- **Info fields** (Created By, Updated By, Created Date, Updated Date, Completion Date …) are built in; they can be hidden / shown,
  and they are **read only on the item form** — Orcanos fills them, a user never types or picks a value. Any preview or form
  you draw must show them locked (traceability-matrix *Preview as user*: grey 🔒 *Filled in by Orcanos* box, no `*`, user
  rule 2026-12-08). **How to tell one on the layout:** it carries flag `1` like a custom field, so look it up in the pool
  (`QW_Get_CustomeFields` with `IsSystemField: 1`) — `is_system_field = 1`, or no pool entry at all → info; a pool entry
  with `is_system_field = 0` → custom (editable). `QW_Get_Item_Add_Edit` leaves info fields out, so it can't tell you
  either way. Rule in code: `isInfoField` in `WorkItemsAdmin.jsx`.
- A **status list** (`IsObjStatus` 1) has Active (still open), Complete (done), Freeze (item can't be edited in it).

## One skill per call

| Task | Call | Skill | Live? |
|---|---|---|---|
| Read a type's form layout | admin page `reloadfieldsleftpanel` (no REST) | [form-layout-read](form-layout-read.md) | ✓ |
| Fields that can be added to a type | admin page `getqpackworkitemavailablefieldlist` | [form-layout-read](form-layout-read.md) | ✓ |
| Save the whole layout | `QW_Save_Reordered_WorkItem_Field` | [qw-save-reordered-workitem-field](qw-save-reordered-workitem-field.md) | ✓ |
| Save the layout when REST refuses a field name (`%` …) | web page `saveqpackworkitemreorderedfield` | [saveqpackworkitemreorderedfield](saveqpackworkitemreorderedfield.md) | read from page JS |
| New / rename section | `QW_Save_WorkItemSection` | [qw-save-workitemsection](qw-save-workitemsection.md) | rename ✓, new swagger |
| Read a section's name + edit statuses (keep them on a rename) | admin page `managesection` (no REST) | [managesection](managesection.md) | ✓ |
| Delete section | `QW_Delete_WorkItemSection` | [qw-delete-workitemsection](qw-delete-workitemsection.md) | swagger |
| List the field pool | `QW_Get_CustomeFields` | [qw-get-customefields](qw-get-customefields.md) | ✓ |
| Create a custom field | `SaveCustomFields` | [savecustomfields](savecustomfields.md) | ✓ |
| Read / change one custom field (name, unique, list, default, max length) | admin pages `manageqpackcustomfield` + `saveqpackcustomfield` (no REST) | [manageqpackcustomfield](manageqpackcustomfield.md) | ✓ |
| Put a pool field on a type | `QW_Save_WorkItem_CustomField` | [qw-save-workitem-customfield](qw-save-workitem-customfield.md) | ✓ |
| Remove a custom field from a type (data lost) | `QW_Delete_WorkItem_CustomField` | [qw-delete-workitem-customfield](qw-delete-workitem-customfield.md) | swagger |
| Show a hidden system field | `QW_Add_WorkItem_SystemField` | [qw-add-workitem-systemfield](qw-add-workitem-systemfield.md) | swagger |
| Hide a system field | `QW_Delete_WorkItem_SystemField` | [qw-delete-workitem-systemfield](qw-delete-workitem-systemfield.md) | swagger |
| Show a hidden info field | `QW_Add_Delete_WorkItem_InfoField` (undocumented) | [qw-add-delete-workitem-infofield](qw-add-delete-workitem-infofield.md) | never |
| Hide an info field | `QW_Delete_WorkItem_InfoField` | [qw-delete-workitem-infofield](qw-delete-workitem-infofield.md) | swagger |
| List the selection lists | `GetSystemTable` | [getsystemtable](getsystemtable.md) | ✓ |
| A list's values + flags | `GetSystemTableValues` | [getsystemtablevalues](getsystemtablevalues.md) | ✓ |
| One value in detail | `SystemTableValue_Get` | [systemtablevalue-get](systemtablevalue-get.md) | swagger |
| Add / change a value | `SysTableValue_Save` | [systablevalue-save](systablevalue-save.md) | ✓ |
| Delete a value | `SysTableValue_Delete` | [systablevalue-delete](systablevalue-delete.md) | swagger |
| Create a new list | admin page `savesystable` (no REST) | [savesystable-new-list](savesystable-new-list.md) | ✓ |

## Rules for every admin call
- **Administrators only** — QW_Login `Is_admin`; Orcanos answers `HttpCode` 403 otherwise. Gate the screen AND the route on it.
  Viewer licence: writes refused.
- REST v2: `POST /api/v2/Json/<Call>`, Basic auth (or the signed launch token), HTTP 200 for everything — check
  `IsSuccess` **and** `HttpCode`. `GetSystemTable*` are `GET` with query parameters and **not** wrapped in the envelope.
- **Two calls have no REST version** (layout read, new list): they need a web-form session (the user's password). An
  Open-from-Orcanos launch token can't sign into the web pages → tell the person to sign in with a password.
- **A call an older Orcanos lacks** answers HTTP 404 or *No HTTP resource was found* → show which call is missing and what
  it blocks; never a generic error (traceability-matrix: HTTP 501 `{missing_api, needed_for}`).
- **Names**: field / section names must not hold `@@ $$ %% ## ** ' ,` (they break the layout string). Value names must not
  hold `< > ,`, must be unique in the list, never empty.

## The order of calls (one combo with its values, in one save)
1. Re-read the layout; stop if it changed since the screen opened (someone else edited it).
2. Check every value list first (empty / twice / `< > ,` / codes that clash) — nothing is written if one is bad.
3. New sections (`QW_Save_WorkItemSection`).
4. Changed values of existing lists — only the changed ones (`SysTableValue_Save`).
5. New field: create list (`savesystable`) → values (`SysTableValue_Save` ADD) → field (`SaveCustomFields`, default = value
   code) → on the type (`QW_Save_WorkItem_CustomField`).
6. Pool fields: custom → `QW_Save_WorkItem_CustomField`, hidden system → `QW_Add_WorkItem_SystemField`, hidden info →
   `QW_Add_Delete_WorkItem_InfoField`.
7. Save the WHOLE layout (`QW_Save_Reordered_WorkItem_Field`), keeping every field Orcanos has.
8. Read back and compare.
Remember what each step created (`done`: list code, field id, section id) so **Retry never creates twice**.

## Traps (all hit live 2026-12-08)
- `QW_Get_Item_Add_Edit` is NOT a layout read — no columns / full width / sections; a save built from it scrambles the form.
  It IS the right read for a form's **values** (what a user can pick, mandatory, default): Item_id `0` = the Add form,
  in a project + version that holds the type (mandatory rules are per PROJECT). traceability-matrix *Preview as user*
  reads it this way (`GET /api/wim/form-options/{code}`, first QW_Login project with the type, newest version; 2026-12-08,
  not yet run live). Drop `Not Set` / `Not Assigned` options — they mean empty.
- `QW_Save_Reordered_WorkItem_Field` **replaces** the layout: a field you leave out leaves the form.
- **Colour**: `SysTableValue_Save` stores `#RRGGBB` as RGB but Orcanos draws BGR → send the bytes swapped (`#F5A623` → `#23A6F5`);
  without `#` it is refused.
- A combo's `DefaultValue` = the value **code**, not its label.
- Same field name on many types (Status, Category) — pick the pool row whose `work_items` holds the current type.
- People lists `REF_PROJECT_USERS` / `REF_ALL_USERS` are not editable lists.
- A field just created can be missing from the next pool read — merge what you created.
- Test on a type the product doesn't use (orca60: **EPIC**); clean up test fields / lists after (no delete of pool fields by API).

## See also
[orcanos-api](../orcanos-api/SKILL.md) (base URL, auth, other calls) · [qw-login](../orcanos-api/qw-login.md) (`Is_admin`, letters) ·
[qw-get-item-add-edit](../orcanos-api/qw-get-item-add-edit.md) (the Add / Edit form of an item) ·
[get-system-table-values](../orcanos-api/get-system-table-values.md) (picklists for item forms) ·
[Orcanos-infra / work items](../Orcanos-infra/orcanos-work-items.md) (what a work item type is)
