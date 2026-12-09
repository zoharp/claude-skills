# Create or Update a Filter — QW_Save_Filters

Creates a saved filter (`FilterId` 0) or **replaces** an existing one. It checks the same rules as the Orcanos web
filter editor and returns the filter id. To build or check the definition, read it first with
[QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md).

> ✅ **Live orca60, 2026-12-09** (account `orca`, project 7509). Two throw-away filters were created, updated and
> deleted:
> - **880** (private, SRS): criteria, date range, relation, rename to public / all projects, back to private;
> - **881** (shared with group 1670, all types, label *Embedded*).
>
> Each save was read back with QW_GetFilter_Add_Edit and run with QW_Get_Filter_Results. Every error row below was
> produced live.
>
> ⚠️ **Open: columns of an API-made filter come back hidden.** Run with QW_Get_Filter_Results, the filter returns
> its columns, but every one has `Visible: "N"` and `Order: "999"`. That held for every `<Column>` value tried
> (`Y-0`, `Y`, `y`). A web-made filter (763) returns them `Visible: "Y"` with `Order` 0, 1, 2 … Any Suite screen that
> hides `Visible: "N"` fields (risk Detail view, Note #87) would show nothing. With an empty `<Column/>` the fields are
> left out of the result altogether. See the questions.

## Endpoint

```
POST <base>/api/v2/Json/QW_Save_Filters
Content-Type: application/json
Authorization: Basic <base64(username:password)> OR Bearer <api-key>
```

## Request

```json
{
  "FilterId": 0,
  "FilterName": "Open requirements",
  "ProjectId": "7509",
  "ObjectType": "SRS",
  "FilterXML": "<Filter><criteria_fields><field name=\"Obj_status\" operand=\"=\" value=\"Under Review\"/></criteria_fields><order_by><field name=\"Obj_name\" operation=\"asc\"/></order_by><Column Name=\"User_Prefix\">Y-0</Column><Column Name=\"Obj_name\">Y-1</Column></Filter>",
  "FilterUser": "-22",
  "SharedGroups": "",
  "IsForAllWorkItem": "0",
  "FilterLabelId": 0
}
```

| Field | Type | Required | Notes (live) |
|---|---|---|---|
| `FilterId` | **int** | no | `0` = new; else the id to replace. An unknown id → `"Filter 999999 does not exist."` |
| `FilterName` | string | **yes** | ≤ 255 chars, **unique across the whole tenant**. A clash → `"A filter named '…' already exists."` (it clashes with itself too when you save it again as new) |
| `ProjectId` | string | **yes** | A project you belong to, or `"-1"` = all projects. `"0"` → `"ProjectId must be a project id or -1 (all projects)."` |
| `ObjectType` | string | **yes** | Type **CODE**. A label → `"ObjectType must be a work item type code, e.g. REQ."`. May be `""` when `IsForAllWorkItem` = `"1"` (live: 881) |
| `FilterXML` | string | **yes** | The definition, see below |
| `FilterUser` | string | **yes** | `"-22"` private (the caller) · `"-1"` public · `"-25"` shared with `SharedGroups` |
| `SharedGroups` | string | when `-25` | Group ids, comma-separated (from the editor's `groups`). Missing → `"SharedGroups is mandatory."` |
| `IsForAllWorkItem` | string | no | `"1"` = every type, `"0"` (default) = only `ObjectType` |
| `FilterLabelId` | **int** | no | Filter label (folder) to put it in, `0` = none. Ids come from [GetFilterList](get-filter-list.md) `IncludeFilterLabels=1` → `LabelID` (orca60: 1 *All filters*, 3 *Embedded*). With `0` the new filter showed under *All filters* (id 1) |

## Response

```json
{ "IsSuccess": true, "Data": 880, "Message": "Filter saved.", "HttpCode": 200 }
```

`Data` is the filter id (an **int**). An update answers with the same id. Every answer is **HTTP 200**. On a
failure `IsSuccess` is false, `HttpCode` is 500, and `Data` = `Message` = the reason (a **string**). The swagger
documents a viewer licence answering HTTP **400** `Permission issue.`; not tried.

## FilterXML

```xml
<Filter>
  <criteria_fields>
    <field name="Created_date" operand="between" start_date="01/01/2020" end_date="31/12/2020" condition="AND"/>
    <field name="Obj_status" operand="=" value="Under Review"/>
  </criteria_fields>
  <criteria_pattern>(1 AND 2)</criteria_pattern>
  <order_by>
    <field name="Obj_name" operation="desc"/>
    <field name="Created_date" operation="asc"/>
  </order_by>
  <relations>
    <link type="" direction="BOTH" with_relation="WITHOUT" item_type="T_CASE" condition=""/>
  </relations>
  <Column Name="User_Prefix">Y-0</Column>
  <Column Name="Obj_name">Y-1</Column>
</Filter>
```

| Element | Notes (live) |
|---|---|
| `criteria_fields/field` | `name` must be a field of the type (`fields.val[].@code`). Otherwise → `"FilterXML criteria 1: field 'No_such_field' does not exist."` (numbered by position). Don't send `ref_table` / `column_type`: Orcanos fills them in |
| `criteria_pattern` | Numbers, AND, OR and brackets only. Otherwise → `"FilterXML criteria_pattern may contain only criteria numbers, AND, OR and brackets, e.g. (1 AND 2) OR 3."`. Stored as sent |
| `order_by/field` | `name` + `operation` `asc` / `desc`; several allowed |
| `relations/link` | Same attributes as read (`type`, `direction`, `with_relation`, `item_type`, `condition`). Saved and read back unchanged (live, SRS WITHOUT T_CASE) |
| `Column` | The selected columns in order; stored in `xmlFields` in that order. The text value (`Y-0` per swagger) doesn't change anything that could be seen (columns still hidden, see the warning above) |
| `user_criteria` | **Refused**: `"FilterXML: user_criteria (a free SQL condition) is not accepted by the REST API."` |
| `filter_by_item` | Not tried |
| Bad XML | `"FilterXML is not valid XML: Unexpected end of file … Line 1, position 26."` |

Escape the XML (`&gt;` `&lt;` `&amp;` `&quot;`): it is XML inside a JSON string.

### Operands by field type (live)

| Field type | Accepted | Refused |
|---|---|---|
| **Date** (`Created_date`) | `=`, `>=`, `between` (with `start_date` + `end_date`, `dd/MM/yyyy`), `today` | `>`, `!=`, `like`, `in`, `after`, `before`, `last` → `"FilterXML criteria N: operand '>' is not valid for a date field."` |
| **List** (`Obj_status`) | `=` (one value, the label as shown) | not tried |
| Text, number, user | not tried | |

`between` was checked by running: Created 2020 + Status *Under Review* returned SR-21169 (created 27/10/2020), the one right row.

## Update = replace

A save with an existing `FilterId` **replaces the whole definition**. Anything you leave out is gone: saving
880 with only a `<relations>` block dropped its criteria and sort (live). To change one thing:
1. read the filter with QW_GetFilter_Add_Edit;
2. rebuild the **full** FilterXML (criteria + pattern + sort + relations + every column);
3. change what you need, then save.

Name, owner kind, project and type are changed the same way. Live: private / 7509 → public / all projects
(`project` `-1`, `Viewer` `-1`), then back.

## Permissions (swagger; only the owner path was run)

- New **private**: *Add Private Filter*. New **public / shared**: *Add Public Filter* (in `ProjectId`, or any project
  for `-1`).
- Update: the **owner**, or *Edit Public Filter* for a public / shared filter you can see. Changing the kind also needs
  the matching Add permission.
- **System filters can't be changed.** A viewer licence never can.

## Traps

1. **A filter with `UserCriteria` (free SQL) can't be round-tripped.** It's refused, and if you dropped the SQL the
   filter would come back wider.
2. **Update = replace.** See above.
3. **Columns come back hidden** (`Visible: "N"`, `Order: "999"`) when the filter was saved through this API. Open.
4. **The name is unique across the tenant**, so a copy needs a new name.
5. `FilterId` / `FilterLabelId` are **ints**, everything else is a string. Read `IsSuccess`, never the HTTP code.
6. A filter that a Suite panel uses (matrix level, DHF Documents filter, Asset filter …) changes what that panel
   reads. Removing a column can break column-based joins (Notes #34, #62).

## See also

[QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md) · [QW_Delete_Filter](qw-delete-filter.md) ·
[GetFilterList](get-filter-list.md) · [QW_Get_Filter_Results](qw-get-filter-results.md)
