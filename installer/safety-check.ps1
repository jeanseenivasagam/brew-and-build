<#
.SYNOPSIS
  Scans what a release carries with safe-anything, and fails on a finding of high severity or worse.

.DESCRIPTION
  Looks at the files in -Package, the setup program's source, and the lines the patches add to the
  app, which the scanner can only judge by language once they are back in files of their own.

  The scanner is pinned to one release and its hash. It runs offline, so nothing leaves this PC and
  dependencies are not looked up.

.EXAMPLE
  .\installer\safety-check.ps1 -Package dist\release\v0.1.16-mod.2\package
#>
param(
  [Parameter(Mandatory)] [string] $Package,
  [string] $Scanner = (Join-Path $env:LOCALAPPDATA 'Programs\safe-anything\1.2.1\safe-anything.exe')
)
$ErrorActionPreference = 'Stop'

$version = '1.2.1'
$exeSha = '8279bbbf67fc2d47e24c7eb6bf0787ee00edfc70dc17d6cbd00ea73da055afb1'
$release = "https://github.com/erkamyaman/safe-anything/releases/tag/v$version"
if (-not (Test-Path -LiteralPath $Scanner)) {
  throw "safe-anything $version is not installed. Download the Windows zip from $release, check it against SHA256SUMS, and put safe-anything.exe at $Scanner."
}
if ((Get-FileHash -LiteralPath $Scanner -Algorithm SHA256).Hash -ne $exeSha) {
  throw "$Scanner is not the pinned safe-anything $version from $release."
}

$repo = Split-Path $PSScriptRoot
. (Join-Path $repo 'lib\paths.ps1')
$added = Join-Path ([IO.Path]::GetTempPath()) "bb-safety-$PID"
$utf8 = New-Object Text.UTF8Encoding $false

. (Join-Path $PSScriptRoot 'patch-lines.ps1')

# A target that is not there must stop the release, not shrink the scan.
$source = Join-Path $repo 'installer\src'
foreach ($required in $Package, $source, (Join-Path $Package 'patches')) {
  if (-not (Test-Path -LiteralPath $required)) { throw "Nothing to scan: $required does not exist." }
}

try {
  foreach ($patch in Get-ChildItem -LiteralPath (Join-Path $Package 'patches') -Recurse -Filter '*.patch') {
    $files = Get-PatchAddedText $patch.FullName
    if ($files.Count -eq 0) { throw "No added lines could be read from $($patch.FullName)." }
    foreach ($name in $files.Keys) {
      $target = Join-Path (Join-Path (Join-Path $added $patch.Directory.Name) $patch.BaseName) $name
      New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
      [IO.File]::WriteAllText($target, $files[$name], $utf8)
    }
  }
  if (-not (Test-Path -LiteralPath $added)) { throw "No patch was found under $Package\patches." }
  foreach ($target in $Package, $source, $added) {
    Write-Host "safe-anything: $target"
    & $Scanner $target --offline --fail-on high
    if ($LASTEXITCODE -eq 1) { throw "safe-anything found a problem of high severity or worse in $target." }
    if ($LASTEXITCODE -ne 0) { throw "safe-anything did not finish scanning $target (exit $LASTEXITCODE)." }
  }
} finally {
  Remove-Item -LiteralPath $added -Recurse -Force -ErrorAction SilentlyContinue
}
