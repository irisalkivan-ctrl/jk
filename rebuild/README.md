# RISALFM STUDIO — Clean rebuild

This folder is a new desktop application, separate from the earlier prototype and Stage 5 source archive.

## Stack
- React + TypeScript + Vite
- Tauri 2 desktop shell
- Web Audio API for local playback and DSP

## Implemented in this first playable foundation
- Four independent local audio deck slots (A–D).
- Import local audio files and search the imported track list.
- Per-deck playback, seeking and waveform peak preview generated from decoded audio.
- Jog platter drag-to-seek with temporary playback-rate change.
- Per-deck pitch-rate control (speed changes; this is not pitch-preserving time stretch).
- Per-deck 3-band EQ, low-pass filter, echo send and level.
- Cue-point set/return and manual loop-in/loop-out controls.
- Master level and four-deck crossfader routing.
- Recording of the actual master output mix to a downloadable WebM audio file.
- Windows installer workflow (MSI and NSIS EXE).

## Not implemented / not certified yet
- ASIO/WASAPI low-latency device engine and device selection.
- Separate headphone/cue/PFL bus and pre-listening.
- MIDI/HID controller mapping and hardware jog integration.
- Beat-grid/BPM analysis, beat sync, beat jump and quantized loops.
- Pitch-preserving time stretch, reverse playback and production-grade scratch.
- Hot-cue banks, sampler engine, stems separation and advanced multi-effect rack.
- Live broadcasting/streaming.
- User settings pages and persistent library database.
- Physical Windows hardware compatibility testing and performance tuning.

Unavailable actions remain disabled rather than being presented as working. This Web Audio foundation is not yet a full VirtualDJ-equivalent professional DJ engine.

## Build
From this directory run `npm install`, `npm run typecheck`, `npm run build`, and `npm run desktop:build`. The GitHub Actions workflow `.github/workflows/risalfm-studio-rebuild.yml` builds Windows installers and uploads them as an artifact after a successful build.
