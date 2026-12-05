# Get Every Form Field of an Item — QW_Get_Object_View

Returns **one work item's full form**: every field with its `Name` (internal, e.g. `CS94`),
`Title` (what the form shows, e.g. `Hazard`), `Type`, `Text` and `Code`. Prefer it over
[QW_Get_Object](qw-get-object.md) when you need field **titles** or picklist **labels**.

Verified live against orca60, RISK-25833 / Ver_Id 434 (2026-10-09).

---

## Endpoint

```
POST <base>/api/v2/Json/QW_Get_Object_View
Authorization: Basic <base64(username:password)>
Content-Type: application/json

{ "Item_id": "25833", "Item_Type": "RISK", "Ver_Id": 434, "IsParseDynamicFilter": 0 }
```

| Parameter | Type | Required | Notes |
|---|---|---|---|
| `Item_id` | string | **Yes** | The **display id** (`25833`), not `RISK-25833` |
| `Item_Type` | string | **Yes (in practice)** | The type **code** (`RISK`, `SRS`, `T_CASE`) |
| `Ver_Id` | int | **Yes (in practice)** | The project **version** id the item lives in |
| `IsParseDynamicFilter` | int | No | `0` = Description as stored (the raw template). `1` = Orcanos **renders the dynamic description**: every `FIELD_<code>` / `FILTER_<id>` placeholder in the HTML is replaced with the item's data from the DB. See *Dynamic description* below. |

> ⚠️ Swagger marks nothing required, but **`{"Item_id": "25833"}` alone answers HTTP 500**
> `"Index 0 is either negative or above rows count."` Send the type and the version.

---

## Response

```json
{ "IsSuccess": true, "Data": {
    "Id": "25833", "Type": "RISK", "Type_description": "Risk", "Project_id": "7509",
    "Original_id": "25833", "Dms_routing_state": "DRAFT", "Eco_no": "", ...,
    "Section": [
      { "Path": {...}, "Work_item_section": {...}, "Field": [
          { "Type": "text",       "Name": "Obj_name",   "Title": "Name",   "Text": "Risk Template # 1(1)", "Code": null },
          { "Type": "combobox",   "Name": "Obj_status", "Title": "Status", "Text": "Identify Hazard", "Code": "NEW" },
          { "Type": "numeric",    "Name": "CS4",        "Title": "S1",     "Text": "3-Serious", "Code": null },
          { "Type": "checkBox",   "Name": "CS129",      "Title": "Acceptable?", "Text": "0" },
          { "Type": "richEditor", "Name": "CS94",       "Title": "Hazard", "Text": "<p>Hazard desc</p>\n" },
          { "Type": "html",       "Name": "Description",         "Title": "Description", "Text": "![CDATA[]]" },
          { "Type": "html",       "Name": "dynamic_description", "Title": "Description", "Text": "![CDATA[]]" }
      ]},
      { "Name": "Relations",   "Type": "tab", "Field": [] },
      { "Name": "Attachments", "Type": "tab", "Field": [] },
      { "Name": "History",     "Type": "tab", "Field": [] },
      { "Name": "ESign",       "Type": "tab", "Field": [] },
      { "Name": "Record",      "Type": "tab", "Field": [] }
] } }
```

**Quirks:**
- Picklist `Text` is the **label** (`"3-Serious"`); QW_Get_Object gives the code (`"3"`).
- `Description` is wrapped `"![CDATA[...]]"`; a duplicate comes as `dynamic_description` — skip it.
- Checkbox `Text` is `"0"` / `"1"`. Rich-text fields carry HTML.
- Sections with `Type: "tab"` have no fields — skip them.
- Calculated fields (`RPN1`, `RPN2`) that QW_Get_Object returns may be **absent** here.
- `Data.Type` echoes the type — **check it**; do not trust a mismatch.
- `Field.Section` is a section **ID** (see the Item Add/Edit note on `work_item_section`).

Used by traceability-matrix `src/backend/source_item.py` (Critical Note #98).

## Dynamic description — `IsParseDynamicFilter: 1`

Source: **[PO]** product owner (user), 2026-12-03. **Verified live on orca60 2026-12-03** (SUPLR-25937, Ver_Id 422 — a
Supplier whose Description is a template; no orca60 PRT has one):

- The rendered HTML comes in **`dynamic_description`**. `Description` stays the RAW template with either flag. With `0`,
  `dynamic_description` is a stub (`![CDATA[<b>data</b>]]`); with `1` it is the filled-in page (3.4 KB vs 4.4 KB raw).
  Strip the `![CDATA[…]]` wrapper.
- Values replace the `<a name="FIELD_…">` anchors (no anchors left). A combo with no value prints **`Not Set`** (or
  `please select`) — treat as empty (Note #143).
- A `FILTER_` anchor renders as its rows, or, with none, Orcanos's own line
  `<b>No <i style='color:red;font-size:14px;'>Supplier Annual Review</i> were found.</b>`.
- **Encoding is broken in the rendered text:** `&nbsp;` comes as a raw Latin-1 `0xA0` byte (invalid UTF-8 → `�` U+FFFD
  after JSON decoding — replace it with a space), and `&quot;` inside a `style="…"` comes as a bare `"`, so the
  attribute is malformed. Parse it with a forgiving HTML parser and drop the style attributes — never splice it as is.
- ~2.7 s per call on orca60 (one filter in the template). Run several in parallel, not one per row in a loop.
- Used by traceability-matrix BOM export *Include Part eForm* (`POST /api/bom/eforms`).
- Used by traceability-matrix **formal DHF PDF** (2026-12-04, `dhf_formal_api._fill_dynamic`): any item type in a DHF
  document whose Description holds `FIELD_` / `FILTER_` → this call with `IsParseDynamicFilter: 1`, `Item_Type` = the outline
  node's type code (else the key prefix), `Ver_Id` = the **DOC's** version; empty `dynamic_description` = not filled → a note
  is printed, never the raw template. **Unverified live** on non-PRT types (SRS, paragraphs).

A Description can be a **smart template** ([Orcanos-infra/orcanos-smart-description.md](../Orcanos-infra/orcanos-smart-description.md)):
HTML with `<a name="FIELD_<code>">` (a field of this item) and `<a name="FILTER_<id>" obj-type=… version_id=…>`
(a saved filter's results for this item) placeholders. With `IsParseDynamicFilter: 1` Orcanos **parses the
placeholders and fills them with the data from the DB** — field values and filter rows — the same as the
Record tab's *Show Data* in Orcanos.

```json
{ "Item_id": "25937", "Item_Type": "SUPLR", "Ver_Id": 422, "IsParseDynamicFilter": 1 }
```

- **Use `1`** when you need the description **as a person reads it**: showing it on a screen, a printout /
  booklet / PDF, AI input, search text. Never show or feed the raw template (`0`) — it is just field labels.
- **Use `0`** when you will **edit and write the description back** — the anchors must survive the write;
  a rendered text written back destroys the template.
- Our code sends `0` everywhere today (`orcanos_client.py`, validation automation) — correct for form reads
  and edits; a screen that shows a smart description should ask with `1`.
- **To verify on the first live call:** which field carries the rendered text (`Description` or
  `dynamic_description` — the latter came empty with `0`), whether filter results come as an HTML table,
  and how slow it is on a description with several filters (each filter is a DB query). Record it here.

## Routing state (live orca60, 58 assets, 2026-12-01)

`Data.Dms_routing_state` holds the routing state as a code (`DRAFT`; Approved expected as `APPROVED`, not seen live) on a type with no
routing form field. An edit or delete guard must read it as well as a *Routing State* form field.
