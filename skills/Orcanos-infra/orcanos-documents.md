# Orcanos Structured Documents — DOC → paragraphs → traceable items

How design-control / ALM documents (URS, SRS, PRS, test protocols, risk files …) are held **inside
the Orcanos database** as a hierarchy of work items, and how to read that hierarchy.

> Source: product owner (Zohar Peretz, mail *"DOC management in trace matrix"*, 2026-10-27) — 📌 given.
> **Used in:** traceability-matrix DHF module (`dhf_engine.py` / `dhf_build.py` / `dhf_api.py`, 2026-10-27) — not yet run live.
> The API shapes are ✅ where marked; everything else must be confirmed live before it ships.

---

## 1. What a structured document is — and what it is NOT

- Every requirement, risk and test case **can live inside a document** that is itself a work item.
  The document is an **outline of work items** in the Orcanos DB — the user works on the items, and
  when done **exports it to Word** and signs that Word file in **Document Control**.
- It is **NOT Document Control.** A structured document is not a `DMS_ITEM` and has no file
  revisions. The signed Word export ends up in a `DMS_ITEM`; the structured document is its source.
- Containment (this page) is **not** traceability. The outline says *where an item sits in a
  document*; traces say *what it satisfies / verifies*. See `orcanos-work-items.md` §3.4.

## 2. The shape

```
DOC                     the document                     (e.g. "Software Requirements Specification")
├─ PAR                  paragraph / section               (INTRODUCTION)
│  ├─ PAR               sub-paragraph (any depth)          (SCOPE, PURPOSE, DEFINITIONS …)
├─ PAR                                                     (Functional requirements)
│  └─ PAR                                                  (Items Manager – Instrument Log Book)
│     ├─ SRS / REQ / MR_REQ / T_CASE / RISK …   traceable items — the leaves that matter
│     └─ …
```

| Role | Work item | Notes | Conf. |
|---|---|---|---|
| **Document** | `DOC` | The root. Its **id** is what every descendant carries in `Root_Document`. | 📌 code to confirm from `QW_Login` |
| **Paragraph** | `PAR` **or** `REQ_HD` — *"whatever comes below the DOC"* | Headings. Nest to any depth. `PAR` is often the **custom code** of `REQ_HD` (Key `PAR-19831`, Type `REQ_HD` — `get-children.md` sample). Treat any non-traceable child type as a paragraph; never hard-code one. | ✅ `REQ_HD`/`PAR` seen live |
| **Traceable item** | `MR_REQ` (UR), `REQ` (PR), `SRS` (SR), `T_CASE` (TC), risk types … | Sit under paragraphs (normally the deepest ones). These are what a trace panel scores. | ✅ codes per `orcanos-work-items.md` §4 |

### 2a. `Allowed type` — what may go under a DOC

Every `DOC` work item (requirements document, test document, risk file … used in the DHF) has a field
titled **"Allowed type"**: the work item types that may be added **under this document, at every
level** of its outline.

- In a DHF document it is normally **paragraph + ONE traceable type** — e.g. `PAR` + `MR_REQ` (URS),
  `PAR` + `SRS` (SRS), `PAR` + `T_CASE` (test protocol), `PAR` + a risk type (risk file).
- **Use it whenever** a feature has to decide what a document holds or accepts:
  - which **Add** types to offer under a paragraph (only the allowed ones — never every type);
  - which **document** an item can be placed in / moved to (its type must be allowed there);
  - which **level / trace block** a document belongs to (its one traceable type = that level);
  - telling **paragraphs from items** — the allowed type that isn't the paragraph type is the item type,
    so nothing has to be hard-coded (§2 table);
  - flagging an item in a document whose type is **not** allowed (show it, never drop it).
- Read it from the DOC's form / a DOC filter that selects it; it's a list (several types), compare by
  **type code**, mapped through the tenant's labels/custom codes (`orcanos-work-items.md` §3.2).
- ✅ **Read live 2026-11-27** (orca60, DOC 8924 in version 434, `QW_Get_Object_View` type `DOC` + `Ver_Id`):
  ```json
  { "Type": "multiSelect", "Name": "allowed_obj_types", "Title": "Allowed Types", "Section": "148",
    "Text": "Paragraph , Software Requirement", "Code": "|REQ_HD||SRS|" }
  ```
  `Code` = the **original type codes**, each wrapped in pipes (`|A||B|` → split on `|`, drop empties);
  `Text` = the labels joined by `" , "` in the same order. Match on `Name` = `allowed_obj_types` (or the
  title). Also comes back from `QW_Get_Object` as *Allowed Types*.
- ⚠️ **It can be EMPTY** (`Code` / `Text` null) — the same DOC (original 8543) in its older version 331
  had none. Empty = not set: fall back to whatever the feature did before (traceability-matrix: the panel's
  levels that already have items in the document), never "nothing allowed".
