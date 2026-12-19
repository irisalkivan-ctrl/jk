# RISALFM STUDIO — Main DJ Workspace Prototype

This folder contains the first standalone UI prototype for the main DJ workspace.

## Included
- Two-deck visual layout
- Waveform preview bars (decorative only)
- Jogwheel placeholders
- Transport button state demo (no audio playback)
- Mixer and crossfader sliders
- Searchable sample track browser

## Important limitations
This is a browser-based prototype, not the complete RISALFM STUDIO desktop application. It is not connected to the existing Tauri/Rust audio engine. Play, Cue, EQ knobs, jogwheels, audio routing, recording and broadcasting are not implemented as real audio functions yet.

## Run
Open `index.html` in a modern browser.

## Next integration step
Merge the UI into the existing app frontend only after inspecting the project archive and its current frontend/audio-engine interfaces. Do not replace the existing Rust/Tauri project with this prototype.