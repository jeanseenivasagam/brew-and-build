<#
.SYNOPSIS
  t3-mod: Brew & Build, an unofficial overlay that adds the Token Telemetry Bar, Auto-Guard, and a
  subscription quota chip to the T3 Code desktop app on Windows.

.DESCRIPTION
  Unofficial. Not affiliated with, endorsed by, or maintained by T3 Tools, Inc.

  The stock install and your T3 Code data are never modified. The mod checks out the exact
  upstream commit your installed app was built from, applies patches\*.patch, rebuilds the
  JavaScript bundles, and writes a patched copy of the app under %LOCALAPPDATA%.

  Commands: install, update, updates, status, launch, preflight, uninstall, help, and
  prepare / finish, which the mod's in-app updater runs.
#>
[CmdletBinding()]
param(
  [Parameter(Position = 0)]
  [string] $Command = 'help',
  # updates: on or off.
  [Parameter(Position = 1)]
  [string] $Setting,
  # The installed T3 Code folder or its .exe, when auto-detection does not find it.
  [string] $App,
  # Rebuild even when the overlay already matches the installed app.
  [switch] $Force,
  # prepare / finish: the T3 Code version an update is installing.
  [string] $Version,
  # prepare: only report whether there is something to build.
  [switch] $CheckOnly,
  # finish: the mod app's process, which quits before the update is applied.
  [int] $WaitPid = 0
)

$ErrorActionPreference = 'Stop'
Set-StrictMode -Version 2.0
. (Join-Path $PSScriptRoot 'lib\paths.ps1')
$App = Expand-ShortPath $App

# --- Names: change these together to rebrand the mod --------------------------------------------
$ModName = 't3code-telemetry-mod'
$ShortcutName = 'Brew & Build (Mod)'

$UpstreamUrl = 'https://github.com/pingdotgg/t3code.git'
$Helper = Join-Path $PSScriptRoot 'lib\t3mod.cjs'
$Root = Join-Path $env:LOCALAPPDATA $ModName
$BinDir = Join-Path $Root 'bin'
$ModCopy = Join-Path $Root 'mod'
$RepoDir = Join-Path $Root 'cache\repo'
$OverlayDir = Join-Path $Root 'app'
# The next app, built by prepare so finish only has to swap folders; and the one it replaced.
$NextDir = Join-Path $Root 'app.next'
$OldDir = Join-Path $Root 'app.old'
# Held open while prepare or finish works with the staged build. Holds the owner's process id.
$PrepareLockFile = Join-Path $Root 'prepare.lock'
# Exists while setup or finish is swapping files; launch must not open the app meanwhile.
$BusyName = "Local\$ModName-busy"
$StateFile = Join-Path $Root 'state.json'
$ConfigFile = Join-Path $Root 'config.json'
# prepare builds ahead of an update; finish applies that build once the new T3 Code is installed.
$PreparedFile = Join-Path $Root 'prepared.json'
$PreparedPatchDir = Join-Path $Root 'prepared'
$UpdateLog = Join-Path $Root 'update.log'
$SplashStatusFile = Join-Path $Root 'splash-status.json'
$SplashReadyFile = Join-Path $Root 'splash.ready'
$ResultPrefix = 'T3MOD_RESULT '
$ShortcutPath = Join-Path ([Environment]::GetFolderPath('Programs')) "$ShortcutName.lnk"
$AppFolderNames = @('t3code', 't3-code', 't3code-nightly', 't3-code-nightly', 'T3 Code', 'T3 Code (Nightly)')
# What a copy of the mod consists of. installer\release.ps1 and the installer ship the same set.
$ModMarkerFiles = @('t3-mod.ps1', 'install.ps1', 'README.md', 'CREDITS.md', 'CHANGELOG.md', 'RELEASE_MANIFEST.json', 'LICENSE', 'assets', 'lib', 'patches')

. (Join-Path $PSScriptRoot 'lib\release.ps1')

# --- Output helpers ----------------------------------------------------------------------------
# finish sets the clock, so update.log shows when each step happened.
$script:Clock = $null
function Get-Stamp {
  if (-not $script:Clock) { return '' }
  return '[{0:HH:mm:ss.fff} +{1,6:n1}s] ' -f (Get-Date), $script:Clock.Elapsed.TotalSeconds
}
function Write-Step([string] $Message) {
  Write-Host "$(Get-Stamp)==> $Message" -ForegroundColor Cyan
  Switch-StepPhase $Message
}
function Write-Ok([string] $Message) { Write-Host "$(Get-Stamp)    $Message" -ForegroundColor Green }
function Write-Note([string] $Message) { Write-Host "$(Get-Stamp)    $Message" -ForegroundColor Yellow }
# --- Step log ----------------------------------------------------------------------------------
# prepare writes what it does to update.log: when each phase started and ended, how long it took,
# the exit code of each command, and the end of its output when one failed. finish appends to the
# same file. A log that cannot be written must never stop an update.
$script:StepLog = $null
$script:LogRotated = $false
function Write-LogLine([string] $Text) {
  $line = '{0:yyyy-MM-dd HH:mm:ss.fff} {1}' -f (Get-Date), $Text
  $log = $script:StepLog
  # A check that finds nothing to build stays out of the file; the lines wait until a build starts.
  if ($log -and -not $log.Open) { $log.Pending.Add($line); return }
  Write-LogRaw $line
}
function Write-LogRaw([string] $Line) {
  try {
    if (-not $script:LogRotated) {
      $script:LogRotated = $true
      if ((Test-Path -LiteralPath $UpdateLog) -and (Get-Item -LiteralPath $UpdateLog).Length -gt 1MB) {
        Move-Item -LiteralPath $UpdateLog -Destination "$UpdateLog.1" -Force
      }
    }
    [IO.File]::AppendAllText($UpdateLog, ($Line + [Environment]::NewLine), (New-Object Text.UTF8Encoding($false)))
  } catch {}
}
function Start-StepLog([string] $Label) {
  $script:StepLog = [pscustomobject]@{
    Label = $Label; Open = $false; Clock = [Diagnostics.Stopwatch]::StartNew()
    Pending = New-Object Collections.Generic.List[string]; Done = New-Object Collections.Generic.List[string]
    Phase = $null; PhaseClock = $null; PhaseStart = $null; PhaseExit = 0
  }
  Write-LogLine "=== $Label started (pid $PID)"
}
# Called when there is something to build: from here on the lines go to the file.
function Open-StepLog {
  $log = $script:StepLog
  if (-not $log -or $log.Open) { return }
  $log.Open = $true
  foreach ($line in $log.Pending) { Write-LogRaw $line }
  $log.Pending.Clear()
}
function Stop-StepPhase([string] $Outcome) {
  $log = $script:StepLog
  if (-not $log -or -not $log.Phase) { return }
  $seconds = $log.PhaseClock.Elapsed.TotalSeconds
  Write-LogLine ('END    {0} | start {1:HH:mm:ss.fff} | end {2:HH:mm:ss.fff} | {3:n1}s | exit {4} | {5}' -f $log.Phase, $log.PhaseStart, (Get-Date), $seconds, $log.PhaseExit, $Outcome)
  $log.Done.Add(('{0} {1:n1}s' -f $log.Phase, $seconds))
  $log.Phase = $null
}
function Switch-StepPhase([string] $Name) {
  $log = $script:StepLog
  if (-not $log) { return }
  Stop-StepPhase 'ok'
  $log.Phase = $Name
  $log.PhaseStart = Get-Date
  $log.PhaseClock = [Diagnostics.Stopwatch]::StartNew()
  $log.PhaseExit = 0
  Write-LogLine "START  $Name"
}
function Stop-StepLog([string] $Outcome) {
  $log = $script:StepLog
  if (-not $log) { return }
  Stop-StepPhase $Outcome
  Write-LogLine ('=== {0} {1} in {2:n1}s' -f $log.Label, $Outcome, $log.Clock.Elapsed.TotalSeconds)
  if ($log.Done.Count -gt 0) { Write-LogLine "    phases: $($log.Done -join ', ')" }
  $script:StepLog = $null
}

class ModError : Exception {
  [int] $ExitCode
  ModError([string] $Message, [int] $ExitCode) : base($Message) { $this.ExitCode = $ExitCode }
}

function Stop-Mod([string] $Message, [int] $ExitCode = 1) { throw [ModError]::new($Message, $ExitCode) }

# Runs a native command and fails on a non-zero exit code. Stderr is merged into the output so the
# end of it can go to update.log when the command fails. In Windows PowerShell 5.1 that only works
# with errors set to Continue: under Stop, the first stderr line would end the script.
function Invoke-Native {
  param([string] $Exe, [string[]] $Arguments, [string] $WorkingDirectory = $PWD.Path, [switch] $AllowFailure)
  $tail = New-Object Collections.Generic.Queue[string]
  $clock = [Diagnostics.Stopwatch]::StartNew()
  $savedPreference = $ErrorActionPreference
  Push-Location $WorkingDirectory
  try {
    $ErrorActionPreference = 'Continue'
    # Out-Host shows the output without returning it, so callers only get the exit code.
    & $Exe @Arguments 2>&1 | ForEach-Object {
      $line = if ($_ -is [Management.Automation.ErrorRecord]) { $_.Exception.Message } else { "$_" }
      $tail.Enqueue($line)
      if ($tail.Count -gt 40) { [void] $tail.Dequeue() }
      $line
    } | Out-Host
    $code = $LASTEXITCODE
  } finally {
    $ErrorActionPreference = $savedPreference
    Pop-Location
  }
  $name = Split-Path $Exe -Leaf
  $log = $script:StepLog
  if ($log) {
    Write-LogLine ('  CMD  {0} {1} | exit {2} | {3:n1}s' -f $name, ($Arguments -join ' '), $code, $clock.Elapsed.TotalSeconds)
    if ($code -ne 0) {
      $log.PhaseExit = $code
      foreach ($line in $tail) { Write-LogLine "    | $line" }
    }
  }
  if ($code -ne 0 -and -not $AllowFailure) {
    Stop-Mod "$name $($Arguments -join ' ') failed (exit $code)."
  }
  return $code
}

