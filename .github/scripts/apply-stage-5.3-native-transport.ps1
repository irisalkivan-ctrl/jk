$ErrorActionPreference = 'Stop'
$projectRoot = $env:PROJECT_DIR
if (-not $projectRoot) { throw 'PROJECT_DIR must point to the extracted project directory.' }

$appPath = Join-Path $projectRoot 'src/App.tsx'
$rustPath = Join-Path $projectRoot 'src-tauri/src/audio_engine.rs'
if (-not (Test-Path $appPath)) { throw "App source not found: $appPath" }
if (-not (Test-Path $rustPath)) { throw "Native audio source not found: $rustPath" }

$lf = [string][char]10
$crlf = [string][char]13 + $lf

function Replace-Exact([string]$Text, [string]$Old, [string]$New, [string]$Label, [int]$Expected = 1) {
  $Old = $Old.Replace($crlf, $lf).TrimEnd([char]13, [char]10)
  $New = $New.Replace($crlf, $lf).TrimEnd([char]13, [char]10)
  $count = [regex]::Matches($Text, [regex]::Escape($Old)).Count
  if ($count -eq 0) {
    if ($Text.Contains($New)) { return $Text }
    throw "Stage 5.3 patch could not find expected source for: $Label"
  }
  if ($count -ne $Expected) {
    throw "Stage 5.3 patch expected $Expected occurrence(s) for '$Label', found $count."
  }
  return $Text.Replace($Old, $New)
}

$app = [System.IO.File]::ReadAllText($appPath).Replace($crlf, $lf)
$app = Replace-Exact $app 'await nativeAudioBridge.setPlaybackRate(NATIVE_DECK_INDEX[deckId], rate);' @'
await nativeAudioBridge.setPlaybackRate(
              NATIVE_DECK_INDEX[deckId], deck.reverse ? -rate : rate
            );
'@ 'native play reverse rate'
$app = Replace-Exact $app 'void nativeAudioBridge.setPlaybackRate(NATIVE_DECK_INDEX[deckId], ratio).catch((error) => {' @'
void nativeAudioBridge.setPlaybackRate(
          NATIVE_DECK_INDEX[deckId], targetDeck.reverse ? -ratio : ratio
        ).catch((error) => {
'@ 'native sync reverse rate'
$app = Replace-Exact $app 'void nativeAudioBridge.setPlaybackRate(NATIVE_DECK_INDEX[deckId], rate).catch((error) => {' @'
void nativeAudioBridge.setPlaybackRate(
          NATIVE_DECK_INDEX[deckId], deck.reverse ? -rate : rate
        ).catch((error) => {
'@ 'native pitch and bend reverse rate' 2

$app = Replace-Exact $app @'
      if (!deck.trackId) return;
      if (velocityMult === null) {
        djAudioEngine.setScratchMultiplier(deckId, 1);
        return;
      }
      const nextPos = Math.max(0, Math.min(deck.duration, deck.position + deltaSeconds));
      djAudioEngine.setScratchMultiplier(deckId, velocityMult);
'@ @'
      if (!deck.trackId) return;
      const isNativeDeck = nativeDeckTrackIdsRef.current[deckId] === deck.trackId;
      if (velocityMult === null) {
        djAudioEngine.setScratchMultiplier(deckId, 1);
        if (isNativeDeck) {
          const baseRate = 1 + (deck.pitchPercent + deck.pitchBendOffset * 100) / 100;
          void nativeAudioBridge.setPlaybackRate(
            NATIVE_DECK_INDEX[deckId], deck.reverse ? -baseRate : baseRate
          ).catch((error) => {
            console.error('Native platter scratch release failed:', error);
          });
        }
        return;
      }
      const nextPos = Math.max(0, Math.min(deck.duration, deck.position + deltaSeconds));
      if (isNativeDeck) {
        const baseRate = 1 + (deck.pitchPercent + deck.pitchBendOffset * 100) / 100;
        const direction = deltaSeconds < 0 ? -1 : 1;
        const scratchRate = direction * Math.max(0.25, Math.min(4, baseRate * velocityMult));
        void nativeAudioBridge.seek(NATIVE_DECK_INDEX[deckId], nextPos).then(() =>
          nativeAudioBridge.setPlaybackRate(NATIVE_DECK_INDEX[deckId], scratchRate)
        ).catch((error) => {
          console.error('Native platter scratch update failed:', error);
        });
      } else {
        djAudioEngine.setScratchMultiplier(deckId, velocityMult);
      }
'@ 'native platter scratch transport'

$app = Replace-Exact $app @'
      if (patch.reverse !== undefined && patch.reverse !== cur.reverse && cur.isPlaying && cur.trackId) {
        const loaded = audioBufferCacheRef.current.get(cur.trackId);
        const rate = 1 + cur.pitchPercent / 100;
        djAudioEngine.startDeckPlayback(deckId, cur.position, rate, patch.reverse, !!loaded?.stems);
      }
      return { ...prev, [deckId]: next };
    });
  }, []);
