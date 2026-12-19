# RISALFM STUDIO Stage 5.3 — Native platter transport

## What changed

- Native playback-rate values are now signed. Positive values play forward; negative values play backward, with the same supported speed range (0.25×–4×).
- The native audio callback interpolates samples in the correct direction and stops cleanly at either end of the track.
- The Reverse control now changes direction for tracks loaded through the Tauri/CPAL native audio engine, not only tracks on the browser audio path.
- Platter dragging on native-loaded tracks now seeks the native playhead and applies signed scratch speed. Releasing the platter restores the deck's normal pitch rate and direction.
- Native backspin and brake actions now use the native transport rate rather than only changing the browser audio engine.
- Added a Rust regression test that verifies reverse samples are rendered in descending order, plus signed-rate validation checks.

## Validation

The Windows GitHub Actions workflow is the authoritative build/test environment for this Rust/Tauri project. The local workspace available for this change does not include the Rust toolchain, and the local npm dependency install did not finish, so a local compile/test result is not claimed. The repository workflow must pass formatting, Rust tests, TypeScript validation, frontend build, and Windows installer build before this change is treated as release-ready.

## Existing native audio limitations

This change does not claim to implement pitch-preserving key lock, ASIO/WASAPI device selection, cue/headphone routing, native recording, native VU metering, or the full browser FX catalogue in the native CPAL engine. Those remain separate work items.