function Read-JsonFile([string] $Path) {
  if (-not (Test-Path -LiteralPath $Path)) { return $null }
  return Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json
}

function Write-JsonFile([string] $Path, $Value) {
  New-Item -ItemType Directory -Force -Path (Split-Path $Path) | Out-Null
  $Value | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $Path -Encoding UTF8
}

# --- Tools -------------------------------------------------------------------------------------
function Resolve-Tool([string] $Name, [string[]] $Fallbacks, [string] $Hint) {
  $command = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($command) { return $command.Source }
  foreach ($candidate in $Fallbacks) {
    if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
  }
  Stop-Mod "$Name was not found. $Hint"
}

function Get-Git {
  Resolve-Tool 'git' @("$env:ProgramFiles\Git\cmd\git.exe") 'Install Git for Windows from https://git-scm.com/download/win.'
}

function Get-VitePlus {
  Resolve-Tool 'vp' @("$env:LOCALAPPDATA\vite-plus\bin\vp.exe") 'Install Vite+ (see README.md), then open a new terminal.'
}

function Get-Node {
  Resolve-Tool 'node' @("$env:LOCALAPPDATA\vite-plus\bin\node.exe") 'Install Vite+ (it provides Node.js), then open a new terminal.'
}

function Invoke-Helper([string[]] $Arguments) {
  $node = Get-Node
  $output = & $node $Helper @Arguments
  if ($LASTEXITCODE -ne 0) { Stop-Mod "The helper failed: $Helper $($Arguments -join ' ')" }
  return ($output -join "`n") | ConvertFrom-Json
}

function Set-Config([string] $Name, [string] $Value) {
  $config = [ordered]@{}
  $existing = Read-JsonFile $ConfigFile
  if ($existing) { foreach ($property in $existing.PSObject.Properties) { $config[$property.Name] = $property.Value } }
  $config[$Name] = $Value
  Write-JsonFile $ConfigFile $config
}