'@ @'
      if (patch.reverse !== undefined && patch.reverse !== cur.reverse && cur.isPlaying && cur.trackId) {
        const rate = 1 + (cur.pitchPercent + cur.pitchBendOffset * 100) / 100;
        if (nativeDeckTrackIdsRef.current[deckId] === cur.trackId) {
          void nativeAudioBridge.setPlaybackRate(
            NATIVE_DECK_INDEX[deckId], patch.reverse ? -rate : rate
          ).catch((error) => {
            console.error('Native reverse playback update failed:', error);
            notify('Native reverse playback failed on Deck ' + deckId + '.');
          });
        } else {
          const loaded = audioBufferCacheRef.current.get(cur.trackId);
          djAudioEngine.startDeckPlayback(deckId, cur.position, rate, patch.reverse, !!loaded?.stems);
        }
      }
      return { ...prev, [deckId]: next };
    });
  }, [notify]);
'@ 'native reverse deck toggle'

$app = Replace-Exact $app @'
      if (!deck.isPlaying) return;
      if (mode === 'backspin') {
        handleUpdateDeck(deckId, { reverse: true });
        djAudioEngine.setScratchMultiplier(deckId, 2.2);
        window.setTimeout(() => {
          djAudioEngine.setScratchMultiplier(deckId, 1);
          handleUpdateDeck(deckId, { reverse: false });
          handleStop(deckId);
        }, 650);
      } else {
        djAudioEngine.setScratchMultiplier(deckId, 0.25);
        window.setTimeout(() => {
          djAudioEngine.setScratchMultiplier(deckId, 1);
          handlePlayPause(deckId);
        }, 700);
      }
'@ @'
      if (!deck.isPlaying) return;
      const isNativeDeck = nativeDeckTrackIdsRef.current[deckId] === deck.trackId;
      if (mode === 'backspin') {
        handleUpdateDeck(deckId, { reverse: true });
        if (!isNativeDeck) djAudioEngine.setScratchMultiplier(deckId, 2.2);
        window.setTimeout(() => {
          djAudioEngine.setScratchMultiplier(deckId, 1);
          handleUpdateDeck(deckId, { reverse: false });
          handleStop(deckId);
        }, 650);
      } else {
        if (isNativeDeck) {
          const baseRate = 1 + (deck.pitchPercent + deck.pitchBendOffset * 100) / 100;
          void nativeAudioBridge.setPlaybackRate(
            NATIVE_DECK_INDEX[deckId], Math.max(0.25, baseRate * 0.25) * (deck.reverse ? -1 : 1)
          );
        } else {
          djAudioEngine.setScratchMultiplier(deckId, 0.25);
        }
        window.setTimeout(() => {
          djAudioEngine.setScratchMultiplier(deckId, 1);
          handlePlayPause(deckId);
        }, 700);
      }
'@ 'native backspin and brake'

$app = Replace-Exact $app 'Native output currently supports transport, pitch-rate playback, gain, three-band EQ, low/high-pass filter, crossfading and the Echo effect only. Other FX types use the browser audio path and are not applied to native-loaded tracks. Cue monitoring, native recording, native VU metering and device selection remain outstanding.' 'Native output supports transport, forward/reverse playback, platter scratching, pitch-rate playback, gain, three-band EQ, low/high-pass filter, crossfading and Echo. Other FX types use the browser audio path and are not applied to native-loaded tracks. Cue monitoring, native recording, native VU metering and device selection remain outstanding.' 'native audio capability tooltip'
[System.IO.File]::WriteAllText($appPath, $app, [System.Text.UTF8Encoding]::new($false))

$rust = [System.IO.File]::ReadAllText($rustPath).Replace($crlf, $lf)
$rust = Replace-Exact $rust @'
        if !value.is_finite() || !(0.25..=4.0).contains(&value) {
            return Err("Playback rate must be between 0.25 and 4".into());
        }
'@ @'
        // A signed rate enables real reverse playback with the same speed range.
        if !value.is_finite() || value == 0.0 || !(0.25..=4.0).contains(&value.abs()) {
            return Err("Playback rate magnitude must be between 0.25 and 4".into());
        }
'@ 'signed native playback rate'

