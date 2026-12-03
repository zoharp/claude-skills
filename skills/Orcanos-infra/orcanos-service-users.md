---
name: orcanos-service-users
description: Orcanos service accounts (api.user) are real Orcanos users but not people — never offer them in a person picker, people list, directory or training audience.
revision: 1.0.0
---

# Service accounts are users, not people

**Source:** product owner, 2026-12-01 ("dont show api.user anywhere"), after `api.user` showed in an
Asset Management work-order owner list on orca60.

## The fact
An Orcanos tenant has accounts that integrations and scripts sign in with, e.g. **`api.user`**. To
Orcanos they are ordinary users, so they come back in:
- every user-list field of an item form (`QW_Get_Item_Add_Edit` → `field[].val[]`, e.g. *Assigned To*);
- `QW_Login` sign-ins (an integration signing in creates our own user row);
- user profile filters (Training audience).

Nothing in the API marks them as service accounts. Only the name tells.

## Rule for code
- **Never offer one as a person**: owner, assignee, reviewer, signer pickers, people lists, directories,
  chat, permissions lists, training audiences.
- Match the name **exactly**, ignoring letter case and surrounding spaces. Never by resemblance:
  `api.users` is a real person.
- Filter at the **source** of each list, not in each screen. Keep a value already stored on an item: it
  is shown, just not offered.
- It is a different case from Orcanos's pseudo user *Not Assigned* / *Not Set*, which is the EMPTY value
  of a user list (see `orcanos-not-set.md`). Both are dropped from lists, for different reasons.

## How traceability-matrix does it
`src/backend/hidden_users.py` → `is_hidden_user(name)`: `api.user` + env `HIDDEN_USERS`
(comma-separated). It is applied in `review_files.item_form` (every form's options), `asset_tickets.user_options`,
`db.list_users` and `training_engine.is_placeholder_user`. Tests `tests/test_hidden_users.py`, validation
URS-807 / SRS-807.1 / VER-807.1 / VT-807.

## Unknown
- Whether other tenants name their service account differently. Add the name to `HIDDEN_USERS`.

## See also
`orcanos-not-set.md` · `orcanos-api/qw-login.md`
