$ErrorActionPreference = 'Stop'
$sourcePath = Join-Path $env:PROJECT_DIR 'src/App.tsx'
if (-not (Test-Path $sourcePath)) { throw "App source not found: $sourcePath" }

$content = Get-Content -LiteralPath $sourcePath -Raw
$deckDeps = '}, [decks, mixer, effectUnits]);'
$crossfaderDeps = '}, [mixer.crossfader]);'

if ($content.Contains('}, [decks, mixer, effectUnits, nativeAudioStatus]);') -and
    $content.Contains('}, [mixer.crossfader, nativeAudioStatus]);') ) {
  Write-Host 'Native audio startup synchronization fix is already applied.'
  exit 0
}

if ([regex]::Matches($content, [regex]::Escape($deckDeps)).Count -ne 1) {
  throw 'Expected exactly one deck DSP effect dependency list; refusing an unsafe patch.'
}
if ([regex]::Matches($content, [regex]::Escape($crossfaderDeps)).Count -ne 1) {
  throw 'Expected exactly one native crossfader effect dependency list; refusing an unsafe patch.'
}

$content = $content.Replace($deckDeps, '}, [decks, mixer, effectUnits, nativeAudioStatus]);')
$content = $content.Replace($crossfaderDeps, '}, [mixer.crossfader, nativeAudioStatus]);')

Set-Content -LiteralPath $sourcePath -Value $content -Encoding utf8
Write-Host 'Applied Stage 5.2 native audio startup synchronization fix.'
