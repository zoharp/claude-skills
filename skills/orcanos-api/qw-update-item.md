# QW_Update_Object — Update Work Item

## Endpoint

```
POST <base>/api/v2/Json/QW_Update_Object
Authorization: Basic <base64(username:password)> OR OrcanosAPIKey: <key>
Content-Type: application/json
```

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`.
Full URL: `https://app.orcanos.com/orca60/api/v2/Json/QW_Update_Object`.

**Auth:** See [main skill](SKILL.md) for Basic Auth and API Key options.
**Spec sources:** knowledgebase — https://help.orcanos.com/knowledgebase/qw_update_object-rest-api/ ·
tenant Swagger `…/api/swagger/docs/v1` (model `ObjectsUpdate`).
**Reference implementation:** `_orcanos_update_field` in Orcanos QMS `backend/api.py`.

> ✅ **Every rule below was verified live** on orca60 (CAPA-26547 / CAPA-26542, 2026-09-16).
> The knowledgebase and Swagger are ambiguous or wrong on several of them — trust this page.

---

## ⚠️ The four rules that make it work

### 1. `View_Version` is the version **ID**, not the label

"The view version of the project which displays in the URL" means the number in
`/web/422/items/...` → `"422"`. The label from QW_Login (`"1.0"`) fails with:

```json
{"IsSuccess": false, "Message": "Input string was not in a correct format.", "HttpCode": 500}
```

That error names no field, so it looks like a bad picklist or number — it is not. It is
returned **even for a body with nothing but `Object_ID` + `Object_Name`**.

### 2. It IS a partial update — send only what changes

Omitted fields keep their current values (diffed the whole form before/after). Do **not**
re-send the full field set from `QW_Get_Item_Add_Edit`: its picklist values come back as
labels mixed with codes and re-sending them is where things break. Minimum body:

```json
{ "Object_ID": 26547, "View_Version": "422", "Object_Name": "<current name>", "<Field>": "<value>" }
```

`Object_Name` is required — send the **current** name (from `QW_Get_Item_Add_Edit`'s
`Object_Name.current_value`) when not renaming, or you rename the item.

### 3. Picklist values are **labels**, not codes

`"Assigned_to": "Not Assigned"` ✅ (the option's `label`). The option `code` (`"4"`) is not what
the KB describes ("the user names…"); send labels. Matches what `QW_Get_Item_Add_Edit` returns
as `Text` / current value.

### 4. Custom fields go through a **slot pair** keyed by the field's TITLE

A custom field's `ws_add_col_name` is `CSn_Name` (e.g. `CS1_Name` = "Owner", internal name
`CS337`). Writing to that key directly **returns `IsSuccess: true` and changes nothing**.
Use the numbered slot pair, where `CSk_Name` holds the field **title** and `CSk_value` the value
(`k` is just a slot, 1..60, unrelated to `n`):

```json
{ "CS1_Name": "Owner", "CS1_value": "orca" }
```

| `CS1_Name` sent | Result |
|---|---|
| `"Owner"` (title) | ✅ updated |
| `"CS337"` / `"CS224"` (internal name) | ❌ `Field name CS224 not found.` |
| `"CS1_Name": "orca"` (value on the ws key, no pair) | ⚠️ success, **no change** |

---

## ⚠️ Success does not mean the field changed

A calculated/read-only field ("Number of related tasks", numeric) accepted
`CS1_Name`/`CS1_value` with `IsSuccess: true` and kept its value. **Always read the item back**
(`QW_Get_Item_Add_Edit` with the `Item_id`) and compare before reporting success.

---

## Other errors seen

| Message | Cause |
|---|---|
| `Input string was not in a correct format.` | `View_Version` sent as a label — see rule 1 |
| `You can not able to add release version in 3 digit versioning.` | `Release_Version` sent on a project using 3-digit versioning — omit it |
| `Field name <X> not found.` | `CSk_Name` holds something other than the field title |

---

## Request fields (Swagger `ObjectsUpdate`)

| Field | Type | Notes |
|---|---|---|
| `Object_ID` | integer | **Required.** Numeric item id |
| `View_Version` | string | **Required.** Version **id** from the URL — rule 1 |
| `Object_Name` | string | **Required.** Current name unless renaming |
| `Make_Branch` | integer | `0`/`1` |
| `Description` | string | Plain text or HTML |
| `Assigned_to` | string | User name label (e.g. `"orca"`, `"Not Assigned"`); user must belong to the project |
| `Status`, `Priority`, `Category` | string | Labels. ⚠️ Status changes may be gated by the workflow's e-signature process — untested |
| `Release_Version`, `Build_Version` | string | Omit unless versioning needs them (see errors) |
| `Start_Date`, `Due_date` | string | **`yyyy-MM-dd`** — live 2026-11-26 (orca60, Asset *Due Date* as a custom field): `26/11/2026` refused with "please enter date in yyyy-MM-dd format", although the tenant DISPLAYS dd/mm/yyyy |
| `Effort_Estimation` | string | |
| `Customer_Id`, `Site_Id` | string | |
| `CS1_Name`…`CS60_Name` / `CS1_value`…`CS60_value` | string | Slot pairs — rule 4 |

---

## Success Response

```json
{ "IsSuccess": true, "Data": 26547, "Message": "Object updated successfully.", "HttpCode": 200 }
```

