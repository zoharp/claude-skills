# GetStepList — read a test case's steps

Reads the Steps tab of a test case (or any item / defect whose type shows a Steps tab), with paging.
✅ **Verified live on orca60, 2026-12-06** (TC-21605, TC-19728; 34 test cases of a DHF in 13 s at 6 in parallel).

```
GET {base}/api/v2/Json/GetStepList?ItemId=21605&ItemType=Test%20Case&PageNo=1&PageSize=100
Authorization: Basic …   (or the app's signed header)
```

| Param | Required | Notes |
|---|---|---|
| `ItemId` | yes | The item's ID **in its version** (a branched test has another ID per version) |
| `ItemType` | yes | The type **LABEL** — `Test Case`. ⚠️ The code `T_CASE` answers **400** *Enter a valid ItemId/ItemType.* |
| `PageNo` | no | 1–100, default 1 |
| `PageSize` | no | 1–100, default 10. ⚠️ `200` answers **400** *PageSize must be an integer between 1 and 100.* |

## Response — NOT wrapped in ResultClass

```json
{"TotalRecords": 2, "CurrentPage": 1, "PageSize": 100,
 "Steps": [{"StepId": 8755, "StepNo": 1, "StepDescription": "<p>Open the browser</p>\n",
            "ExpectedResult": "<p>Browser shows welcome message</p>\n", "UpperLimit": "", "LowerLimit": ""}]}
```

- `TotalRecords` = all steps of the item; `Steps` = this page only → page until you have `TotalRecords`.
- Step text is **HTML** (old items: upper-case `<P>`, `<FONT …>`, `&nbsp;`) — sanitize before showing / printing.
- `UpperLimit` / `LowerLimit`: live they come back `""` when unset (Swagger says `null`) — treat both as empty.
- ⚠️ **An unknown item is HTTP 200** with `{"IsSuccess": false, "Message": "Item 99999999 does not exist.", "HttpCode": 500}`
  — check that `Steps` is present; never read a missing list as "no steps".
- Other 400s (Swagger): *ItemId must be an integer.*, *The work item is not active.*, *You do not have access to this item.*

## Permissions
View access to the item; the Steps tab must be shown for its item type.

## Used in
- traceability-matrix `orcanos_client.get_step_list` → `dhf_build.read_test_steps`: the DHF build puts every test
  case's steps on its document-outline node; the document view and the formal DHF PDF print them (2026-12-06).
  Full build reads all; smart refresh reuses the last build's; *Reload outline* reads that document's again.

- traceability-matrix `dhf_steps.write_steps` (DHF Edit form, 2026-12-06): GetStepList FIRST (unreadable = write
  nothing), `UpdateStep` only the steps whose words changed, `QW_Add_Step` to append, `DeleteStep` from the last one
  down, then GetStepList again to read back. Not yet run live from the DHF.

## See also
- [Main Skill](SKILL.md) — Base URL, auth
- [QW_Add_Step](qw-add-step.md) — write steps (`AddStep` / `UpdateStep` / `DeleteStep`)
- [Test execution](test-execution.md) — a run's per-step results (the execution XML also carries the steps)
