# ChimeKit

A Tesla-minimal, clean-AI-feel iOS app for creating and exporting Tesla-compatible Boombox / Lock Sound files.

## What it does (MVP)
- Import audio (Files / share sheet)
- Trim to a short clip (with a **5s** preset)
- Export as **.wav** or **.mp3**
- Validate Tesla-safe filenames
- Export with the correct folder structure guidance: root `Boombox/` folder, first 5 alphabetically

## Tesla manual references
- Prepare USB for Boombox (formats, folder name, file types, first five alphabetically):
  https://www.tesla.com/ownersmanual/modely/en_us/GUID-79A49D40-A028-435B-A7F6-8E48846AB9E9.html
- Where to set Lock Sound in-car (Toybox → Boombox → Lock Sound):
  https://www.tesla.com/ownersmanual/model3/en_us/GUID-7A32EC01-A17E-42CC-A15B-2E0A39FD07AB.html

## Build approach
SwiftUI + AVFoundation. Offline-first.
