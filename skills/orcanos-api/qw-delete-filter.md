# Delete a Filter — QW_Delete_Filter

Deletes a saved filter. If dashboards or alerts use the filter, the first call deletes **nothing** and answers
`HttpCode` 409 with the reason. Sending it again with `IsForceDelete` `"1"` deletes the filter **and** those dashboard
items and alerts.

> ✅ **Live orca60, 2026-12-09**: deleted the throw-away filters 880 (`IsForceDelete` 0) and 881 (`IsForceDelete` 1,
> nothing used it). Both are really gone: GetFilterList no longer lists them, and QW_GetFilter_Add_Edit answers
> *does not exist*. They are not in a recycle bin. **Not tried:** the 409 "in use" answer (no dashboard or alert used
> the test filter), deleting someone else's or a system filter, a viewer licence.

## Endpoint

```
POST <base>/api/v2/Json/QW_Delete_Filter
Content-Type: application/json
Authorization: Basic <base64(username:password)> OR Bearer <api-key>
```

## Request

```json
{ "FilterId": "880", "IsForceDelete": "0" }
```

| Field | Required | Notes (live) |
|---|---|---|
| `FilterId` | **yes** | String, a whole number > 0. `"abc"` → `"FilterId must be a whole number greater than 0."` |
| `IsForceDelete` | no | `"0"` (default) or `"1"`; `"2"` → `IsForceDelete must be "0" or "1".` (`true` / `false` are accepted per the swagger; not tried) |

## Response

Every answer is **HTTP 200**: read `IsSuccess` + `HttpCode`.

| Case | `IsSuccess` | `HttpCode` | `Data` | `Message` |
|---|---|---|---|---|
| Deleted (live) | true | 200 | `"Filter 'ZZ API skill test 2026-12-09' deleted."` | `""` |
| Doesn't exist / already deleted (live) | false | 500 | `"Filter 880 does not exist."` | same |
| Bad parameter (live) | false | 500 | the reason | same |
| In use, `IsForceDelete` 0 (swagger) | false | **409** | XMLError object | the reason (which dashboards / alerts) |
| Viewer licence (swagger) | | HTTP **400** | | `Permission issue.` |

⚠️ On success the text is in **`Data`** and `Message` is empty. On failure it is in both.

## After a delete

- [QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md) → `"Filter 880 does not exist."` (`IsSuccess` false).
- [QW_Get_Filter_Results](qw-get-filter-results.md) → **`IsSuccess: true`, `Data: "No filters found"`**. A Suite
  panel pointing at a deleted filter therefore sees a *successful* empty answer, not an error. Treat
  `Data == "No filters found"` as "filter missing".
- [GetFilterList](get-filter-list.md) no longer lists it.

## Permissions (swagger; only the owner path was run)

The filter's **owner**, or *Delete Public Filter* (in the filter's project) for a public / shared filter you can
see. **System filters can't be deleted.** A viewer licence never can.

## Rules for a caller

1. Send `IsForceDelete` `"0"` first. On 409, show the reason and ask the person. Send `"1"` only after they confirm,
   because it also deletes **their dashboard items and alerts**.
2. Before deleting, check no Suite panel or setting stores this filter id (matrix levels, DHF Documents filter, Asset /
   Training / BOM settings …). The panel would go silently empty (see above).
3. There is no undo: the filter is not kept in a recycle bin.

## See also

[QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md) · [QW_Save_Filters](qw-save-filters.md) ·
[GetFilterList](get-filter-list.md) · [QW_Get_Filter_Results](qw-get-filter-results.md)
