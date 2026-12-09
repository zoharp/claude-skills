---
name: saveqpackworkitemreorderedfield
description: Save a work item type's whole form layout the way Orcanos's own Admin › Fields page does (web admin page POST, not REST). Use when QW_Save_Reordered_WorkItem_Field refuses a field NAME ("must be like Label@@1$$-1%%0**##", e.g. 'Coverage Completion (%)'). Read from the live page JS on orca60 2026-12-08; the POST itself not yet run live.
---

# /web/admin/saveqpackworkitemreorderedfield — save the layout like the Admin › Fields page

`POST {orcanos_url}/web/admin/saveqpackworkitemreorderedfield` — form-encoded, on the **web session** (admin web login,
like `savesystable` / `saveqpackcustomfield`), header `X-Requested-With: XMLHttpRequest`.

| Field | Value |
|---|---|
| `WorkItem` | type code, e.g. `SRS` |
| `OddFieldList` | `<li id>$$<secid>%%<data-fullwidth>**<data-position>##` per field of every `.oddsortable` ul, in page order |
| `EvenFieldList` | same for `.evensortable` — fullwidth `0`, position empty |
| `PanelOrder` | every `.pnl-draggeble` id without `pnl-`, each followed by `,` (trailing comma) |

- The `<li id>` is already `Label@@flag`, so an item is `Label@@flag$$sec%%True|False**TOP|BOTTOM|##` — the page sends
  fullwidth as `True` / `False` (the `data-fullwidth` attribute), not `1` / `0`.
- Source: `PerformReorder` / `GetOddOrders` / `GetEvenOrders` in `GET /web/admin/fields?WorkItem=<code>` (live orca60
  2026-12-08). The page ignores the answer and reloads the left panel → **read the layout back** to know it worked.
- **Why it exists for us:** the REST twin [qw-save-reordered-workitem-field](qw-save-reordered-workitem-field.md) validates each
  item against `Label@@1$$-1%%0**##` and refuses names Orcanos itself allows — live orca60 SRS: `Coverage Completion (%)`
  → *"OddFieldList: 'Coverage Completion (%)@@1$$150%%0**' must be like Label@@1$$-1%%0**##"*. Nothing is written then.
  Which characters it refuses is not mapped (a probe would write; `%` in the name is the one seen).
- Same semantics as the REST call: replaces the WHOLE layout — send every field.
- Code: traceability-matrix `work_items_admin.save_layout_web` / `web_save_strings` — used only after the REST call
  answers *must be like*; the save's read-back is the check. **Not yet run live** (2026-12-08).

## See also
[Admin skills](SKILL.md) · [qw-save-reordered-workitem-field](qw-save-reordered-workitem-field.md) · [form-layout-read](form-layout-read.md)
