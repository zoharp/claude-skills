---
name: gemini-video
description: Generate video with Google's Gemini API (developer API, generativelanguage.googleapis.com) — Gemini Omni via the Interactions API (text + reference/first/last-frame images -> mp4 with audio). Use when writing or debugging code that makes AI video from a prompt and images (Cinematec-style), or when Veo calls return 404.
---

# Gemini video (Omni, Interactions API)

Verified live on 2026-12-05 with the Gemini key saved in Cinematec (Morning Birds project, `veo/generate_omni.py`).

## Veo is gone for this key
Every `veo-*` model ID (`veo-3.1-generate-preview`, `veo-3.1-fast-generate-preview`, `veo-3.0-*`, `veo-2.0-*`…)
answers `404 ... is not found for API version v1beta, or is not supported for predictLongRunning`, and `ListModels`
shows no Veo at all. **Cinematec's `video.py` Veo engine therefore fails** until it is moved to Omni.
Video models listed now: `gemini-omni-1.2-flash`, `gemini-omni-1.1-flash`, `gemini-omni-flash-preview`.

## Omni needs the Interactions API
`generateContent` on Omni -> `400 This model only supports Interactions API.`

```
POST https://generativelanguage.googleapis.com/v1beta/interactions
x-goog-api-key: <key>
{
  "model": "gemini-omni-1.2-flash",
  "background": true,
  "response_modalities": ["video"],
  "input": [
    {"type": "text", "text": "Reference storyboard: match character, set, style exactly."},
    {"type": "image", "mime_type": "image/png", "data": "<base64>"},
    {"type": "text", "text": "FIRST FRAME of the video - start exactly on this image:"},
    {"type": "image", "mime_type": "image/png", "data": "<base64>"},
    {"type": "text", "text": "LAST FRAME of the video - end exactly on this image:"},
    {"type": "image", "mime_type": "image/png", "data": "<base64>"},
    {"type": "text", "text": "<the shot prompt, with timings>"}
  ]
}
```
-> `{"id": "v1_...", "status": "in_progress"}`. Poll `GET /v1beta/interactions/<id>` until `status` is `completed`
(also seen: `failed`, `cancelled`, `incomplete`). Took ~1-3 min for 8 s.

**The video is NOT in `outputs`**: it is in `steps[]` -> the step with `"type": "model_output"` ->
`content[]` item `{"mime_type": "video/mp4", "data": "<base64>"}`. (Other steps: `user_input` echo, `thought` with a
signature.) Base64-decode `data` to get the mp4.

## What came back
- 1280x720, 24 fps, exactly 8.0 s when the prompt asked for "8 seconds" — no duration parameter was needed.
- Has an AAC audio track (prompted sounds: door creak, footsteps, chirp).
- Honoured the first frame, the last frame, hard cuts written in the prompt, and the reference art style.
- Usage reported: ~3.8k input tokens (images 3.3k), ~46k video output tokens. Price per second not verified.

## Fields learned by probing (invalid bodies -> validation errors, no generation, no cost)
- Top level accepts `model`, `input`, `background` (bool), `response_modalities` (`text|image|audio|video|document`),
  `generation_config`. `generation_config.video_config` exists but none of the guessed names were accepted
  (`duration_seconds`, `aspect_ratio`, `resolution`, `durationSeconds`, `fps`, `seed`, `negative_prompt`, ...): put
  duration / aspect in the prompt.
- Input part types include `text`, `image`, `video`, `audio`, `document`. Image part fields: `data`, `mime_type`, `uri`.
- `resolution` on an image part is rejected for Omni: `Media resolution is not supported for model 'gemini-omni-1.2-flash'`.
- Docs page `ai.google.dev/gemini-api/docs/video` redirects to `aistudio.google.com/docs/video` (not read here).

## Getting the key (Cinematec)
```python
sys.path.insert(0, r"C:\AI Projects\Cinematec\cinematec-app"); import storage
key = storage.load_api_key("gemini")   # DPAPI-encrypted, this Windows user only
```

See also: `shot-prompt` (writing the shot prompts), Cinematec `docs/ai-video-pipeline.md`.