- **The DHF document view uses it** (traceability-matrix, 2026-11-27, user: *"I am in document context"*):
  ＋ Child / ＋ Same level / ＋ Add at the end offer **only** the Allowed Types — a paragraph type
  (`REQ_HD` / `PAR` / label *Paragraph*) is created as a **heading** (`QW_Add_Object`, `Insert_to_Pool` N +
  `Parent_ID`, the DOC's `Project_id` + version, never traced); every other allowed type is created at the
  **panel level whose filter holds that type** (the same level the Add used before). An allowed type no
  panel level holds is shown as not addable with the reason. The server refuses any type outside the list
  (400). Code: `dhf_api.allowed_types`, `add_options`, `_add_paragraph`; tests `tests/test_dhf_allowed_types.py`.
  The heading create is not yet run live.
- ⚠️ **Trap — a partial field-name match finds it by accident**: `field_value(data, "Type")` (exact, then
  *substring*) on a DOC's `QW_Get_Object` returns this field's text, because `allowed_obj_types` contains
  "type" — traceability-matrix cached every DOC's type as *"Paragraph , Software Requirement"* and then read
  the DOC's view with that type (empty answer, 2026-11-27). Look a DOC's type up by **exact** name only.
- Not yet used for: place / move targets, flagging an item whose type isn't allowed.

> ⚠️ **Older notes called `REQ_HD` the document root.** Per the product owner the root is the `DOC`
> item and `REQ_HD` is a paragraph. `orcanos-work-items.md` §4.4 was corrected 2026-10-27.

## 3. `Root_Document` — which document is an item in?

Every item, at **every level** of the outline, carries the id of its **DOC** in a filter column:

```json
{ "Type": "text", "Name": "Root_Document", "Title": "Root Document Id",
  "Visible": "Y", "Order": "4", "Section": "" }
```

- Read it from `QW_Get_Filter_Results` — **only if the filter SELECTS the column** (a filter returns
  only its own columns; a missing column is an empty value, not an error — Critical Note #62 in the
  traceability-matrix repo). So: check the column is in the filter's field list first, and if it
  isn't, **tell the user** ("add *Root Document Id* to filter X") — never read every item as
  "not in a document".
- **Empty `Root_Document` on an item = the item is in the POOL** — it exists, but in no document.
  New items created through `QW_Add_Object` without a parent land there (today's default).
- ⚠️ The value is the DOC's **ORIGINAL id** (`Original_id`, stable across versions) — **not** the
  `ID` that `Get_Children` takes. Because of **item branching** a DOC can have a **different `ID` in
  every version**, while an item has one parent document — so `Root_Document` stores the original.
  Keep **both**: group items by the original id; read the outline with the DOC's `ID` **in the
  version** you read it in. Passing the original id to `Get_Children` answers 200 `"Item not found."`
  for a branched DOC.
- **Resolving original → ID (live, orca60, 2026-10-27):** read a saved **DOC filter** with
  `QW_Get_Filter_Results` (`Item_Type` `DOC`, `Version_id` = the version). Every row carries the system
  fields **`ID`** and **`Original_id`** (hidden, always returned), and `Key` reads `DOC-<ID> (<Original>)`.
  E.g. filter 713 *All Design Documents*, version 434: `Original_id` 8467 → `ID` 16278, and
  `Get_Children/16278?Ver_Id=434` returns the outline. Read it once per version → a map.
  - ✗ `QW_Get_Object_View(original, DOC, Ver_Id)` → "The Item could not be found." for a branched DOC
    (works only when ID = original). `QW_Get_Object` returns no ID/version. `Get_Children` on the
    PROJECT times out / hits SQL max recursion.
  - ✗ `GetItemURL(original)` points at the DOC's ORIGINAL version (e.g. 332) — reading the outline there
    gives the OLD document, without the panel's (branched) items.
  - The same applies to paragraphs/items: `Key` `PAR-19831 (8503)` = ID 19831, original 8503.
- Many items → few documents: group by `Root_Document` to get the document list of a trace level.

## 4. Reading a document — `Get_Children` recursively

`GET <base>/api/v2/Json/Get_Children/<ID>?Ver_Id=<version>` (`Ver_Id` required — 404 without it, live 2026-10-27) — direct children only, one call per node, already
enriched (Key, Type, Name, Status, Description HTML, ItemURL). Full contract and traps:
**`orcanos-api/get-children.md`**. The rules that matter here:

1. Start at the DOC's **`ID` in the version** (resolved from `Root_Document`'s original id, §3);
   recurse into **every** child (paragraphs and items — an item can have sub-items). The same
   applies to a `Parent_ID` write at the document's top level.
2. Recurse with the **child's own `Ver_Id`** (it can differ from the parent's), and use the
   server's `ItemURL` for the "open in Orcanos" link — never rebuild it.
