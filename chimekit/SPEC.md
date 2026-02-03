# ChimeKit – Product Spec (v0)

## Product vibe
- **SpaceX web aesthetic** (dark, high-contrast, clean grids, subtle glow/gradient accents, crisp typography)
- **Tesla-minimal interaction** (big affordances, very few knobs)
- “Clean AI feel” = helpful defaults + one-tap fixes, not chatbots everywhere
- Child-simple: every screen answers “what do I do next?” with one primary action

## Primary user journey (child-simple)
1. Tap **Import**
2. Tap **Lock** or **Horn**
3. Tap **Trim** (or accept the automatic trim)
4. Tap **Loud / Louder / Loudest**
5. Tap **Fix Name** (auto-renames to Tesla-safe + prefixes for ordering)
6. Tap **Export to USB** (Files picker)
7. Done: shows the exact in-car clicks

Target time: ~30–60s for a typical lock chime.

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

### Tesla compatibility assistant (streamlined)
- Filename validator (allowed: a–z A–Z 0–9 . - _)
- **One-tap “Fix name”**
  - removes unsupported characters
  - converts spaces → `_`
  - optional auto-prefix `01_` … `05_` so alphabetical ordering is deterministic
- **USB wizard (kid-proof)**
  - user picks a destination folder in Files
  - app instructs: create/select `Boombox/` at USB root
  - app warns if user selects a Dashcam folder (Tesla says Boombox drive can’t be shared)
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
