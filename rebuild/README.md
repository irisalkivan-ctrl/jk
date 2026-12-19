# RISALFM STUDIO — clean rebuild

A fresh Windows-first DJ desktop application. This project is intentionally isolated in `rebuild/`; the previous application remains untouched.

## Product direction
- Product: RISALFM STUDIO
- Tagline: YOUR MUSIC. YOUR MIX. YOUR STUDIO.
- Visual direction: compact, dark graphite VirtualDJ-inspired workspace; blue/cyan left deck, red right deck, large platters, stacked colored waveforms, central mixer and integrated music browser.
- Four-deck architecture with two primary deck surfaces initially visible.
- Real audio behaviour only: loaded tracks must play through the application audio graph; mixer/EQ/filter controls must affect the output. Hardware routing, MIDI, cue/PFL, recording and advanced effects remain explicitly unavailable until implemented and tested.

## Development
```sh
npm install
npm run dev
npm run build
npm run desktop:dev
npm run desktop:build
```

This is a new application, not a patch to the previous source archive. The first milestone establishes the desktop shell and the new interface/audio architecture. Feature claims will be added only after implementation and tests.
