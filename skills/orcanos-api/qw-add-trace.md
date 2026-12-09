# Create Traceability Link — QW_AddRelation vs QW_Add_Relations_Custom_Code

There are **two** relation endpoints with the **same** request body (`Add_Relations_Parameter`):

> ⚠️ **2026-11-26 (live, orca60):** `QW_Add_Relations_Custom_Code` refuses a **display** key whose custom code differs
> from the type code (`UR-26520` → *"Item UR-26520 does not exist."*) and accepts the **type code** form
> (`MR_REQ-26520`, the `Item_type[].Code` from QW_Login). Build keys as `{Item_type.Code}-{id}`; if you only have a
> display key, retry with the candidate type codes (a wrong code is refused, never mis-linked).

| Endpoint | Key form it expects |
|---|---|
| `QW_AddRelation` | the true **original** work-item code |
| `QW_Add_Relations_Custom_Code` | the **custom / display** code (and it also accepts the `Item_type[].Code` from `QW_Login`) |

> ✅ **Verified against the live API (orca60, 2026-07-10):** keys built as `{Item_type.Code}-{id}`
> (e.g. `T_CASE-26470`, `SRS-26469`) **succeed with `QW_Add_Relations_Custom_Code`** and
> **fail with `QW_AddRelation`** — the latter returns a misleading `"Item is deleted and cannot
> be updated."`. So when your keys come from `QW_Login`'s `Item_type[].Code` (or from the matrix's
> displayed keys), use **`QW_Add_Relations_Custom_Code`**.

## Endpoint

```
POST <base>/api/v2/Json/QW_Add_Relations_Custom_Code     ← use this one for Item_type.Code / display keys
POST <base>/api/v2/Json/QW_AddRelation                    ← only for true original codes
Content-Type: application/json
Authorization: Bearer <api-key> OR Basic <base64(username:password)>
OrcanosAPIKey: <api-key>  (alternative header)
```

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`.

**Auth:** See [main skill](SKILL.md) for auth options. Requires either `Authorization` header or `OrcanosAPIKey` header.

**RelationType:** optional. Empty → Orcanos uses the default link type (observed: `"Dependent On"`).

---

## Which code to use

- **`QW_Add_Relations_Custom_Code`** (recommended when your keys come from `QW_Login`) resolves items
  by their **custom / display code**, and in practice also accepts the `Item_type[].Code` value
  (e.g. `T_CASE`, `SRS`). Build the key as `{Item_type.Code}-{id}` — where `id` is the item's numeric
  id (from `QW_Add_Object`'s returned `Data`, or the number in a displayed key like `SR-19832`).
- **`QW_AddRelation`** only accepts the true **original** code and rejects the `Item_type.Code` form.
  Prefer the custom-code endpoint unless you know the true original code.

**Key building (custom-code endpoint):**
- New item just created with `QW_Add_Object` → `{childType.Code}-{returnedId}` (e.g. `T_CASE-26470`).
- Existing item shown in a grid → use its **displayed key** as-is (e.g. `SR-19832`), stripping any
  ` (nnnn)` suffix.

---

## Request Body

```json
{
  "SourceIdKeys": "CR-12345",
  "TargetIdKeys": "CR-67890",
  "RelationType": "Implements",
  "Comments": "Implementation link"
}
```

| Field | Type | Required | Notes |
|---|---|---|---|
| `SourceIdKeys` | string | **Yes** | Source work item **original code key** — e.g. `CR-30829` (NOT custom code like `ECO-30829`, and NOT numeric ID) |
| `TargetIdKeys` | string | **Yes** | Target work item **original code key** — e.g. `DMS-23175` (NOT custom code like `ECO-30829`, and NOT numeric ID) |
| `RelationType` | string | No | Relation type designation (check your Orcanos config for valid values) |
| `Comments` | string | No | Additional comments for the relation |

---

## Success Response (HTTP 200)

```json
{
  "IsSuccess": true,
  "Data": "Relation added successfully.",
  "Message": "",
  "HttpCode": 200
}
```

---

## Error Response (HTTP 500)

```json
{
  "IsSuccess": false,
  "Data": {
    "ErrorStatus": 0,
    "ErrorInfo": "string",
    "ErrorTrace": "string"
  },
  "Message": "string",
  "HttpCode": 500
}
```

---

## Full Example (JavaScript + Proxy)

```js
const BASE = '/api/orcanos/';

