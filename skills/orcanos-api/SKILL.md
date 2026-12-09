---
name: orcanos-api
description: Reference guide for Orcanos QMS REST API — base URL, authentication, CORS/proxy patterns, and routing to specific API skills. Start here when building Orcanos integrations.
revision: 1.3.0
---

# Orcanos REST API — Router & Reference

**Reference docs:** `https://help.orcanos.com/knowledgebase/`

**Machine-readable contract:** `https://<instance>/<tenant>/api/swagger/docs/v1` — the raw OpenAPI
JSON behind the Swagger UI (e.g. `https://app.orcanos.com/orca60/api/swagger/docs/v1`). No auth
needed, ~140 KB, every path + parameter + definition. **Pull this whenever an endpoint here is
under-documented or missing** — it's authoritative about verbs, required params and header names in
a way the knowledgebase often isn't. Note the Swagger *UI* is a SPA, so its `#!/Json/<op>` fragment
URLs can't be fetched — grep the JSON instead. (`docs/v2` 404s; the spec is `v1` even though the
routes live under `/v2/`.)

This skill covers API fundamentals. For specific endpoint details, see the per-API skills listed below.

---

## Base URL & Endpoint pattern

Most endpoints are under:
```
https://<instance>/<tenant>/api/v2/Json/<endpoint>
```

Example:
```
https://app.orcanos.com/orca60/api/v2/Json/QW_Login
https://us.orcanos.com/acme/api/v2/Json/QW_Get_Filter_Results
```

The tenant path (e.g. `orca60`, `acme`) is returned in `QW_Login` response as `User_details.Virtual_dir`.

**AI (Ask Paul) endpoints use a different sub-path** — `/api/v2/OrcanosAI/` instead of `/api/v2/Json/`:
```
https://app.orcanos.com/orca60/api/v2/OrcanosAI/Fetch_AI_Prompts
https://app.orcanos.com/orca60/api/v2/OrcanosAI/Get_AI_Response
```
Swagger UI: `https://<instance>/<tenant>/api/swagger/ui/index#!/OrcanosAI/`.

---

## Authentication

Orcanos supports two authentication methods. Choose one for all requests.

### Option 1: Basic HTTP Auth (username/password)

Used with `QW_Login` endpoint or directly with other endpoints.

**Base64 encoding (UTF-8 safe):**
```js
function utf8ToBase64(s) {
  const bytes = new TextEncoder().encode(s);
  let bin = '';
  const CHUNK = 0x8000;
  for (let i = 0; i < bytes.length; i += CHUNK)
    bin += String.fromCharCode.apply(null, bytes.subarray(i, i + CHUNK));
  return btoa(bin);
}

const authHeader = 'Basic ' + utf8ToBase64(`${username}:${password}`);
```

**Headers:**
```
Authorization: Basic <base64(username:password)>
Content-Type: application/json
```

**Non-ASCII characters:** `btoa()` alone breaks on accented usernames/passwords. **Always use the UTF-8 helper above.**

### Option 2: API Key Auth

Some Orcanos instances support API key authentication.

**Headers:**
```
Authorization: Bearer <api-key>
Content-Type: application/json
```

**Key generation:** Create API keys in Orcanos admin settings (specific to your Orcanos version).

---

## Session Management

**HTTP 401 handling:** Any endpoint can return 401 when the session expires or auth is invalid.
- Clear stored credentials
- Redirect user to re-authenticate
- For Basic Auth: re-call `QW_Login` to get a fresh session
- For API Key: verify the key is still valid in admin settings

**Session timeout (Basic Auth only):** The `QW_Login` response includes `Data.Configurations.Idle_time` (minutes). Warn user or auto-logout before expiry.

---

## Standard Headers for all Requests

```
Authorization: Basic <base64> OR Authorization: Bearer <api-key>
Content-Type: application/json
```

---

## CORS & Backend Proxy

