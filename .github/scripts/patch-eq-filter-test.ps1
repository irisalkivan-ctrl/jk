$ErrorActionPreference = 'Stop'

$projectRoot = if ($env:RUST_PROJECT_DIR) { $env:RUST_PROJECT_DIR } elseif ($env:PROJECT_DIR) { Join-Path $env:PROJECT_DIR 'src-tauri' } else { throw 'RUST_PROJECT_DIR or PROJECT_DIR must be set.' }
$sourcePath = Join-Path $projectRoot 'src/audio_engine.rs'
if (-not (Test-Path -LiteralPath $sourcePath)) { throw "Native audio source not found: $sourcePath" }

$source = Get-Content -LiteralPath $sourcePath -Raw
$testName = 'fn native_eq_and_filter_parameters_are_applied_to_the_callback_signal()'
$start = $source.IndexOf($testName, [System.StringComparison]::Ordinal)
if ($start -lt 0) { throw "Could not find expected EQ/filter test: $testName" }

$remaining = $source.Substring($start)
$nextMatch = [regex]::Match($remaining, '\r?\n    #\[test\]')
$nextTest = if ($nextMatch.Success) { $start + $nextMatch.Index } else { $source.Length }
$testBlock = $source.Substring($start, $nextTest - $start)

$expected = @(
    'stereo: vec![0.5; 128],',
    'let mut output = [0.0f32; 32];',
    'assert!(output.iter().all(|sample| *sample < 0.1));'
)
foreach ($line in $expected) {
    if (-not $testBlock.Contains($line)) {
        throw "EQ/filter test no longer matches expected source; refusing unsafe patch. Missing: $line"
    }
}

$testBlock = $testBlock.Replace('stereo: vec![0.5; 128],', 'stereo: vec![0.5; 8192],')
$testBlock = $testBlock.Replace('let mut output = [0.0f32; 32];', 'let mut output = [0.0f32; 4096];')
$testBlock = $testBlock.Replace(
    'assert!(output.iter().all(|sample| *sample < 0.1));',
    @'
// Ignore the filter startup transient and verify the settled low-band level.
// -24 dB on a 0.5 signal settles near 0.0316, so 0.05 leaves a small margin.
assert!(output[output.len() - 16..]
    .iter()
    .all(|sample| sample.abs() < 0.05));
'@.Trim()
)

$updated = $source.Substring(0, $start) + $testBlock + $source.Substring($nextTest)
Set-Content -LiteralPath $sourcePath -Value $updated -NoNewline -Encoding utf8
Write-Host 'Updated EQ/filter test: longer stereo render, settled-tail magnitude assertion.'
