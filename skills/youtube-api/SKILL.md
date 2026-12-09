---
name: youtube-api
description: YouTube Data API v3 as used by the Orcanos marketing-video pipeline — OAuth (installed app, loopback), resumable video upload, privacy change, thumbnail, captions, playlists; quotas and the unaudited-project "private only" trap. Use when writing or debugging code that uploads to or edits videos on the Orcanos YouTube channel.
---

# YouTube Data API v3 (Orcanos video pipeline)

Code: `traceability-matrix/tools/videos/youtube.py` (stdlib urllib only), CLI `tools/videos/publish.py`,
index `marketing/videos/videos.json`. **Status (2026-12-08): written from the docs, never run live** — no
OAuth client yet. Update this file with what the first live upload shows.

## Credentials (never in git, never printed)
- Google Cloud project → enable **YouTube Data API v3** → OAuth consent screen (External; add the channel
  owner as test user while in Testing) → Credentials → **OAuth client ID, type Desktop app** → download JSON.
- `python tools/videos/publish.py auth --client-secret <file>` → stores `YOUTUBE_CLIENT_ID`,
  `YOUTUBE_CLIENT_SECRET`, `YOUTUBE_REFRESH_TOKEN` in the repo's `.env.local`.
- Sign in as the **channel** (brand account) — Google asks which channel; the personal one is the wrong one. The channel's handle is `snippet.customUrl` (lower-case, e.g. `@orcanosmedical`); `publish.py` checks it before every upload, since a sign-in on the personal channel happened twice (2026-12-08).
- Consent screen in *Testing* mode: refresh tokens expire after **7 days** → publish the consent screen
  (In production; no verification needed for own use, a warning screen is shown) for a lasting token.

## Calls
| What | Call | Notes |
|---|---|---|
| Token | `POST https://oauth2.googleapis.com/token` grant `refresh_token` | form-encoded |
| Auth | `https://accounts.google.com/o/oauth2/v2/auth` `access_type=offline&prompt=consent`, redirect `http://127.0.0.1:<port>/` | loopback; scopes `youtube.upload` + `youtube.force-ssl` (captions, playlists, privacy) |
| Channel | `GET /youtube/v3/channels?part=snippet,status&mine=true` | check the right channel |
| Upload | `POST /upload/youtube/v3/videos?uploadType=resumable&part=snippet,status` JSON {snippet,status}, headers `X-Upload-Content-Type`, `X-Upload-Content-Length` → `Location`; then `PUT` chunks with `Content-Range: bytes a-b/size` | **308** = chunk taken (read `Range`), 200/201 = done with the video resource. Chunks multiple of 256 KiB |
| Read | `GET /youtube/v3/videos?part=status,contentDetails,snippet&id=a,b` | `status.privacyStatus`, `contentDetails.duration` (ISO 8601) |
| Privacy | `PUT /youtube/v3/videos?part=status` {id, status:{…}} | **replaces the whole status part** — read it first and send embeddable/license/publicStatsViewable back, plus `selfDeclaredMadeForKids` |
| Thumbnail | `POST /upload/youtube/v3/thumbnails/set?videoId=…&uploadType=media` body = JPEG ≤ 2 MB | needs a **verified channel** (phone verification) else 403 |
| Captions | `POST /upload/youtube/v3/captions?part=snippet&uploadType=multipart` multipart/related: JSON {videoId, language, name} + SRT | scope `youtube.force-ssl` |
| Playlist | `GET /playlists?mine=true`, `POST /playlists?part=snippet,status`, `POST /playlistItems?part=snippet`, `DELETE /playlistItems?id=` | |

## Traps
- **Unaudited API project ⇒ every upload is locked PRIVATE** (projects created after 2020-07-28), whatever
  `privacyStatus` says, until Google's API audit form is approved. The pipeline reads the privacy back,
  warns, and shows no button until it is public/unlisted (switch it in YouTube Studio; next deploy picks it up).
- **A video file can't be replaced.** A new version = a new upload (new id). Orcanos rule (user, 2026-12-08):
  old one → **unlisted** + removed from the playlist; buttons move to the new id.
- **Quota**: 10,000 units/day by default; an upload costs ~1,600, captions insert 400, thumbnails 50,
  reads 1. ≈ 5 uploads a day.
- Title ≤ 100 chars, description ≤ 5,000 bytes, no `<` `>` in either; tags total ≤ 500 chars.
- Chapters (description timestamps) need: first at `0:00`, ≥ 3, each ≥ 10 s.
- Embeds: use `https://www.youtube-nocookie.com/embed/<id>` (privacy-enhanced; no cookies until play).
