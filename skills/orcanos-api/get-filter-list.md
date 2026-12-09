# List Pickable Filters — GetFilterList

Lists the **saved filters** a user can choose for a given **project + work-item type**. Use it
to turn a "type the filter ID" field into a **searchable dropdown** — the user picks a filter by
name and you store its numeric `Id` (nothing else changes downstream).

> ⚠️ **Not every tenant has this endpoint.** It exists on some Orcanos instances and not others.
> **Never assume it's present.** Treat a 404 (or any non-array response) as "API not available"
> and **fall back to a manual filter-ID input** — that is the expected state, not an error. This
> is the whole reason the feature is optional.

**Reference:** https://help.orcanos.com/knowledgebase/

---

## Endpoint

```
GET  <base>/api/v2/Json/GetFilterList?ProjectId=<id>&ItemType=<Type Description>
Authorization: Basic <base64(username:password)>  OR  Bearer <api-key>
Content-Type: application/json
```

e.g. `…/GetFilterList?ProjectId=7506&ItemType=Software%20Requirement` — the **description**,
not `SRS`.

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`.
Auth: same options as every endpoint — see [SKILL.md](SKILL.md).

---

## Request Parameters (query string)

| Parameter | Type | Required | Description |
|---|---|---|---|
| `ProjectId` | integer | **Yes** | The project's numeric id, e.g. `7506`. |
| `ItemType` | string | **Yes** | The work-item **DESCRIPTION / Label** — e.g. `Software Requirement`, `Test Case`. ⚠️ **Not** the original code (`SRS`, `T_CASE`) and **not** the custom-code prefix (`SR`). This scopes which filters come back. |

> 🐛 **The type string (re-checked live, orca60 2026-12-09).** `GetFilterList` matches the type's **display
> name (Label)**, **case-insensitively** (`software requirement` works), unlike almost every other Orcanos endpoint
> ([QW_Get_Filter_Results](qw-get-filter-results.md)' `Item_Type`, [QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md)'
> `WorkItem`, `GetItemURL`'s `Item` all take the **code**). Today a wrong string is **HTTP 400
> `{"Message":"Enter a valid ItemType."}`** (`DOC`, `T_CASE`, `SR`, `xyz`), no longer a silent empty list as in 2026-09.
> But **some codes are accepted**: `SRS` and `ASSET` return the same list as their label. `ASSET` is explained by the
> case-insensitive match on *Asset*; `SRS` is not (Q). Always send the Label from `QW_Login` →
> `Data.Projects.Project[].Item_type[].Label` for the code you hold.

| `IncludeFilterLabels` | string | no | `"0"` (default) or `"1"` = also fill the filter **label (folder)** fields `LabelID` / `LabelName` / `FilterLabelMappingUserID` (swagger 2026-12-09; anything else → 400) |

There is **no version parameter** — filters are scoped by project + type only. The user must be a member of the project.

**Swagger (orca60, 2026-12-09) errors:** HTTP 400 `ProjectId must be an integer.` / `Please enter a valid value for
IncludeFilterLabels…` / `Enter a valid ItemType.` / `The work item is not active.` / `The project associated with this item is
not active.` Per swagger `ProjectId` comes back as `"All"` for an all-projects filter and `ObjType` `"ALL"` for every type —
orca60 has been seen answering `-1` (number); accept both. `IsSystemFilter` true = not editable / deletable.
`IsEditRights` 1 = the caller may change it. Edit / delete: [QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md),
[QW_Save_Filters](qw-save-filters.md), [QW_Delete_Filter](qw-delete-filter.md).

---

## Response

⚠️ **A bare JSON array** — NOT the usual `{ "IsSuccess": ..., "Data": ... }` wrapper the `QW_*`
endpoints return. The presence of a top-level array is itself the "API is available" signal.

```json
[
  {
    "Id": 760,
    "Name": "{Embedded Filter} My Children",
    "ProjectId": -1,
    "Owner": "orca",
    "Public": "Y",
    "Private": "N",
    "ObjType": "ALL",
    "LabelID": 0,
    "LabelName": "",
    "FilterLabelMappingUserID": 0,
    "IsSystemFilter": false,
    "IsDesktop": 0,
    "IsEditRights": 1,
    "ReportLevel": ""
  },
  {
    "Id": 683,
    "Name": "{embedded} All Related items to $ME",
    "ProjectId": -1,
    "ObjType": "ALL",
    "Public": "Y",
    "...": "..."
  }
]
```

### Fields that matter

| Field | Meaning |
|---|---|
| `Id` | The filter id — **this is what you save** (it's the `filter_id` the matrix engine uses). |
| `Name` | Human label to show in the dropdown. **Not unique** — show the id alongside it (e.g. `My Filter (#760)`). |
| `ProjectId` | The project the filter belongs to. **`-1` means an embedded / global filter** that applies to every project — these are always returned. Otherwise it's a specific project id. |
| `ObjType` | `"ALL"`, or a specific original **code** (e.g. `"SRS"`) — note the response speaks codes even though the *request* takes the label. Because you pass `ItemType`, the server already returns the applicable set (ALL + that type) — **no client-side `ObjType` filtering needed.** |
| `Public` / `Private` | `"Y"` / `"N"`. Public = Y/N; **shared** with groups = both `N` (live 881). (Swagger says `"1"`/`"0"`; orca60 answers Y/N) |
| `Owner` | User name of the owner (`orca`, `Guest`, …) |
| `LabelID` / `LabelName` | The filter **label (folder)**, only with `IncludeFilterLabels=1` (else `0` / `""`). orca60: 1 *All filters*, 2 *Favorite*?, 3 *Embedded*, *Training Filters*. A filter saved with no label lands in 1 *All filters* |
| `FilterLabelMappingUserID` | With labels on: the user id the label mapping belongs to (`19` = orca on *Embedded* / *Favorite*), `0` on *All filters* (Q) |
| `IsSystemFilter` | `false` on all 56 orca60 filters. True = can't be changed / deleted |
| `IsEditRights` | `1` = the caller may change it (all `1` for the admin `orca`) |
| `IsDesktop` / `ReportLevel` | Always `0` / `""` on orca60 (Q) |

**`ProjectId` is the STRING `"All"`** for an all-projects filter and the project id as a string (`"7509"`) otherwise
(live 2026-12-09; older notes in this file show `-1`, which is what the editor uses). Accept both. On orca60 every
pre-existing filter was `"All"`.

---

## Availability detection (critical)

Infer availability; do not assume it:

| Result | Interpretation | Action |
|---|---|---|
| `200` + JSON **array** | API available | Show the dropdown |
| `200` + **empty** array | No filters (in 2026-09, a code instead of the label also gave this) | Check `ItemType` |
| `400` `Enter a valid ItemType.` | The type string matches no label (usually a code was sent) | Send the Label |
| `400` `ProjectId must be an integer.` / `…IncludeFilterLabels… 0 or 1.` | Bad parameter | Fix the call |
| `200` + **object** `{IsSuccess:false, Data:"Permission issue.", Message:"User is not authorized to item project.", HttpCode:403}` | Not a member of the project (live, ProjectId 1). ⚠️ The only answer of this call that **is** wrapped | Show the message; don't treat it as "API missing" |
| `404` | Endpoint not on this tenant | **Fall back to a manual filter-ID input** |
| Any other non-200, or a non-array 200 body, or a transport error | Can't use it | **Fall back to a manual filter-ID input** |
| `401` | Session expired | Re-authenticate (generic 401 handling) |

Never surface a hard error for a missing endpoint — a manual ID input is the graceful default,
identical to the pre-feature behaviour.

---

## Reference implementation (this project)

- **Client:** `OrcanoClient.get_filter_list(auth_header, project_id, item_type)` in
  `src/backend/orcanos_client.py` — GETs the endpoint, returns
  `{"available": bool, "filters": [...]}`. `item_type` here is the **Label**. Any non-array /
  non-200 / exception ⇒ `available: False`.
- **Backend route:** `GET /api/config/filters?project_id=&item_type=&item_type_label=` in
  `src/backend/config_api.py` — `item_type` stays the **code** (that's what a panel stores);
  `item_type_label` is the description the caller already knows. When the label isn't supplied,
  `_resolve_type_label()` looks it up live from `QW_Login`. Maps the raw filters to
  `{id, name, obj_type, project_id, public}` and returns `{available, filters}`; returns
  `available: False` (never a 4xx/5xx) when the API is absent.
- **Frontend:** `FilterSelect` in `src/frontend/src/pages/ConfigPage.jsx` — renders a
  `SearchableSelect` when `available && filters.length`, else a plain number input. It passes
  `itemTypeLabel` (the level's stored `work_item_type_label`, else the code→label lookup) and
  writes the selected filter's **id** back into the same `filter_id` field, so the saved panel
  shape is unchanged. Fetches are cached per `(project_id, item_type)` and shared by every
  filter field (base, per-level, orphans).

### Example call

```python
# Resolve the DESCRIPTION for the code you hold, from QW_Login's Item_type[]
label = "Software Requirement"                       # NOT "SRS"
res = await client.get_filter_list(auth_header, project_id=7506, item_type=label)
if res["available"]:
    for f in res["filters"]:
        print(f["Id"], f["Name"], f["ObjType"])   # 760 "{Embedded Filter} My Children" ALL
else:
    # tenant has no GetFilterList — let the user type the filter id
    ...
```

---

## Gotchas

- **Pass the description (Label), not the code or custom prefix.** `ItemType=Software Requirement` works; `SR`, `DOC`, `T_CASE` answer 400 *Enter a valid ItemType.* (2026-12-09; was a silent empty list in 2026-09). This endpoint is the **exception**: everywhere else in this API the type is the code.
- **The list is the same for every type of a project except the type's own filters**: 56 filters for SRS on orca60 7509, of which 50 are `ObjType` ALL. Show `ObjType` so the user sees which filters are made for this type.
- **`Name` is not unique** — always disambiguate with the `Id` in any picker.
- **Don't over-filter on `ObjType`.** You already scoped by `ItemType` in the request; dropping non-matching `ObjType` rows client-side can hide valid `ALL` filters.
- **Test Run can't be listed — on every tenant tried.** `400 {"Message":"Enter a valid ItemType."}`
  for `Test Run`, `T_RUN`, `TEST_RUN`, `Test Execution`, `STD`, `Run`, … (orca60 2026-09-01; `orcanos`
  project 102066 2026-11-04, ~25 spellings) — although the Orcanos web UI shows Test Run filters
  (it uses an internal call, not this one). `Execution Set` answers 200 but only ALL filters. In this
  project the wizard offers the run filters other panels **of the same project** use, else an ID box.
- **User Profile (`USRP`) returns ONLY the generic `ALL` filters — never its own** (orcanosdemo,
  2026-11-27, live as a full-rights user). `ItemType=User Profile` → 200 with 64–67 filters, all
  `ObjType=ALL`, in **every one of 21 projects** that have USRP (incl. Training Management 20501);
  `USRP`, `UserProfile`, `User_Profile` → 400. Yet the web UI's User Profile listing offers its own
  filters (e.g. *All Employees Profile*). Same tenant, `Training Task` → 14 own `TRN_TSK` filters,
  `Training Record` → 8 own `TRN`. So a USRP picker built on this call only offers generic filters,
  and a user can pick a wrong one (a training panel was saved with *All Pool Items Assigned to Me*).
  Always let the user type a filter ID. Cause on the Orcanos side not known.
  **orca60 (same day) does return a USRP filter:** `866 trace.matrix.training.user` (ObjType `USRP`),
  but ONLY in project 21073 Training Management — the other 11 USRP projects give 0 own filters. So
  USRP filters are project-scoped (unlike orca60's TRN_TSK filters, which show in every project), and
  a filter saved the way 866 was does list. Unconfirmed why orcanosdemo's *All Employees Profile*
  doesn't (private? saved under another scope?).
- **Bare array, no `IsSuccess`.** Code that blindly reads `data["Data"]` or `data["IsSuccess"]` will break — handle the top-level list.