`Data` is the item id (an integer in practice, not a string). Errors also come back **HTTP 200**
with `IsSuccess: false` and `HttpCode: 500` in the body — never rely on the HTTP status.

---

## Full Example (Python)

```python
def update_field(api_url, auth, item_id, version_id, form_fields, field, value):
    """form_fields: QW_Get_Item_Add_Edit fields for this item (Edit mode)."""
    name = next(f["current_value"] for f in form_fields if f["ws_add_col_name"] == "Object_Name")
    body = {"Object_ID": int(item_id), "View_Version": str(version_id), "Object_Name": name}
    col = field["ws_add_col_name"]
    if re.fullmatch(r"CS\d+_Name", col):
        body["CS1_Name"], body["CS1_value"] = field["title"], value   # custom field: title + value
    else:
        body[col] = value                                              # system field: label value
    data = requests.post(f"{api_url}/QW_Update_Object", json=body,
                         headers={"Authorization": auth, "Content-Type": "application/json"}).json()
    if not data.get("IsSuccess"):
        raise RuntimeError(data.get("Message"))
    # then re-fetch the form and confirm field["ws_add_col_name"] now equals value
```

---

## Used by: BOM Product structures — unit cost (2026-11-02, NOT verified live)

Traceability Matrix `bom_struct_api.py` → `POST /api/bom/structures/cost` writes a PRT's unit cost with
`{"CS1_Name": <cost field title>, "CS1_value": "<number>"}` (+ the current `Object_Name`), the title being the one
the Part Catalog filter reads the cost from. It then re-reads the part through the filter; an unchanged value is
reported as an error (rule *Success does not mean the field changed* above). Whether a tenant's cost field is a
system field that needs its own request key instead of the CS pair is **unknown** — update this section after the
first live write.

## Live 2026-11-06 (orca60, traceability-matrix validation VT-105 / VT-107)

- **`Parent_ID` + `Insert_to_Pool: "N"` does NOT move a pool item.** The DHF *Place* (`dhf_api.place_item`) sent
  `QW_Update_Object` with `Parent_ID` = a paragraph (PAR id 16277, version 434) for pool item UR-27328: answered
  `IsSuccess: true`, but `Get_Children` of the paragraph (in 434) does not list the item. Moving an existing item
  under a parent needs another call — **not known yet; do not guess**. (`QW_Add_Object` with `Parent_ID` does create
  under a parent.)
- **`Status` takes the status LABEL** (`"Under Review"`, `"New"`): accepted on a User Requirement. The status CODE
  (`"IN_PROGRESS"`) answers `QPack cannot find the specified status.`
- `QW_Add_Object` with `Insert_to_Pool: "Y"` for *User Requirement* in project 7509 / 2.0 worked; `"N"` without a
  `Parent_ID` answers `Constraint limitation: The object type you specified ('User Requirement') cannot added under
  the selected parent.`

## Used by: Asset Management ✎ Edit (2026-12-01, fakes only — NOT verified live)

`asset_edit.py` sends only changed fields: system fields by column, custom ones by title pair, `""` to clear text / date / number, the
list's own empty option (*Not Set*) to clear a combo, `"A, B"` for a multi-select, HTML for rich text; then reads the form back. Update
this section after the first live write (does `""` clear a date, a number, a rich text?).

## See also
- **⚠️ Before writing — [`../Orcanos-infra/orcanos-change-rules.md`](../Orcanos-infra/orcanos-change-rules.md)**: every add / edit / delete checks ALL the rules (letter, readable, In Work, Approved, frozen incl. status, container) — never just one or two.

- [Main Skill](SKILL.md) — Base URL, auth, common patterns
- [QW_Get_Item_Add_Edit](qw-get-item-add-edit.md) — current values, titles, picklist labels (read before and after)
- [QW_Add_Object](qw-add-item.md) — Create a work item (sibling create endpoint)
- [QW_Update_Defect](qw-update-defect.md) — Defects are a separate table: use this, not QW_Update_Object
- [QW_Login](qw-login.md) — Session/auth prerequisite

- **Status writes ignore the workflow (live orca60, 2026-11-12, SCAR-27499, version 422).** `Status` with the label went
  New → *Sent to supplier* → **Closed** → *Containment submitted*, every step `IsSuccess: true` and read back on
  `QW_Get_Object_View` (`Obj_status` Text/Code). The API does NOT enforce the allowed next states the form offers, and no
  e-signature was asked for that type. So an app that writes a status must enforce its own order. (A type whose workflow
  needs an e-sign on a state was not tested.)
- **Supplier item writes (Supplier Portal Phase 3, traceability-matrix `supplier_portal_certs.write_supplier`, 2026-11-13):** a
  certificate renewal / profile change accepted by quality writes the Supplier item's mapped fields by TITLE (custom =
  `CSk_Name` / `CSk_value`, dates sent as `YYYY-MM-DD`) as the portal's service user, then reads them back with
  `QW_Get_Item_Add_Edit`. **Unverified live** (fakes only): a date field on the Supplier form written as ISO, and a Supplier write
  by a service user holding U on SUPLR.

> **`Not Set` in a combo = empty** (nothing selected; mandatory rules treat it as empty). Rules + spellings: [orcanos-not-set.md](../Orcanos-infra/orcanos-not-set.md).
