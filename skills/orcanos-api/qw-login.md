# QW_Login — Orcanos Authentication

## Endpoint

```
POST <base>api/v2/Json/QW_Login
Authorization: Basic <base64(username:password)>
Content-Type: application/json
(empty body — no JSON needed)
```

**Example:**
```
POST https://app.orcanos.com/orca60/api/v2/Json/QW_Login
```

**Auth:** Use **Basic HTTP Auth** — see [main skill](SKILL.md) for encoding details (UTF-8 safe base64, API key alternative).

---

## Success Response

**CRITICAL:** `Data.Projects` is NOT a plain array. It's XML-to-JSON wrapped: `{"Project": [...]}`. The actual array is at `Data.Projects.Project`.

```json
{
  "IsSuccess": true,
  "Data": {
    "User_details": {
      "User_name": "orca",
      "User_email": "zoharp@orcanos.com",
      "Display_name": "Zohar Peretz",
      "Virtual_dir": "orca60",
      "Is_admin": "1",
      "Add_workitem": "1"
    },
    "Projects": {
      "Project": [
        {
          "Id": "14667",
          "Project_name": "Agile SCRUM",
          "Is_solution": "0",
          "Display": "Y",
          "Version": [
            {
              "Ver_id": "438",
              "Version_label": "1.0",
              "List_label": "Agile SCRUM (1.0.0)",
              "Is_lock": "N"
            }
          ],
          "Item_type": [
            { "Code": "REQ",    "Label": "Product Requirement", "Permission": "DUOTAYXBF" },
            { "Code": "T_CASE", "Label": "Test Case",           "Permission": "DUOTYXABF" },
            { "Code": "DEFECT", "Label": "Defect",              "Permission": "AUTB" }
          ]
        }
      ]
    },
    "Configurations": {
      "Idle_time": "45"
    }
  }
}
```

### What to extract

| Field | Use | Notes |
|---|---|---|
| `User_details.Virtual_dir` | Build tenant path for all future calls | e.g. `orca60` |
| `User_details.Display_name` | Display to user | |
| `User_details.Is_admin` | ⭐ Orcanos administrator flag (`0`/`1`) | **Present even when `User_details.Permission` is absent.** Distinct from the per-type `Permission` letters — gate *admin-only module writes* on this, not on `A`/`O`. See **Admin flag** below |
| `User_details.User_pwd` | ⚠️ **The user's password, in plain text** (verified orca60, 2026-10-18) | **Never log, store, cache or send the login response to a browser as-is.** Drop this key first |
| `Projects.Project[]` | Populate project selector | See extraction pattern below |
| `Project.Item_type[].Code` | **Original work-item code** | ⭐ This is the ORIGINAL code — use it for `QW_AddRelation` (see below) |
| `Project.Item_type[].Label` | Human label for the type | e.g. `Product Requirement` |
| `Project.Item_type[].Permission` | ⭐ Gate Add/Edit/Delete **for that type in that project** | Compact letter string, e.g. `DUOTAYXBF`. **This is where permissions live** — see **Permissions** below |
| `Configurations.Idle_time` | Session timeout (minutes) | Warn user before expiry |

### Extract projects safely

```js
const raw = data.Data?.Projects;
let projectList = [];
if (Array.isArray(raw)) {
  projectList = raw;
} else if (raw?.Project) {
  projectList = Array.isArray(raw.Project) ? raw.Project : [raw.Project];
}

// Normalize: expand multi-version projects
const projects = [];
for (const p of projectList) {
  const versions = Array.isArray(p.Version) ? p.Version
    : p.Version ? [p.Version] : [];
  
  if (versions.length <= 1) {
    projects.push({
      ...p,
      Version_id: versions[0]?.Ver_id ?? p.Id
    });
  } else {
    // Multi-version: create a row per version
    for (const v of versions) {
      const label = v.Version_label || '';
      projects.push({
        ...p,
        Version_id: v.Ver_id,
        Project_name: label ? `${p.Project_name} (${label})` : p.Project_name
      });
    }
  }
}
return projects;
```

**Key insight:** `Version_id` (from `Version[N].Ver_id`) is what you pass to `QW_Get_Filter_Results`, NOT the project `Id`.

---

## ⭐ Work-item type code (for building relation keys)

`Project.Item_type[].Code` (e.g. `T_CASE`, `SRS`, `REQ`) is the code to build relation keys from —
but it is resolved by **`QW_Add_Relations_Custom_Code`**, **not** `QW_AddRelation`.