$rust = Replace-Exact $rust @'
            let source_rate = clip.sample_rate as f64;
            let pos = f64::from_bits(deck.position.load(Ordering::Relaxed));
            let frame_idx = pos as usize;
            if frame_idx + 1 >= clip.stereo.len() / 2 {
                deck.playing.store(false, Ordering::Relaxed);
                continue;
            }
            let frac = (pos - frame_idx as f64) as f32;
            let l0 = clip.stereo[frame_idx * 2];
            let r0 = clip.stereo[frame_idx * 2 + 1];
            let l1 = clip.stereo[(frame_idx + 1) * 2];
            let r1 = clip.stereo[(frame_idx + 1) * 2 + 1];
            let p = &params[i];
'@ @'
            let source_rate = clip.sample_rate as f64;
            let pos = f64::from_bits(deck.position.load(Ordering::Relaxed));
            let frame_count = clip.stereo.len() / 2;
            if !pos.is_finite() || pos < 0.0 || pos >= frame_count as f64 {
                deck.playing.store(false, Ordering::Relaxed);
                continue;
            }
            let frame_idx = pos as usize;
            let p = &params[i];
            let frac = (pos - frame_idx as f64) as f32;
            let next_idx = if p.rate < 0.0 {
                frame_idx.saturating_sub(1)
            } else {
                if frame_idx + 1 >= frame_count {
                    deck.playing.store(false, Ordering::Relaxed);
                    continue;
                }
                frame_idx + 1
            };
            let l0 = clip.stereo[frame_idx * 2];
            let r0 = clip.stereo[frame_idx * 2 + 1];
            let l1 = clip.stereo[next_idx * 2];
            let r1 = clip.stereo[next_idx * 2 + 1];
'@ 'reverse audio sample interpolation'

$rust = Replace-Exact $rust @'
            let step = source_rate / output_rate.max(1) as f64 * p.rate;
            deck.position
                .store((pos + step).to_bits(), Ordering::Relaxed);
'@ @'
            let step = source_rate / output_rate.max(1) as f64 * p.rate;
            let next_pos = pos + step;
            if next_pos < 0.0 {
                deck.position.store(0.0f64.to_bits(), Ordering::Relaxed);
                deck.playing.store(false, Ordering::Relaxed);
            } else if next_pos >= frame_count as f64 {
                deck.position.store((frame_count.saturating_sub(1) as f64).to_bits(), Ordering::Relaxed);
                deck.playing.store(false, Ordering::Relaxed);
            } else {
                deck.position.store(next_pos.to_bits(), Ordering::Relaxed);
            }
'@ 'reverse and forward end-of-track handling'

$rust = Replace-Exact $rust @'
    #[test]
    fn native_eq_and_filter_parameters_are_applied_to_the_callback_signal() {
'@ @'
    #[test]
    fn callback_reads_audio_backwards_when_rate_is_negative() {
        let core = MixerCore {
            decks: std::array::from_fn(|_| Deck::new()),
            crossfader: AtomicU32::new(0.0f32.to_bits()),
        };
        let deck = &core.decks[0];
        deck.clip.store(Some(Arc::new(Clip {
            stereo: vec![0.0, 0.0, 0.25, 0.25, 0.5, 0.5, 0.75, 0.75],
            sample_rate: 48_000,
        })));
        deck.position.store(3.0f64.to_bits(), Ordering::Relaxed);
        deck.rate.store((-1.0f32).to_bits(), Ordering::Relaxed);
        deck.playing.store(true, Ordering::Relaxed);
        let mut dsp = std::array::from_fn(|_| DeckDspState::new(48_000));
        let mut output = [0.0f32; 4];
        render(&mut output, 2, 48_000, &core, &mut dsp, |sample| sample);
        assert!((output[0] - 0.75).abs() < 0.0001);
        assert!((output[2] - 0.5).abs() < 0.0001);
        assert_eq!(f64::from_bits(deck.position.load(Ordering::Relaxed)), 1.0);
    }

    #[test]
    fn native_eq_and_filter_parameters_are_applied_to_the_callback_signal() {
'@ 'reverse transport regression test'

$rust = Replace-Exact $rust '        assert!(engine.set_gain(1, 99.0).is_ok());' @'
        assert!(engine.set_gain(1, 99.0).is_ok());
        assert!(engine.set_rate(1, -1.0).is_ok());
        assert!(engine.set_rate(1, -0.1).is_err());
'@ 'signed playback rate validation test'

[System.IO.File]::WriteAllText($rustPath, $rust, [System.Text.UTF8Encoding]::new($false))
Write-Host 'Applied Stage 5.3 native reverse, platter scratch, backspin and brake changes.'
