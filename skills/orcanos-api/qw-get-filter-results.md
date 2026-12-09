# QW_Get_Filter_Results — Query Work Items

## Endpoint

```
POST <base>api/v2/Json/QW_Get_Filter_Results
Authorization: Basic <base64(username:password)> OR Bearer <api-key>
Content-Type: application/json
```

**Auth:** Use **Basic HTTP Auth** or **API Key** — see [main skill](SKILL.md) for details.

---

## ⚠️ Critical: Pagination Settings

**For pagination to work correctly with accurate total record counts, you MUST use:**

```json
{
  "IsNewPaging": "0",
  "IsReturnPageCount": "yes"
}
```

This is **the only combination** that returns both paginated rows AND accurate `Total_records`.

**What breaks pagination:**
- `IsNewPaging: "1"` → `Total_records` becomes unreliable
- `IsReturnPageCount: "0"` → No total count returned
- `IsReturnPageCount: "1"` (numeric) → API returns empty Data (error!)

See [Pagination & Return Types](#pagination--return-types) section below for full details.

---

## Request Body

```json
{
  "Filter_id": "839",
  "Page_no": "1",
  "Page_Size": "50",
  "Item_Type": "MR_REQ",
  "Version_id": "434",
  "Filter_By": "",
  "Order_By": "",
  "IsNewPaging": "0",
  "IsReturnPageCount": "yes",
  "DashboardItemId": "0",
  "IncludeProtectedCol": "true"
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `Filter_id` | string | **Yes** | Saved filter ID from Orcanos UI |
| `Page_no` | string | No | 1-based page number (default: "1") |
| `Page_Size` | string | No | Items per page (default: "50") |
| `Item_Type` | string | No | REQ, TC, DEF, etc. See Item Types table below |
| `Version_id` | string | No | Project version ID from `QW_Login` |
| `Filter_By` | string | No | SQL WHERE fragment (appended to filter's WHERE) |
| `Order_By` | string | No | Bare `ColumnName ASC\|DESC` — **no brackets, no "ORDER BY" keyword**, commas for multiple columns (`"Priority DESC, Created_date ASC"`), ASC is the default (per Orcanos KB: qw_get_filter_results-rest-api). ⚠️ `[Updated_date] DESC` (bracketed) returned **HTTP 400 `"The requested sort order is invalid."`** (2026-09-16) — that's invalid syntax, not proof the field doesn't work. The correct bare form is untested live; verify before relying on it. |
| `IsNewPaging` | string | No | **MUST be `"0"`** (string) for correct pagination with Total_records |
| `IsReturnPageCount` | string | No | **MUST be `"yes"`** (string) to get both rows AND accurate total count. NOT "0" or "1" |
| `DashboardItemId` | string | No | Dashboard context (optional) |
| `IncludeProtectedCol` | string | No | Swagger type **bool**: `true` = include the **protected columns of DMS items**. Default false |

**Live answers (orca60, 2026-12-09, filter 763, Version 434)**: every answer is HTTP 200, so read `IsSuccess` + the TYPE of `Data`:

| Case | `IsSuccess` | `Data` |
|---|---|---|
| Rows | true | object `{Object[], Total_records, Current_page, Page_size, Info}` (all strings) |
| No matching rows (`Filter_By` matches nothing) | true | **string** `"No results found"` (= `Message`) |
| **Filter id doesn't exist / was deleted** | **true** | **string** `"No filters found"`. ⚠️ looks like success: a panel on a deleted filter goes silently empty |
| `Filter_By` with anything but conditions (`1=1; drop table x`) | false, HttpCode 500 | `"Filter_By must be conditions like: Field_name like N'%text%' AND Status = N'Open' (only columns, comparisons, AND/OR/NOT, brackets, IS NULL, IN)."` (≤ 4000 chars) |
| `Order_By` **bare** `Obj_name desc` | true | rows (accepted) |
| `Order_By` **bracketed** `[Obj_name] desc` | false, 500 | XMLError *An unexpected error occurred…* |
| `IsNewPaging "1"` + `IsReturnPageCount "1"` | true | **empty string** `""` (confirms the pagination rule above) |
| Version not yours / unknown (`Version_id 1`) | false, 500 | `"Version not found. "` |
| **No `Item_Type`** | false, 500 | XMLError *Object reference not set to an instance of an object.* → treat `Item_Type` as **required** |
| `IncludeProtectedCol: true` on SRS | true | same fields (only matters for DMS) |

Per row: `{Id, Type, Allow_edit, Version, Allow_branch, Freeze, Field[]}`. `Version` is the item's **own** version
(341), not the `Version_id` you sent (434). `Field[]` = the 7 plumbing fields (`ID`, `Original_id`, `IsHead`, `IsBranch`,
`IsLink`, `DMS_Revision`, `DMS_Routing_State`, all `Visible: "N"`) + the filter's columns.

⚠️ **Columns of a filter saved through [QW_Save_Filters](qw-save-filters.md) come back `Visible: "N"`, `Order: "999"`**.
A web-made filter returns them `Visible: "Y"` with `Order` = position in its column list (763: Key 0, Name 1, Status 2, Assigned To 3, …).
Code that hides `Visible: "N"` shows no columns for an API-made filter (open, 2026-12-09).

---

## Item Types

| Code | Meaning |
|---|---|
| `PRT` | Part / Product (top-level item) |
| `PI` | Part Instance (child of PRT — "usage" row) |
| `CR` | Change Request / ECO |
| `REQ` | Requirement |
| `TC` | Test Case |
| `TS` | Test Suite |
| `TSK` | Task |
| `DOC` | Document |
| `DEF` | Defect / Bug |

Must match the filter's configured type. Filter returns empty if types don't match.

---

## Field name quirks by item type

Not all item types use the same field names. When extracting name/title:

| Item Type | Name Field | Notes |
|---|---|---|
| REQ, TC, TSK, PRT, DOC | `Obj_name` | Standard |
| DEF (Defect) | `Synopsis` | Different field |

**Always try both when generic:**
```js
function getItemName(item) {
  return fieldValue(item, 'Obj_name') || fieldValue(item, 'Synopsis') || 'Unnamed';
}
```

---

## ⚠️ `Traced Items Info` — THREE shapes, one of them is HTML

This is the field the whole trace graph is built on (each item's onward links). Orcanos
returns it in **three different shapes, and one value can mix them**, depending on the
item type and how the filter's column is configured:

| Shape | Example |
|---|---|
| Plain key | `SR-4444` |
| Key + trailing text | `TC-44333 (Pass)` · `TC-8789 (7678)` |
| **An `<a>` hyperlink** | `<a target='_blank' href='#@#332/items/view?Item=REQ&ItemId=26521' class='blue-link traced_items_list' data-item-type='REQ' data-item-id='26521'> PR-26521</a>` |

**Only the KEY is ever wanted** — `PR-26521`, `TC-44333`. Rules learned the hard way:

- **Never `part.split()[0]` the raw value.** On the hyperlink shape that returns `"<a"`,
  which matches no item — so the trace silently doesn't resolve and the chain reads as a
  gap. The bug is invisible: no error, just a missing link.
- **Strip tags *before* splitting, and treat `</a>` (and `<br>`, `</li>`, `</p>`) as an
  item separator** — two hyperlinks are not always comma-separated.
- **Strip and decode in a loop.** The value can be **double-encoded** (`&lt;a href=…`), so
  a decode pass can itself produce markup that still needs stripping.
- **Don't sweep the raw text for `-(\d+)` to get ids.** Attributes like
  `data-item-id='26521'` and `class='blue-link'` sit in the same string. Extract the keys
  first, then take the number from each key.
- **Text after the key is not part of the key** — `(Pass)` is a run result, `(7678)` is the
  internal id. Cut at the first whitespace/paren *after* a `PREFIX-digits` token.

Key shape is `[A-Za-z][A-Za-z0-9_]*-\d+` — the prefix can carry an underscore (`MR_REQ-26514`).

```js
const TAG = /<[^>]+>/g;
const BREAK = /<\/\s*(?:a|p|div|li|tr|span)\s*>|<\s*br\s*\/?>/gi;
const KEY = /[A-Za-z][A-Za-z0-9_]*-\d+/;

function tracedKeys(text) {
  let s = String(text || '');
  for (let i = 0; i < 3; i++) {                  // strip ⇄ decode until stable
    const before = s;
    if (s.includes('<') && s.includes('>')) s = s.replace(BREAK, ' , ').replace(TAG, ' ');
    s = decodeEntities(s);
    if (s === before) break;
  }
  return s.split(/[,;\n]+/)
          .map(p => (p.match(KEY) || [p.trim().split(/\s+/)[0]])[0])
          .filter(k => k && k.toLowerCase() !== 'none');
}
```

Matching is symmetric: the child item's own `Key` may also read `TC-8789 (7677)`, so put
**both sides** through the same prefix extraction before comparing.

---

## Success Response

```json
{
  "IsSuccess": true,
  "Data": {
    "Object": [
      {
        "Id": "12345 (9876)",
        "Type": "REQ",
        "Field": [
          { "Name": "Obj_name", "Title": "Name", "Text": "User Login", "Web_order": 1 },
          { "Name": "Status", "Title": "Status", "Text": "2", "Display_text": "Approved", "Web_order": 3 },
          { "Name": "Owner", "Title": "Owner", "Text": "zohar", "Web_order": 5 }
        ]
      }
    ],
    "Total_records": 127
  }
}
```

### Extract field values

Each item's `Field` is an array of field objects:

| Property | Meaning | Use |
|---|---|---|
| `Name` | `table.field` name (e.g. `Obj_name`, `DMS_Revision`) | **Match on this** — stable across tenants. ⚠️ **Unless it starts with `CS`** — that's a per-tenant custom slot; see below |
| `Title` | Human-readable label | Display to user (tenant-customisable — unsafe as a key) |
| `Text` | The value. For some picklists the internal code, for others already the label | Varies per field |
| `Display_text` | Picklist label (when present) | **Prefer this for display** |
| `Type` | Widget hint: `text` / `numeric` / `date` / `combobox` / `multiSelect` / `richEditor` | ⚠️ Not a parse guarantee — a `text` field can hold HTML |
| `Visible` | `Y`/`N` — belongs in a user-facing field list | Hide `N` (`ID`, `IsLink`) |
| `Order` | Position in the **field catalogue** | ⚠️ **Alphabetical by `Title`** — never use it for column order |
| `Web_order` | Grid column order — **non-unique**, `null` off-grid | See the stable sort below |

### ⚠️ A `Name` starting with `CS` is a CUSTOM field, not a system field

Every field object falls into one of two classes, and the `Name` tells you which:

| `Name` | Class | Match on |
|---|---|---|
| `CS354`, `CS21`, `CS1027`, … (`CS` + digits) | **Custom field** — a per-tenant slot | `Title` |
| Anything else (`Obj_name`, `DMS_Revision`, `traced_items_list`, …) | **Orcanos system field** — stable everywhere | `Name` |

```js
const isCustomField = f => /^CS\d+/i.test(f.Name || '');
```

Why it matters: **the slot number is assigned per tenant.** `CS354` is *Signers List* on orca60 and
may be an entirely unrelated field on the next account. Code that matches `f.Name === 'CS354'` works
on the tenant it was written against and silently reads the wrong column — or nothing — on every
other one. No error; just a wrong or blank value.

So:
- **Never hard-code a `CS<n>` name.** Match the custom field on its `Title`, or resolve the
  slot→meaning mapping for that tenant from
  [QW_Get_Item_Add_Edit](qw-get-item-add-edit.md).
- **Never persist a `CS<n>` name** in config, a saved panel, or a cache that another account reads.
- The inverse holds for system fields: their `Name` **is** stable, while `Title` is
  tenant-customisable — so match those on `Name`, never on `Title`.
- A field not listed in the dictionary is custom *by definition* — but only a `CS`-prefixed `Name`
  says so from the response alone.

> 📖 **[filter-result-fields.md](filter-result-fields.md) documents all ~46 system fields** —
> what each one means, which sentinel counts as "empty", the tree-vs-trace fields, the routing /
> ECO / revision groups, and the three-different-names-for-one-type trap. Read it whenever you're
> deciding which columns to show or what a value means.

**Safe field extractor:**
```js
function fieldValue(item, nameOrTitle) {
  const f = item.Field?.find(f => 
    f.Name === nameOrTitle || f.Title === nameOrTitle
  );
  // Prefer Display_text for picklists; fall back to raw Text
  return f?.Display_text || f?.Display || f?.Text || f?.Value || '';
}
```

**Grid columns, in the filter's order.** `Web_order` is non-`null` only on the fields the filter
shows, and it **is not unique** — a real response carries `Web_order: "1"` on both *Name* and
*Start Date*. Sort with the API's own array order as the tiebreak, never on `Order`:

```js
const columns = item.Field
  .map((f, i) => ({ f, i }))                        // keep API order as tiebreak
  .filter(({ f }) => f.Web_order != null)           // only the filter's grid columns
  .sort((a, b) =>
    (parseInt(a.f.Web_order, 10) - parseInt(b.f.Web_order, 10)) || (a.i - b.i))
  .map(({ f }) => f);
```

---

## Parse Item ID

The `Id` field is a string like `"12345 (9876)"`. The parenthetical number is the canonical numeric id:

```js
function extractItemId(id) {
  const m = String(id ?? '').match(/\((\d+)\)\s*$/);
  return m ? m[1] : String(id).replace(/[^\d]/g, '');
}
```

---

## Build web links

```js
function itemUrl(baseUrl, versionId, type, itemId) {
  return `${baseUrl}web/${versionId}/items/view?Item=${encodeURIComponent(type)}&ItemId=${encodeURIComponent(itemId)}`;
}
// e.g. https://app.orcanos.com/orca60/web/438/items/view?Item=REQ&ItemId=9876
```

---

## Building a tree from a filter — parent column + *Treeview order* sort

A filter can return a containment tree (DMS Workspace → DMS Folder → …, BOM parts, document paragraphs) without
`Get_Children` on every node. Each row carries ONE of two parent columns. Read whichever the filter selects:

| Column (`Name` / `Title`) | Value | Resolve it by |
|---|---|---|
| `Parent_name` / *Parent Name* | `PROJECT-10045: Document Control`, `WrkSpc-20439: Archive #2`, `FOLDER-12518: …`: prefix + ID + name | the ID in the text (the type is in the prefix) |
| `Parent_original_id` / *Parent Original Id* | a bare number with no type, e.g. `26589` | the **project id** means top level. Otherwise match it to another row's **`Original_id`**, never its `ID`: a branched item has another ID per version (verified live, orca60 filter 735, 2026-11-13) |

A parent that no read returned (another item type) becomes a placeholder node, so its children stay grouped.

**Sort order: *Treeview order*.** A filter's **Sort** settings in Orcanos have a **Treeview order** option. With it,
rows come back in the product tree's own order, the order users see in Orcanos (user, 2026-11-13). A client that
draws a tree must **keep the API's row order** and never re-sort by name or key. Siblings then appear exactly as in
Orcanos. If an admin wants that order, they set *Treeview order* on the filter itself. It is not sent in
`Order_By` (how *Treeview order* maps to `Order_By` is unknown and untested). traceability-matrix Document Control
keeps filter order for both folders and documents (`doc_control_api._tree_raw`, `_place_docs`, the items route).

## Filter_By — SQL WHERE clauses

> ⚠️ **Since 2026-11-26 (live, orca60) Orcanos validates Filter_By:** only columns, comparisons, AND/OR/NOT,
> brackets, `IS NULL`, `IN (list)`, `LIKE`. Refused with *"Filter_By must be conditions like …"*: `ISNULL()`,
> `CAST()`, any function, `ID IN (select …)` (incl. `eco_items`, `dbo.fn_GetRootParentByCS21`). Use `ID LIKE '%123%'`
> and `(a >= x OR (a IS NULL AND b >= x))`. The sub-query examples below no longer work.

`Filter_By` is a SQL WHERE fragment appended to the filter's existing WHERE. Supports standard SQL operators.

### Examples

```sql
-- Exact match (string)
[Obj_name] = 'Widget A'

-- Partial text (case-insensitive)
[Obj_name] LIKE '%widget%'

-- Numeric field
parent_original_id = 39382

-- IN list
ID IN (1, 2, 3)

-- Subquery (Orcanos functions supported)
ID IN (select * from dbo.fn_GetRootParentByCS21('39382'))

-- AND combine
([Obj_name] LIKE '%foo%') AND (Status = 'Active')
```

### Rules

- Field names with spaces: use `[brackets]`
- System columns: bare names (e.g. `ID`, `parent_original_id`)
- Escape single quotes: double them (`'O''Brien'`)

---

## Pagination & Return Types

⚠️ **LOAD-BEARING SETTINGS:** This combination is the ONLY one that returns BOTH paginated rows AND accurate `Total_records`:

```json
{
  "IsNewPaging": "0",           // Must be "0" (string)
  "IsReturnPageCount": "yes"    // Must be "yes" (string) — NOT "0" or 1 (numeric)
}
```

### Why This Works

- `IsNewPaging: "0"` + `IsReturnPageCount: "yes"` returns full rows with pagination
- `IsNewPaging: "1"` makes `Total_records` echo `Page_Size` (wrong!)
- `IsReturnPageCount: "0"` returns no total count
- `IsReturnPageCount: "1"` (numeric) causes API to return empty Data (error!)

### What You Get

With the correct settings, the response includes:
```json
{
  "IsSuccess": true,
  "Data": {
    "Object": [...paginated rows...],
    "Total_records": 127          // Accurate total across all pages
  }
}
```

Use `Total_records` to calculate total pages:
```js
const totalPages = Math.ceil(Total_records / pageSize);
```

---

## Failure Responses

| HTTP | Meaning | Fix |
|---|---|---|
| `401` | Session expired | Re-authenticate via `QW_Login` |
| `200` + `IsSuccess: false` | API error | Check `data.Message` or `data.Data` |
| Empty `Data.Object` | Filter returned no results | Verify `Item_Type` matches filter config |

---

## Full Example (JavaScript + Proxy)

```js
const BASE = '/api/orcanos/';

async function fetchItems({
  filterId,
  versionId,
  itemType = 'REQ',
  page = 1,
  pageSize = 50,
  filterBy = ''
}) {
  const auth = sessionStorage.getItem('auth');
  const body = {
    Filter_id: String(filterId),
    Page_no: String(page),
    Page_Size: String(pageSize),
    Item_Type: itemType,
    Version_id: String(versionId),
    Filter_By: filterBy,
    IsNewPaging: '0',           // MUST be "0" — "1" breaks Total_records
    IsReturnPageCount: 'yes'    // MUST be "yes" — "0" or 1 (numeric) breaks it
  };
  if (filterBy) body.Filter_By = filterBy;

  const r = await fetch(BASE + 'filter', {
    method: 'POST',
    headers: {
      Authorization: auth,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify(body)
  });

  if (r.status === 401) throw new Error('Session expired');
  const data = await r.json();
  if (!data.IsSuccess) throw new Error(data.Data || data.Message || 'Filter failed');

  const items = data.Data?.Object ?? [];
  const totalRecords = parseInt(data.Data?.Total_records ?? items.length, 10);
  const totalPages = Math.ceil(totalRecords / pageSize);
  
  return {
    items,
    total: totalRecords,
    totalPages,
    hasMore: page < totalPages
  };
}
```

---

## See also
- [Work Item List Automation](../Orcanos-infra/orcanos-work-item-list-automation.md) — a list field based on work items comes back as its **shown text** (e.g. `25937-Test supplier`), never the stored item ID
- [../Orcanos-infra/orcanos-smart-description.md](../Orcanos-infra/orcanos-smart-description.md) — a Description column may hold a smart **template** (`FIELD_` / `FILTER_` anchors), not text
- [Main Skill](SKILL.md) — Base URL, auth, common patterns
- [QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md) / [QW_Save_Filters](qw-save-filters.md) / [QW_Delete_Filter](qw-delete-filter.md) — read, create / change, delete the filter itself
- **[Filter-result fields](filter-result-fields.md)** — the full `Field[]` dictionary: what every returned column means, per-field `Text` semantics, the `Order` / `Web_order` traps, and the item envelope (`Type` / `Version` / `Freeze` / `Allow_edit`)
- [QW_Login](qw-login.md) — Authenticate and fetch projects/versions
- [QW_Get_Item_Add_Edit](qw-get-item-add-edit.md) — resolve a **custom** field that isn't in the dictionary