# --- The installed app -------------------------------------------------------------------------
function Find-StockApp {
  $config = Read-JsonFile $ConfigFile
  $candidates = @()
  if ($App) {
    $resolved = (Resolve-Path -LiteralPath $App).Path
    if ((Get-Item -LiteralPath $resolved).PSIsContainer) { $candidates += $resolved } else { $candidates += (Split-Path $resolved) }
  } elseif ($config -and $config.PSObject.Properties['app'] -and $config.app) {
    $candidates += $config.app
  }
  foreach ($name in $AppFolderNames) { $candidates += (Join-Path $env:LOCALAPPDATA "Programs\$name") }

  foreach ($dir in $candidates) {
    if (-not (Test-Path -LiteralPath (Join-Path $dir 'resources\app.asar'))) { continue }
    # Never mistake the mod's own patched copy for the stock app.
    if ([IO.Path]::GetFullPath($dir).TrimEnd('\') -ieq [IO.Path]::GetFullPath($OverlayDir).TrimEnd('\')) { continue }
    if ($App) { Set-Config 'app' $dir }
    return $dir
  }
  if ($App) { Stop-Mod "No T3 Code app at $App (expected resources\app.asar beside a T3 Code .exe)." }
  Stop-Mod "No installed T3 Code desktop app found under $env:LOCALAPPDATA\Programs. Install it from https://t3.codes, or pass -App <folder>."
}

function Get-StockInfo([string] $AppDir) { Invoke-Helper @('inspect', $AppDir) }

function Get-FileSha([string] $Path) { (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant() }

# The T3 Code versions a folder of the mod has patches for, newest first.
function Get-PatchVersions([string] $BaseDir = $PSScriptRoot) {
  Get-ChildItem -LiteralPath (Join-Path $BaseDir 'patches') -Directory -ErrorAction SilentlyContinue |
    Where-Object { $_.Name -match '^\d+\.\d+\.\d+$' } |
    Sort-Object { [version] $_.Name } -Descending |
    ForEach-Object Name
}

# The patch made for a T3 Code version, or else the newest one: it has the best chance on a release
# that has no patch of its own yet.
function Resolve-PatchForVersion([string] $TargetVersion, [string] $BaseDir = $PSScriptRoot) {
  $available = @(Get-PatchVersions $BaseDir)
  if ($available.Count -eq 0) { Stop-Mod "No mod patches in $BaseDir. Run the Brew & Build setup again." }
  $clean = "$TargetVersion".Trim().TrimStart('v') -replace '[-+].*$', ''
  $name = if ($available -contains $clean) { $clean } else { $available[0] }
  return (Join-Path $BaseDir "patches\$name\brew-and-build.patch")
}

# True when every patch in a release is for a newer T3 Code than this one. Such a release has
# nothing for this version; its changes arrive with the T3 Code update.
function Test-ReleaseMovedPast([string] $TargetVersion, [string] $BaseDir) {
  $available = @(Get-PatchVersions $BaseDir)
  $clean = "$TargetVersion".Trim().TrimStart('v') -replace '[-+].*$', ''
  return [bool] ($available.Count -gt 0 -and $clean -match '^\d+\.\d+\.\d+$' -and [version] $available[-1] -gt [version] $clean)
}

function Get-PatchHash([string] $TargetVersion,[string] $BaseDir = $PSScriptRoot) { Get-FileSha (Resolve-PatchForVersion $TargetVersion $BaseDir) }

function Get-RunningUnder([string] $Dir) {
  if (-not (Test-Path -LiteralPath $Dir)) { return @() }
  $prefix = (Resolve-Path -LiteralPath $Dir).Path.TrimEnd('\') + '\'
  @(Get-CimInstance Win32_Process -Filter "Name LIKE 'T3 Code%'" -ErrorAction SilentlyContinue |
      Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) })
}

function Get-OverlayState($Info, [string] $PatchRoot = $PSScriptRoot) {
  $state = Read-JsonFile $StateFile
  $built = $state -and (Test-Path -LiteralPath (Join-Path $OverlayDir $state.exe))
  [pscustomobject]@{
    State = $state
    Built = [bool] $built
    Current = [bool] ($built -and $state.stockFingerprint -eq $Info.fingerprint -and $state.patchSha256 -eq (Get-PatchHash $Info.version $PatchRoot))
    # Opening only needs a build for the installed T3 Code; a newer patch is an update, not a blocker.
    Launchable = [bool] ($built -and $state.stockFingerprint -eq $Info.fingerprint)
  }
}

# Any process started from the mod's app folder, not only T3 Code itself, keeps it from being replaced.
function Wait-OverlayFree {
  if (-not (Test-Path -LiteralPath $OverlayDir)) { return }
  $prefix = (Resolve-Path -LiteralPath $OverlayDir).Path.TrimEnd('\') + '\'
  $reported = $false
  for ($i = 0; $i -lt 60; $i++) {
    $busy = @(Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
        Where-Object { $_.ExecutablePath -and $_.ExecutablePath.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase) })
    if ($busy.Count -eq 0) { return }
    if (-not $reported) {
      Write-Note "Waiting for: $(($busy | ForEach-Object Name | Sort-Object -Unique) -join ', ')"
      $reported = $true
    }
    Start-Sleep -Seconds 1
  }
  Stop-Mod "These programs from the mod's app folder are still running: $(($busy | ForEach-Object Name | Sort-Object -Unique) -join ', ')."
}

# --- Source checkout ---------------------------------------------------------------------------
function Sync-Upstream($Info, [string] $Patch) {
  $git = Get-Git
  if (-not (Test-Path -LiteralPath (Join-Path $RepoDir '.git'))) {
    Write-Step "Cloning $UpstreamUrl (partial clone, files download on demand)"
    New-Item -ItemType Directory -Force -Path (Split-Path $RepoDir) | Out-Null
    Invoke-Native $git @('-c', 'core.longpaths=true', 'clone', '--filter=blob:none', '--no-checkout', $UpstreamUrl, $RepoDir) | Out-Null
  }
  Invoke-Native $git @('-C', $RepoDir, 'config', 'core.longpaths', 'true') | Out-Null
  Invoke-Native $git @('-C', $RepoDir, 'config', 'core.autocrlf', 'false') | Out-Null
  # git am and its cleanup need an identity; keep it local to this cache, never global.
  Invoke-Native $git @('-C', $RepoDir, 'config', 'user.name', 't3-mod') | Out-Null
  Invoke-Native $git @('-C', $RepoDir, 'config', 'user.email', 't3-mod@localhost') | Out-Null

  # The app records an abbreviated hash, so resolve it against full history.
  $commit = $Info.commit
  $full = & $git -C $RepoDir rev-parse --verify --quiet "$commit^{commit}"
  if ($LASTEXITCODE -ne 0) {
    Write-Step 'Fetching new upstream commits'
    Invoke-Native $git @('-C', $RepoDir, 'fetch', '--quiet', 'origin') | Out-Null
    $full = & $git -C $RepoDir rev-parse --verify --quiet "$commit^{commit}"
  }
  if ($LASTEXITCODE -ne 0) {
    Invoke-Native $git @('-C', $RepoDir, 'fetch', '--quiet', 'origin', "refs/tags/v$($Info.version):refs/tags/v$($Info.version)") -AllowFailure | Out-Null
    $full = & $git -C $RepoDir rev-parse --verify --quiet "$commit^{commit}"
  }
  if ($LASTEXITCODE -ne 0) { Stop-Mod "Upstream commit $commit (T3 Code $($Info.version)) was not found in $UpstreamUrl." }

  Write-Step "Checking out upstream $commit"
  if (Test-Path -LiteralPath (Join-Path $RepoDir '.git\rebase-apply')) {
    Invoke-Native $git @('-C', $RepoDir, 'am', '--abort') -AllowFailure | Out-Null
  }
  Invoke-Native $git @('-C', $RepoDir, 'checkout', '--quiet', '--force', '--detach', $full) | Out-Null
  # node_modules and build output are ignored, so a clean keeps the dependency cache.
  Invoke-Native $git @('-C', $RepoDir, 'clean', '-fdq') | Out-Null

  # A 3-way merge needs the files as they were where the patch was made. A partial clone has not
  # downloaded them and git does not fetch them for a merge, so read each one at that commit first.
  $baseFile = Join-Path (Split-Path $Patch) 'base.txt'
  if (Test-Path -LiteralPath $baseFile) {
    $base = (Get-Content -LiteralPath $baseFile -TotalCount 1).Trim()
    Write-Step "Fetching the files the patch was made against ($($base.Substring(0, 12)))"
    $paths = Select-String -LiteralPath $Patch -Pattern '^diff --git a/(.+?) b/' |
      ForEach-Object { $_.Matches[0].Groups[1].Value } | Sort-Object -Unique
    ($paths | ForEach-Object { "${base}:$_" }) | & $git -C $RepoDir cat-file --batch | Out-Null
  }

  Write-Step 'Applying the mod patch'
  $identity = @('-c', 'user.name=t3-mod', '-c', 'user.email=t3-mod@localhost')
  if ((Invoke-Native $git ($identity + @('-C', $RepoDir, 'am', '--quiet', '--3way', $Patch)) -AllowFailure) -eq 0) {
    Write-Ok 'Applied with git am.'
    return $full
  }
  Invoke-Native $git @('-C', $RepoDir, 'am', '--abort') -AllowFailure | Out-Null
  Write-Note 'git am could not apply the commits; trying git apply --3way.'
  if ((Invoke-Native $git @('-C', $RepoDir, 'apply', '--3way', $Patch) -AllowFailure) -eq 0) {
    Write-Ok 'Applied with git apply --3way.'
    return $full
  }
  $conflicts = @(& $git -C $RepoDir diff --name-only --diff-filter=U)
  $detail = if ($conflicts.Count -gt 0) { " Conflicting files: $($conflicts -join ', ')." } else { '' }
  Invoke-Native $git @('-C', $RepoDir, 'checkout', '--quiet', '--force', '--detach', $full) | Out-Null
  Stop-Mod ("The patch no longer applies to T3 Code $($Info.version) ($commit).$detail " +
    'Wait for a Brew & Build update that supports this T3 Code version; your current version keeps working.') 3
}

function Build-Bundles($Info) {
  $vp = Get-VitePlus
  $node = Get-Node
  # Build-time values the official client bakes in, taken from your installed app.
  $env:APP_VERSION = $Info.version
  foreach ($property in $Info.publicEnv.PSObject.Properties) {
    [Environment]::SetEnvironmentVariable($property.Name, [string] $property.Value, 'Process')
  }
  foreach ($name in @('VITE_HTTP_URL', 'VITE_WS_URL', 'VITE_DEV_SERVER_URL')) { Remove-Item "Env:$name" -ErrorAction SilentlyContinue }
  if (@($Info.publicEnv.PSObject.Properties).Count -eq 0) {
    Write-Note 'No T3 Connect settings found in the installed app; T3 Connect sign-in will be off in the mod.'
  }

  Write-Step 'Installing dependencies (vp i)'
  Invoke-Native $vp @('i') $RepoDir | Out-Null
  # Stale hashed chunks or copied client assets from an earlier build cause EEXIST during copyfile.
  $staleDirs = @('apps\server\dist', 'apps\web\dist', 'apps\desktop\dist', 'apps\desktop\dist-electron')
  foreach ($dir in $staleDirs) {
    $fullDir = Join-Path $RepoDir $dir
    if (Test-Path -LiteralPath $fullDir) {
      Remove-Item -LiteralPath $fullDir -Recurse -Force -ErrorAction SilentlyContinue
      if (Test-Path -LiteralPath $fullDir) {
        cmd /c "rmdir /s /q ""$fullDir""" 2>$null | Out-Null
      }
    }
  }
  # The patch leaves the catalogs out, and upstream's own catalogs already hold every message the
  # app ships. Generating adds the mod's few new messages with their English text as the value, which
  # the app shows anyway for a message a catalog lacks. It costs about 10 seconds; "regenerateTranslations": "on"
  # in config.json brings it back.
  if ((Get-ConfigValue 'regenerateTranslations') -eq 'on') {
    Write-Step 'Regenerating translation catalogs'
    Invoke-Native $vp @('run', 'i18n:generate') (Join-Path $RepoDir 'apps\web') | Out-Null
  } else {
    if ($script:StepLog) { Write-LogLine 'Skipped translation catalogs (upstream catalogs are used as they are).' }
  }
  # Source maps are only for debugging the app in developer tools. "webSourceMaps": "on" in
  # config.json keeps them.
  if ((Get-ConfigValue 'webSourceMaps') -eq 'on') { Remove-Item Env:T3CODE_WEB_SOURCEMAP -ErrorAction SilentlyContinue }
  else { $env:T3CODE_WEB_SOURCEMAP = '0' }
  Write-Step 'Building the desktop, server, and web bundles (JavaScript only, no native code)'
  Invoke-Native $vp @('run', 'build:desktop') $RepoDir | Out-Null
  $brand = if ($Info.version -match 'nightly') { 'nightly' } else { 'production' }
  Invoke-Native $node @('scripts/apply-web-brand-assets.ts', $brand, 'apps/server/dist/client') $RepoDir | Out-Null
}

function Set-ExecutableIcon([string] $ExePath, [string] $IcoPath) {
  if (-not (Test-Path -LiteralPath $ExePath) -or -not (Test-Path -LiteralPath $IcoPath)) { return }
  if (-not ('T3ModPeIcon.Patcher' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.IO;
using System.Runtime.InteropServices;

namespace T3ModPeIcon {
  public static class Patcher {
    [DllImport("kernel32.dll", SetLastError = true, CharSet = CharSet.Unicode)]
    static extern IntPtr BeginUpdateResourceW(string pFileName, bool bDeleteExistingResources);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool UpdateResourceW(IntPtr hUpdate, IntPtr lpType, IntPtr lpName, ushort wLanguage, byte[] lpData, uint cbData);
    [DllImport("kernel32.dll", SetLastError = true)]
    static extern bool EndUpdateResourceW(IntPtr hUpdate, bool fDiscard);

    public static void ApplyIcon(string exePath, string icoPath) {
      byte[] ico = File.ReadAllBytes(icoPath);
      if (ico.Length < 6) return;
      ushort count = BitConverter.ToUInt16(ico, 4);
      if (count == 0 || ico.Length < 6 + count * 16) return;

      IntPtr h = BeginUpdateResourceW(exePath, false);
      if (h == IntPtr.Zero) return;
      bool ok = false;
      try {
        using (var grp = new MemoryStream())
        using (var bw = new BinaryWriter(grp)) {
          bw.Write((ushort)0);
          bw.Write((ushort)1);
          bw.Write(count);
          for (ushort i = 0; i < count; i++) {
            int off = 6 + i * 16;
            uint bytesInRes = BitConverter.ToUInt32(ico, off + 8);
            uint imgOffset = BitConverter.ToUInt32(ico, off + 12);
            if (imgOffset + bytesInRes > (uint)ico.Length) return;
            byte[] frame = new byte[bytesInRes];
            Buffer.BlockCopy(ico, (int)imgOffset, frame, 0, (int)bytesInRes);
            ushort iconId = (ushort)(i + 1);
            if (!UpdateResourceW(h, (IntPtr)3, (IntPtr)iconId, 1033, frame, bytesInRes)) return;
            bw.Write(ico, off, 12);
            bw.Write(iconId);
          }
          bw.Flush();
          byte[] grpBytes = grp.ToArray();
          if (!UpdateResourceW(h, (IntPtr)14, (IntPtr)1, 1033, grpBytes, (uint)grpBytes.Length)) return;
          ok = true;
        }
      } finally {
        EndUpdateResourceW(h, !ok);
      }
    }
  }
}
'@ -ErrorAction SilentlyContinue
  }
  try { [T3ModPeIcon.Patcher]::ApplyIcon($ExePath, $IcoPath) } catch {}
}

function Set-ShortcutAppUserModelId([string] $LinkPath, [string] $AppId) {
  if (-not (Test-Path -LiteralPath $LinkPath)) { return }
  if (-not ('T3ModShortcutAumid.Setter' -as [type])) {
    Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;

namespace T3ModShortcutAumid {
  [StructLayout(LayoutKind.Sequential, Pack = 4)]
  public struct PropertyKey {
    public Guid fmtid;
    public uint pid;
  }

  [StructLayout(LayoutKind.Explicit)]
  public struct PropVariant {
    [FieldOffset(0)] public ushort vt;
    [FieldOffset(8)] public IntPtr pwszVal;
  }

  [ComImport, Guid("886D8EEB-8CF2-4446-8D02-CDBA1DBDCF99"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IPropertyStore {
    int GetCount(out uint cProps);
    int GetAt(uint iProp, out PropertyKey pkey);
    int GetValue(ref PropertyKey key, out PropVariant pv);
    int SetValue(ref PropertyKey key, ref PropVariant pv);
    int Commit();
  }

  [ComImport, Guid("0000010b-0000-0000-C000-000000000046"), InterfaceType(ComInterfaceType.InterfaceIsIUnknown)]
  interface IPersistFile {
    void GetClassID(out Guid pClassID);
    int IsDirty();
    void Load([MarshalAs(UnmanagedType.LPWStr)] string pszFileName, uint dwMode);
    void Save([MarshalAs(UnmanagedType.LPWStr)] string pszFileName, [MarshalAs(UnmanagedType.Bool)] bool fRemember);
    void SaveCompleted([MarshalAs(UnmanagedType.LPWStr)] string pszFileName);
    void GetCurFile([MarshalAs(UnmanagedType.LPWStr)] out string ppszFileName);
  }

  [ComImport, Guid("00021401-0000-0000-C000-000000000046")]
  class ShellLink {}

  public static class Setter {
    [DllImport("ole32.dll")]
    static extern int PropVariantClear(ref PropVariant pvar);

    public static void SetAumid(string linkPath, string appId) {
      var link = new ShellLink();
      var pf = (IPersistFile)link;
      pf.Load(linkPath, 2); // STGM_READWRITE
      var store = (IPropertyStore)link;
      var key = new PropertyKey { fmtid = new Guid("9F4C2855-9F79-4B39-A8D0-E1D42DE1D5F3"), pid = 5 };
      var pv = new PropVariant { vt = 31, pwszVal = Marshal.StringToCoTaskMemUni(appId) }; // VT_LPWSTR
      try {
        store.SetValue(ref key, ref pv);
        store.Commit();
        pf.Save(linkPath, true);
      } finally {
        PropVariantClear(ref pv);
        Marshal.ReleaseComObject(link);
      }
    }
  }
}
'@ -ErrorAction SilentlyContinue
  }
  try { [T3ModShortcutAumid.Setter]::SetAumid($LinkPath, $AppId) } catch {}
}

function New-Overlay([string] $StockDir, $Info, [string] $staging, [string] $AssetsRoot = $PSScriptRoot, [string] $BundleRoot = $RepoDir) {
  Write-Step 'Writing the patched app copy'
  $overlayArgs = if ($BundleRoot -and $BundleRoot -ne $RepoDir) { @('overlay', $StockDir, $staging, $RepoDir, $BundleRoot) } else { @('overlay', $StockDir, $staging, $RepoDir) }
  $summary = Invoke-Helper $overlayArgs
  foreach ($archive in $summary.archives) {
    Write-Ok "$($archive.archive): replaced $($archive.replaced) ($($archive.files) files), $($archive.unpacked) native files kept"
  }
  $assetsDir = Join-Path $AssetsRoot 'assets'
  $stagingResources = Join-Path $staging 'resources'
  if (Test-Path -LiteralPath $stagingResources) {
    $customIco = Join-Path $assetsDir 'app.ico'
    $customPng = Join-Path $assetsDir 'app.png'
    if (Test-Path -LiteralPath $customIco) {
      Copy-Item -LiteralPath $customIco -Destination (Join-Path $stagingResources 'icon.ico') -Force
      Set-ExecutableIcon (Join-Path $staging $Info.exe) $customIco
    }
    if (Test-Path -LiteralPath $customPng) { Copy-Item -LiteralPath $customPng -Destination (Join-Path $stagingResources 'icon.png') -Force }
  }
}

# Windows releases files a moment after their processes exit, so a fresh quit needs retries.
function Move-Folder([string] $From, [string] $To) {
  for ($attempt = 1; ; $attempt++) {
    # A rename either happens whole or not at all, unlike Move-Item on a folder in use.
    try { [IO.Directory]::Move($From, $To); return }
    catch { if ($attempt -ge 15) { throw } Start-Sleep -Seconds 2 }
  }
}

function Remove-Folder([string] $Dir) {
  if (Test-Path -LiteralPath $Dir) { Remove-Item -LiteralPath $Dir -Recurse -Force -ErrorAction SilentlyContinue }
}

function Install-Overlay([string] $Staging, [string] $StockDir, $Info, [string] $Commit, [string] $PatchSha, [string] $Release) {
  $running = @(Get-RunningUnder $OverlayDir)
  if ($running.Count -gt 0) { Stop-Mod "$ShortcutName is running. Quit it, then run t3-mod update again." }
  Remove-Folder $OldDir
  if (Test-Path -LiteralPath $OverlayDir) { Move-Folder $OverlayDir $OldDir }
  try { Move-Folder $Staging $OverlayDir }
  catch {
    if (Test-Path -LiteralPath $OldDir) { Move-Folder $OldDir $OverlayDir }
    throw
  }

  Write-JsonFile $StateFile ([ordered]@{
      modRelease = $Release
      stockApp = $StockDir
      exe = $Info.exe
      stockVersion = $Info.version
      stockCommit = $Info.commit
      upstreamCommit = $Commit
      stockFingerprint = $Info.fingerprint
      patchSha256 = $PatchSha
      builtAt = (Get-Date).ToString('o')
    })
}

function Build-Overlay([string] $StockDir, $Info, [string] $Commit, [string] $PatchSha, [string] $Release,
  [string] $BundleRoot = $RepoDir, [string] $AssetsRoot = $PSScriptRoot) {
  New-Overlay $StockDir $Info "$OverlayDir.new" $AssetsRoot $BundleRoot
  Install-Overlay "$OverlayDir.new" $StockDir $Info $Commit $PatchSha $Release
}

# --- Windows integration -----------------------------------------------------------------------
function Install-ModFiles {
  if ((Resolve-Path -LiteralPath $PSScriptRoot).Path -eq $ModCopy) { return }
  Set-Config 'sourceDir' (Resolve-Path -LiteralPath $PSScriptRoot).Path
  # Installing is an explicit choice of what to run, so forget an earlier download.
  Set-Config 'releaseDir' ''
  Write-Step "Copying the mod to $ModCopy"
  if (Test-Path -LiteralPath $ModCopy) { Remove-Item -LiteralPath $ModCopy -Recurse -Force }
  Copy-ModFiles $PSScriptRoot $ModMarkerFiles
}

function Copy-ModFiles([string] $From, [string[]] $Items) {
  New-Item -ItemType Directory -Force -Path $ModCopy | Out-Null
  foreach ($item in $Items) {
    $source = Join-Path $From $item
    if (Test-Path -LiteralPath $source) { Copy-Item -LiteralPath $source -Destination $ModCopy -Recurse -Force }
  }
}

# The only readers and writers of the user PATH, so tests can replace them.
function Get-UserPath { [Environment]::GetEnvironmentVariable('Path', 'User') }
function Set-UserPath([string] $Value) { [Environment]::SetEnvironmentVariable('Path', $Value, 'User') }

function Install-Shim {
  New-Item -ItemType Directory -Force -Path $BinDir | Out-Null
  # bin and mod sit side by side. %~dp0 keeps the file pure ASCII, so a Windows user name with
  # accents or non-Latin letters cannot be turned into question marks.
  $shim = "@echo off`r`npowershell.exe -NoProfile -ExecutionPolicy Bypass -File `"%~dp0..\mod\t3-mod.ps1`" %*`r`n"
  [IO.File]::WriteAllText((Join-Path $BinDir 't3-mod.cmd'), $shim, [Text.Encoding]::ASCII)

  $entries = @((Get-UserPath) -split ';' | Where-Object { $_ })
  if ($entries -notcontains $BinDir) {
    Set-UserPath (($entries + $BinDir) -join ';')
    Write-Ok "Added $BinDir to your user PATH (open a new terminal to use t3-mod)."
  }
}

function Update-IconCache {
  try {
    if (-not ('T3ModShell.IconRefresh' -as [type])) {
      Add-Type -Namespace T3ModShell -Name IconRefresh -MemberDefinition '[System.Runtime.InteropServices.DllImport("shell32.dll")] public static extern void SHChangeNotify(int wEventId, uint uFlags, System.IntPtr dwItem1, System.IntPtr dwItem2);' -ErrorAction SilentlyContinue
    }
    [T3ModShell.IconRefresh]::SHChangeNotify(0x08000000, 0, [IntPtr]::Zero, [IntPtr]::Zero)
  } catch {}
  $ie4uinit = Join-Path $env:WINDIR 'System32\ie4uinit.exe'
  if (Test-Path -LiteralPath $ie4uinit) { Start-Process -FilePath $ie4uinit -ArgumentList '-show' -WindowStyle Hidden -ErrorAction SilentlyContinue }
}

function Install-Shortcut([string] $StockDir, $Info) {
  Write-Step 'Updating Start Menu shortcut'
  $shell = New-Object -ComObject WScript.Shell
  $link = $shell.CreateShortcut($ShortcutPath)
  # wscript.exe is a GUI-subsystem binary, so Windows 11 Terminal never opens a console window.
  $link.TargetPath = Join-Path $env:WINDIR 'System32\wscript.exe'
  $link.Arguments = "//B //Nologo `"$ModCopy\lib\launch-hidden.vbs`" `"$ModCopy\t3-mod.ps1`" launch"
  $link.WorkingDirectory = $ModCopy
  $customShortcutIco = Join-Path $ModCopy 'assets\app.ico'
  $customShortcutPng = Join-Path $ModCopy 'assets\app.png'
  # Cache-bust Windows Start Menu icon cache by using a content-hashed filename for the shortcut icon.
  $shortcutIconPath = $null
  if (Test-Path -LiteralPath $customShortcutIco) {
    $icoHash = (Get-FileHash -LiteralPath $customShortcutIco -Algorithm SHA256).Hash.Substring(0, 8).ToLowerInvariant()
    $hashedIco = Join-Path $ModCopy "assets\app-$icoHash.ico"
    Get-ChildItem -LiteralPath (Join-Path $ModCopy 'assets') -Filter 'app-*.ico' -ErrorAction SilentlyContinue |
      Where-Object { $_.FullName -ne $hashedIco } |
      Remove-Item -Force -ErrorAction SilentlyContinue
    Copy-Item -LiteralPath $customShortcutIco -Destination $hashedIco -Force
    $shortcutIconPath = $hashedIco
  }
  $link.IconLocation = if ($shortcutIconPath) { "$shortcutIconPath,0" } else { "$(Join-Path $StockDir $Info.exe),0" }
  $link.Description = 'Unofficial T3 Code overlay with the Token Telemetry Bar. Not affiliated with T3 Tools, Inc.'
  $link.Save()
  Set-ShortcutAppUserModelId $ShortcutPath 'com.t3tools.t3code.telemetry-mod'
  $overlayResources = Join-Path $OverlayDir 'resources'
  if (Test-Path -LiteralPath $overlayResources) {
    if (Test-Path -LiteralPath $customShortcutIco) {
      Copy-Item -LiteralPath $customShortcutIco -Destination (Join-Path $overlayResources 'icon.ico') -Force -ErrorAction SilentlyContinue
      if (@(Get-RunningUnder $OverlayDir).Count -eq 0) {
        Set-ExecutableIcon (Join-Path $OverlayDir $Info.exe) $customShortcutIco
      }
    }
    if (Test-Path -LiteralPath $customShortcutPng) { Copy-Item -LiteralPath $customShortcutPng -Destination (Join-Path $overlayResources 'icon.png') -Force -ErrorAction SilentlyContinue }
  }
  Update-IconCache
  Write-Ok "Start Menu shortcut: $ShortcutName"
}

function Show-Message([string] $Text, [int] $Buttons = 0) {
  $shell = New-Object -ComObject WScript.Shell
  # 0x30: warning icon. Returns 6 for Yes, 7 for No, 1 for OK.
  return $shell.Popup($Text, 0, $ShortcutName, 0x30 + $Buttons)
}

# --- Preflight ---------------------------------------------------------------------------------
# Runs a program with a time limit and returns its stdout, or $null when it fails or hangs.
function Get-ProbeOutput([string] $Exe, [string] $Arguments) {
  try {
    $info = New-Object Diagnostics.ProcessStartInfo $Exe, $Arguments
    $info.UseShellExecute = $false
    $info.CreateNoWindow = $true
    $info.RedirectStandardOutput = $true
    $info.RedirectStandardError = $true
    $process = [Diagnostics.Process]::Start($info)
    $stdout = $process.StandardOutput.ReadToEndAsync()
    $null = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit(15000)) { $process.Kill(); return $null }
    if ($process.ExitCode -ne 0) { return $null }
    return $stdout.Result
  } catch { return $null }
}

function Find-Program([string] $Name, [string[]] $Fallbacks = @()) {
  $command = Get-Command $Name -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
  if ($command) { return $command.Source }
  return $Fallbacks | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
}

# Reports what is ready and what is optional. It reads only, and never prints account details.
function Invoke-Preflight {
  $lines = @()
  $stockVersion = $null
  try {
    $stockDir = Find-StockApp
    $manifest = Get-ChildItem -LiteralPath $stockDir -Filter '*.exe' | Where-Object Name -like 'T3*' | Select-Object -First 1
    if ($manifest) { $stockVersion = $manifest.VersionInfo.ProductVersion }
    $supported = @(Get-PatchVersions)
    $matched = $supported | Where-Object { $stockVersion -and $stockVersion.StartsWith($_) } | Select-Object -First 1
    if ($matched) { $lines += "[ok]       T3 Code $matched" }
    else { $lines += "[check]    T3 Code $stockVersion found. This release is made for $($supported -join ', '): update T3 Code first." }
  } catch { $lines += "[required] T3 Code $(@(Get-PatchVersions) -join ' or ') was not found. Install it from https://t3.codes" }

  $git = Find-Program 'git' @("$env:ProgramFiles\Git\cmd\git.exe")
  $lines += if ($git) { '[ok]       Git' } else { '[required] Git for Windows. In PowerShell: winget install --id Git.Git -e' }
  $vp = Find-Program 'vp' @("$env:LOCALAPPDATA\vite-plus\bin\vp.exe")
  $lines += if ($vp) { '[ok]       Vite+ (vp)' } else { '[required] Vite+. In PowerShell: irm https://vite.plus/ps1 | iex' }

  $claude = Find-Program 'claude'
  if (-not $claude) { $lines += '[optional] Claude Code not found. Only its quota readout needs it.' }
  else {
    $status = Get-ProbeOutput $claude 'auth status'
    $lines += if ($status -match '"loggedIn"\s*:\s*true') { '[ok]       Claude Code signed in' }
    else { '[optional] For the Claude quota readout, run: claude auth login' }
  }
  $agy = Find-Program 'agy' @("$env:LOCALAPPDATA\agy\bin\agy.exe")
  if (-not $agy) { $lines += '[optional] Antigravity CLI (agy) not found. Only its quota readout needs it.' }
  else {
    $lines += if (Get-ProbeOutput $agy 'usage --json') { '[ok]       Antigravity CLI signed in' }
    else { '[optional] For the Antigravity quota readout, run agy and sign in.' }
  }
  $lines | ForEach-Object { Write-Output $_ }
}

# --- Commands ----------------------------------------------------------------------------------
function Invoke-Update {
  $stockDir = Find-StockApp
  $info = Get-StockInfo $stockDir
  Write-Step "Found T3 Code $($info.version) (upstream $($info.commit)) in $stockDir"
  # The newest copy of the mod wins: this one, the folder you installed from, or a downloaded release.
  $sourceDir = Get-SourceDir
  $from = if ($sourceDir -and (Test-NewerRelease (Get-ReleaseVersion $sourceDir) (Get-ReleaseVersion $PSScriptRoot))) { $sourceDir } else { $PSScriptRoot }
  $overlay = Get-OverlayState $info $from
  if ($overlay.Current -and -not $Force) {
    Write-Ok 'The mod is already up to date for this T3 Code version. Use -Force to rebuild.'
    return
  }
  Remove-Item -LiteralPath $PreparedFile -Force -ErrorAction SilentlyContinue
  $patch = Resolve-PatchForVersion $info.version $from
  $commit = Sync-Upstream $info $patch
  Build-Bundles $info
  Build-Overlay $stockDir $info $commit (Get-FileSha $patch) (Get-ReleaseVersion $from) -AssetsRoot $from
  # Keep the installed copy's scripts and patches in step with the app just built from them.
  if ($from -ne $PSScriptRoot -and (Test-Path -LiteralPath $ModCopy)) { Copy-ModFiles $from $ModMarkerFiles }
  Remove-Folder $OldDir
  Write-Host ''
  Write-Ok "Done. Open `"$ShortcutName`" from the Start Menu, or run: t3-mod launch"
}

# Fetches a newer release when there is one, without letting a failed check stop what follows.
function Get-LatestRelease([switch] $FailOnBadRelease) {
  try { $result = Sync-ModRelease }
  catch {
    if ($FailOnBadRelease) { throw }
    Write-Note $_.Exception.Message
    return
  }
  if ($result.status -eq 'offline') { Write-Note "Could not check GitHub for a newer release: $($result.message)" }
  return $result
}

function Invoke-Updates {
  if ($Setting) {
    if (@('on', 'off') -notcontains $Setting.ToLowerInvariant()) { Stop-Mod 'Use: t3-mod updates on, or: t3-mod updates off' }
    Set-Config 'releaseUpdates' $Setting.ToLowerInvariant()
    Write-Ok "Automatic updates from GitHub are $($Setting.ToLowerInvariant())."
    return
  }
  $result = Get-LatestRelease -FailOnBadRelease
  $state = Read-JsonFile $StateFile
  $installed = if ($state -and $state.PSObject.Properties['modRelease']) { $state.modRelease } else { 'not built yet' }
  Write-Host "Installed  $installed"
  switch ($result.status) {
    'off' { Write-Host 'Updates    off (turn on with: t3-mod updates on)' }
    'offline' { Write-Host 'Updates    could not be checked; try again later' }
    default {
      $newest = Get-ReleaseVersion (Get-SourceDir)
      if (Test-NewerRelease $newest $installed) {
        Write-Host "Updates    $newest is ready to build: use Update & Restart in the app, or run t3-mod update"
      } else { Write-Host 'Updates    you have the latest release' }
    }
  }
}

function Invoke-Install {
  Write-Step 'Checking prerequisites'
  Invoke-Preflight | ForEach-Object { Write-Host "    $_" }
  Get-Git | Out-Null
  Get-VitePlus | Out-Null
  Get-Node | Out-Null
  Install-ModFiles
  Install-Shim
  $stockDir = Find-StockApp
  Install-Shortcut $stockDir (Get-StockInfo $stockDir)
  Invoke-Update
}

function Invoke-Status {
  $stockDir = Find-StockApp
  $info = Get-StockInfo $stockDir
  $overlay = Get-OverlayState $info
  $state = $overlay.State
  $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
  $integrity = if ($info.fuses -and $info.fuses.EnableEmbeddedAsarIntegrityValidation) { 'ON (overlay unsupported)' } else { 'off' }

  Write-Host "$ShortcutName $(Get-ReleaseVersion $PSScriptRoot) (unofficial; not affiliated with T3 Tools, Inc.)"
  Write-Host ''
  Write-Host 'Installed T3 Code'
  Write-Host "  Folder           $stockDir"
  Write-Host "  Version          $($info.version)"
  Write-Host "  Upstream commit  $($info.commit)"
  Write-Host "  Asar integrity   $integrity"
  Write-Host "  T3 Connect keys  $(@($info.publicEnv.PSObject.Properties).Count) found"
  Write-Host ''
  Write-Host 'Mod overlay'
  if ($overlay.Built) {
    Write-Host "  Built for        T3 Code $($state.stockVersion) ($($state.stockCommit)) on $($state.builtAt)"
    Write-Host "  Patch            $(if ($state.patchSha256 -eq (Get-PatchHash $info.version)) { 'current' } else { 'changed since the build' })"
  } else {
    Write-Host '  Built for        (not built yet)'
  }
  $status = if ($overlay.Current) { 'ACTIVE, up to date' } elseif ($overlay.Built) { 'STALE: run t3-mod update' } else { 'NOT BUILT: run t3-mod update' }
  Write-Host "  Status           $status"
  Write-Host "  Release          $(if ($state -and $state.PSObject.Properties['modRelease']) { $state.modRelease } else { 'none' })"
  Write-Host "  Auto-updates     $(if ((Get-ConfigValue 'releaseUpdates') -eq 'off') { 'off' } else { "on, from github.com/$ReleaseRepo" })"
  Write-Host "  Folder           $OverlayDir"
  Write-Host "  Running          $(if (@(Get-RunningUnder $OverlayDir).Count -gt 0) { 'yes' } else { 'no' })"
  Write-Host ''
  Write-Host 'Windows integration'
  Write-Host "  Command          $(if (Test-Path -LiteralPath (Join-Path $BinDir 't3-mod.cmd')) { Join-Path $BinDir 't3-mod.cmd' } else { 'not installed' })"
  Write-Host "  On user PATH     $(if (@($userPath -split ';') -contains $BinDir) { 'yes' } else { 'no' })"
  Write-Host "  Shortcut         $(if (Test-Path -LiteralPath $ShortcutPath) { $ShortcutPath } else { 'not installed' })"
}

function Enter-Busy {
  $created = $false
  return New-Object Threading.Mutex($false, $BusyName, [ref] $created)
}

function Test-Busy {
  $existing = $null
  if (-not [Threading.Mutex]::TryOpenExisting($BusyName, [ref] $existing)) { return $false }
  $existing.Dispose()
  return $true
}

function Invoke-Launch {
  # Opening the app now would block the folder swap, and the installer opens it when done.
  if (Test-Busy) {
    Show-Message "$ShortcutName is being installed or updated. It opens by itself when that finishes." | Out-Null
    return
  }
  $stockDir = Find-StockApp
  $info = Get-StockInfo $stockDir
  $overlay = Get-OverlayState $info
  $stockExe = Join-Path $stockDir $info.exe
  if (-not $overlay.Launchable) {
    $reason = if (-not $overlay.Built) { 'The mod has not been built yet.' }
    elseif ($overlay.State.stockVersion -ne $info.version) { "T3 Code was updated to $($info.version)." }
    else { "The files of your installed T3 Code $($info.version) changed since the mod was built (a repair or another add-on can do this)." }
    $answer = Show-Message "$reason Run 't3-mod update' in a terminal to rebuild the mod.`n`nOpen the stock T3 Code now?" 4
    if ($answer -eq 6) { Start-Process -FilePath $stockExe }
    return
  }
  # Both apps share one Electron profile, so a running stock app would swallow this launch.
  if (@(Get-RunningUnder $stockDir).Count -gt 0) {
    Show-Message 'T3 Code is already open. Quit it (including the tray icon), then open the mod again.' | Out-Null
    return
  }
  Start-ModApp
}

# The in-app updater finds t3-mod through T3MOD_CLI, so updates rebuild the mod instead of
# leaving the stock app in its place.
function Start-ModApp {
  $state = Read-JsonFile $StateFile
  if (-not $state) { Stop-Mod 'The mod has not been built yet. Run t3-mod update.' }
  $env:T3MOD_CLI = Join-Path $ModCopy 't3-mod.ps1'
  # Distinct AppUserModelID so Windows 11 taskbar uses our overlay icon instead of stock T3 Code's shortcut icon.
  $env:T3CODE_DESKTOP_APP_USER_MODEL_ID = 'com.t3tools.t3code.telemetry-mod'
  foreach ($name in @('T3CODE_DISABLE_AUTO_UPDATE', 'NODE_OPTIONS', 'ELECTRON_RUN_AS_NODE', 'ELECTRON_NO_ASAR')) { Remove-Item "Env:$name" -ErrorAction SilentlyContinue }
  # Not the app folder: processes the app starts inherit this, and the next update replaces that folder.
  Start-Process -FilePath (Join-Path $OverlayDir $state.exe) -WorkingDirectory $Root
}

function Get-ModChangelogSummary([string] $BaseDir) {
  $candidates = @()
  if ($BaseDir) { $candidates += (Join-Path $BaseDir 'CHANGELOG.md') }
  $candidates += (Join-Path $PSScriptRoot 'CHANGELOG.md')
  foreach ($path in $candidates) {
    if (-not (Test-Path -LiteralPath $path)) { continue }
    $lines = Get-Content -LiteralPath $path -Encoding UTF8
    $heading = $null
    $highlights = @()
    foreach ($line in $lines) {
      $trimmed = $line.Trim()
      if ($null -eq $heading) {
        if ($trimmed -match '^##\s+(.+)$') { $heading = $Matches[1].Trim() }
        continue
      }
      if ($trimmed -match '^##\s+') { break }
      if ($trimmed.StartsWith('- ')) {
        $title = ($trimmed.Substring(2) -replace '\*\*', '').Split(':')[0].Trim()
        if ($title) { $highlights += $title }
        if ($highlights.Count -ge 2) { break }
      }
    }
    if ($heading) {
      if ($highlights.Count -gt 0) { return "$heading`: $($highlights -join '; ')" }
      return $heading
    }
  }
  return $null
}

function Write-Result($Value) { Write-Output ($ResultPrefix + ($Value | ConvertTo-Json -Compress -Depth 4)) }

function Clear-PreparedUpdate {
  Remove-Item -LiteralPath $PreparedFile -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $PreparedPatchDir -Recurse -Force -ErrorAction SilentlyContinue
  Remove-Item -LiteralPath $NextDir -Recurse -Force -ErrorAction SilentlyContinue
}

# Who holds prepare.lock, for the log and the message when the wait runs out.
function Get-LockHolder {
  try {
    $stream = [IO.File]::Open($PrepareLockFile, 'Open', 'Read', 'ReadWrite')
    try { $text = (New-Object IO.StreamReader($stream)).ReadToEnd().Trim() } finally { $stream.Dispose() }
    $holderPid = [int] $text
    $process = Get-Process -Id $holderPid -ErrorAction SilentlyContinue
    if (-not $process) { return "process $holderPid, which is no longer running" }
    return ('{0} (process {1}, running for {2:n0}s)' -f $process.ProcessName, $holderPid, ((Get-Date) - $process.StartTime).TotalSeconds)
  } catch { return 'a process that could not be identified' }
}

# Returns the held lock, or $null when someone else kept it past the time allowed.
function Lock-Prepare([int] $TimeoutSeconds) {
  New-Item -ItemType Directory -Force -Path (Split-Path $PrepareLockFile) | Out-Null
  $waiting = [Diagnostics.Stopwatch]::StartNew()
  $said = -1
  while ($true) {
    try {
      $stream = [IO.File]::Open($PrepareLockFile, 'OpenOrCreate', 'ReadWrite', 'Read')
      $stream.SetLength(0)
      $bytes = [Text.Encoding]::ASCII.GetBytes("$PID")
      $stream.Write($bytes, 0, $bytes.Length)
      $stream.Flush()
      return $stream
    } catch [IO.IOException] {
      if ($waiting.Elapsed.TotalSeconds -ge $TimeoutSeconds) {
        Write-LogLine "Gave up waiting for the prepare lock after $([int] $waiting.Elapsed.TotalSeconds)s; held by $(Get-LockHolder)"
        return $null
      }
      # The first line tells the app it is waiting on someone; the later ones show it is still alive.
      if ($TimeoutSeconds -gt 0 -and ($said -lt 0 -or $waiting.Elapsed.TotalSeconds -ge $said + 15)) {
        $holder = Get-LockHolder
        if ($said -lt 0) { Write-Step "Waiting for another build ($holder)" }
        else { Write-Host "    Still waiting for another build: $holder" }
        Write-LogLine "Waiting for the prepare lock ($([int] $waiting.Elapsed.TotalSeconds)s so far); held by $holder"
        $said = [Math]::Max(0, [int] $waiting.Elapsed.TotalSeconds)
      }
      Start-Sleep -Milliseconds 500
    }
  }
}

function Unlock-Prepare($Lock) {
  if (-not $Lock) { return }
  $Lock.Dispose()
  Remove-Item -LiteralPath $PrepareLockFile -Force -ErrorAction SilentlyContinue
}

# install and update rewrite the same build folder a background prepare may still be using.
function Invoke-Locked([scriptblock] $Action) {
  $lock = Lock-Prepare 0
  if (-not $lock) {
    Write-Step 'Waiting for a background build to finish'
    $lock = Lock-Prepare 1800
  }
  if (-not $lock) { Stop-Mod 'Another update is still being prepared.' }
  try { & $Action } finally { Unlock-Prepare $lock }
}

# The app gives up on a build that is silent for two minutes, so a lock held longer than that is
# reported with its holder instead of waiting out half an hour.
function Invoke-LockedPrepare {
  Start-StepLog $(if ($Version) { "prepare $Version" } else { 'prepare' })
  Switch-StepPhase 'Waiting for the prepare lock'
  $lock = Lock-Prepare 180
  if (-not $lock) {
    $reason = "Another update is still being prepared by $(Get-LockHolder)."
    Open-StepLog
    Write-LogLine "FAILED $reason"
    Stop-StepLog 'failed'
    Stop-Mod $reason
  }
  try {
    Invoke-Prepare
    Stop-StepLog 'done'
  } catch {
    # A build that failed leaves its log; a check that failed says so in one line.
    Open-StepLog
    Write-LogLine "FAILED $($_.Exception.Message)"
    if ($_.Exception -isnot [ModError]) { Write-LogLine "    $($_.ScriptStackTrace -replace "`r?`n", ' <- ')" }
    Stop-StepLog 'failed'
    throw
  } finally { Unlock-Prepare $lock }
}

# True when prepare left a complete app for exactly this stock install.
function Test-PreparedApp($Prepared, $Info) {
  [bool] ($Prepared -and $Prepared.PSObject.Properties['stockFingerprint'] -and
    $Prepared.stockFingerprint -eq $Info.fingerprint -and $Prepared.version -eq $Info.version -and
    (Test-Path -LiteralPath (Join-Path $NextDir $Info.exe)) -and
    (Test-Path -LiteralPath (Join-Path $NextDir 'resources\server.asar')))
}

# Builds the mod for an update before it installs: for -Version (a T3 Code release the app
# downloaded), or for a newer mod release or patch. Prints one T3MOD_RESULT line: status none
# (nothing to do), ready, or with -CheckOnly available. Exit 3 means the patch does not apply: a
# hold, not a failure.
function Invoke-Prepare {
  # A bad release is reported on a mod-only check; it must not stop preparing a new T3 Code.
  Switch-StepPhase 'Checking for a newer mod release'
  Get-LatestRelease -FailOnBadRelease:(-not $Version) | Out-Null
  Switch-StepPhase 'Reading the installed T3 Code'
  $stockDir = Find-StockApp
  $info = Get-StockInfo $stockDir
  Switch-StepPhase 'Deciding what to build'
  $target = if ($Version) { $Version.Trim().TrimStart('v') } else { $info.version }
  if ($target -notmatch '^[0-9A-Za-z.+-]+$') { Stop-Mod "Not a T3 Code version: $target" }
  $sourceDir = Get-SourceDir
  $patchRoot = if ($sourceDir) { $sourceDir } else { $PSScriptRoot }
  $patch = Resolve-PatchForVersion $target $patchRoot
  $patchSha = Get-FileSha $patch
  $release = Get-ReleaseVersion $sourceDir
  $state = Read-JsonFile $StateFile
  $overlay = Get-OverlayState $info
  if ($target -eq $info.version -and $overlay.Built -and $state.stockFingerprint -eq $info.fingerprint) {
    $installed = if ($state.PSObject.Properties['modRelease']) { [string] $state.modRelease } else { '' }
    # Releases decide when both are numbered, so one that changes only the scripts still arrives
    # and an equal or older one is never offered again. Otherwise the patch decides.
    $upToDate = if ((ConvertTo-ReleaseNumber $installed) -and (ConvertTo-ReleaseNumber $release)) { -not (Test-NewerRelease $release $installed) }
    else { $state.patchSha256 -eq $patchSha }
    if ($upToDate -or (Test-ReleaseMovedPast $target $patchRoot)) {
      Clear-PreparedUpdate
      Write-Result @{ status = 'none'; version = $target }
      return
    }
  }
  $prepared = Read-JsonFile $PreparedFile
  $summary = Get-ModChangelogSummary $sourceDir
  # A build for the installed T3 Code can be packed now; one for a newer release stages its bundles.
  $prebuild = $target -eq $info.version
  $stagedBundles = Join-Path $PreparedPatchDir 'bundles'
  # A build for a newer T3 Code is already staged; rebuilding this version would discard it and
  # leave the update that is about to finish without its bundles.
  $stagedNewer = $false
  if ($prepared -and $prepared.PSObject.Properties['version']) {
    try { $stagedNewer = ([version] $prepared.version) -gt ([version] $target) } catch { $stagedNewer = $false }
  }
  if ($prebuild -and $stagedNewer -and
    (Test-Path -LiteralPath (Join-Path $stagedBundles 'apps\server\dist')) -and
    (Test-Path -LiteralPath (Join-Path $stagedBundles 'apps\desktop\dist-electron'))) {
    Write-Result @{ status = 'none'; version = $target }
    return
  }
  $reusable = if ($prebuild) { Test-PreparedApp $prepared $info }
  else {
    (Test-Path -LiteralPath (Join-Path $stagedBundles 'apps\server\dist')) -and
    (Test-Path -LiteralPath (Join-Path $stagedBundles 'apps\desktop\dist-electron'))
  }
  if ($prepared -and $prepared.version -eq $target -and $prepared.patchSha256 -eq $patchSha -and
    "$(if ($prepared.PSObject.Properties['release']) { $prepared.release })" -eq "$release" -and $reusable) {
    Write-Result @{ status = 'ready'; version = $target; summary = $summary }
    return
  }
  if ($CheckOnly) {
    Write-Result @{ status = 'available'; version = $target; summary = $summary }
    return
  }

  Write-Output 'T3MOD_BUILDING'
  Open-StepLog
  # A packed app stands on its own and stays offered until its replacement is complete. Anything
  # else is read from the build folder, which this run is about to rewrite.
  if (-not ($prepared -and $prepared.PSObject.Properties['stockFingerprint'])) {
    Remove-Item -LiteralPath $PreparedFile -Force -ErrorAction SilentlyContinue
  }
  $newPatchDir = "$PreparedPatchDir.new"
  $newApp = "$NextDir.new"
  try {
    # finish installs the exact patches and bundles that prepare built, even if source changes meanwhile.
    Remove-Folder $newPatchDir
    New-Item -ItemType Directory -Force -Path (Join-Path $newPatchDir 'patches') | Out-Null
    Copy-Item -Path (Join-Path $patchRoot 'patches\*') -Destination (Join-Path $newPatchDir 'patches') -Recurse -Force
    $stagedPatch = Resolve-PatchForVersion $target $newPatchDir

    # A release's tag is the commit its app was built from (v0.1.13 is the commit 0.1.13 records).
    $build = if ($prebuild) { $info } else {
      [pscustomobject]@{ version = $target; commit = "v$target"; publicEnv = $info.publicEnv }
    }
    Write-Step "Preparing the mod for T3 Code $target"
    $commit = Sync-Upstream $build $stagedPatch
    Build-Bundles $build
    if ($prebuild) {
      New-Overlay $stockDir $info $newApp $patchRoot
    } else {
      foreach ($rel in @('apps\desktop\dist-electron', 'apps\server\dist')) {
        $srcBundle = Join-Path $RepoDir $rel
        $dstBundle = Join-Path $newPatchDir "bundles\$rel"
        New-Item -ItemType Directory -Force -Path (Split-Path $dstBundle) | Out-Null
        Copy-Item -LiteralPath $srcBundle -Destination $dstBundle -Recurse -Force
        Get-ChildItem -LiteralPath $dstBundle -Recurse -Filter '*.map' -File -ErrorAction SilentlyContinue |
          Remove-Item -Force -ErrorAction SilentlyContinue
      }
    }

    # Everything is built: replace the previous staging. Without prepared.json nothing is offered.
    Switch-StepPhase 'Replacing the staged build'
    Remove-Item -LiteralPath $PreparedFile -Force -ErrorAction SilentlyContinue
    Remove-Folder $PreparedPatchDir
    Move-Folder $newPatchDir $PreparedPatchDir
    Remove-Folder $NextDir
    $record = [ordered]@{
      version = $target
      upstreamCommit = $commit
      patchSha256 = $patchSha
      release = $release
      builtAt = (Get-Date).ToString('o')
    }
    if ($prebuild) {
      Move-Folder $newApp $NextDir
      $record['stockFingerprint'] = $info.fingerprint
    }
    Write-JsonFile $PreparedFile $record
  } finally {
    Remove-Folder $newPatchDir
    Remove-Folder $newApp
  }
  Write-Result @{ status = 'ready'; version = $target; summary = $summary }
}

# Waits for the installer to put -Version in place. Returns the installed app's info either way.
function Wait-StockInstall([string] $StockDir, [string] $Target) {
  $info = Get-StockInfo $StockDir
  if (-not $Target -or $info.version -eq $Target) { return $info }
  $deadline = (Get-Date).AddMinutes(10)
  while ((Get-Date) -lt $deadline) {
    Start-Sleep -Seconds 3
    try { $next = Get-StockInfo $StockDir } catch { continue }
    if ($next.version -ne $Target) { continue }
    # The installer may still be writing files; wait until they stop changing.
    Start-Sleep -Seconds 5
    try { $settled = Get-StockInfo $StockDir } catch { continue }
    if ($settled.fingerprint -eq $next.fingerprint) { return $settled }
  }
  return (Get-StockInfo $StockDir)
}

# The update splash is only for show: nothing here may fail the update.
function Start-UpdateSplash {
  try {
    Remove-Item -LiteralPath $SplashStatusFile, $SplashReadyFile, "$SplashStatusFile.shown" -Force -ErrorAction SilentlyContinue
    $script:SplashVersion = ''
    $sourceDir = Get-SourceDir
    $changelog = if ($sourceDir) { Join-Path $sourceDir 'CHANGELOG.md' } else { Join-Path $PSScriptRoot 'CHANGELOG.md' }
    if (Test-Path -LiteralPath $changelog) {
      $match = Select-String -LiteralPath $changelog -Pattern '^##\s+(v\S+)' | Select-Object -First 1
      if ($match) { $script:SplashVersion = $match.Matches[0].Groups[1].Value }
    }
    Set-UpdateSplash 10 30 'Closing current session...'
    $splash = Join-Path $PSScriptRoot 'lib\update-splash.ps1'
    $arguments = "-NoProfile -NonInteractive -STA -ExecutionPolicy Bypass -File `"$splash`" -StatusFile `"$SplashStatusFile`" -ReadyFile `"$SplashReadyFile`" -OwnerPid $PID -AppPid $WaitPid"
    if ($env:T3MOD_SPLASH_THEME -eq 'light') { $arguments += ' -Light' }
    # CreateNoWindow hides the console; a hidden window style would hide the splash too.
    $start = New-Object Diagnostics.ProcessStartInfo 'powershell.exe', $arguments
    $start.UseShellExecute = $false
    $start.CreateNoWindow = $true
    $start.WorkingDirectory = $Root
    [Diagnostics.Process]::Start($start) | Out-Null
    Wait-SplashShown
    Wait-SplashBeat
  } catch { Write-Note "No update window: $($_.Exception.Message)" }
}

# The window needs a second or so to start; never more than five are spent waiting for it.
function Wait-SplashShown {
  for ($i = 0; $i -lt 50 -and -not (Test-Path -LiteralPath "$SplashStatusFile.shown"); $i++) { Start-Sleep -Milliseconds 100 }
}

# Holds a stage long enough to be read, even when its work takes a moment.
function Wait-SplashBeat { if (Test-Path -LiteralPath "$SplashStatusFile.shown") { Start-Sleep -Milliseconds 600 } }

function Set-UpdateSplash([int] $Step, [int] $Target, [string] $Label, [switch] $Starting, [switch] $Close) {
  try {
    $json = [ordered]@{ step = $Step; target = $Target; label = $Label; version = $script:SplashVersion; starting = [bool] $Starting; close = [bool] $Close } | ConvertTo-Json -Compress
    [IO.File]::WriteAllText($SplashStatusFile, $json)
  } catch {}
}

function Start-UpdatedModApp {
  Set-UpdateSplash 90 98 'Starting Brew & Build...' -Starting
  Wait-SplashBeat
  $env:T3MOD_SPLASH_READY = $SplashReadyFile
  try { Start-ModApp } finally { Remove-Item Env:T3MOD_SPLASH_READY -ErrorAction SilentlyContinue }
}

# Runs detached after the mod app quits for an update: waits for the installer, packs the build
# prepare made, and opens the mod again. Any failure reopens the previous mod copy, which is a
# complete app of its own, so the user is never left on an unpatched build.
function Invoke-Finish {
  # A log held open elsewhere must not stop an update whose app has already quit.
  $logging = $false
  try { Start-Transcript -LiteralPath $UpdateLog -Append -Force | Out-Null; $logging = $true } catch {}
  $busy = Enter-Busy
  Set-Location -LiteralPath $Root
  $script:Clock = [Diagnostics.Stopwatch]::StartNew()
  $lock = $null
  try {
    Write-Step 'Update started'
    Start-UpdateSplash
    Write-Step 'Update window ready; waiting for the app to quit'
    if ($WaitPid -gt 0) {
      $process = Get-Process -Id $WaitPid -ErrorAction SilentlyContinue
      if ($process -and -not $process.WaitForExit(120000)) {
        Write-Note 'The app did not quit; nothing to update.'
        Set-UpdateSplash 10 10 '' -Close
        return
      }
    }
    Write-Step 'App quit; checking that its folder is free'
    Wait-OverlayFree
    Write-Step 'Folder free; inspecting the installed T3 Code'
    $lock = Lock-Prepare 60
    if (-not $lock) { Stop-Mod 'A newer update is still being prepared. Try again when it is ready.' }
    $stockDir = Find-StockApp
    $prepared = Read-JsonFile $PreparedFile
    $target = if ($Version) { $Version.Trim().TrimStart('v') } elseif ($prepared) { $prepared.version } else { $null }
    $info = Wait-StockInstall $stockDir $target
    Write-Step "T3 Code $($info.version) ($($info.commit)) is installed"
    $stagedPatches = Join-Path $PreparedPatchDir 'patches'
    $stagedPatch = if (Test-Path -LiteralPath $stagedPatches) { Resolve-PatchForVersion $info.version $PreparedPatchDir } else { $null }
    $stagedBundles = Join-Path $PreparedPatchDir 'bundles'
    $bundleRoot = if ((Test-Path -LiteralPath (Join-Path $stagedBundles 'apps\server\dist')) -and (Test-Path -LiteralPath (Join-Path $stagedBundles 'apps\desktop\dist-electron'))) { $stagedBundles } else { $RepoDir }
    if ($prepared -and $stagedPatch) {
      $usable = $prepared.version -eq $info.version -and "$($prepared.upstreamCommit)".StartsWith($info.commit)
      if ($usable -and (Get-FileSha $stagedPatch) -eq $prepared.patchSha256) {
        # The scripts come from the install folder too; the patch is the exact one prepare built.
        $sourceDir = Get-SourceDir
        if ($sourceDir) { Copy-ModFiles $sourceDir ($ModMarkerFiles | Where-Object { $_ -ne 'patches' }) }
        Set-UpdateSplash 35 85 "Applying $($script:SplashVersion) overlay..."
        Wait-SplashBeat
        $release = if ($prepared.PSObject.Properties['release']) { $prepared.release } else { Get-ReleaseVersion $sourceDir }
        if (Test-PreparedApp $prepared $info) {
          Write-Step 'Swapping in the app built ahead of time'
          Install-Overlay $NextDir $stockDir $info $prepared.upstreamCommit $prepared.patchSha256 $release
        } else {
          Write-Step 'No packed app is staged; packing it now'
          Build-Overlay $stockDir $info $prepared.upstreamCommit $prepared.patchSha256 -Release $release -BundleRoot $bundleRoot
        }
        Write-Step 'New app is in place'
        # Only after the swap, so a failed one leaves the installed patch matching the previous build.
        Copy-ModFiles $PreparedPatchDir @('patches')
        Remove-Item -LiteralPath $PreparedFile -Force -ErrorAction SilentlyContinue
      }
    }
    if (-not (Get-OverlayState $info).Current) {
      # The installed release is not the one prepared (or nothing was): build it now.
      if ($stagedPatch) { Copy-ModFiles $PreparedPatchDir @('patches') }
      Set-UpdateSplash 35 85 'Rebuilding for this T3 Code version (several minutes)...'
      Invoke-Update
    }
    # The update is in: nothing staged may outlive it and be offered again.
    Clear-PreparedUpdate
    # Released first: the app that opens next runs prepare itself.
    Unlock-Prepare $lock
    $lock = $null
    $busy.Dispose()
    Write-Step 'Opening the mod'
    Start-UpdatedModApp
    Write-Step 'Mod started; tidying up'
    # The app is open: nothing from here on may report the update as failed.
    try { Install-Shortcut $stockDir $info } catch { Write-Note "Shortcut not refreshed: $($_.Exception.Message)" }
    Remove-Folder $OldDir
    Write-Step 'Done'
  } catch {
    # Out of the way of the message box below.
    Set-UpdateSplash 10 10 '' -Close
    $reason = $_.Exception.Message
    Write-Host "t3-mod: $reason" -ForegroundColor Red
    Unlock-Prepare $lock
    $lock = $null
    $busy.Dispose()
    $state = Read-JsonFile $StateFile
    if ($state -and (Test-Path -LiteralPath (Join-Path $OverlayDir $state.exe))) {
      Show-Message ("The mod could not be updated, so the previous version of the mod is opening instead.`n`n$reason`n`nDetails: $UpdateLog") | Out-Null
      Start-ModApp
    } else {
      Show-Message ("The mod could not be updated.`n`n$reason`n`nDetails: $UpdateLog") | Out-Null
    }
  } finally {
    Unlock-Prepare $lock
    $busy.Dispose()
    $script:Clock = $null
    if ($logging) { Stop-Transcript | Out-Null }
  }
}

function Invoke-Uninstall {
  if (@(Get-RunningUnder $OverlayDir).Count -gt 0) { Stop-Mod "$ShortcutName is running. Quit it first." }
  if (Test-Path -LiteralPath $ShortcutPath) { Remove-Item -LiteralPath $ShortcutPath -Force; Write-Ok 'Removed the Start Menu shortcut.' }
  $entries = @((Get-UserPath) -split ';' | Where-Object { $_ })
  if ($entries -contains $BinDir) {
    Set-UserPath (($entries | Where-Object { $_ -ne $BinDir }) -join ';')
    Write-Ok 'Removed t3-mod from your user PATH.'
  }
  if (Test-Path -LiteralPath $Root) { Remove-Item -LiteralPath $Root -Recurse -Force; Write-Ok "Removed $Root (cache, patched copy, settings)." }
  Update-IconCache
  Write-Ok 'Your installed T3 Code and your T3 Code data (~\.t3) were not touched.'
}

function Show-Help {
  @"
$ShortcutName $(Get-ReleaseVersion $PSScriptRoot) - unofficial T3 Code overlay for Windows (not affiliated with T3 Tools, Inc.)

Usage: t3-mod <command> [-App <folder or .exe>] [-Force]

  install    Set up the t3-mod command, the "$ShortcutName" shortcut, and build the mod
  update     Get the latest release and rebuild for the T3 Code you have installed
  updates    Check GitHub for a newer release now; "updates off" / "updates on" turns checking off or on
  status     Show the installed T3 Code version, its upstream commit, and the mod's state
  launch     Open the mod (falls back to stock T3 Code when the mod is out of date)
  prepare    Build the mod ahead of an update [-Version <T3 Code version>] (run by the app)
  finish     Apply a prepared update and reopen the mod [-WaitPid <pid>] (run by the app)
  preflight  Check prerequisites and sign-ins without changing anything
  uninstall  Remove the shortcut, PATH entry, cache, and patched copy
"@ | Write-Host
}

# Dot-sourced by tests\mod.tests.ps1, which only wants the functions.
if ($MyInvocation.InvocationName -eq '.') { return }

try {
  switch ($Command.ToLowerInvariant()) {
    'install' { Invoke-Locked { Invoke-Install } }
    'update' { Invoke-Locked { Get-LatestRelease | Out-Null; Invoke-Update } }
    'updates' { Invoke-Locked { Invoke-Updates } }
    'status' { Invoke-Status }
    'launch' { Invoke-Launch }
    'prepare' { Invoke-LockedPrepare }
    'finish' { Invoke-Finish }
    { $_ -in @('uninstall', '--uninstall') } { Invoke-Uninstall }
    'preflight' { Invoke-Preflight }
    { $_ -in @('help', '-h', '--help', '/?') } { Show-Help }
    default { Show-Help; Stop-Mod "Unknown command: $Command" }
  }
} catch [ModError] {
  # The Start Menu shortcut runs launch without a console, so show the reason in a dialog there.
  if ($Command -ieq 'launch') { Show-Message $_.Exception.Message | Out-Null }
  Write-Host "t3-mod: $($_.Exception.Message)" -ForegroundColor Red
  exit $_.Exception.ExitCode
} catch {
  # Anything unplanned. The app shows the last "t3-mod:" line as the reason.
  if ($Command -ieq 'launch') { Show-Message $_.Exception.Message | Out-Null }
  Write-Host "t3-mod: $($_.Exception.Message)" -ForegroundColor Red
  Write-Host $_.ScriptStackTrace
  exit 1
}
# install.ps1 passes this on; without it the last native command's code would stand in for ours.
exit 0