Browser-direct calls to Orcanos fail with CORS errors — Orcanos does not send CORS headers. **Use a server-side proxy.**

The Orcanos QMS FastAPI backend proxies these endpoints:

| Backend route | Proxies to | Purpose |
|---|---|---|
| `POST /orcanos/proxy/login` | `QW_Login` | Authenticate and list projects |
| `POST /orcanos/proxy/filter` | `QW_Get_Filter_Results` | Fetch items from a saved filter |
| `GET /orcanos/auth` | — | Check saved credentials (no Orcanos call) |
| `POST /orcanos/save-creds` | — | Store encrypted credentials (no Orcanos call) |

**Debugging CORS errors:** A CORS error in the browser often masks a **backend 500** that occurred before CORS headers were injected. Check the backend logs first.

---

## API Documentation

**All API docs are in this folder. Click the file name to open:**

### Core APIs
- **[QW_Login](qw-login.md)** — Authenticate with username/password, receive projects & user details — ⚠️ `Version` can be a list, `Idle_time` can be "0", an e-mail user name fails later calls (store `User_name`)
- **[QW_Get_Filter_Results](qw-get-filter-results.md)** — Fetch items from a saved filter, with pagination & SQL filtering; building a tree from a filter (Parent Name / Parent Original Id, sort **Treeview order** = Orcanos sibling order — keep row order)
- **[Filter-result fields](filter-result-fields.md)** — **the `Field[]` dictionary**: what all ~46 returned columns mean (identity, content, workflow, tree-vs-trace, revision/branching, routing/e-signature, ECO, audit), per-field `Text` semantics and blank sentinels, plus the item envelope (`Type` / `Version` / `Freeze`). ⚠️ `Order` is **alphabetical by Title**, not the column order; `Web_order` is the column order but is **not unique**; `CS<n>` field names are **tenant-specific slots** — match those on `Title`. Load when *interpreting* results; [qw-get-filter-results.md](qw-get-filter-results.md) stays the how-to-call doc
- **[GetFilterList](get-filter-list.md)** — List the saved filters a user can pick for a `(ProjectId, ItemType)` pair, to power a filter-picker dropdown. ⚠️ `ItemType` is the work-item **DESCRIPTION/Label** ("Software Requirement"), **not** the code (`SRS`) — the code returns an empty list, not an error. ⚠️ Optional per tenant — a bare JSON array (no `IsSuccess` wrapper); treat a 404 / non-array as "not available" and fall back to a manual filter-ID input
- **[QW_GetFilter_Add_Edit](qw-getfilter-add-edit.md)** — Read a filter's **definition** (columns in order, criteria, sort, relations, free-SQL `UserCriteria`) + the editor's lists (all fields of the type, groups, trace types). `WorkItem` = type **code**; `FilterId` 0 = new. Json.NET shape: `@` attributes, one = object / many = array; private filter's `Viewer` = owner's user id. Live orca60 2026-12-09, every key documented
- **[QW_Save_Filters](qw-save-filters.md)** — Create (`FilterId` 0) or update a filter from a `<Filter>` FilterXML; returns the id. ⚠️ free-SQL `user_criteria` refused; update REPLACES the whole definition; name unique per tenant; date operands = / >= / between / today (not >); **API-made filters return their columns `Visible: N`, `Order: 999`** (open). Live orca60 2026-12-09
- **[QW_Delete_Filter](qw-delete-filter.md)** — Delete a filter; in use by dashboards / alerts → `HttpCode` 409 + reason, `IsForceDelete` 1 deletes them too (ask first). Gone for good (no recycle bin); afterwards QW_Get_Filter_Results answers `IsSuccess: true` `"No filters found"`. Live orca60 2026-12-09 (409 path not tried)
- **[GetSystemTableValues](get-system-table-values.md)** — The **values of one system table** (the picklist source behind combo-box / multi-select custom fields), paged. ⚠️ A **`GET` with query params**, not a POST body; **no `QW_` prefix**. Required param is `TableName` (the *table's* code) — `Code` is a separate optional filter on a single *value*. Keep `PageSize` in **1–100** and pass `PageNo` explicitly. Also covers the sibling `GetSystemTable` (list the tables) and `SystemTableValue_Get` (⚠️ body property is misspelled `TabelName`)
- **[Full status list for an item type](get-item-statuses.md)** — `QW_Get_Item_Add_Edit` returns **only the statuses reachable from the item's current state**, so it can't be used to map statuses. Resolve `"<Item type> Status"` to its table code with `GetSystemTable` (`REF_CAPA_STATUS` — not derivable from the name), then read **every** status with `GetSystemTableValues`. ✅ Verified live (orca60, 2026-10-15). Traps: description → 400, codes are legacy (`DONE` = "QA Review"), the final status can have `IsActive: 0`, terminal = `IsComplete: 1`

### Item & Traceability Management
- **[QW_Add_Object](qw-add-item.md)** — Create a work item **with all its fields in one call**: standard fields (Status, Priority, Category, Assigned_to, dates…) plus **up to 60 custom fields** as `CS<n>_Name` (field title) + `CS<n>_value` pairs (⚠️ the method is `QW_Add_Object`; `QW_Add_Item` does not exist / 404s)
- **[QW_Update_Object](qw-update-item.md)** — Update an existing work item's fields. ⚠️ Verified live: `View_Version` is the version **ID** from the item URL (`/web/422/` → `"422"`) — the label `"1.0"` fails with "Input string was not in a correct format."; it **is** a partial update (send only the changed field + current `Object_Name`); picklists take **labels**; custom fields go as `CS1_Name` = field **title** + `CS1_value`; `IsSuccess: true` can still mean nothing changed — read back
- **[QW_Add_Defect](qw-add-defect.md)** — Create a **defect**. Defects live in their own table, so `QW_Add_Object` is not used. ⚠️ Verified live: the project is **`Project_Name`** (a `Project_ID` gives `Project not found.`), the title is `Synopsis`, and **`Assigned_to` is required**. Custom fields take the same `CS<n>_Name` (title) + `CS<n>_value` pairs. Read back with `QW_Get_Item_Add_Edit` (`Item_Type: "DEFECT"`); `QW_Get_Object` returns an empty `Field[]` for a defect
- **[QW_Update_Defect](qw-update-defect.md)** — Update a **defect** (`QW_Update_Object` on a defect id fails with `There is no row at position 0.`). Only `Defect_ID` is required. It is a partial update with no version and no name. ⚠️ Verified live: **`Status` ignores the workflow** (any label is saved), an **unknown `Assigned_to` is a silent no-op**, and the create field `Solution` is **`Fixes`** on update
- **[Qw_Add_MiscAttachment](qw-add-misc-attachment.md)** — Upload **images for a rich-text field** (one call, form keys `File`, `File2`, …; `ProjectID` query). Not attached to any item: `Data` = **{filename: URL}**, and the URL goes into an `<img src>`. ⚠️ `Qw_` casing; fall back to position if a name is missing from the map; not yet verified live by us (Swagger + Orcanos's production Zapier step)
- **[Add_Attachment](add-attachment.md)** — Put **one file on an item's Attachments tab**, or add a **new revision to a DMS item** (`Object_Type=DMS` + `Attachment_Type=FILE`, `KeepOldName`; help page 2026-11-04, unverified live). ⚠️ `Object_Type` is **`OBJECT` / `DMS` / `DEFECT`** (not the type code); the description parameter is **`Attachment_Description`** in Swagger, `Attachment_Desc` on the help page (Swagger name verified); a refusal is a 200 with `IsSuccess: false`. ✅ Verified live for `DEFECT` (orca60, 2026-10-18); files are per project version
- **[QW_Add_Relations_Custom_Code / QW_AddRelation](qw-add-trace.md)** — Create a traceability link. Use `QW_Add_Relations_Custom_Code` for keys built from `Item_type.Code` / displayed codes; `QW_AddRelation` only accepts true original codes
- **[Admin: forms, fields, selection lists](../admin/SKILL.md)** — own folder since 2026-12-08, one skill per call: layout read (admin web page, no REST) + `QW_Save_Reordered_WorkItem_Field`, sections, `QW_Get_CustomeFields`, `SaveCustomFields`, `QW_Save_WorkItem_CustomField`, show / hide system + info fields, `GetSystemTable*`, `SysTableValue_Save` (colour BGR swap) / `_Delete`, new list via `savesystable`. Verified live on orca60 EPIC
- **[QW_Delete_Object](qw-delete-object.md)** — Delete a **work item**: `{ID, Version (ver id), Delete_All_Versions_Ind 1|0, Get_Summary_Ind}`; 0 = this version and later only, 1 = every version. Needs `D`; read back after. Swagger only, not yet verified live (2026-11-27)
- **[Create_Tag_Web / Delete_Tag_Web](create-tag.md)** — Orcanos **baseline** = a named tag (frozen snapshot) on one item: `{Item_ID (id in that version), Version (ver id), Tag_Name ≤100, unique}`; refusal = HTTP 200 with `IsSuccess:false`; needs the *Create Tag* web permission (not a QW_Login letter), item not frozen; sets Updated Date. No list-tags API. Swagger only, not verified live (2026-12-04)
- **[QW_Delete_Relation / QW_Delete_Relation_Custom_Code](qw-delete-trace.md)** — Delete a traceability link (`{Source_Key, Target_Key}`); needs the `D` letter. Swagger only, not yet verified live
- **[QW_Add_Object_Discussion](qw-add-object-discussion.md)** — Add a remark (comment) to an item's Discussion: `{Item_Key, Comment, Is_Private, VersionId, CommentedBy}`. Used for the AI-origin remark on items added from AI suggestions. Swagger v2 only; **refused live 2026-11-15**: *Commented by is not valid* (CommentedBy value not accepted — open)
- **[QW_Get_Object_Relations](qw-get-object-relations.md)** — Read an item's relations (edge ids only), incl. items outside a filter's scope. Cycle-safe recursive expansion pattern included
- **[QW_Get_Object](qw-get-object.md)** — Fetch a single item's full field details by id (path form `QW_Get_Object/<id>`). Powers item info cards / hover previews and enriches a relations id into a named node
- **[QW_Get_Object_View](qw-get-object-view.md)** — Every form field of one item with its Title, picklists as LABELS. POST; needs `Item_Type` + `Ver_Id` (an id alone = HTTP 500); `IsParseDynamicFilter: 1` = the Description with its field / filter placeholders filled from the DB (smart description)
- **[Get_Children](get-children.md)** — An item's **direct children** (the containment/outline tree, *not* trace links), pre-enriched with Name/Type/Status/`ItemURL`. ⚠️ Method has **no `QW_` prefix**; a child's `Ver_Id` can differ from the parent's — recurse with the child's own version and use the returned `ItemURL` as-is
- **[QW_Add_Step](qw-add-step.md)** — Append a test step (action + expected result) to a test case; call once per step in order. Rewrite with `UpdateStep` / `DeleteStep` (`ObjectType: "OBJECT"`, verified live 2026-11-04). Wording standard for test cases: [`test-writing`](../test-writing/SKILL.md)
- **[GetStepList](get-step-list.md)** — READ a test case's steps (paged ≤ 100; `ItemType` = the LABEL `Test Case`, never `T_CASE`; unknown item = 200 + `IsSuccess:false`). ✅ Verified live 2026-12-06 (DHF build)
- **[Test execution](test-execution.md)**: record automated test results in an **Execution Set** (`T_EXEC`). Read the set (`Get_Execution_Run_Details_XML`), add missing tests (`AddTestToExecutionSet`), fill each step's result into that XML, then post it to `Record_Execution_Results_New`. Read the XML ONCE per run. Always keep a local copy. ✅ Verified live 2026-11-04 (106 tests, one record call). Also read-only for pass / fail counts (DHF Releases, 6.0.0; not live yet)
- **[My tasks + e-sign](my-tasks-and-esign.md)**: a row is the user's when `Assigned to` names them (a DMS to sign: the *next signee* field). The filter must select those columns. To sign, open `/web/async/signdocument?ItemId=&VersionId=` (no login needed; ends at `/web/Account/SignSuccess`) in a pop-up, then re-read the item. Partly unverified (2026-11-12)
- **[Add / edit / delete rules](../Orcanos-infra/orcanos-change-rules.md)** — ⚠️ **check ALL of them on every write**: letter (A / U / D), item readable (fail closed), routing In Work, routing Approved, frozen (flag, `Status_is_freeze` or IsFreeze status), frozen container DOC, Allowed type on add
- **[E-signature routing](esign-routing.md)** — `ESIGN_Start_Routing` (start a record's / DMS item's routing → Routing State In Work; body `{Process_Id, Project_Id, Version_Id, Doc_List, IsDMS, IsSetDefaultProcess, IsAdvance}`, not run live) and the routing-process reads `ESIGN_Get_Routing_Process_List` / `_View` (**signers** of a process) / `_AddEdit` (✅ live orca60 2026-12-01). Swagger **v2** only. No sign call exists — signing is the e-sign page
- **[QW_Get_Section_Data](get-section-data/qw-get-section-data.md)** — The contents of a work item's **tabs** (Attachments, History, Relations, Defects, **Revisions**), one section per call. Its own folder: [`get-section-data/`](get-section-data/) holds the transport doc plus one file per section, because each section returns completely different columns. ⚠️ A `GET` with query params; `Item_Type` is the **code** (`DMS`) and `Ver_Id` the **item's own** numeric version; every wrong input returns an **empty section with `IsSuccess: true`**, never an error. Rows are `field[]` arrays — index on `column`, never `title` (titles repeat). Documented sections: **[Revisions](get-section-data/section-revisions.md)** — the file/approval history of a DMS document — and **[History](get-section-data/section-history.md)**, any item's change log (rows nest a `details[]` of per-field before/after diffs; ⭐ a **DOC's** History logs every change to the items under it, so `RecordCount=1` → top change # = "did anything in this document change?" in one call (verified live 2026-11-27); ⚠️ `'Change Made' → 'Change Made'` is a sentinel, `Item_Type`/`Ver_Id` are **ignored** here, and `Section_Name` is case-sensitive). History also carries **tags** — the snapshot taken whenever an item is signed — parsed out of the `Comment` and opened as frozen HTML (cover page + approvals + description) via `/web/<Ver_Id>/items/generatehtmlpage?…&ChangeNumber=<Change #>`; ⚠️ `Item changed : Tag …` rows are a *linked* item's tags, not this item's — and **[ViewAttachment](get-section-data/view-attachment-url.md)** to open one revision's PDF (a `/web/` viewer link built from the row; ⚠️ `AttachmentId` is the row's `ID`, **not** the document's `Obj_id` — both are titled `ID`; omitting it silently serves the *latest* revision, and `name=` is ignored). To pull the file **server-side** — including straight from **"DMS item + version id + revision letter" to the file** — see **[download-attachment.md](get-section-data/download-attachment.md)**. ⚠️ That route **ignores `Authorization: Basic`** and the row's `pdf_path` is blocked, so a backend must log in through the **web form** and reuse the session cookie; a dead session returns **200 + login HTML**, not 401. ⚠️ The `Content-Type` is **always `application/pdf` and lies** — Approved/Obsolete give a stamped PDF, a **Draft gives the source `.docx`**; read the extension from `Content-Disposition` (verified end-to-end 2026-09-02)
- **[QW_Get_Item_Add_Edit](qw-get-item-add-edit.md)** — Fetch an item type's Add/Edit **form definition**: fields, sections, display order, picklist values, and mandatory/conditional-mandatory rules. Use to render a dynamic form or validate a payload before `QW_Add_Object`

### Workflows / Process Flow — **no API exists**
- **[`orcanos-workflow-chart`](../orcanos-workflow-chart/SKILL.md)** — an item type's **states, transitions, and the e-signature process gating each transition**. None of the 75 swagger endpoints returns any of this; the only machine-readable source is the **UI** page `/web/<Ver_Id>/items/workflowchart?ItemType=<CODE>`, which embeds the data as `const NodeEdgeContents` / `let nodes` JSON. ⚠️ Takes the **forms-auth session cookie**, not Basic (same as [download-attachment](get-section-data/download-attachment.md)); a wrong `Ver_Id` silently serves the **Dashboards page** at HTTP 200, an unknown ItemType silently serves an **empty** Process Flow page, and `process_name` — the approval gate — is in the embedded JSON but **not** in the table the page renders

### AI — Ask Paul (base path `/api/v2/OrcanosAI/`)
- **[Fetch_AI_Prompts](ai-fetch-prompts.md)** — List Create-&-Trace AI prompts; pick `AI_Prompt_Id` by matching source `item_type` label + child keyword (e.g. "Test Case")
- **[Get_AI_Response](ai-get-response.md)** — Run a prompt on a source item → draft children (Name+Description); then create & trace them via `QW_Add_Object` + `QW_Add_Relations_Custom_Code`. Gated on the `O` ("Enable Ask Paul") permission from `QW_Login`

### Additional APIs
Add more as needed (remaining ~95 APIs):
- `qw-create-project.md`
- `qw-get-item.md`
- ... etc

---

## XML-to-JSON quirks

Orcanos returns XML that is converted to JSON. This causes a common gotcha:

- **Arrays of one element** arrive as a single object, not a 1-element array
- **All arrays** arrive wrapped in a named key: `"Projects": { "Project": [...] }` not `"Projects": [...]`

**Safe extraction pattern (JavaScript):**
```js
function ensureArray(val) {
  if (Array.isArray(val)) return val;
  if (val == null) return [];
  return [val];  // single object → [object]
}

// Usage:
const projects = ensureArray(data.Data?.Projects?.Project);
```

---

## Common patterns

### Store credentials securely
Do not store plaintext passwords in localStorage. In the QMS project:
1. Call `POST /orcanos/proxy/login` with credentials
2. On success, call `POST /orcanos/save-creds` with URL + username
3. Backend encrypts and stores in `accounts` table
4. Frontend clears plaintext password from memory

### Extract field values by name or title
Items return a `Field` array. Fields can have different internal names across item types:

```js
function fieldValue(item, nameOrTitle) {
  const f = item.Field?.find(f => f.Name === nameOrTitle || f.Title === nameOrTitle);
  return f?.Display_text || f?.Display || f?.Text || f?.Value || '';
}
```

Prefer `Display_text` for picklists — it shows the human label instead of the internal id.

### Parse item IDs
The `Id` field is a string like `"46584 (42195)"` — the parenthetical number is the canonical id:

```js
const id = String(itemId).match(/\((\d+)\)/)?.[1];
```

### Build web URLs (deep links into the Orcanos UI)

These are **UI** routes under `/web/`, not API routes under `/api/v2/`. All of them take the
**tenant base URL** (`https://app.orcanos.com/orca60` — the account segment is already in it, so
nothing here needs the tenant name separately) and a **`Ver_id`**, the numeric version id from
`QW_Login`'s `Projects.Project[].Version[].Ver_id` (e.g. `341`) — **not** the version *label*
(`1.0`) that `QW_Add_Object` wants.

```js
const base = (u) => String(u).replace(/\/+$/, '');   // never double the slash

// One item
function itemUrl(baseUrl, versionId, typeCode, itemId) {
  return `${base(baseUrl)}/web/${versionId}/QPackItems/view`
       + `?Item=${encodeURIComponent(typeCode)}&ItemId=${encodeURIComponent(itemId)}`;
}

// A structured DOCUMENT (type DOC — NOT a DMS item): open it in the PRODUCT TREE, not the item
// form (product owner, 2026-11-10). The /QPackItems/view link above opens only the DOC's form.
// e.g. https://app.orcanos.com/orca60/web/332/tree?ItemId=8467
function docTreeUrl(baseUrl, versionId, docId) {
  return `${base(baseUrl)}/web/${versionId}/tree?ItemId=${encodeURIComponent(docId)}`;
}

// A saved filter's item listing — "open this filter in Orcanos"
function filterListingUrl(baseUrl, versionId, typeCode, filterId) {
  return `${base(baseUrl)}/web/${versionId}/items/listing`
       + `?Item=${encodeURIComponent(typeCode)}&FilterId=${encodeURIComponent(filterId)}`;
}
```
```
https://app.orcanos.com/orca60/web/341/items/listing?Item=MR_REQ&FilterId=863
```

⚠️ **Four traps, all of them silent:**

- **`Item=` is the work-item ORIGINAL CODE** (`MR_REQ`, `T_CASE`, `DMS`), never the
  DESCRIPTION/Label ("Software Requirement"). This is the exact **opposite** of
  [GetFilterList](get-filter-list.md) and `QW_Get_Item_Add_Edit`, which key on the *label* — so a
  screen that has just used the label to fetch the filter list has the wrong string in hand.
  Code and label both come off `QW_Login`'s `Item_type[]` (`Code` / `Label`).
- **The version must be the ITEM's own version**, not the panel/parent's. A filter, like a child
  item, can live in a different project/version — pass the version stored alongside *that* filter.
- **Two different item paths exist.** `/items/view` is the older one and can resolve to the wrong
  page on current tenants; **`/QPackItems/view` is the one to use** for a single item. The
  **listing** route is `/items/listing` (there is no `QPackItems` listing).
- **A wrong or missing part does not error** — Orcanos serves a page (its root, or an empty
  listing), which reads to the user as "the button is broken". Build the link only when every
  part is present, and render nothing otherwise.

---

## Error handling

| HTTP | Meaning | Action |
|---|---|---|
| `401` | Session expired | Clear auth, redirect to login |
| `404` | Endpoint not found (or missing tenant path) | Verify base URL includes tenant |
| `200` + `IsSuccess: false` | API-level error | Check `data.Message` or `data.Data` |
| `200` + `"Object type could not be found: 'X'"` | Hardcoded item-type code that this tenant doesn't have | Item-type codes are **per tenant** — resolve from `QW_Login`'s `Item_type[]` by `Label`, never hardcode. See [qw-add-item.md](qw-add-item.md) |

---

## See also
- [`orcanos-external-app-integration`](../orcanos-external-app-integration/SKILL.md) — **Open from Orcanos**: signed launch (token + account_origin) and HMAC-signed API calls (`Authorization: Bearer`, `X-App-Id`, `X-Timestamp`, `X-Signature`) instead of Basic user:password
- API reference: https://help.orcanos.com/knowledgebase/
- Rate limits: (check documentation)
- Orcanos QMS project backend proxy: `backend/api.py`
- [`orcanos-form-builder`](../orcanos-form-builder/SKILL.md) — builds a rendered Add/Edit form (mockup or real React screen) from `QW_Get_Item_Add_Edit`, using this skill for the API call

- [`azure-devops-api`](../azure-devops-api/SKILL.md) — the partner side of the Azure DevOps integration connector (work items, WIQL, service hooks)
