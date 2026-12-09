---
name: manageqpackcustomfield
description: Read one Orcanos custom field in full and CHANGE it (name, unique, selection list, default, max length) through the admin web pages — /web/admin/manageqpackcustomfield?FieldId= (read) and /web/admin/saveqpackcustomfield (post). There is no REST edit call. Verified live orca60 2026-12-08 (field 562 renamed + default changed, read back, put back).
---

# Manage Custom Fields window — read + edit one custom field (web pages, no REST)

`SaveCustomFields` only **creates** (field ID 0). Orcanos's own *Admin › Custom Fields* → ✎ opens a window that is the
only way to change an existing custom field. Both calls need a **web-form session** (password sign-in; see
[form-layout-read](form-layout-read.md) — an Open-from-Orcanos launch token can't open the web pages).

## Read: `GET /web/admin/manageqpackcustomfield?FieldId=<id>`
HTML of the window (a modal fragment). Inputs by `name`:

| name | what |
|---|---|
| `id` (hidden) | field ID — absent / page says *No custom fields found* → not a custom field (system ids are 0 in the pool) |
| `column_name` (hidden) | DB column, e.g. `CS422` |
| `field_name` | the name (max 50) |
| `field_type.Text` (hidden) | type CODE (`ComboString`, `ListBox`, `TextString`, `LargeText`, `TextNum`, `RichEditor`, `Date`, `CheckBox`); the visible select is **disabled** — the type can't change |
| `unique_val` (radio, checked) | `0` not unique · `1` per work item · `2` unique (shown only for ComboString) |
| `ref_table.Text` (select, selected option) | list code; options = every selection list |
| `default_value.Text` (select, selected) | default value CODE; options = the list's values (`getreferencevaluefromreferencetable?TableName=` refills it) |
| `chkDefaultValue` (checkbox + hidden false twin) | a Check Box field's default |
| `max_length` | only Text / Multi-line / Number — 1–1500 for all three (Orcanos's own window: *You must enter between 1 to 1500*, seen for Numeric too, 2026-12-08; we capped Number at 20 before) |

## Change: `POST /web/admin/saveqpackcustomfield`
Form-encoded, header `X-Requested-With: XMLHttpRequest`, exactly what the page's jQuery `serialize()` sends — **disabled
inputs are left out**, and the page runs `TypeChanged()` + `FieldTypeChange()` on load:

| type | sends |
|---|---|
| ComboString / ListBox | `ref_table.Text`, `default_value.Text` (no `max_length`) |
| CheckBox, RichEditor | `ref_table.Text=` and `default_value.Text=` **empty** (the page empties the hidden list) |
| Date | neither list nor default, no max length |
| TextString / LargeText / TextNum | `max_length`, no list / default |

Always: `id`, `column_name`, `field_name`, `field_type.Text`, `unique_val`, `chkDefaultValue=false` (plus `=true` first
when ticked). → JSON `{success: true, id}` or `{success: false, error}`.

```
id=562&column_name=CS422&field_name=WIM+UI+Stage+1958b&field_type.Text=ComboString&unique_val=0
&ref_table.Text=WIM_UI_STAGE_1958&default_value.Text=DONE&chkDefaultValue=false
```

## Rules / traps
- **Changing the list** empties the field on every item that uses it (Orcanos's own warning) — confirm first.
- A rename changes the field's label on every type's layout (the layout keys on the label) — re-read the layout after.
- Orcanos shows no ✎ for *Sprint*, *Epic*, *Compliance Audit Total / Inconsistency* and columns CS336–CS348 +
  `allowed_obj_types` — don't offer edit for them. System fields: never changed (only shown / hidden / moved).
- Name rules as for create: no `@@ $$ %% ## ** ' ,`, max 50, not a name another field has.
- httpx `AsyncClient` can't take a list of tuples as `data=` (it repeats `chkDefaultValue`) — send
  `content=urlencode(list)` with `Content-Type: application/x-www-form-urlencoded`.
- Read back after the post and compare — the answer's `success` alone proves little.
- Code: traceability-matrix `work_items_admin.read_field` / `field_save` / `field_form_data`; screen `FieldCard.jsx`.

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login). A missing page on an old account = 404 or a redirect to `/web/Error` →
  tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [savecustomfields](savecustomfields.md) · [qw-get-customefields](qw-get-customefields.md) · [form-layout-read](form-layout-read.md)
