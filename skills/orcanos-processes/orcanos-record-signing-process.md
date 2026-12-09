---
name: orcanos-record-signing-process
description: How a work item (record) other than a DMS item is e-signed in Orcanos — a status transition marked as needing a signature, Start Routing (Routing State → In Work), signing moves the Status on and sets Routing State Approved; how it differs from DMS signing, and when an app shows Start routing vs E-sign.
---

# Signing a record (any work item except a DMS item)

From the product owner (2026-12-01). The API calls are in
[`orcanos-api/esign-routing.md`](../orcanos-api/esign-routing.md). **Not yet seen live end to end.**

## 1. Two kinds of signing

| | DMS item | Any other work item (Asset, Supplier, Calibration, CAPA, …) |
|---|---|---|
| Status flow | none for the e-sign | the type's **status flow** ([orcanos-workflow-chart](../orcanos-workflow-chart/SKILL.md)) |
| Where the signature is set up | the DMS routing | **on a transition**: e.g. *Review → Reviewed* needs a signature (`process_name` / `Process_ID` on that edge) |
| State the app reads | **Routing State** only ([document control](orcanos-document-control-process.md)) | **Status + Routing State, both** |

A record carries the **same routing** as a DMS item: a Routing State with the same values
(Draft · In Work · Approved · Cancel · Reject …), the same next-signee list, the same e-sign page.

## 2. How a signed transition runs

1. The item is in a status whose next transition needs a signature (e.g. *Review*, next *Reviewed*).
   The user **cannot just change the status** to *Reviewed*.
2. The user does **Start Routing** (`ESIGN_Start_Routing`) → **Routing State = In Work**; the process's
   signers become the **next assignee** list.
3. Each signer signs on the Orcanos e-sign page. When the last one signs:
   **Status moves to the transition's target automatically** (*Reviewed*) and **Routing State = Approved**.

4. If a signer **rejects**: the **Status stays as it is** and **Routing State = Reject** (product owner,
   2026-12-01). The user can Start routing again from there.

So "Approved" on a record means *the last routing finished*, not *the record is approved*. The Status says
where the record stands.

## 3. What an app shows (rule for the Compliance Suite)

For every work item **except DMS items**, when the item's **current status has an outgoing transition that
needs a signature**:

| Routing State | User | Show |
|---|---|---|
| **In Work** | is in the next-assignee list (signer or alternate) | **✍ E-sign** (opens the e-sign page in a pop-up, then re-read the item) |
| **In Work** | not in the list | nothing to do (optionally *Waiting for <signer>*) |
| **anything but In Work** (Draft, Cancel, Approved, Reject) | has the permission to start routing (`X` letter) | **Start routing** → `ESIGN_Start_Routing`, then re-read: Routing State must be In Work |

Reads needed per item: Status, Routing State, Next assignee (filter columns `DMS_Routing_State` /
*Routing State* and `Next_signee` / *Next Assignee Details*; the form's `Dms_routing_state`), and the type's
workflow chart (cached) for the transition's `Process_ID`.

Never write the status of a signed transition with `QW_Update_Object`: that API ignores the flow and would
skip the signature ([orcanos-workflow-chart](../orcanos-workflow-chart/SKILL.md) → *Changing status*).

**Decided (product owner, 2026-12-01):**
- Start routing shows whenever the Routing State is **not In Work**, Approved and Reject included: after one
  signed step the routing stays *Approved*, and the next signed transition (e.g. *Reviewed → Approved*) is
  started again from there.
- A status never has more than one outgoing transition that needs a signature, so there is nothing to choose.
- Start routing is gated by the **`X`** letter (*Start Routing*) on the item type, as for DMS (believed; check live).
- Start routing sends the transition's **`Process_ID`** from the workflow chart: Orcanos refuses without it (*Process_Id is mandatory.*, live 2026-12-01 — the "default process, no id" idea did not hold).

**Seen live (orca60, 2026-12-01, ASSET-27750):** Start routing with `Process_Id` 38 → In Work; signed → Status *Repair → Active*, routing
*Approved*. Orcanos moves the Status **a moment after** the signature: a read within ~1 s still shows the old status, so never cache
the first read after signing. While In Work, nothing on the item may change (product owner): no field write, no status, no delete.
After Approve the e-sign window stays on the item: the opener closes it once a poll says signed.

## 4. Open questions (check live)

- Does the Status move only when the **last** signer signs?
- `Next_signee` must be **selected by the filter**, or every row reads "nobody due".

## See also
- **⚠️ Before writing — [`../Orcanos-infra/orcanos-change-rules.md`](../Orcanos-infra/orcanos-change-rules.md)**: every add / edit / delete checks ALL the rules (letter, readable, In Work, Approved, frozen incl. status, container) — never just one or two.

- [orcanos-api/esign-routing.md](../orcanos-api/esign-routing.md) · [orcanos-api/my-tasks-and-esign.md](../orcanos-api/my-tasks-and-esign.md)
- [orcanos-document-control-process.md](orcanos-document-control-process.md): DMS routing states