async function addRelation({
  sourceIdKeys,
  targetIdKeys,
  relationType,
  comments
}) {
  const auth = sessionStorage.getItem('auth');
  const body = {
    SourceIdKeys: sourceIdKeys,
    TargetIdKeys: targetIdKeys,
    RelationType: relationType,
    Comments: comments
  };

  const r = await fetch(BASE + 'add-relation', {
    method: 'POST',
    headers: {
      Authorization: auth,
      'Content-Type': 'application/json'
    },
    body: JSON.stringify(body)
  });

  const data = await r.json();
  if (!data.IsSuccess) throw new Error(data.Message || 'Add relation failed');

  return data;
}
```

---

## See also
- [Main Skill](SKILL.md) — Base URL, auth, common patterns
- [QW_Login](qw-login.md) — Authenticate and get session/API key
- [qw-delete-trace.md](qw-delete-trace.md) — delete a relation (the inverse operation)

## Live note (2026-11-05, account orcanos, project 102066)
- "Traceability from <A> to <B> is not allowed" = the project's trace rules (admin setting), not a bad call. Risk ⇄ Requirement and Risk ⇄ Software Requirement were refused in **both** directions until allowed there.
- On account `orcanos` `QW_AddRelation` works with the type codes `REQ` / `SRS` / `T_CASE` (1,178 traces, 2026-11-04) while `QW_Add_Relations_Custom_Code` answers "Enter a valid ItemId/ItemType"; on orca60 it is the other way round — try `QW_AddRelation` first, fall back to the custom-code call (`validation/scripts/sync_orcanos.py`). Source = child, target = parent.
- When `QW_AddRelation` refuses, the fallback `QW_Add_Relations_Custom_Code` may answer only "Enter a valid ItemId/ItemType" — read the first call's message, it holds the real reason.
- `RelationType: "Risk Mitigation"` (Risk ⇄ Software Requirement) did NOT get past "not allowed" either — the type does not override the project's trace rules; an admin must allow the item-type pair first. Sync convention (validation pack): URS → Risk = default type, Risk ⇄ SRS = "Risk Mitigation".
- **2026-11-06 (orca60, traceability-matrix VT-208):** `QW_Add_Relations_Custom_Code` with `RelationType: "Risk Mitigation"` (new MecRS item → RISK) IS stored with that type when the pair is allowed — read back via `QW_Get_Object_Relations`. An EMPTY `RelationType` stores `Dependent On` with no warning: the risk module once sent empty because its relation cache was empty (before the `ItemType` fix), so a mitigation was created untyped. Re-adding an existing pair answers "The selected item is already related" — a type cannot be changed that way.
- **2026-11-12 (orca60, Supplier Portal probe):** Action Item ⇄ SCAR refused in **both** directions by both calls
  (*"Traceability from Action Item to SCAR is not allowed"*) — the trace rules must allow the pair first. (Read relations
  back with a **GET** — see [qw-get-object-relations.md](qw-get-object-relations.md); a POST with a JSON body is a 404.)
- **2026-12-08 (orca60, ALM video demo data):** for a Software Requirement in another project (7506 v341) traced to a
  RISK (7509 v434), `QW_Add_Relations_Custom_Code` refused the **displayed** key `SR-9788` with *"Item SR-9788 does not
  exist"* but took `SRS-9788` (the type's code) — source SRS → target RISK, `RelationType: "Risk Mitigation"`, IsSuccess.
  So the "custom code" here is not always the screen prefix: on a *does not exist*, retry with the type code (`SRS-`).
