<#
.SYNOPSIS
  Installs Brew & Build (t3-mod), an unofficial overlay that adds the Token Telemetry Bar,
  Auto-Guard, and a subscription quota chip to the T3 Code desktop app on Windows.

.DESCRIPTION
  Unofficial. Not affiliated with, endorsed by, or maintained by T3 Tools, Inc.

  Copies the mod to %LOCALAPPDATA%\t3code-telemetry-mod, adds the t3-mod command to your user
  PATH, creates a Start Menu shortcut, and builds the mod for the T3 Code you have installed.
  Your installed T3 Code and your T3 Code data are not modified.

.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -App "D:\Apps\T3 Code"
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1 -Silent
#>
[CmdletBinding()]
param(
  # The installed T3 Code folder or its .exe, when auto-detection does not find it.
  [string] $App,
  # Print nothing: write everything to update.log and report through the exit code.
  [switch] $Silent
)

$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'lib\paths.ps1')

if ($Silent) {
  $log = Join-Path $env:LOCALAPPDATA 't3code-telemetry-mod\update.log'
  New-Item -ItemType Directory -Force -Path (Split-Path $log) | Out-Null
  $out = [IO.Path]::GetTempFileName()
  $err = [IO.Path]::GetTempFileName()
  try {
    $line = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -File `"$PSCommandPath`""
    if ($App) { $line += " -App `"$($App.TrimEnd('\'))`"" }
    $process = Start-Process -FilePath 'powershell.exe' -ArgumentList $line -NoNewWindow -PassThru `
      -RedirectStandardOutput $out -RedirectStandardError $err
    # Without a handle held from the start, Windows PowerShell loses the exit code.
    $null = $process.Handle
    $process.WaitForExit()
    @("=== Brew & Build silent install $((Get-Date).ToString('o')) ===") + @(Get-Content -LiteralPath $out) +
      @(Get-Content -LiteralPath $err) + "=== finished with exit code $($process.ExitCode) ===" |
      Add-Content -LiteralPath $log -Encoding UTF8
  } finally {
    Remove-Item -LiteralPath $out, $err -Force -ErrorAction SilentlyContinue
  }
  exit $process.ExitCode
}

if ([Environment]::OSVersion.Platform -ne 'Win32NT') {
  Write-Host 'This mod supports Windows 10 and 11 only.' -ForegroundColor Red
  exit 1
}

$missing = @()
if (-not (Get-Command git -ErrorAction SilentlyContinue) -and -not (Test-Path "$env:ProgramFiles\Git\cmd\git.exe")) {
  $missing += 'Git for Windows:  winget install --id Git.Git -e   (or https://git-scm.com/download/win)'
}
if (-not (Get-Command vp -ErrorAction SilentlyContinue) -and -not (Test-Path "$env:LOCALAPPDATA\vite-plus\bin\vp.exe")) {
  $missing += 'Vite+, which builds T3 Code and provides Node.js:  irm https://vite.plus/ps1 | iex'
}
if ($missing.Count -gt 0) {
  Write-Host 'Install these first, then open a new PowerShell window and run the install again:' -ForegroundColor Yellow
  $missing | ForEach-Object { Write-Host "  - $_" }
  exit 1
}

$arguments = @{}
if ($App) { $arguments.App = $App }
& (Join-Path $PSScriptRoot 't3-mod.ps1') install @arguments
exit $LASTEXITCODE
