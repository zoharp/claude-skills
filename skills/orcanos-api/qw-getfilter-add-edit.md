# Read a Filter's Definition — QW_GetFilter_Add_Edit

Returns what the Orcanos **web filter editor** shows. For a saved filter that's its name, owner / sharing, project,
criteria, sort, relation conditions and selected columns. It also returns the lists the editor needs: every field
of the type, the user groups, and the trace types. Send `FilterId` `"0"` to get the blank form for a **new** filter.
Read-only. Call it before [QW_Save_Filters](qw-save-filters.md), and after a save to read the result back.

> ✅ **Live orca60, 2026-12-09** (account `orca`, project 7509 Cardiology). Read: 713 (DOC, free SQL), 725
> (all types), 763 (criteria), 800 / 853 / 879 (Traced Items Info), 860 (relation condition), 0 (new). Read back
> after API saves of 880 / 881 (criteria, date range, relation, public, shared, all types). Every error row below
> was produced live. Raw request / response pairs: scratchpad `runs/gfae_*.json`, `runs/*_read.json` (session only).

## Endpoint

```
POST <base>/api/v2/Json/QW_GetFilter_Add_Edit
Content-Type: application/json
Authorization: Basic <base64(username:password)> OR Bearer <api-key>
```

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`. Swagger tag *Search & Filters*, body parameter `Body`.

## Request

```json
{ "FilterId": "763", "WorkItem": "SRS", "ProjectId": "7509" }
```

| Field | Required | Notes |
|---|---|---|
| `FilterId` | no | `"0"` (default) = blank form for a new filter; else the filter id |
| `WorkItem` | **yes** | Type **CODE** (`SRS`, `DOC`). The label is refused: `"WorkItem must be a work item type code, e.g. REQ."` This is the opposite of [GetFilterList](get-filter-list.md), which takes the label |
| `ProjectId` | **yes** | An active project you belong to. It decides the field list and the access check, **not** which filter you get |

⚠️ **`WorkItem` must match the filter's own type.** Filter 713 (DOC) read with `WorkItem: "SRS"` answers
`"You do not have access to the requested Filter."`. That reads like a permission error, but it means "wrong type".
Exception: a filter for **all types** (`is_all_obj_type` 1, e.g. 725) reads with any code, and its
`WorkItem` / `obj_type_val` then echo the type you sent.

## Response: envelope

Every answer is **HTTP 200**. The real result is in `IsSuccess` + `HttpCode`.

| Case (live) | `IsSuccess` | `HttpCode` | `Data` / `Message` |
|---|---|---|---|
| OK | true | 200 | `Data` = object below, `Message` `""` |
| Label instead of code | false | 500 | `"WorkItem must be a work item type code, e.g. REQ."` (string) |
| No `ProjectId` | false | 500 | `"ProjectId is mandatory."` |
| Not a member of the project | false | **403** | `Data` `"Permission issue."`, `Message` `"Project 1 is not an active project you belong to."` |
| Filter id doesn't exist (or was deleted) | false | 500 | `"Filter 999999 does not exist."` |
| Type doesn't match the filter, or you can't see it | false | 500 | `Data` = **XMLError** object `{ErrorStatus: 0, ErrorInfo: "You do not have access to the requested Filter.", ErrorTrace: "QW_GetFilter_Add_Edit"}` |

So on failure, `Data` is sometimes a string and sometimes an XMLError object. Show `Message` in both cases.

## Response: `Data` (the definition)

`Data` is the SOAP `<managefilter>` element converted by Json.NET:
- attributes get an **`@` prefix**;
- **an element that appears once is an OBJECT, and repeated elements are an ARRAY.** `lstCriteria.field` is an
  object for one condition and an array for two. Always normalise: `x if isinstance(x, list) else [x]`;
- an empty section is **`null`**;
- every scalar is a **string** (`"0"` / `"1"`, `"true"` / `"false"`).

Example (filter 763 *All software requirements under review*; the big lists are cut):

```json
{
  "FilterId": "763",
  "FilterName": "All software requirements under review",
  "WorkItem": "SRS",
  "obj_type_val": "Software Requirement",
  "project": "-1",
  "Viewer": "19",
  "shared_groups": "",
  "is_all_obj_type": "0",
  "Is_SystemFilter": "false",
  "report_level": "1",
  "UserCriteria": "",
  "Criteria_Pattern": "(1)",
  "FilterByItem": "",
  "lstCriteria": { "field": { "@name": "Obj_status", "@operand": "=", "@value": "Under Review,",
                              "@condition": "", "@ref_table": "REF_SRS_STATUS", "@column_type": "ComboString",
                              "@start_date": "", "@end_date": "", "@start_time": "", "@end_time": "" } },
  "lstOrderBy": null,
  "lstRelation": null,
  "lstPreSelectedItems": null,
  "xmlFields": { "val": [ { "@code": "User_Prefix", "@label": "y" }, { "@code": "Obj_name", "@label": "y" }, … ] },
  "IncludeTracedInfo": "0", "traced_info_show_keys": "0", "traced_info_show_keys_name": "0",
  "traced_info_use_hyperlink": "0", "traced_info_wrapping": "0", "traced_other_version": "0",
  "traced_info_workitems": "ACTION_ITEM,ASS,…",
  "include_test_results": "0", "show_copy_as_link": "0", "Embed_Filter_Hyperlinks": "1",
  "trun_test_defects": "0", "trun_last_exec_for_each_cycle": "0", "trun_last_exec_in_last_cycle": "0",
  "fields":    { "val": [ { "@code": "Obj_status", "@label": "Status", "@is_special": "0" }, … ] },
  "groups":    { "val": [ { "@code": "1670", "@label": "DMS Manager" }, … ] },
  "relations": { "item_type_list": {…}, "type_list": {…}, "with_relation_list": {…}, "direction_list": {…} }
}
```

### Identity and scope

| Key | Values seen live | Meaning |
|---|---|---|
| `FilterId` | `"763"`; `"0"` for new | |
| `FilterName` | text; `""` for new | Unique across the whole system (see Save) |
| `WorkItem` | `"SRS"` | Type code: the filter's own type, or the one you sent if the filter is for all types |
| `obj_type_val` | `"Software Requirement"` | The **label** of `WorkItem` |
| `is_all_obj_type` | `"0"` / `"1"` | `1` = the filter is for every type (Save's `IsForAllWorkItem`) |
| `project` | `"-1"` / `"7509"` | `-1` = all projects; else the project the filter belongs to (Save's `ProjectId`) |
| `Viewer` | `"-1"` public · `"-25"` shared · **owner's user id** (`"19"`) private · `"-22"` on a new filter | Who sees it. ⚠️ A private filter is **not** `-22` when read: it's the owner's user id. `-22` means "the caller" only when saving |
| `shared_groups` | `""` / `"1670"` | Group ids when `Viewer` is `-25` (comma-separated) |
| `Is_SystemFilter` | `"false"`; `""` on a new filter | System filters can't be changed or deleted |
| `report_level` | always `"1"` | Not known (Q) |

### Conditions

| Key | Meaning |
|---|---|
| `lstCriteria.field` | One or many conditions, in order. Numbered 1, 2, … by position (the pattern and Save's error messages use these numbers) |
| ` @name` | Field code (from `fields.val[].@code`) |
| ` @operand` | `=`, `like`, `between`, `>=`, … (which ones are valid per type: see [Save](qw-save-filters.md#operands-by-field-type-live)) |
| ` @value` | The value. On a list field, a web-made filter stores values **comma-separated with a trailing comma** (`"Under Review,"`); an API save stores exactly what you sent (`"Under Review"`). Both run the same |
| ` @start_date` / `@end_date` | `dd/MM/yyyy` for `between` on a date; `@value` is then `""` |
| ` @start_time` / `@end_time` | Always `""` in what was read |
| ` @condition` | `AND` / `OR` / `""`. Ignored when `Criteria_Pattern` is set (Q) |
| ` @ref_table` | **Filled in by Orcanos**: the list the field uses (`REF_SRS_STATUS`, `REF_YESNO`); `""` for non-list fields |
| ` @column_type` | **Filled in by Orcanos**: `ComboString` (list), `Date`, … |
| `Criteria_Pattern` | How conditions combine, by number: `"(1)"`, `"(1 AND 2)"`. `""` = none (then plain AND? Q) |
| `UserCriteria` | **Free SQL** from the old editor, e.g. `project_id in (7506,9123,…)` on 713. [QW_Save_Filters](qw-save-filters.md) refuses it. See trap 1 |
| `FilterByItem` | Always `""` in what was read (Save's `filter_by_item`; Q) |
| `lstPreSelectedItems` | Always `null` in what was read (Q) |

### Relation condition (`lstRelation.link`, one or many)

Filter 860 *orphan SRS* = SRS **without** a trace to a Test Case, either direction:

```json
{ "@type": "", "@direction": "BOTH", "@with_relation": "WITHOUT", "@item_type": "T_CASE", "@condition": "" }
```

| Attribute | Values (from `relations.*`) |
|---|---|
| `@type` | Trace type code from `relations.type_list` (`RISK_MITIGATION`, `COPY_AS_LINK`, …); `""` = any |
| `@direction` | `BOTH`, `UPSTREAM` (filter results are the source), `DOWNSTREAM` (filter results are the target) |
| `@with_relation` | `WITH` / `WITHOUT` traceability |
| `@item_type` | The other side's type code (`relations.item_type_list`) |

### Sort and columns

| Key | Meaning |
|---|---|
| `lstOrderBy.field` | One or many `{@name, @operation: "asc"|"desc"}`, in priority order. `TreeViewOrder` = Orcanos *Treeview order* (713). `null` = none |
| `xmlFields.val[]` | **The selected columns, in column order.** `@code` = field code, `@label` always `"y"`. A new filter (`FilterId` 0) comes with the type's **default columns** (SRS: Key, Name, Defect_name, Defect_status, Status, Assigned To, Created/Updated …) |

### Traced Items Info and test-run options (editor ticks)

| Key | Meaning (Q where marked) |
|---|---|
| `IncludeTracedInfo` | `1` = the *Traced Items Info* column is included (`traced_items_list` is then in `xmlFields`) |
| `traced_info_show_keys` / `traced_info_show_keys_name` | Show the key / key + name in Traced Items Info |
| `traced_info_use_hyperlink` | Keys as links |
| `traced_info_wrapping` | Wrap the cell |
| `traced_other_version` | `1` = include traced items **from all versions** (Note #4: needed for cross-project traces) |
| `traced_info_workitems` | Comma-separated type codes to include in Traced Items Info (all types by default) |
| `include_test_results` | `1` on 853 *SRS with validation results* (Q) |
| `trun_test_defects`, `trun_last_exec_for_each_cycle`, `trun_last_exec_in_last_cycle` | Test Run filter options (Q) |
| `show_copy_as_link` | Include *Copy As Link* rows (Q) |
| `Embed_Filter_Hyperlinks` | `1` on every filter read (Q) |

### Editor lists (same on every read for the same type)

| Key | Content |
|---|---|
| `fields.val[]` | **Every field the type offers for conditions / columns**: `@code` → `@label` (title), `@is_special` (always `"0"` seen). SRS: ~85, DOC: 85. Use it to check a field code before a save, and to show titles |
| `groups.val[]` | Every user group: `@code` (id, for `SharedGroups`) → `@label` |
| `relations.item_type_list.val[]` | Every type code → label |
| `relations.type_list.val[]` | The tenant's trace types (orca60: AUDIT, CAPA, … RISK_MITIGATION, SRS_->_PRS *Test Verification*, WHERE_USED) |
| `relations.with_relation_list` | `WITH` / `WITHOUT` |
| `relations.direction_list` | `BOTH` / `UPSTREAM` / `DOWNSTREAM` |

## Traps

1. **`UserCriteria` (free SQL) can't be saved back.** [QW_Save_Filters](qw-save-filters.md) refuses `user_criteria`
   (live). If the Suite rebuilt and saved such a filter without it, the filter would quietly return **more** items.
   If `UserCriteria` is not empty: show the filter read-only and send the user to the Orcanos UI.
2. **One-or-many shape.** Normalise every `field` / `link` / `val` to a list.
3. **"You do not have access to the requested Filter."** usually means a wrong `WorkItem`, not missing rights.
4. **A private filter's `Viewer` is the owner's user id** (`19` = `orca`), never `-22`. Map: `-1` → public,
   `-25` → shared, anything else → private (owned by that user).
5. `obj_type_val` is the label and `WorkItem` the code. Don't mix them up when calling other endpoints.

## See also

[QW_Save_Filters](qw-save-filters.md) · [QW_Delete_Filter](qw-delete-filter.md) · [GetFilterList](get-filter-list.md) ·
[QW_Get_Filter_Results](qw-get-filter-results.md) · [filter-result-fields.md](filter-result-fields.md) (what the column codes mean)