3. Carry a `visited` set (cycles / shared nodes) and a depth cap.
4. Display the `Key`; branch logic on `Type` (Key prefix is the custom code — §3.2 of work-items).
5. **Sibling order** is the document order. Keep the order `Get_Children` returns; number
   paragraphs from it (1, 1.1, 1.2 …) the way the Word export does.
6. `Description` is HTML and may hold `<a name="FILTER_587" …>` embedded-filter anchors (a table
   Orcanos renders in place) — show a marker, don't flatten it to prose.
7. Cost: a 300-item document is ~300 calls. Cache per document per build; never walk on every view.

## 4b. Reading a WHOLE document from ONE filter — fast (verified live in part, 2026-11-26)

One `Get_Children` per node is ~1 call per item, too slow for a DHF build (user, 2026-11-26). Instead:
- A **DOC filter run with another `Item_Type`** returns that type's rows (live orca60, filter 713 *All Design
  Documents* in solution version 434: `REQ_HD` → paragraphs, `REQ` → PRs, `SRS` → the related project's SRs; a type
  with no filter in a version answers *No filters found*). Rows carry `ID`, `Original_id`, `IsHead` (pool),
  `User_Prefix` (key), `Obj_name`; a DOC row also has `allowed_obj_types` (`Paragraph , User Requirement`).
- Add **Parent Original Id** + **Root Document Id** to the filter (sort *Treeview order*), read once per
  (version, type), group rows by `Root_Document`, and parent each row on the row whose `Original_id` =
  `Parent_original_id` (the DOC's original id = top level).
- Limit: per-type reads lose the order BETWEEN types under one parent (items vs sub-paragraphs).
- Not yet verified live: the tree built from the two columns (they were not on filter 713 yet).
traceability-matrix `dhf_build.read_outlines` / `tree_from_rows`, Note #118.

## 4c. "Did anything in this document change?" — ONE call on the DOC's History (verified live, 2026-11-27)

**The DOC's own History records every change made to any item under it.** Live orca60, DOC-8924
(`Item_ID=8924`, `Ver_Id=341`), newest first:

```
1278  Item 24598 changed : Add traceability: From TC-27716 to upstream SR-24598   [Traceability]
1275  Item 7596 changed : Child added: SR-27713                                    [Name]
1274  Item SR-27713 Added                                                          [Name]
1273  Item 13040 changed :                                                         [Description, Name]
1271  Item 24786 changed :                                                         [JIRA ID]
```

So to know whether a document's content moved since you last read it, you don't re-read the document:
- `QW_Get_Section_Data?Item_ID=<DOC id in that version>&Item_Type=DOC&Section_Name=History&Ver_Id=<ver>&RecordCount=1`
  → the top row's `Revision` (= the **change #**, a counter that only grows).
- Store it with what you read; next time, same number ⇒ nothing under the document changed ⇒ reuse your copy.
- ~0.8 s per document on orca60; run the documents in parallel.
- Use the DOC's **id in that version** (a branched DOC has one id per version, each with its own history — §3, Note #118).
- Compare the change #, never `TimeDone` (no time zone).
- Take the number BEFORE you read the document, so a change made during your read shows next time.
- ⚠️ Not verified yet: whether **deleting** or **reordering** a child bumps the DOC's change # (adds, field edits,
  description edits and traces do). If you depend on those, keep a full-read fallback.

Used by traceability-matrix DHF smart refresh (`OrcanoClient.get_history_head`, `dhf_build.read_outline_rows`,
`design/docs/DHF.md` §3c). Call details: `orcanos-api/get-section-data/section-history.md` → *A DOCUMENT's history*.

## 4a. Opening a document in Orcanos — the PRODUCT TREE link

A `DOC` (structured document — **not** a `DMS` item) is opened in Orcanos's **product tree**, which
shows the document in its project / folder tree with its outline beside the form:

```
{base}/web/{Ver_id}/tree?ItemId={DOC id}
https://app.orcanos.com/orca60/web/332/tree?ItemId=8467
```

