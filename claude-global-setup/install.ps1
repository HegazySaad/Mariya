# Installs global routing config into $HOME\.claude. Idempotent; backs up first; never overwrites existing agents.
$ErrorActionPreference = 'Stop'
$src = $PSScriptRoot
$dst = if ($env:CLAUDE_CONFIG_DIR) { $env:CLAUDE_CONFIG_DIR } else { Join-Path $HOME '.claude' }
$utf8 = New-Object Text.UTF8Encoding $false
# Markers count only when alone on their own line, so prose that mentions them is left alone.
$startLine = '(?m)^<!-- routing:start -->[ \t\r]*$'
$blockPat  = '(?ms)^<!-- routing:start -->[ \t\r]*\n.*?^<!-- routing:end -->[ \t\r]*$'

# Pre-flight: validate every file we will touch BEFORE writing anything.
$sp = Join-Path $dst 'settings.json'
if (Test-Path $sp) {
  if ((Get-Item $sp).IsReadOnly) { throw "$sp is read-only. Nothing was changed." }
  $raw = Get-Content $sp -Raw -Encoding UTF8
  if ([string]::IsNullOrWhiteSpace($raw)) { throw "$sp is empty or not valid JSON. Fix it first. Nothing was changed." }
  try { $null = $raw | ConvertFrom-Json } catch { throw "$sp is not valid JSON ($($_.Exception.Message)). Fix it first. Nothing was changed." }
}
$cm = Join-Path $dst 'CLAUDE.md'
if (Test-Path $cm) {
  $pre = Get-Content $cm -Raw -Encoding UTF8
  if ($pre -and ($pre -match $startLine) -and ($pre -notmatch $blockPat)) {
    throw "$cm has a routing:start line without a matching routing:end line. Fix or remove it first. Nothing was changed."
  }
}

New-Item -ItemType Directory -Force -Path (Join-Path $dst 'agents') | Out-Null
$bk = Join-Path $dst ("backups\routing-" + (Get-Date -Format 'yyyyMMdd-HHmmss') + "-$PID")
New-Item -ItemType Directory -Force -Path $bk | Out-Null
foreach ($f in 'CLAUDE.md','settings.json') { $p = Join-Path $dst $f; if (Test-Path $p) { Copy-Item $p $bk } }
if (Test-Path (Join-Path $dst 'agents')) { Copy-Item (Join-Path $dst 'agents') (Join-Path $bk 'agents') -Recurse }

# CLAUDE.md: replace only our marked block (the first one), keep everything else
$block = "<!-- routing:start -->`n" + (Get-Content (Join-Path $src 'CLAUDE.global.md') -Raw -Encoding UTF8).TrimEnd() + "`n<!-- routing:end -->"
$cur = if (Test-Path $cm) { Get-Content $cm -Raw -Encoding UTF8 } else { '' }
if ($null -eq $cur) { $cur = '' }
if ($cur -match $blockPat) { $cur = ([regex]$blockPat).Replace($cur, { param($m) $block }, 1) }
else { $cur = ($cur.TrimEnd() + "`n`n" + $block + "`n").TrimStart() }
[IO.File]::WriteAllText($cm, $cur, $utf8)

# Agents: copy only if absent
foreach ($a in Get-ChildItem (Join-Path $src 'agents') -Filter *.md | Sort-Object Name) {
  $t = Join-Path $dst "agents\$($a.Name)"
  if (-not (Test-Path $t)) { Copy-Item $a.FullName $t } else { Write-Host "kept existing $($a.Name)" }
}

# settings.json: set default model=sonnet ONLY if no model is configured; nothing else touched
if (Test-Path $sp) {
  $j = $raw | ConvertFrom-Json
  if (-not $j.PSObject.Properties['model']) {
    $j | Add-Member -NotePropertyName model -NotePropertyValue 'sonnet'
    [IO.File]::WriteAllText($sp, ($j | ConvertTo-Json -Depth 50), $utf8)
    Write-Host 'settings.json: model=sonnet added'
  } else { Write-Host "settings.json: model already set ($($j.model)), untouched" }
} else { [IO.File]::WriteAllText($sp, "{`n  `"model`": `"sonnet`"`n}`n", $utf8); Write-Host 'settings.json created' }
Write-Host "Done. Backup: $bk"
