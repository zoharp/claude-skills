# Create / Delete a Tag (Baseline) — Create_Tag_Web, Delete_Tag_Web

A **tag** is Orcanos's **baseline**: a named, frozen snapshot of an item at a moment (the same thing Orcanos
takes when an item is signed — see [get-section-data/section-history.md](get-section-data/section-history.md),
where tags show up on the item's History and open as frozen HTML via `generatehtmlpage?…&ChangeNumber=`).
Tagging a **DOC** snapshots the document — use it to mark "this is what was reviewed / released".

> Source: the orca60 swagger (`/orca60/api/swagger/docs/v2`, tag group **Tags & Baselines**, read 2026-12-04) +
> help articles https://help.orcanos.com/knowledgebase/create_tag_web-rest-api/ and
> `…/delete_tag_web-rest-api/`. ⚠️ **Not yet verified live.** Unknown until the first call: whether the tag on a
> DOC also tags the items under it, where it shows in the Orcanos UI besides History, whether a name with spaces
> is accepted, and the exact refusal text for a duplicate name / missing permission.
> There is **no list-tags or read-tag endpoint** in that group — remember the name you created.

## Create_Tag_Web

```
POST <base>/api/v2/Json/Create_Tag_Web
Content-Type: application/json
Authorization: Basic <base64(username:password)>   (or the launch-signed header)
```

`<base>` includes the tenant, e.g. `https://app.orcanos.com/orca60`.

```json
{ "Item_ID": 4099, "Version": 16, "Tag_Name": "Release_Candidate_1" }
```

| Field | Type | Notes |
|---|---|---|
| `Item_ID` | int > 0 | The item's id **in that version** (a branched DOC has a different id per version — use the id in `Version`, never the original id) |
| `Version` | int > 0 | The project **version ID** (`Ver_id`), not the version name. Must belong to the item's project, be **active** and **not locked** |
| `Tag_Name` | string | ≤ **100** characters, must **not exist yet** (names look global — `Delete_Tag_Web` finds a tag by name alone). Add a date/time or round number to keep it unique |

Response (success): `{ "IsSuccess": true, "Data": "OK", "Message": "", "HttpCode": 200 }`.
Refusal: still **HTTP 200**; `IsSuccess: false`, `HttpCode: 500`, `Data` = the XMLError, `Message` = ErrorInfo.
Always read `IsSuccess` / `HttpCode` in the body, never the HTTP status.

**Rules Orcanos enforces** (web rules):
- the user can **view** the item and has the **Create Tag** permission (`mnuRightClickCreateTag`, the right-click
  *Create Tag* menu) in the item's project — **not** a QW_Login type letter, so it can't be checked before the
  call: call it and show `Message` on refusal;
- the item is not deleted and **not frozen**;
- side effect: the item's **Updated Date / Updated By are set** — a tag counts as a change (it will bump
  "changed since" watermarks and a DOC's History head).

## Delete_Tag_Web

```
POST <base>/api/v2/Json/Delete_Tag_Web
{ "TagName": "Release_Candidate_1" }
```

Success: `{ "IsSuccess": true, "Data": "<name> has been deleted successfully", "Message": "…", "HttpCode": 200 }`.
Needs Create Tag permission in **at least one** project. **Permanent.** Errors (e.g. from `SP_ESIGN_DELETE_TAG`
when a tag can't be deleted) come back as above. Not used by any app yet.

## Example (Python, httpx)

```python
async def create_tag(base, auth, item_id, ver_id, name):
    async with httpx.AsyncClient(timeout=30) as c:
        r = await c.post(f"{base}/api/v2/Json/Create_Tag_Web",
                         headers={"Authorization": auth, "Content-Type": "application/json"},
                         json={"Item_ID": int(item_id), "Version": int(ver_id), "Tag_Name": name[:100]})
    d = r.json()
    if not d.get("IsSuccess"):
        raise RuntimeError(d.get("Message") or "Create_Tag_Web failed")
```

## Used by

traceability-matrix — **DHF document review** (2026-12-04): starting a review of a DHF document (and every new
round) tags the DOC, `Tag_Name` = `DOC-8924_Review_R1_20261204-153000_<review name>`. **Since 2026-12-06 the tag runs in
the background** (FastAPI `BackgroundTasks`, after the answer — the user doesn't wait): the round records pending → ok /
failed + Orcanos's reason, a failed tag is retried with the SAME name (an *already exists* answer = created, in case
the first answer was lost). Client `OrcanoClient.create_tag()`, module `src/backend/dhf_review.py` (`tag_round`).

See also: [qw-get-object-view.md](qw-get-object-view.md) (Freeze flags), [esign-routing.md](esign-routing.md)
(signing also creates a tag), [get-section-data/section-history.md](get-section-data/section-history.md).
