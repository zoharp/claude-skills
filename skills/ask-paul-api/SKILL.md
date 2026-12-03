---
name: ask-paul-api
description: Ask Paul (Orcanos QMS) backend API as called by other Orcanos apps — server-to-server SSO sign-in and document search by meaning. Use when writing or debugging code that calls Ask Paul's backend.
---
# Ask Paul API (server-to-server)

Base = Ask Paul's BACKEND address (`ASK_PAUL_API_URL` in the Compliance Suite), not its web page (`ASK_PAUL_APP_URL`).

1. **Sign in**: `POST /auth/sso/consume` `{token}` — token = AES-256-GCM under `ASK_PAUL_SSO_SECRET`, 60 s (Suite
   `auth.mint_ask_paul_token`). Runs a real QW_Login (slow: cache the result). Answer: `{session_token, account_name, user}`.
   403 = not invited to the account; 401 = bad token / password.
2. Every other call: `Authorization: Bearer <session_token>` **and** `X-Account: <account_name>`.
3. **Search by meaning**: `POST /search/documents` `{query, limit ≤ 50}` (since 2026-12-01) → `{query, repositories, results[{item_key,
   doc_title, doc_name, item_type, revision, routing_state, orcanos_item_id, ver_id, excerpt, similarity}]}`. Searches every repository
   the person may read; one embedding, no LLM. `repositories: 0` = none readable. 403 = not a member, 429 = credit limit.
   Rights are per repository, not per Orcanos item.

Verified: unit tests on fakes only (both repos). **Not called live yet.**