> ✅ **Verified (orca60, 2026-07-10):** a key like `T_CASE-26470` / `SRS-26469`, built from
> `Item_type[].Code` + the item's numeric id, **works with `QW_Add_Relations_Custom_Code`** and is
> **rejected by `QW_AddRelation`** (which wants a different, true-original code). So treat
> `Item_type[].Code` as the code for the **custom-code** relation endpoint.

To build a relation key:

1. Take the item's **numeric id** — from `QW_Add_Object`'s returned `Data`, or the number in a
   displayed key (`SR-19832` → `19832`).
2. Prefix it with the type's `Code` → `T_CASE-26470`, `SRS-19832`.

```js
const key = `${itemTypeCode}-${numericId}`;   // use as Source/TargetIdKeys with QW_Add_Relations_Custom_Code
```

Because each configured level already stores its `Item_type.Code`, the code for any item in that
level is known without an extra lookup. See [qw-add-trace.md](qw-add-trace.md).

> 🛑 **`Item_type[]` is also the only source of truth for which types exist on a project** —
> they are configured per *project*, not merely per tenant, so two projects on one tenant differ.
> It is where you get the **`Label`** that `QW_Add_Object`'s `Object_Type` requires: passing the
> `Code` there returns `IsSuccess: false` with `"Object type could not be found: 'COMP'"` even
> when that code is present. Reads (`QW_Get_Item_Add_Edit`, `QW_Get_Object`) want the `Code`;
> only creation wants the `Label`. Full rule in
> [qw-add-item.md](qw-add-item.md#-object_type-takes-the-label-not-the-code).

---

## Permissions

> 🛑 **CRITICAL — permissions are PER WORK-ITEM TYPE, PER PROJECT. There is no reliable global flag.**
> The authoritative field is **`Data.Projects.Project[].Item_type[].Permission`** — one compact
> letter string on **each** `Item_type` entry, e.g. `"DUOTAYXBF"`. A user can Add *Product
> Requirement* but not *Defect* in the same project, and their rights differ across projects.
> To gate an action on a specific type, read **that `Item_type`'s** `Permission`, in **that project**.
>
> ❌ **Do NOT gate on `User_details.Permission`.** On many tenants that field is **absent/null**
> (verified orca60, 2026-07-15 — it does not exist; `Is_admin` and `Add_workitem` do). Reading it
> yields "unknown" and, worse, **unioning every type's letters into one global flag is a security
> breach**: it shows a ＋ Add for a type the user cannot add, because *some other* type granted `A`.

A letter's **presence** grants that permission; its absence denies it. Order is not significant —
decode by testing whether each letter is in the string.

> ✅ **Verified (orca60, 2026-07-15):** `User_details.Permission` is **absent**. Per-type letters:
> `Product Requirement` = `"DUOTAYXBF"` (Add ✓), `Test Case` = `"DUOTYXABF"` (Add ✓),
> `Defect` = `"AUTB"` (Add ✓, no Delete). Values vary by type **and** by project.

### Gate a specific type in a specific project (the correct pattern)

```js
// Build a lookup: { [projectId]: { [typeCode]: permString } } from QW_Login.
function buildTypePermissions(loginData) {
  const out = {};
  const projects = ensureArray(loginData?.Data?.Projects?.Project);
  for (const p of projects) {
    const pid = String(p.Id);
    out[pid] = {};
    for (const it of ensureArray(p.Item_type)) {
      if (it.Code) out[pid][it.Code] = (it.Permission || '').toUpperCase();
    }
  }
  return out;
}

// Can this user ADD `typeCode` in `projectId`?  Fail-OPEN on unknown (missing field):
// Orcanos still enforces on the real QW_Add_Object call, so an undetected field degrades
// to "allowed" rather than hiding the button for everyone.
function canAddType(typePerms, projectId, typeCode) {
  const perm = typePerms?.[String(projectId)]?.[typeCode];
  if (perm == null) return true;           // unknown -> don't restrict
  return perm.includes('A');               // 'A' = Add
}
```

### Letter → permission map

| Letter | Permission |
|---|---|
| `D` | Delete |
| `U` | Edit |
| `A` | Add |
| `R` | Execute Test |
| `E` | Execute Test Case |
| `F` | Force Checkout |
| `B` | Force Branch |
| `X` | Start Routing |
| `Y` | Cancel Routing |
| `T` | Change Traceability for Freeze |
| `O` | Enable Ask Paul |
| `L` | Allow to Launch Training |
| `V` | **View only — a READ-ONLY (viewer) licence.** Grants nothing; its presence *is* the denial |

> ⚠️ **Edit is `U`, never `E`.** `E` is *Execute Test Case* and is absent on most non-test types — gating Edit on `E`
> hides every write from a user who has *Edit* ticked in Orcanos, with no error (traceability-matrix Product structures,
> 2026-10-28, live on orca60 PRT).

### ⭐ `V` — the viewer licence (verified orca60, 2026-08-22)

A read-only user returns **`Permission == "V"` on EVERY `Item_type` of EVERY project** — 712/712
entries across 19 projects on the test tenant — and never an `A`. `V` is the whole string, not a
letter added to others.

> 🛑 **`V` must be in your recognised-letter set even though it grants nothing.** The usual parser
> unions only *known* letters and returns `""` when it recognises none — and `""` means **unknown**,
> which every sane gate treats as **fail-open**. So a parser that doesn't know `V` hands a viewer a
> permissive "unknown", and read-only users get write affordances. Recognising `V` converts that
> "unknown" into a known-and-denied value. This shipped as a live bug.

Corroborating signals on the same viewer (useful as a cross-check, not as the gate):

- `Modules_permissions`: **all 24 `Enable_*` = `"0"`**, and `Qpack_items` / `Qpack_tree` /
  `Qpack_esign` are **null**.
- ⚠️ **`User_details.Add_workitem` is `"1"`** — on a viewer. It looks like the obvious global
  add flag and it is **wrong**. Never gate on it.
- `Is_admin` is `0`, but that is a *different axis* — it is also `0` for an ordinary full user.
- There is **no licence-type field**. No `License_type`, no `Is_viewer`. `Account_mode` (`"EVAL"`)
  is the **tenant's** licence mode, and `Is_externaluser` is a third, unrelated axis.

```js
const PERMISSION_MAP = { /* …, */ V: 'View only' };
const isViewerForType = (perm) => (perm || '').toUpperCase() === 'V';
// whole-user viewer: every Item_type[].Permission across every project is 'V'
```

---

## Module permissions (`Modules_permissions`) — per project

Each `Project` carries a `Modules_permissions` object of `"0"`/`"1"`/`"yes"`/`null` flags covering
module access (`Qpack_items`, `Qpack_dashboard`, …) and individual actions (`Enable_add_dashboard`,
`Enable_mass_update`, `Enable_add_public_filter`, …). These are **separate from the permission
letters** — the letters gate *work items*, these gate *features*.

| Flag | Gates |
|---|---|
| `Enable_add_dashboard` | Creating a dashboard. **Orcanos exposes exactly one dashboard-add flag** — the private/public split visible in its own UI is not surfaced separately here. It gates **dashboards only**; it is *not* a general write flag, so don't use it to gate item/trace writes (those are the per-type `A` letter) |
| `Enable_add_private_filter` / `Enable_add_public_filter` | Saving filters (these *are* split) |
| `Enable_traceability_report` | Running the traceability report |
| `Qpack_items` / `Qpack_tree` / `Qpack_esign` | Module access (`null` = no access) |

Read them per project and treat a **missing** flag as unknown → fail open, exactly like the letters.

```js
// Granted if ANY project grants it — a feature that isn't project-scoped until the user picks one.
function canAddDashboard(loginData) {
  let seen = false;
  for (const p of ensureArray(loginData?.Data?.Projects?.Project)) {
    const v = p?.Modules_permissions?.Enable_add_dashboard;
    if (v == null) continue;
    seen = true;
    if (['1', 'true', 'yes', 'y'].includes(String(v).toLowerCase())) return true;
  }
  return seen ? false : null;   // null => field absent => unknown => caller fails open
}
```

### Decode the permission string

```js
const PERMISSION_MAP = {
  D: 'Delete',
  U: 'Edit',
  A: 'Add',
  R: 'Execute Test',
  E: 'Execute Test Case',
  F: 'Force Checkout',
  B: 'Force Branch',
  X: 'Start Routing',
  Y: 'Cancel Routing',
  T: 'Change Traceability for Freeze',
  O: 'Enable Ask Paul',
  L: 'Allow to Launch Training',
};

// Decode a permission string like "DUAR" into a set of names
function decodePermissions(permStr = '') {
  const chars = new Set(permStr.toUpperCase());
  return Object.entries(PERMISSION_MAP)
    .filter(([letter]) => chars.has(letter))
    .map(([, name]) => name);
}

// Gate on a SPECIFIC type's letters (permStr = that Item_type's Permission, in that project)
const canAdd = (permStr = '').toUpperCase().includes('A');    // Add
const canEdit = (permStr = '').toUpperCase().includes('U');   // Edit
const canDelete = (permStr = '').toUpperCase().includes('D'); // Delete
```

**Usage in this app:** the matrix inline ＋ Add gates on the Add (`A`) permission **of the exact type
being created, in that block's project** — `Item_type[].Permission` for `(project_id, work_item_type)`
— not a global flag. Every ＋ Add (L1 root, child cells, graph focus-strip add) resolves its target
block's `(project_id, type_code)` and hides the button when that type's letters lack `A`. The backend
re-checks the same per-type letters at `add-item` time (fresh `QW_Login`) and returns **403** — the UI
gate alone is never trusted. Unknown/absent letters **fail open** (Orcanos still enforces on the real
`QW_Add_Object`). See the app's Critical Note #11.

---

## Admin flag (`Is_admin`) — a SEPARATE, coarser gate

`Data.User_details.Is_admin` (`0`/`1`) is the Orcanos **administrator** flag. It is **not** one of the
`Item_type[].Permission` letters and must not be confused with them:

- **It is present even when `User_details.Permission` is absent** (verified orca60). So on tenants where
  the per-type letters are the only permission signal, `Is_admin` is still there and reliable.
- Use it to gate **admin-only areas / whole-module writes**, not individual item Add/Edit/Delete (those
  are the per-type letters above). In this app it gates **Product Knowledge + AI-prompt writes** (create/
  edit/delete products & sources, generate the document, manage prompts) — read access stays open to all.
- **Gate it FAIL-CLOSED**, opposite to the per-type letters: a missing/`0` value ⇒ **read-only**. Curation
  should lock down on uncertainty, not open up.

```js
// Tolerant read — Orcanos may send 1 (int), "1", "true", or "Y".
function isAdmin(loginData) {
  const v = loginData?.Data?.User_details?.Is_admin;
  if (typeof v === 'boolean') return v;
  if (typeof v === 'number') return v === 1;
  if (typeof v === 'string') return ['1', 'true', 'yes', 'y'].includes(v.trim().toLowerCase());
  return false;   // missing => NOT admin (fail closed)
}
```

Server side, capture it at login, persist it on the session, and **re-check on every write endpoint** — the
UI hiding the button is never the control. See the app's Critical Note #20.

---

## ⚠️ Shapes that broke the add-on silently (live, 2026-11-15 — traceability Note #135)

- **`Version` is a LIST** on a project with several versions (XML→JSON, like every repeated element). Reduce it to
  one value before storing — binding the list made SQLite refuse the whole project cache on every login for 2½ weeks.
- **`Idle_time` can be `"0"`**, empty or non-numeric (seen on one tenant). Treat it as "unknown" and use a default
  (the add-on: 45 min) — never `expiry = now + 0`.
- **An e-mail as the user name** signs in fine here, but later calls that re-send the credential
  (`QW_Get_Section_Data` …) answer *User or password is not valid*. Build the stored credential on the
  **`User_name`** this call returns, not on what the person typed.

## Failure Responses

| HTTP | Condition | Fix |
|---|---|---|
| `401` | Bad credentials | Verify username/password |
| `200` + `IsSuccess: false` | Auth rejected at application level | Check `data.Message` |
| `404` | Missing tenant path in URL | URL must include tenant: `/orca60/api/v2/Json` |

---

## Full Example (JavaScript + Proxy)

```js
// Via FastAPI backend proxy
const BASE = '/api/orcanos/';

// Use utf8ToBase64() from main skill docs to handle non-ASCII characters
async function login(username, password) {
  const auth = 'Basic ' + utf8ToBase64(`${username}:${password}`);
  const r = await fetch(BASE + 'login', {
    method: 'POST',
    headers: { Authorization: auth, 'Content-Type': 'application/json' },
  });
  
  if (r.status === 401) throw new Error('Bad credentials');
  const data = await r.json();
  if (!data.IsSuccess) throw new Error(data.Message || 'Login failed');
  
  // Save auth for future calls
  sessionStorage.setItem('auth', auth);
  sessionStorage.setItem('tenant', data.Data.User_details.Virtual_dir);
  
  return {
    user: data.Data.User_details,
    projects: extractProjects(data.Data),
    idleTimeMinutes: parseInt(data.Data.Configurations.Idle_time, 10)
  };
}
```

---

## See also
- `Orcanos-infra/orcanos-service-users.md` — a QW_Login user may be a service account (`api.user`): never offer it as a person.
- [Main Skill](SKILL.md) — Base URL, auth, common patterns
