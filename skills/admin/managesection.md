---
name: managesection
description: Read a form section's name and the statuses it can be edited in, from the Orcanos admin "Manage Section" dialog page (no REST read exists). Needed before QW_Save_WorkItemSection, which always overwrites StatusList. Verified live on orca60 2026-12-08.
---

# managesection — read a section's edit statuses (admin web page)

`GET {orcanos}/web/admin/managesection?SectionId=<id>&WorkItem=<CODE>` with an admin **web** session (same cookie login as
`reloadfieldsleftpanel`, see [form-layout-read](form-layout-read.md)). Orcanos itself loads it as a POST with `SectionId` in
the body (`ManageSection(id)` on the Fields Layout page); GET with the query works the same. `SectionId=0` = the empty
"Add Section" dialog. Ids come from the layout page (`secid`, `pnl-<id>`).

## What the HTML holds
- `<form id="frm-Manage-Section">` — absent ⇒ not the dialog (login page, error) → treat as **unread**.
- `<input id="section_name" value="Statistics">` — the name (disabled in the UI for Overview -1, Description, FMEA).
- Radio `Editing_Status`: `Editing_Status_1` **checked** = *Always Enabled* → `StatusList` `""`;
  `Editing_Status_2` **checked** = *Enable editing only for statuses* → the list below.
- The selected statuses are in a script: `$("#SelectedStatus").val(jQuery.parseJSON('["orcanos_on_create","NEW"]'));`
  → join with commas = `StatusList` for [QW_Save_WorkItemSection](qw-save-workitemsection.md). `orcanos_on_create` = *[On Create]*.
- Trap: with *Always Enabled* checked the JSON can still hold a leftover list (live: `["orcanos_on_create"]`) — the radio wins.
- `<select id="SelectedStatus">` lists every status of the type (option value = code).
- Its Save posts the form to `/web/admin/saveqpackworkitemsection` (web route; we use the REST call instead).

## Used by
traceability-matrix `work_items_admin.parse_section_statuses` / `read_section_statuses` (rename keeps the statuses).
Live orca60 EPIC 2026-12-08: sections 38 / 92 / -1 all *Always Enabled*.

## See also
[Admin skills](SKILL.md) · [qw-save-workitemsection](qw-save-workitemsection.md) · [form-layout-read](form-layout-read.md)
