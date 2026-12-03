# Get a Single Item — QW_Get_Object

Fetches **one work item's full details** by id — every field (Name, Status, Priority, Version,
Assigned To, Description, custom fields…) as a flat `Field` array. Use it to render an item
**information card** (hover preview, side panel) or to enrich a bare id returned by
[QW_Get_Object_Relations](qw-get-object-relations.md) into a nameable node.

> ⚠️ **Deprecated upstream** in favour of a newer `Get_Object`. It still works on current
> instances (verified against orca60, 2026-07-11). Try `QW_Get_Object` first and fall back to
> `Get_Object` on a 404.
>
> 🔴 **Gone on orca60 since ~Nov 2026** (verified live 2026-11-07): `QW_Get_Object/<id>`, `?id=`, a POST, and
> `&ItemType=` all answer **404 "No HTTP resource was found"**. **`GET Get_Object/<id>`** (or `Get_Object?id=<id>`)
> works: `{"IsSuccess":true,"Data":{"Id":"27429","Field":[{"Name","Text"}…]}}` — only ~14 fields (Name, Design
> Status, Assigned To, Category, Version, Routing State, Last Test Run Result, Description …), `Name` only (no
> `Title`), and **no Created By / Created Date**. An unknown id answers 200 `IsSuccess:false` "Item not found.".
> The creator is not on `QW_Get_Object_View` or the Edit form (`QW_Get_Item_Add_Edit`) either — only a filter
> that selects `Created_by` returns it. `QW_Get_Object_View` does carry `Freeze` ("0"/"1").
> **No `Type` field either** (verified 2026-11-07, SRS 12851): code that read the type CODE off this answer
> (traceability-matrix `risk_api.orcanos_links`) got nothing. Get the code elsewhere: a filter row's
> `Object.Type`, or the `data-item-type='SRS' data-item-id='12851'` attributes Orcanos writes into a
> Traced Items Info hyperlink. Relations' `*_WorkItemCode` is the key PREFIX (`SR`), not the code.
>
> 💸 **Cost of the fallback chain** (re-checked live 2026-11-27): a client that tries `QW_Get_Object` path → `?id=`
> → POST before `Get_Object` spends **3 × 404 + 1 = 4 HTTP calls per item** on orca60 (`Get_Object` POST is 404
> too; path and `?id=` both answer). **Remember the (method, form) that answered per instance and try it first**,
> dropping it only when it stops answering — traceability-matrix `orcanos_client.get_object` + `_GET_OBJECT_FORM`.
> An `IsSuccess:false` from a route that exists ("Item not found.") means the item, not the form: don't try the
> other forms of the same method. If you only need a DOC's name / key / status, a filter row of that DOC already
> has `Obj_name`, `User_Prefix` (`DOC-18140 (8599)`), `Obj_status` — no per-item call at all.

**Reference:** https://help.orcanos.com/knowledgebase/qw_get_object-rest-api/

---

## Endpoint

The **id is a path segment** (verified against the live orca60 API):

```
GET  <base>/api/v2/Json/QW_Get_Object/<id>
Authorization: Basic <base64(username:password)>  OR  Bearer <api-key>
Content-Type: application/json
```

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`.
Auth: same options as every endpoint — see [SKILL.md](SKILL.md).

> The public knowledge-base article shows the id as a query parameter (`?id=<id>`). The live
> API accepts the **path form** `QW_Get_Object/<id>`. If an instance rejects the path form,
> fall back to `?id=<id>`, then to a POST with `{"id": <id>}`. This client tries all three.

---

## Request Parameters

| Parameter | Type | Required | Description |
|---|---|---|---|
| `id` | integer | **Yes** | The item's **display id** (e.g. `14230`) — the number before the parenthesis in `"14230 (9876)"`. |

> ⚠️ **Which id?** Pass the **display id** (`extract_item_id` → `14230`), not the internal link
> id. If a call returns nothing, retry with the internal id (`extract_link_id` → `9876`) — the
> accepted form varies by instance.

---

## Response

```json
{
  "IsSuccess": true,
  "Data": {
    "Field": [
      { "Name": "Name",        "Text": "The system shall record patient vitals" },
      { "Name": "Status",      "Text": "Approved" },
      { "Name": "Priority",    "Text": "High" },
      { "Name": "Version",     "Text": "2.0" },
      { "Name": "Assigned To", "Text": "Jane Doe" },
      { "Name": "Description", "Text": "<p>Full rich-text description…</p>" }
    ],
    "Id": "14230",
    "Action": "",
    "ALManalyticsBIurl": ""
  },
  "Message": "",
  "HttpCode": 200
}
```

| Field | Notes |
|---|---|
| `Data.Field` | Array of `{Name, Text}` pairs — the item's fields. **XML→JSON quirk:** a single field arrives as an object, not a 1-element array — wrap with `ensureArray()`. `Text` may be `null` or contain **HTML** (Description, rich-text) — strip tags for a plain card. |
| `Data.Id` | The item id, echoed back (may be `"14230"` or `"14230 (9876)"`). |
| `Data.Action` / `Data.ALManalyticsBIurl` | Usually empty; ignore for a card. |

Same `Field` shape as a `QW_Get_Filter_Results` item, so the same `fieldValue()` /
`_format_item` helpers work on `Data`.

`IsSuccess: false` → read `Message`. A missing/inaccessible id may return `IsSuccess: true`
with an empty `Field` — treat "no meaningful fields" as "not found".

---

## Extract fields (JavaScript)

```js
function ensureArray(v) { return Array.isArray(v) ? v : v == null ? [] : [v]; }

function fieldMap(getObjectData) {
  const out = {};
  for (const f of ensureArray(getObjectData?.Data?.Field)) {
    const name = f.Name || f.Title;
    const text = f.Text ?? f.Display_text ?? '';
    if (name) out[name] = String(text);
  }
  return out;                       // { Name, Status, Priority, Version, Description, … }
}

const stripHtml = s => String(s || '').replace(/<[^>]+>/g, ' ').replace(/\s+/g, ' ').trim();
```

---

## Rendering an item card

A hover/preview card typically shows:
- **Title** — `Name` / `Obj_name` / `Synopsis` (first non-empty), with the item **key** if known.
- **Type & Status** — as pills.
- **A few key fields** — Version, Priority, Assigned To (skip empty ones).
- **Description** — `stripHtml(Description)`, truncated.

Because one hover = one HTTP round-trip, **debounce** the hover (~250 ms) and **memoize** by id
so re-hovering the same item doesn't refetch.

---

## See also
- [../Orcanos-infra/orcanos-smart-description.md](../Orcanos-infra/orcanos-smart-description.md) — Description may be a **template** with `FIELD_<code>` / `FILTER_<id>` anchors (names, not values) — never show / feed to AI raw
- [SKILL.md](SKILL.md) — base URL, auth, XML→JSON quirks, `fieldValue()` helper
- [qw-get-object-relations.md](qw-get-object-relations.md) — the id-only relations this enriches
- [qw-get-filter-results.md](qw-get-filter-results.md) — batch item fetch via a saved filter
