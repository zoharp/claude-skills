---
name: form-layout-read
description: Read the full eForm layout of an Orcanos work item type (sections, top/left/right/bottom rows, system vs custom flag) from the admin web pages reloadfieldsleftpanel + getqpackworkitemavailablefieldlist. There is no REST read; QW_Get_Item_Add_Edit is not enough. Verified live orca60 2026-12-08.
---

# Read a work item type's form layout — admin web pages (no REST call)

**Why a web page:** `QW_Get_Item_Add_Edit` gives only `web_order` (no column, no full width, empty `section`) and leaves out
System Data / info fields. `QW_Save_Reordered_WorkItem_Field` REPLACES the whole layout, so a save built from Add_Edit
scrambles the form. Read the page the Orcanos admin screen itself uses.

**Session:** web-form sign-in with the user's password (`orcanos_files.open_web_session` in traceability-matrix). A launched
`OrcanosApp` token (Open from Orcanos) can't open it → show *sign in with a password to design forms*.

## Layout — `GET /web/admin/reloadfieldsleftpanel?WorkItem=<CODE>`
```html
<ul class="oddsortable connectedFullwidth topPosition" secid="-1" data-sectionname="Overview">
  <li id="Name@@0" data-position="TOP" data-fullwidth="True">
<ul class="oddsortable connectedSortable oddCenter" secid="-1">   <!-- left column -->
  <li id="Assigned To@@0" data-position="" data-fullwidth="False">
<ul class="evensortable connectedSortable evenCenter" secid="-1"> <!-- right column -->
<ul class="oddsortable connectedFullwidth bottomPosition" secid="-1">
<div class="pnl-draggeble" id="pnl-263"><h3 id="heading-263">System Data</h3> …
```
- `li id` = `<label>@@<flag>` — flag **0 = system field, 1 = custom or info** (what the save takes back). To split 1 into
  custom vs info use the pool: `is_system_field = 1` or not in the pool → **info = read only** on the user's form (see
  [SKILL.md](SKILL.md) → Info fields).
- Zones: `topPosition` = full-width top, `oddCenter` = left, `evenCenter` = right, `bottomPosition` = full-width bottom.
- Sections: `-1` Overview first, then `pnl-<id>` in page order; name from `<h3 id="heading-<id>">`. A section with no `ul`
  (e.g. **Description**, the item's own text) is shown but takes no fields. Skip `ul` whose class has `fmea`.
- Parser: `work_items_admin.parse_layout` (traceability-matrix), signature = hash of the layout for the *changed since opened* check.

## Fields that can be added — `GET /web/admin/getqpackworkitemavailablefieldlist?WorkItem=<CODE>`
`<li id="available-<ID>" stype="custom|system|info" name="…">`
- custom → `CUSTOM_FIELDS.ID` → [qw-save-workitem-customfield](qw-save-workitem-customfield.md)
- system (hidden system field) → `SCREEN_CONTROLS.ID` → [qw-add-workitem-systemfield](qw-add-workitem-systemfield.md)
- info (hidden info field, e.g. Created By) → [qw-add-delete-workitem-infofield](qw-add-delete-workitem-infofield.md)

## Rules for every admin call
- Administrators only (`Is_admin` on QW_Login; `HttpCode` 403 otherwise). Viewer licence refused for writes.
- HTTP 200 for everything — check `IsSuccess` **and** `HttpCode`.
- A missing call on an old account = HTTP 404 or 500 *No HTTP resource was found* → tell the user which call is missing (traceability-matrix: 501 `{missing_api, needed_for}`).

## See also
[Admin skills](SKILL.md) · [qw-save-reordered-workitem-field](qw-save-reordered-workitem-field.md) · [qw-get-customefields](qw-get-customefields.md) · [qw-get-item-add-edit](../orcanos-api/qw-get-item-add-edit.md)
