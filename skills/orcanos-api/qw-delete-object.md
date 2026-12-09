# Delete a Work Item — QW_Delete_Object

Deletes one work item (requirement, test case, paragraph …). The API form of the Orcanos UI's
**Delete Work Item** window ("Are you sure you want to delete …?" + **Delete from older versions** tick +
the red note *test run data, traceability and attachments will be lost*).

> ✅ **Live orca60 2026-11-27 (SR-21110, DHF document view):** `IsSuccess: true` and the item went to the Orcanos
> **recycle bin** — but `QW_Get_Object_View` by id **still answers** the deleted item. So a read-back by id can't
> confirm a delete: trust `IsSuccess`, then re-read the list / outline (a filter or Get_Children leaves it out).
>
> Request shape read from the orca60 swagger (`/orca60/api/swagger/docs/v2`, 2026-11-27). Still unknown: the
> `Data` int, what `Get_Summary_Ind = 1` returns, a re-delete of an item already in the recycle bin.

## Endpoint

```
POST <base>/api/v2/Json/QW_Delete_Object
Content-Type: application/json
Authorization: Bearer <api-key> OR Basic <base64(username:password)>
```

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`. Swagger tag *Work Items*, body
parameter `DelObj` (definition `Delete_Object`).

## Request body

```json
{ "ID": 14232, "Version": 1075, "Delete_All_Versions_Ind": 0, "Get_Summary_Ind": 0 }
```

| Field | Type | Notes |
|---|---|---|
| `ID` | int | The item id (the number in `SR-14232`, not the key) |
| `Version` | int | The project **version ID** (`Ver_id`, e.g. 1075) the delete is made in |
| `Delete_All_Versions_Ind` | int 1/0 | **1** = delete from **every** version (1, 2, 3 … up to the current one) — the UI's *Delete from older versions* ticked. **0** = delete from `Version` and the later ones only; older versions keep the item |
| `Get_Summary_Ind` | int 1/0 | "summary indicator" per swagger; meaning unknown — send 0 |

## Response

Success (200): `{ "IsSuccess": true, "Data": <int>, "Message": "...", "HttpCode": 200 }`.
Refusal / error: `IsSuccess: false`, reason in `Message` or `Data.ErrorInfo` (500 shape `XMLError`).

## When an item may be deleted (traceability-matrix rule, user 2026-11-27)

Checked on the server, live, right before the call — the UI button is only a hint:
- **D** letter on the item's type in its project (QW_Login `Item_type[].Permission`, see
  [qw-login.md](qw-login.md)); empty letters = unknown = allowed (Orcanos still enforces); Viewer never;
- **not frozen**: `QW_Get_Object_View` `Data.Freeze` / `Data.Status_is_freeze`, or the status is an IsFreeze
  status of the type ([get-item-statuses.md](get-item-statuses.md));
- **routing state not Approved** (also Released / Effective) — the form's `Routing_State` field; without
  one, the status text.

Reference: traceability-matrix `src/backend/item_delete.py`, routes `POST /api/matrix/{id}/delete-item` and
`DELETE /api/dhf/{id}/documents/{doc}/items/{item}`; client `OrcanoClient.delete_object()`.

## Example (Python, httpx)

```python
async def delete_object(base, auth, item_id, ver_id, all_versions=False):
    async with httpx.AsyncClient(timeout=30) as c:
        r = await c.post(f"{base}/api/v2/Json/QW_Delete_Object",
                         headers={"Authorization": auth, "Content-Type": "application/json"},
                         json={"ID": int(item_id), "Version": int(ver_id),
                               "Delete_All_Versions_Ind": 1 if all_versions else 0, "Get_Summary_Ind": 0})
    data = r.json()
    if not data.get("IsSuccess"):
        d = data.get("Data") if isinstance(data.get("Data"), dict) else {}
        raise RuntimeError(data.get("Message") or d.get("ErrorInfo") or "Delete failed")
    return data
```

## See also
- **⚠️ Before writing — [`../Orcanos-infra/orcanos-change-rules.md`](../Orcanos-infra/orcanos-change-rules.md)**: every add / edit / delete checks ALL the rules (letter, readable, In Work, Approved, frozen incl. status, container) — never just one or two.

- [qw-delete-trace.md](qw-delete-trace.md) — delete only a traceability link
- [qw-get-object-view.md](qw-get-object-view.md) — read back / Freeze flag
- [qw-update-item.md](qw-update-item.md) — the edit counterpart
