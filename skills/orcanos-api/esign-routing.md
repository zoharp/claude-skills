# E-signature routing: start routing a record, read routing processes

The **E-Signature** API group: start the e-signature routing of a work item (any record, or a DMS item)
and read the routing processes (who signs, in what order). The concept (status flow + routing state on a
record, and how it differs from a DMS item) is in
[`orcanos-processes/orcanos-record-signing-process.md`](../orcanos-processes/orcanos-record-signing-process.md).

> **Sources.** Request shapes come from the orca60 swagger **v2** (`/orca60/api/swagger/docs/v2`, tag
> *E-Signature*, read 2026-12-01; v1 does not list this group). Product owner's notes on Start Routing
> (2026-12-01). **Verified live (orca60, 2026-12-01, read-only):** `ESIGN_Get_Routing_Process_List`,
> `ESIGN_Get_Routing_Process_View`, `ESIGN_Get_Routing_Process_AddEdit`. **Not run live yet:**
> `ESIGN_Start_Routing` and everything else on this page.

## Endpoints (all `POST`, Basic or API key, JSON body)

```
POST <base>/api/v2/Json/<Method>        e.g. https://app.orcanos.com/orca60/api/v2/Json/ESIGN_Start_Routing
```

| Method | Body | What it does | State |
|---|---|---|---|
| `ESIGN_Start_Routing` | see below | Starts e-signature routing of an item: its **Routing State becomes In Work** and the process's signers are due | swagger + product owner; **not run live** |
| `ESIGN_Get_Routing_Process_List` | none (`{}`) | Every routing process of the tenant: `[{process_id, process_name}]` | ✅ live |
| `ESIGN_Get_Routing_Process_View` | `{"Process_Id": "38"}` (string) | One process **with its signers** | ✅ live |
| `ESIGN_Get_Routing_Process_AddEdit` | `{"Process_Id": 38}` (int) | The process's edit form: name, description, duration, distribution list/group, `include_logo` — **no signers** | ✅ live |
| `ESIGN_Get_Routing_Process_SignItem` | `{"Item_Id": "…"}` | What the e-sign page shows for an item: `Transition_From_Status` / `Transition_To_Status`, `Obj_type`, `Obj_Version`, DMS revision / file / training flags | ✅ live (read) |
| `QW_CheckECO_StartRouting` | `{"ItemId": "…"}` | A check before routing an item that is part of an ECO (DMS) — unknown answer | swagger only |
| `ESIGN_Get_Signer_AddEdit` | `{"Id", "Process_Id"}` | A signer's edit form | swagger only |
| `ESIGN_Manage_Signer` | `{Id, Process_Id, Signer_Type, Signer_Id, Quality_Role, Mandatory, Alternate_Signer_Id, Signer_Order, Action}` | **Writes** a process's signers (admin). Don't call from an app | swagger only |
| `ESIGN_Advance_Signer` | `{"Process_Id", "CustomProcessId"}` | Unknown (advanced / custom signer setup?) | swagger only |

There is **no sign call**. A person signs on the Orcanos e-sign page (user name + password), see
[my-tasks-and-esign.md](my-tasks-and-esign.md) → *Signing*. An API that signed for someone would not be a
Part 11 signature.

## ESIGN_Start_Routing

```json
{
  "Process_Id": "38",
  "Project_Id": "<project id>",
  "Version_Id": "<Ver_id>",
  "Doc_List": "<item id>",
  "IsDMS": false,
  "IsSetDefaultProcess": true,
  "IsAdvance": 0
}
```

| Field | Send | Notes |
|---|---|---|
| `Process_Id` | the transition's `Process_ID` (string) | **Mandatory** — live orca60 2026-12-01 without it: `Process_Id is mandatory.` Take it from the signed edge of the workflow chart ([orcanos-workflow-chart](../orcanos-workflow-chart/SKILL.md)), e.g. `"38"` (Single Signer) |
| `Project_Id` | the item's project id | |
| `Version_Id` | the item's `Ver_id` | numeric version id, not the label |
| `Doc_List` | the item id | Named a *list*: probably several ids comma-separated. Send one |
| `IsDMS` | `false` for a record | `true` for a DMS item |
| `IsSetDefaultProcess` | `true` | Use the default process for the item's transition (product owner) |
| `IsAdvance` | `0` | |
| `Comments`, `WebsiteURL`, `IncludeLogo`, `IsObsolete`, `DistributionList`, `Distributions`, `CustomProcessId`, `LaunchTraining` | leave out | Not needed (product owner). `IsObsolete` / `LaunchTraining` belong to DMS routing |

