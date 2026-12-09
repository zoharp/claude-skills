---
name: elevenlabs-api
description: ElevenLabs REST API — design a new voice from a text description (Voice Design) and get spoken previews; key, request, response, quirks. Use when writing or debugging code that calls api.elevenlabs.io.
---

# ElevenLabs API

Base `https://api.elevenlabs.io`, header `xi-api-key: <key>`, JSON body.
Key: traceability-matrix `.env.local` → `ELEVENLABS_API_KEY` (also `ELEVENLABS_VOICE_ID`). Never print it.
From the dev PC use certifi's CA bundle (Windows store reports expired certs).

## Voice Design — `POST /v1/text-to-voice/design` (verified live 2026-12-05)

```json
{ "voice_description": "A middle-aged Italian-American man from New York ... raspy, fast, impatient, funny",
  "text": "the sentence(s) the previews speak, ~100–1000 chars",
  "model_id": "eleven_ttv_v3" }
```
Answer 200 (took ~1 min): `{ "previews": [ { "audio_base_64": "<mp3>", "generated_voice_id": "...", "duration_secs": 20.6, ... } ×3 ], "text": "..." }`.
Three different voices per call, each reading `text`. `eleven_ttv_v3` accepted.

Keep a preview as a reusable voice: `POST /v1/text-to-voice` with `voice_name`, `voice_description`, `generated_voice_id`
(docs, not yet run) → `voice_id` for normal text-to-speech.

## Quirks
- Write item keys and abbreviations the way they should be said ("D M S one nine four three five", "S O P") — TTS reads text literally.
- Never describe or clone a real person's voice (ElevenLabs terms + our rule): describe the character, not an actor.
- Artifacts refuse `.mp3` assets — convert to `.webm` (opus) with imageio_ffmpeg's ffmpeg.

First used: Sal the wise-guy Home avatar mockup (traceability-matrix, 2026-12-05).

## Text to speech — `POST /v1/text-to-speech/{voice_id}` (verified live 2026-12-08)
Headers `xi-api-key`, `Content-Type: application/json`, `Accept: audio/mpeg`. Body:
`{"text": "...", "model_id": "eleven_multilingual_v2", "voice_settings": {"stability": 0.5, "similarity_boost": 0.75, "speed": 1.05}, "previous_text": "<line before>"}`
→ the mp3 bytes. `previous_text` keeps the tone even across separately generated lines. Premade voice **Brian** =
`nPczCjzI2devNBz1zQrb` (American, used for Orcanos marketing videos — traceability-matrix skill `marketing-video.md`).

## Music — `POST /v1/music` (not available)
The Orcanos key answers **401 missing `music_generation` permission** (2026-12-08). No music without a key that has it.
