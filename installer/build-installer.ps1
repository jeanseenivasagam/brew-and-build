<#
.SYNOPSIS
  Builds dist\BrewAndBuild-Setup.exe, the self-contained Windows installer for Brew & Build.
#>
$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0

$installerDir = $PSScriptRoot
$repoRoot = Split-Path $installerDir -Parent
$distDir = Join-Path $repoRoot 'dist'
$outExe = Join-Path $distDir 'BrewAndBuild-Setup.exe'

$manifest = Get-Content -LiteralPath (Join-Path $repoRoot 'RELEASE_MANIFEST.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$latest = (Select-String -LiteralPath (Join-Path $repoRoot 'CHANGELOG.md') -Pattern '^## (v\S+)' | Select-Object -First 1).Matches[0].Groups[1].Value
if ($manifest.releases[0].version -ne $latest) { throw "RELEASE_MANIFEST.json is at $($manifest.releases[0].version) but CHANGELOG.md is at $latest." }

$mingw = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Directory -Filter '*WinLibs*' -ErrorAction SilentlyContinue |
  ForEach-Object { Join-Path $_.FullName 'mingw64' } |
  Where-Object { Test-Path $_ } |
  Select-Object -First 1

$junction = 'C:\Users\Public\brew-mingw'
$createdJunction = $false
if ($mingw) {
  if (Test-Path $junction) { cmd /c rmdir "$junction" | Out-Null }
  cmd /c mklink /J "$junction" "$mingw" | Out-Null
  $createdJunction = $true
}

try {
  if ($createdJunction) {
    $env:PATH = "$junction\bin;$env:USERPROFILE\.cargo\bin;$env:PATH"
    $env:CARGO_TARGET_X86_64_PC_WINDOWS_GNU_LINKER = "$junction\bin\x86_64-w64-mingw32-gcc.exe"
  } else {
    $env:PATH = "$env:USERPROFILE\.cargo\bin;$env:PATH"
  }

  # Keep this machine's user folder out of the shipped binary. Encoded, because paths hold spaces.
  $flags = @("--remap-path-prefix=$env:USERPROFILE=~", "--remap-path-prefix=$repoRoot=t3mod", "-Cstrip=symbols")
  if ($createdJunction) { $flags += "-Clink-arg=-BC:/Users/Public/brew-mingw/x86_64-w64-mingw32/lib/" }
  $env:CARGO_ENCODED_RUSTFLAGS = $flags -join [char]0x1f

  Push-Location $installerDir
  try {
    cargo test
    if ($LASTEXITCODE -ne 0) { throw "cargo test failed (exit $LASTEXITCODE)" }
    cargo clippy -- -D warnings
    if ($LASTEXITCODE -ne 0) { throw "cargo clippy failed (exit $LASTEXITCODE)" }
    cargo build --release
    if ($LASTEXITCODE -ne 0) { throw "cargo build --release failed (exit $LASTEXITCODE)" }
  } finally {
    Pop-Location
  }

  New-Item -ItemType Directory -Force -Path $distDir | Out-Null
  Copy-Item -LiteralPath (Join-Path $installerDir 'target\release\brew-and-build-setup.exe') -Destination $outExe -Force
  Write-Host "Built $outExe ($((Get-Item $outExe).Length) bytes)" -ForegroundColor Green
} finally {
  if ($createdJunction -and (Test-Path $junction)) {
    cmd /c rmdir "$junction" | Out-Null
  }
}
