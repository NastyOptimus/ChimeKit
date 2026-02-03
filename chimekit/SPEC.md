# ChimeKit – Product Spec (v0)

## Product vibe
- Tesla-minimal UI (quiet typography, big affordances, very few knobs)
- “Clean AI feel” = helpful defaults + one-tap fixes, not chatbots everywhere

## Primary user journey (60–90s)
1. Import a sound
2. Choose mode: Lock sound / Boombox horn
3. Trim (default keeps it short; horn mode emphasizes first 5 seconds)
4. Clean-up: normalize volume + optional fade-in/out + loudness preset
5. Name + validate (Tesla-safe characters)
6. Export (WAV/MP3) via Files / share sheet
7. USB guide: create `Boombox/` folder at drive root, first 5 alphabetically

## MVP features
### Import
- `UIDocumentPickerViewController` for audio files
- Accept common formats (m4a, wav, mp3, aac) → convert on export

### Editor
- Waveform-ish lightweight view (MVP can be scrub + start/end handles)
- Presets:
  - “Short & clean” (1.0–2.0s)
  - “Horn preview safe” (≤5.0s)
- Audio pipeline (offline):
  - trim
  - normalize to a target LUFS-ish proxy (RMS target) and ceiling limiter (simple)
  - loudness preset gain: Loud / Louder / Loudest
  - fade-in/out (10–40ms)

### Tesla compatibility assistant
- Filename validator (allowed: a–z A–Z 0–9 . - _)
- “Top 5” helper:
  - user selects up to 5 exports; app suggests prefixing `01_` … `05_` so alphabetical ordering is deterministic
- In-car instructions & port reminder (front vs glovebox)

### Export
- WAV export: PCM 16-bit, 44.1kHz (safe default)
- MP3 export: 192kbps CBR (if available; otherwise only WAV in MVP)
- Output path: user picks location in Files (including USB drive)

## Non-goals (for MVP)
- Directly mounting/formatting USB drives (iOS limitation)
- Accounts/cloud
- Social sharing

## Copy / microcopy
- “Tesla shows the first five sounds alphabetically.”
- “Create a folder named `Boombox` at the root of your USB drive.”
- “Lock Sound: Toybox → Boombox → Lock Sound.”

## App name
Working name: **ChimeKit**.