- 📌 Product owner, 2026-11-10. The item URL (`/web/{ver}/QPackItems/view?Item=DOC&ItemId=…`, or
  `GetItemURL` / `Get_Children`'s `ItemURL` `…/items/view…`) opens only the DOC's **item form** — use
  it for paragraphs and items, never for the DOC link.
- Take `Ver_id` and `ItemId` from the DOC's own item URL (same pair), so the rewrite is
  `…/web/{ver}/<anything>/view?…ItemId={id}` → `…/web/{ver}/tree?ItemId={id}`. Used in
  traceability-matrix `dhf_api.doc_tree_url` (DHF document card, document view, branches).
- ⚠️ **A branched DOC: the link, the key and every call use its `ID` IN THAT VERSION, never the original**
  (product owner, 2026-11-27). DOC-8543 of ver 1.0 was branched into 2.0 (version 434) as **8924**: the
  Orcanos listing shows `DOC-8924 (8543)`; `…/web/434/tree?ItemId=8543` is an **Orcanos error**, the right
  link is `…/web/434/tree?ItemId=8924`, and the key to show is **DOC-8924**. The original id is only the
  grouping key (`Root_Document`). Get the version's ID from a DOC filter run in that version (§3 —
  `Original_id` → `ID`; live orca60 filter 713: 8543 → 8924 in 434 and 341).
- ⚠️ **`QW_Get_Object` returns NO `Key` field** (live 2026-11-27, DOC 8924: Name, Status, Category,
  Allowed Types, DMS Revision … but no Key, no ID column) — a key must be built: `<prefix>-<ID in the
  version>`, or read from a filter row's `User_Prefix` / `Key` (`DOC-8924 (8543)` → keep `DOC-8924`).
  Falling back to `DOC-<original>` shows the ver-1 key and a link Orcanos refuses.
  `GetItemURL(8924)` answers with the DOC's FIRST version (`/web/331/…ItemId=8924`) — rewrite the
  version to the one you read (traceability-matrix `dhf_build._doc_in_version`).
- `DMS` items keep the item URL (`/QPackItems/view?Item=DMS…`) — a DMS item is not in the product tree.

## 5. Status — "is this item done?"

An item's `Status` is a label. Whether it counts as done comes from its type's **status system
table** (`orcanos-api/get-item-statuses.md`): **done = `IsActive = 1` AND `IsComplete = 1`** on
that status's row (product-owner rule for document completion). Read the table once per type;
map on `Description` (the label), never on `Code`.

> ⚠️ get-item-statuses.md trap 3 shows a *final* CAPA status with `IsActive: 0, IsComplete: 1`.
> If a type's terminal status is inactive, the AND rule never counts its items as done — check each
> type's table when wiring this and report a type with no `IsActive ∧ IsComplete` row.

## 6. Writing — placing an item in a document

- **Create under a parent:** an item created with a parent paragraph becomes part of the document
  (and inherits its `Root_Document`). The exact `QW_Add_Object` parameter for the parent is
  **not yet confirmed** — find it before building.
- **Move from the pool / between paragraphs:** a re-parent call. **Endpoint not yet confirmed.**
- **Reorder within a paragraph:** sibling order write. **Endpoint not yet confirmed.**

Mark every one of these unverified in code until a live call has succeeded.

## 7. Checklist for a feature that uses documents

- [ ] Does each source filter **select `Root_Document`**? If not, say so to the user.
- [ ] Pool items (empty `Root_Document`) are shown as *pool*, not dropped.
- [ ] DOC root type and paragraph types read from the tenant, not hard-coded.
- [ ] Add / place / move under a DOC offers only the DOC's **Allowed type** list (§2a) — `allowed_obj_types`
      `Code` `|REQ_HD||SRS|`; empty list = not set → fall back, never block.
- [ ] Recursion uses child `Ver_Id`, a `visited` set, and a depth cap.
- [ ] Done = `IsActive ∧ IsComplete` from the status table, per type.
- [ ] Keys link to `ItemURL`; the **DOC** links to the product tree (`/web/{ver}/tree?ItemId=`, §4a).
- [ ] A tree read from a FILTER keeps the filter's row order (sort = **Treeview order** in Orcanos) and accepts either
      parent column: Parent Name or Parent Original Id (`orcanos-api/qw-get-filter-results.md` → *Building a tree from a filter*).

## See also
- `orcanos-work-items.md` — the item catalogue and identifier traps
- `orcanos-api/get-children.md` — the call
- `orcanos-api/get-section-data/section-history.md` — the History call (§4c: a DOC's history = every child change)
- `orcanos-supplier.md` — another parent → child use: Action Items under a SCAR (same open "create under a parent" question, §6)
- `orcanos-api/get-item-statuses.md` — the status flags
- `orcanos-api/qw-get-filter-results.md` — reading `Root_Document` from a filter
- `orcanos-api/my-tasks-and-esign.md` — whose row is it (Assigned to / next signee) and signing a DMS or training task via `/web/async/signdocument` (2026-11-12)

---
**See also:** `Orcanos-infra/orcanos-version-management.md` (Views, branching, item version labels) and `Orcanos-infra/orcanos-database.md` (why `ID` ≠ `Original_id`: `objects` / `objects_ver_view`).