Expected answer: the usual `{IsSuccess, Data, Message, HttpCode}`. **Don't trust it alone**: re-read the
item and check its Routing State is `In Work` (the same read-back rule as every other write here).

Permission: the **`X`** letter (*Start Routing*) on the item type in QW_Login, the same letter DMS routing uses
([reference: permission letters](qw-login.md)). Product owner believes so (2026-12-01); not yet seen live for records.

## ESIGN_Get_Routing_Process_View: answer (live)

```json
{"IsSuccess": true, "Data": {
  "id": "38", "process_name": "Single Signer", "process_description": "",
  "process_status": "1", "process_duration": "", "distributors": "", "distributiongroups": "",
  "created_by": "orca", "created_date": "6/8/2015 10:05:11 AM",
  "signer": [{
    "id": "80", "signer_name": "Zohar Peretz", "signer_type": "User",
    "signer_order": "After Previous", "order_number": "1",
    "mandatory": "1", "quality_role": "Approver", "job_title": "Developer",
    "alternate_signer": ""
  }]}}
```

- `signer[]` in `order_number` order; `signer_order` = *After Previous* (sequential), others not seen yet
  (probably *Parallel* / *With Previous*).
- `signer_type` = `User` here; `Group` exists in the next-signee text (`(Group)`), so expect it here too.
- `mandatory` and every number are **strings**.
- This is the process **definition**. Who is due **now** on one item is the item's `Next_signee` filter column
  (*Next Assignee Details*, `Name (User) [Alternate:x]`), see [my-tasks-and-esign.md](my-tasks-and-esign.md).

## ESIGN_Get_Routing_Process_List: answer (live)

```json
{"IsSuccess": true, "Data": [{"process_id": 46, "process_name": "CAPA Approval Process"},
                             {"process_id": 38, "process_name": "Single Signer"}, …]}
```
orca60 has 22 processes (2026-12-01). `process_id` is an **int** here and a string in View.

## Reading an item's routing (live orca60, 2026-12-01)

- **`QW_Get_Object_View` → `Data.Dms_routing_state`**: a CODE (`DRAFT`, `IN_WORK`, `APPROVED` …) on **every** type, also on items with no
  routing field on the form. `Data.Project_id` is the project for `ESIGN_Start_Routing`.
- **Next signer:** no API section for it (`QW_Get_Section_Data` with `ESign` / `Signers` and similar names gives *Cannot find table 0*). Use the filter column
  `Next_signee` (*Next Assignee Details*), or a form field when the tenant has one (orca60 DMS: `CS355` *Next Assignee List* `orca , Alex.Johnson`,
  `CS354` *Signers List*). The ASSET form on orca60 has neither.
- `ESIGN_Get_Routing_Process_SignItem` on an asset in *Active* gave `Transition_From_Status: "Active"`, `Transition_To_Status: ""` (no signed
  step). It may replace the workflow-chart read for "does the current status have a signed step?". Not yet compared on an item that has one.
- Signed transitions on orca60 (Ver 422): SUPLR *Under Review → Approved*, *Awaiting Annual Review → Approved*, *Awaiting Obsolete → Obsolete*; CAPA
  2; NCR *Under Review → Approved*; none on ASSET / SCAR / ACTION_ITEM / CAL / TKT.

Used by traceability-matrix `src/backend/record_esign.py` (`GET /api/records/esign`, `POST /api/records/start-routing`) and
`components/RecordSign.jsx`.

## Open questions

1. ~~Accepted without `Process_Id`?~~ No — *Process_Id is mandatory.* (live 2026-12-01). What `IsSetDefaultProcess` changes is still unknown.
2. Does Start Routing need the item to be in the transition's From status, and does it fail if the routing
   is already In Work?
3. `Doc_List` format for several items.
4. Confirm live that `X` gates it for records.
5. What `ESIGN_Get_Routing_Process_SignItem` returns for a record (could replace the workflow-chart read).

## See also
- [orcanos-record-signing-process](../orcanos-processes/orcanos-record-signing-process.md): when to show Start routing / E-sign
- [orcanos-workflow-chart](../orcanos-workflow-chart/SKILL.md): which transition needs a signature (`Process_ID`)
- [my-tasks-and-esign.md](my-tasks-and-esign.md): next signee, the e-sign page
- [orcanos-document-control-process](../orcanos-processes/orcanos-document-control-process.md): DMS routing states
