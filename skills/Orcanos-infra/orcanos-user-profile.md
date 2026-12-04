---
name: orcanos-user-profile
description: Creating Orcanos User Profile (USRP) work items for system users — Assigned To = the user, trigger fills the rest; which project, which value to send, how to bulk-add and verify. Verified live 2026-12-03.
---

# User Profile (`USRP`) — creating one per user

A **User Profile** is a work item (type code `USRP`, label **`User Profile`**) that stands for one
row of **Admin → Users**. It is the employee e-record and the training file (its Description is a
smart template that embeds the person's training tasks — see `orcanos-smart-description.md`).
Identity rules: `orcanos-work-items.md` §3.5. Training use: `orcanos-processes/orcanos-training-process.md`.

## Where it lives

In the **Training Management** project, **in the Pool** (`Insert_to_Pool: "Y"`). The type is also
enabled in other projects (ALM Templates, Archive, Sandbox on the tenant checked), but the profiles
belong in Training Management — that is where the training filters and the embedded
*User Profile Training Record Tasks* filter look.

## How it works (product owner, 2026-12-03; confirmed live)

1. You add a `USRP` and set **Assigned To** = the user.
2. Orcanos creates the record and a **database trigger** fills the person's data from the Admin →
   Users table: **Name** is overwritten with *First Last* (e.g. `Aidan.Anastario` → `Aidan Anastario`),
   **Job Title** (`usrp_job_title`) is filled from the user's Job Title / groups.
3. So **Name is a placeholder** — it is mandatory in the API, send anything (the user name is a
   good choice); the trigger replaces it.

The link between profile and user is the **user id** (Assigned To's stored value).

## ⚠️ Which Assigned To value to send

On the Add form (`QW_Get_Item_Add_Edit`, `Item_id 0`, `Item_Type USRP`) the Assigned To options are
`{code: "<user id>", label: "<user name>"}` — e.g. `{code: "114", label: "Aidan.Anastario"}`.
The DB stores the **code (user id)**, but **`QW_Add_Object` → `Assigned_to` takes the user NAME**:

| Sent `Assigned_to` | Result (live, 2026-12-03) |
|---|---|
| `"114"` (user id) | ❌ `IsSuccess false`, HTTP 500: *Specified assigned user could not be found: 114.* |
| `"Aidan.Anastario"` (user name = option label) | ✅ created, read back `Assigned To = Aidan.Anastario` |

Same rule as every other `Assigned_to` on `QW_Add_Object` (`orcanos-api/qw-add-item.md`).

## The create call

```json
POST <base>/api/v2/Json/QW_Add_Object
{
  "Project_ID": <Training Management project id>,
  "Major_Version": 1, "Minor_Version": 0,
  "Object_Type": "User Profile",          // the Label, never USRP
  "Object_Name": "Aidan.Anastario",       // placeholder — trigger overwrites it
  "Assigned_to": "Aidan.Anastario",       // user NAME, not user id
  "Description": "<the Add form's default Description>",
  "Insert_to_Pool": "Y"
}
→ { "IsSuccess": true, "Data": 8514 }      // key USRP-8514
```

- **Description:** send the Add form's default `Text` (the print template with `FIELD_…` /
  `FILTER_…` anchors) so the profile looks like one made in the UI. Never write your own text there.
- `SkipIfNameExists` does **not** protect against duplicates — the trigger renames the item. Check
  for an existing profile per user first (a USRP filter, e.g. *All Employees Profile*, in the
  project's version; match on Name = *First Last* or on Assigned To if the filter selects it).

## Bulk-adding for a customer

1. `QW_Login` with an admin-level account → find the Training Management project + its version,
   check `USRP` is in its `Item_type[]` with **A** in `Permission`.
2. Read the Add form → the Assigned To option list is the user list (ids + names); it includes
   **`Not Assigned`** (id 4) — skip it.
3. Skip **service and system accounts**: `api.user` (`orcanos-service-users.md`), `Orcanos.Tech`
   (Orcanos support), `Admin` — unless the customer asks otherwise. Disabled users are not on the list.
4. Read existing profiles → create only the missing ones, one call at a time.
5. Verify: re-read the USRP filter — count, every Name is *First Last* (no `.` left = trigger ran),
   Job Title filled.

## Live record

**2026-12-03, US tenant `impilo` (us.orcanos.com/impilo):** Training Management = project **5586**,
version 1.0 (`Ver_id` **18**). Before: one profile, USRP-6177 *Not Assigned*. Created **47** profiles
(USRP-8514 … 8560), one per active user except API.User, Orcanos.Tech, Admin. Read back through
filter **290** (*{trace.matrix} All Employees Profile*; 173 = *{SysFilter} All Employees Profile*):
48 rows, all names rewritten by the trigger, all Job Titles filled. These USRP filters do **not**
select an Assigned To column. Credentials are never stored here — the user supplies them per task.
