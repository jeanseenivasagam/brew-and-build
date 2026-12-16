<#
.SYNOPSIS
  Tests for the mod's scripts. No test framework and no network. Everything happens in a throwaway
  folder that stands in for %LOCALAPPDATA%, so an installed copy of the mod is never touched.
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\mod.tests.ps1
#>
$ErrorActionPreference = 'Stop'

$repo = Split-Path $PSScriptRoot
$sandbox = Join-Path ([IO.Path]::GetTempPath()) "bb-tests-$PID"
$realEnv = @{ LOCALAPPDATA = $env:LOCALAPPDATA; ProgramFiles = $env:ProgramFiles; PATH = $env:PATH }
New-Item -ItemType Directory -Force -Path $sandbox | Out-Null
$env:LOCALAPPDATA = Join-Path $sandbox 'local'
. (Join-Path $repo 't3-mod.ps1')

$script:failed = 0
$script:passed = 0
function Test-Case([string] $Name, [scriptblock] $Body) {
  try {
    & $Body
    $script:passed++
    Write-Host "  ok    $Name" -ForegroundColor Green
  } catch {
    $script:failed++
    Write-Host "  FAIL  $Name`n        $($_.Exception.Message)" -ForegroundColor Red
  }
}
function Assert-Equal($Expected, $Actual, [string] $What = 'value') {
  if ("$Expected" -cne "$Actual") { throw "$What`: expected '$Expected', got '$Actual'" }
}
function Assert-True($Condition, [string] $What) { if (-not $Condition) { throw "expected $What" } }
function Get-Failure([scriptblock] $Body) {
  try { & $Body | Out-Null } catch { return $_.Exception }
  throw 'expected a failure, but it succeeded'
}

# A folder shaped like a copy of the mod.
function New-ModFolder([string] $Name, [string] $Release, [string[]] $Patches = @('0.1.15')) {
  $dir = Join-Path $sandbox $Name
  foreach ($version in $Patches) {
    New-Item -ItemType Directory -Force -Path (Join-Path $dir "patches\$version") | Out-Null
    Set-Content -LiteralPath (Join-Path $dir "patches\$version\brew-and-build.patch") -Value $version
  }
  Write-JsonFile (Join-Path $dir 'RELEASE_MANIFEST.json') @{ releases = @(@{ version = $Release }) }
  Set-Content -LiteralPath (Join-Path $dir 't3-mod.ps1') -Value '# stand-in'
  return $dir
}

# Stands in for GitHub: what Save-ReleaseFile hands out, by file name.
$script:published = @{}
$script:requests = @()
function Save-ReleaseFile([string] $Url, [string] $Path) {
  $script:requests += $Url
  $name = $Url.Substring($Url.LastIndexOf('/') + 1)
  if (-not $script:published.ContainsKey($name)) { throw "404 $name" }
  Copy-Item -LiteralPath $script:published[$name] -Destination $Path -Force
}

function Publish-Release([string] $Release, [string] $Sha, [string] $PackagedAs = $Release) {
  $folder = New-ModFolder "published-$([Guid]::NewGuid().ToString('N'))" $PackagedAs
  $zip = "$folder.zip"
  Compress-Archive -Path (Join-Path $folder '*') -DestinationPath $zip -Force
  $asset = "BrewAndBuild-$Release.zip"
  if (-not $Sha) { $Sha = Get-FileSha $zip }
  $manifest = "$folder.update.json"
  Write-JsonFile $manifest @{ version = $Release; asset = $asset; sha256 = $Sha }
  $script:published = @{ 'update.json' = $manifest; $asset = $zip }
  $script:requests = @()
}

function Reset-Mod([string] $InstalledRelease = 'v0.1.15-mod.4') {
  Remove-Folder $Root
  Set-Config 'sourceDir' (New-ModFolder "source-$([Guid]::NewGuid().ToString('N'))" $InstalledRelease)
}

try {
  Write-Host 'Versions and patches'

  Test-Case 'compares mod releases by T3 Code version, then mod number' {
    Assert-True (Test-NewerRelease 'v0.1.15-mod.10' 'v0.1.15-mod.9') 'mod.10 > mod.9'
    Assert-True (Test-NewerRelease 'v0.1.16-mod.1' 'v0.1.15-mod.9') '0.1.16 > 0.1.15'
    Assert-True (-not (Test-NewerRelease 'v0.1.15-mod.4' 'v0.1.15-mod.4')) 'equal is not newer'
    Assert-True (-not (Test-NewerRelease 'v0.1.15-mod.3' 'v0.1.15-mod.4')) 'older is not newer'
    Assert-True (-not (Test-NewerRelease 'latest' 'v0.1.15-mod.4')) 'a non-release is never newer'
    Assert-True (Test-NewerRelease 'v0.1.15-mod.1' '') 'any release beats none'
  }

  Test-Case 'picks the patch for a T3 Code version, else the newest' {
    $dir = New-ModFolder 'patchy' 'v0.1.15-mod.4' @('0.1.9', '0.1.15')
    Assert-True ((Resolve-PatchForVersion '0.1.9' $dir) -like '*\patches\0.1.9\*') 'the exact patch'
    Assert-True ((Resolve-PatchForVersion 'v0.1.15-nightly.7' $dir) -like '*\patches\0.1.15\*') 'a suffix to be ignored'
    Assert-True ((Resolve-PatchForVersion '0.2.0' $dir) -like '*\patches\0.1.15\*') 'the newest patch'
  }

  Test-Case 'a release made only for a newer T3 Code has nothing for an older one' {
    $dir = New-ModFolder 'moved-on' 'v0.1.17-mod.1' @('0.1.16', '0.1.17')
    Assert-True (Test-ReleaseMovedPast '0.1.15' $dir) '0.1.15 to be left behind'
    Assert-True (-not (Test-ReleaseMovedPast '0.1.16' $dir)) 'a supported version to be rebuilt'
    Assert-True (-not (Test-ReleaseMovedPast '0.1.18' $dir)) 'a newer T3 Code to try the newest patch'
  }

  Test-Case 'installing a built copy swaps it in and records the release' {
    Remove-Folder $Root
    $staging = "$OverlayDir.new"
    New-Item -ItemType Directory -Force -Path $staging, $OverlayDir | Out-Null
    Set-Content -LiteralPath (Join-Path $staging 'marker.txt') -Value 'new'
    Set-Content -LiteralPath (Join-Path $OverlayDir 'marker.txt') -Value 'old'
    $info = [pscustomobject]@{ exe = 'T3 Code.exe'; version = '0.1.15'; commit = 'abc'; fingerprint = 'f' }
    Install-Overlay $staging 'C:\stock' $info 'def' 'sha' 'v0.1.15-mod.4'
    Assert-Equal 'new' (Get-Content -LiteralPath (Join-Path $OverlayDir 'marker.txt') -Raw).Trim() 'the installed copy'
    Assert-Equal 'v0.1.15-mod.4' (Read-JsonFile $StateFile).modRelease 'recorded release'
    Assert-True (-not (Test-Path -LiteralPath $staging)) 'staging to be gone'
  }

  Test-Case 'the repository ships a patch with a base commit for each version it supports' {
    $versions = @(Get-PatchVersions $repo)
    Assert-True ($versions.Count -gt 0) 'at least one patch'
    foreach ($version in $versions) {
      Assert-True ((Get-Content -LiteralPath (Join-Path $repo "patches\$version\base.txt") -Raw).Trim() -match '^[0-9a-f]{40}$') "a base commit for $version"
    }
  }

  Test-Case 'the setup program embeds every file an installed copy needs' {
    $source = Get-Content -LiteralPath (Join-Path $repo 'installer\src\main.rs') -Raw
    $list = [regex]::Match($source, '(?s)payload!\[(.*?)\];').Groups[1].Value
    $embedded = [regex]::Matches($list, '"([^"]+)"') | ForEach-Object { $_.Groups[1].Value } | Sort-Object
    $needed = foreach ($item in $ModMarkerFiles) {
      $path = Join-Path $repo $item
      if (Test-Path -LiteralPath $path -PathType Leaf) { $item }
      else { Get-ChildItem -LiteralPath $path -Recurse -File | ForEach-Object { $_.FullName.Substring($repo.Length + 1).Replace('\', '/') } }
    }
    # beer.svg is the source art of the icons, which the mod does not read.
    $needed = $needed | Where-Object { $_ -ne 'assets/beer.svg' } | Sort-Object
    Assert-Equal ($needed -join ' ') ($embedded -join ' ') 'embedded files'
  }

  Test-Case 'the changelog and release manifest agree on the version' {
    $heading = (Select-String -LiteralPath (Join-Path $repo 'CHANGELOG.md') -Pattern '^## (v\S+)' | Select-Object -First 1).Matches[0].Groups[1].Value
    Assert-Equal $heading (Get-ReleaseVersion $repo) 'manifest version'
    Assert-True (ConvertTo-ReleaseNumber $heading) 'a release-shaped version'
  }

  Write-Host 'Updates from GitHub Releases'

  Test-Case 'downloads a newer release, checks it, and reads updates from it' {
    Reset-Mod
    Publish-Release 'v0.1.15-mod.5'
    $result = Sync-ModRelease
    Assert-Equal 'downloaded' $result.status 'status'
    Assert-Equal (Join-Path $ReleasesDir 'v0.1.15-mod.5') (Get-SourceDir) 'source folder'
    Assert-Equal 'v0.1.15-mod.5' (Get-ReleaseVersion (Get-SourceDir)) 'release'
    Assert-Equal 1 @(Get-ChildItem -LiteralPath $ReleasesDir).Count 'items left in releases'
    Assert-Equal "$ReleaseBaseUrl/latest/download/update.json" $script:requests[0] 'manifest URL'
    Assert-Equal "$ReleaseBaseUrl/download/v0.1.15-mod.5/BrewAndBuild-v0.1.15-mod.5.zip" $script:requests[1] 'asset URL'
    Assert-Equal 'current' (Sync-ModRelease).status 'second check'
  }

  Test-Case 'keeps only the newest download' {
    Reset-Mod
    Publish-Release 'v0.1.15-mod.5'
    Sync-ModRelease | Out-Null
    Publish-Release 'v0.1.15-mod.6'
    Sync-ModRelease | Out-Null
    Assert-Equal 'v0.1.15-mod.6' (@(Get-ChildItem -LiteralPath $ReleasesDir).Name -join ',') 'release folders'
  }

  Test-Case 'ignores a release that is not newer' {
    Reset-Mod 'v0.1.15-mod.7'
    Publish-Release 'v0.1.15-mod.5'
    Assert-Equal 'current' (Sync-ModRelease).status 'status'
    Assert-Equal 1 $script:requests.Count 'requests (manifest only)'
  }

  Test-Case 'rejects a download whose SHA-256 does not match, and changes nothing' {
    Reset-Mod
    $before = Get-SourceDir
    Publish-Release 'v0.1.15-mod.5' ('0' * 64)
    $failure = Get-Failure { Sync-ModRelease }
    Assert-True ($failure -is [ModError]) 'a mod error'
    Assert-True ($failure.Message -like '*SHA-256*') 'a SHA-256 message'
    Assert-Equal $before (Get-SourceDir) 'source folder'
    Assert-Equal 0 @(Get-ChildItem -LiteralPath $ReleasesDir).Count 'items left in releases'
  }

  Test-Case 'rejects a package that is not the release it claims to be' {
    Reset-Mod
    Publish-Release 'v0.1.15-mod.5' -PackagedAs 'v0.1.15-mod.2'
    Assert-True ((Get-Failure { Sync-ModRelease }).Message -like '*incomplete*') 'an incomplete package'
    Assert-Equal 0 @(Get-ChildItem -LiteralPath $ReleasesDir).Count 'items left in releases'
  }

  Test-Case 'rejects update information that could point outside the release' {
    Reset-Mod
    $manifest = Join-Path $sandbox 'bad.update.json'
    Write-JsonFile $manifest @{ version = 'v0.1.15-mod.5'; asset = '..\..\evil.zip'; sha256 = ('a' * 64) }
    $script:published = @{ 'update.json' = $manifest }
    Assert-True ((Get-Failure { Sync-ModRelease }).Message -like '*not valid*') 'invalid information'
    Set-Content -LiteralPath $manifest -Value '<html>not json</html>'
    Assert-True ((Get-Failure { Sync-ModRelease }).Message -like '*not valid*') 'unreadable information'
  }

  Test-Case 'treats an unreachable GitHub as offline, not as a failure' {
    Reset-Mod
    $script:published = @{}
    Assert-Equal 'offline' (Sync-ModRelease).status 'status'
  }

  Test-Case 'does not ask GitHub when updates are off' {
    Reset-Mod
    Publish-Release 'v0.1.15-mod.5'
    Set-Config 'releaseUpdates' 'off'
    Assert-Equal 'off' (Sync-ModRelease).status 'status'
    Assert-Equal 0 $script:requests.Count 'requests'
  }

  Test-Case 'a bad release fails a mod-only check but not a T3 Code build' {
    Reset-Mod
    Publish-Release 'v0.1.15-mod.5' ('0' * 64)
    Assert-True ((Get-Failure { Get-LatestRelease -FailOnBadRelease }) -is [ModError]) 'the failure to surface'
    Get-LatestRelease | Out-Null
  }

  Test-Case 'prefers whichever is newer: the install folder or the download' {
    Reset-Mod
    Publish-Release 'v0.1.15-mod.5'
    Sync-ModRelease | Out-Null
    $newer = New-ModFolder 'pulled' 'v0.1.15-mod.8'
    Set-Config 'sourceDir' $newer
    Assert-Equal $newer (Get-SourceDir) 'source folder'
  }

  Write-Host 'Locks'

  Test-Case 'one build at a time, and the lock is free again afterwards' {
    $first = Lock-Prepare 0
    Assert-True $first 'the lock'
    Assert-True (-not (Lock-Prepare 0)) 'a second lock to be refused'
    Assert-Equal $PID (Get-Content -LiteralPath $PrepareLockFile -Raw) 'owner'
    Unlock-Prepare $first
    Assert-True (-not (Test-Path -LiteralPath $PrepareLockFile)) 'the lock file to be gone'
    $again = Lock-Prepare 0
    Assert-True $again 'the lock again'
    Unlock-Prepare $again
  }

  Test-Case 'a lock file left by a crash does not block the next build' {
    New-Item -ItemType Directory -Force -Path (Split-Path $PrepareLockFile) | Out-Null
    Set-Content -LiteralPath $PrepareLockFile -Value '999999'
    $lock = Lock-Prepare 0
    Assert-True $lock 'the lock'
    Unlock-Prepare $lock
  }

  Write-Host 'Hold versus failure'

  Test-Case 'a patch that no longer applies exits 3 (a hold); one that applies does not fail' {
    $git = Get-Git
    $upstream = Join-Path $sandbox 'upstream'
    $identity = @('-c', 'user.name=t', '-c', 'user.email=t@localhost', '-c', 'core.autocrlf=false', '-C', $upstream)
    & $git init -q $upstream
    [IO.File]::WriteAllText((Join-Path $upstream 'a.txt'), "one`n")
    & $git @identity add a.txt
    & $git @identity commit -q -m base
    $base = (& $git -C $upstream rev-parse HEAD).Trim()
    [IO.File]::WriteAllText((Join-Path $upstream 'a.txt'), "two`n")
    & $git @identity commit -q -am change
    $patch = Join-Path $sandbox 'good.patch'
    cmd /c "git -C `"$upstream`" format-patch -1 --stdout > `"$patch`""
    $UpstreamUrl = $upstream

    Sync-Upstream ([pscustomobject]@{ version = '9.9.9'; commit = $base }) $patch | Out-Null
    Assert-Equal 'two' (Get-Content -LiteralPath (Join-Path $RepoDir 'a.txt') -Raw).Trim() 'patched file'

    # Upstream moves on, and the same lines no longer match.
    & $git @identity checkout -q $base
    [IO.File]::WriteAllText((Join-Path $upstream 'a.txt'), "three`n")
    & $git @identity commit -q -am moved
    $moved = (& $git -C $upstream rev-parse HEAD).Trim()
    $failure = Get-Failure { Sync-Upstream ([pscustomobject]@{ version = '9.9.10'; commit = $moved }) $patch }
    Assert-Equal 3 $failure.ExitCode 'exit code'
    Assert-True ($failure.Message -like '*no longer applies*') 'the reason'
  }

  Write-Host 'Commands'

  $script = Join-Path $repo 't3-mod.ps1'
  function Invoke-Mod([string[]] $Arguments) {
    $output = & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File $script @Arguments
    return [pscustomobject]@{ code = $LASTEXITCODE; text = ($output -join "`n") }
  }

  Test-Case 'updates off and on are remembered' {
    Remove-Folder $Root
    Assert-Equal 0 (Invoke-Mod 'updates', 'off').code 'exit code'
    Assert-Equal 'off' (Get-ConfigValue 'releaseUpdates') 'setting'
    Assert-Equal 0 (Invoke-Mod 'updates', 'on').code 'exit code'
    Assert-Equal 'on' (Get-ConfigValue 'releaseUpdates') 'setting'
    Assert-Equal 1 (Invoke-Mod 'updates', 'sometimes').code 'exit code for a bad value'
  }

  Test-Case 'an unknown command fails with a reason' {
    $run = Invoke-Mod 'bogus'
    Assert-Equal 1 $run.code 'exit code'
    Assert-True ($run.text -like '*t3-mod: Unknown command*') 'the reason'
  }

  # Windows gives some accounts an 8.3 TEMP, such as C:\Users\JANEDO~1\..., and Windows PowerShell's
  # Remove-Item throws on an existing file under one.
  $spaced = Join-Path $sandbox 'short path'
  New-Item -ItemType Directory -Force -Path $spaced | Out-Null
  $short = (New-Object -ComObject Scripting.FileSystemObject).GetFolder($spaced).ShortPath
  if ($short -eq $spaced) {
    Write-Host '  skip  short (8.3) paths: this drive does not create them' -ForegroundColor Yellow
  } else {
    function Invoke-ShortPath([string] $Line) {
      $saved = @{ TEMP = $env:TEMP; TMP = $env:TMP; LOCALAPPDATA = $env:LOCALAPPDATA }
      $out = Join-Path $sandbox 'short.out.txt'
      $err = Join-Path $sandbox 'short.err.txt'
      try {
        $env:TEMP = $env:TMP = $short
        $env:LOCALAPPDATA = Join-Path $short 'local'
        $process = Start-Process -FilePath 'powershell.exe' -NoNewWindow -PassThru -ArgumentList $Line `
          -RedirectStandardOutput $out -RedirectStandardError $err
        $null = $process.Handle
        if (-not $process.WaitForExit(90000)) {
          $process.Kill()
          throw 'it did not finish; a failure window was probably left open'
        }
        return [pscustomobject]@{ code = $process.ExitCode; error = [string] (Get-Content -LiteralPath $err -Raw) }
      } finally {
        foreach ($name in $saved.Keys) { [Environment]::SetEnvironmentVariable($name, $saved[$name], 'Process') }
      }
    }

    Test-Case 'files and folders under a short (8.3) path can be removed' {
      $line = "-NoProfile -NonInteractive -ExecutionPolicy Bypass -Command `". '$repo\t3-mod.ps1'; " +
        "New-Item -ItemType Directory -Force -Path (Join-Path `$Root 'old\inner') | Out-Null; " +
        "Remove-Folder (Join-Path `$Root 'old'); if (Test-Path -LiteralPath (Join-Path `$Root 'old')) { exit 9 }`""
      $run = Invoke-ShortPath $line
      Assert-Equal 0 $run.code "exit code ($($run.error))"
    }

    # The real setup window, from a payload whose install and launch are stand-ins. The process name
    # matches nothing, so it cannot close a running T3 Code. The window shows for a few seconds.
    Test-Case 'the setup window finishes cleanly when TEMP is a short (8.3) path' {
      $payload = Join-Path $spaced 'payload'
      New-Item -ItemType Directory -Force -Path (Join-Path $payload 'lib') | Out-Null
      Copy-Item -Path (Join-Path $repo 'lib\*.ps1') -Destination (Join-Path $payload 'lib') -Force
      Set-Content -LiteralPath (Join-Path $payload 't3-mod.ps1') -Value "'[ok] stand-in'"
      Set-Content -LiteralPath (Join-Path $payload 'install.ps1') -Value @'
param([string] $App)
$lib = Join-Path $env:LOCALAPPDATA 't3code-telemetry-mod\mod\lib'
New-Item -ItemType Directory -Force -Path $lib | Out-Null
Set-Content -LiteralPath (Join-Path (Split-Path $lib) 't3-mod.ps1') -Value '# stand-in'
# Stands in for the app, which writes this file once its window is up.
Set-Content -LiteralPath (Join-Path $lib 'launch-hidden.vbs') -Value @(
  'ready = CreateObject("WScript.Shell").Environment("Process")("T3MOD_SPLASH_READY")',
  'CreateObject("Scripting.FileSystemObject").CreateTextFile(ready, True).Close')
exit 0
'@
      $line = "-NoProfile -NonInteractive -STA -ExecutionPolicy Bypass -File `"$short\payload\lib\setup-ui.ps1`" " +
        "-SourceDir `"$short\source`" -App `"$short`" -Version test -AutoStart -ProcessNames bb-matches-nothing"
      $clock = [Diagnostics.Stopwatch]::StartNew()
      $run = Invoke-ShortPath $line
      Assert-Equal 0 $run.code "exit code ($($run.error))"
      Assert-True ($clock.Elapsed.TotalSeconds -lt 25) 'the window to leave once the app reports, not at its time limit'
      Assert-True (Test-Path -LiteralPath (Join-Path $spaced 'source\install.ps1')) 'the payload to be copied'
      Assert-Equal 0 @(Get-ChildItem -LiteralPath $spaced -Filter '*.ready').Count 'ready files left behind'
    }
  }

  # A PC without the prerequisites. Windows resets ProgramFiles for child processes, so a Git
  # installed there is still found; Vite+ is looked for under the sandbox and is always missing.
  $gitInProgramFiles = Test-Path -LiteralPath "$env:ProgramFiles\Git\cmd\git.exe"
  $env:PATH = "$env:SystemRoot\System32;$env:SystemRoot\System32\WindowsPowerShell\v1.0"

  Test-Case 'preflight says what to install, and does not fail' {
    $run = Invoke-Mod 'preflight'
    Assert-Equal 0 $run.code 'exit code'
    $gitLine = if ($gitInProgramFiles) { '*`[ok`]*Git*' } else { '*winget install --id Git.Git*' }
    foreach ($expected in '*`[required`] T3 Code*', $gitLine, '*vite.plus/ps1*', '*`[optional`] Claude Code*', '*`[optional`] Antigravity*') {
      Assert-True ($run.text -like $expected) "preflight to mention $expected"
    }
  }

  Test-Case 'a silent install without prerequisites prints nothing, fails, and logs why' {
    Remove-Folder $Root
    $output = & powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -File (Join-Path $repo 'install.ps1') -Silent
    Assert-Equal 1 $LASTEXITCODE 'exit code'
    Assert-Equal '' ($output -join '') 'output'
    $log = Get-Content -LiteralPath $UpdateLog -Raw
    Assert-True ($gitInProgramFiles -or $log -like '*winget install --id Git.Git*') 'Git guidance in update.log'
    Assert-True ($log -like '*vite.plus/ps1*') 'Vite+ guidance in update.log'
    Assert-True ($log -like '*exit code 1*') 'the exit code in update.log'
  }
  Test-Case 'the feature list check writes the tables and fails on drift' {
    $copy = Join-Path $sandbox 'docs-check'
    New-Item -ItemType Directory -Force -Path (Join-Path $copy 'patches\0.1.16'), (Join-Path $copy 'docs') | Out-Null
    $list = '+[{ "title": "Bar", "summary": "A bar.", "where": "Here", "docs": "the-bar" }]'
    Set-Content -LiteralPath (Join-Path $copy 'patches\0.1.16\brew-and-build.patch') -Value @(
      'diff --git a/f b/f', '--- /dev/null', '+++ b/apps/web/src/components/brew/brewFeatures.json', '@@ -0,0 +1 @@', $list)
    $readme = Join-Path $copy 'README.md'
    $guide = Join-Path $copy 'docs\features.md'
    $markers = "<!-- features:start -->`n<!-- features:end -->"
    Set-Content -LiteralPath $readme -Value $markers
    Set-Content -LiteralPath $guide -Value "## All features in one place`n$markers`n## The bar"
    $check = Join-Path $repo 'installer\feature-list.ps1'

    $stale = Get-Failure { & $check -Root $copy }
    Assert-True ($stale.Message -like '*out of date*') "empty tables to fail, got: $($stale.Message)"
    & $check -Root $copy -Write
    & $check -Root $copy
    Assert-True ((Get-Content -LiteralPath $readme -Raw) -like '*(docs/features.md#the-bar) | A bar. |*') 'the README row'

    Add-Content -LiteralPath $guide -Value '## Something new'
    $missing = Get-Failure { & $check -Root $copy }
    Assert-True ($missing.Message -like '*Something new*') "an unlisted section to fail, got: $($missing.Message)"
  }

  Test-Case 'prepare -CheckOnly offers a newer release without building it' {
    $source = New-ModFolder 'check-only' 'v9.9.9' @('9.9.9')
    function Get-LatestRelease([switch] $FailOnBadRelease) {}
    function Find-StockApp { $sandbox }
    function Get-StockInfo { [pscustomobject]@{ version = '9.9.8'; fingerprint = 'f' } }
    function Get-SourceDir { $source }
    function Get-OverlayState { [pscustomobject]@{ Built = $false } }
    function Sync-Upstream { throw 'a check must not build' }
    $Version = '9.9.9'
    $CheckOnly = $true
    $output = @(Invoke-Prepare)
    Assert-Equal 1 $output.Count 'output lines'
    Assert-True ($output[0] -like 'T3MOD_RESULT *"status":"available"*') "an offer, got: $($output[0])"
  }

  Write-Host 'Command shim and uninstall'

  # Stand-ins for the real user PATH and the icon refresh, so nothing outside the sandbox changes.
  $script:userPath = ''
  function Get-UserPath { $script:userPath }
  function Set-UserPath([string] $Value) { $script:userPath = $Value }
  function Update-IconCache {}

  Test-Case 'the t3-mod command is pure ASCII and finds the mod from its own folder' {
    Remove-Folder $Root
    $script:userPath = 'C:\Other\bin'
    Install-Shim
    $cmd = Join-Path $BinDir 't3-mod.cmd'
    Assert-True (-not ([IO.File]::ReadAllBytes($cmd) | Where-Object { $_ -gt 127 })) 'only ASCII bytes in the shim'
    Assert-True ((Get-Content -LiteralPath $cmd -Raw) -like '*%~dp0..\mod\t3-mod.ps1*') 'a path relative to the shim'
    Assert-Equal "C:\Other\bin;$BinDir" $script:userPath 'the user PATH'
    # Copied under a folder with non-Latin letters, it still starts the script next to it.
    $home2 = Join-Path $sandbox ("us" + [char]0x00E9 + "r " + [char]0x0416)
    New-Item -ItemType Directory -Force -Path (Join-Path $home2 'mod') | Out-Null
    Copy-Item -LiteralPath $BinDir -Destination (Join-Path $home2 'bin') -Recurse
    Set-Content -LiteralPath (Join-Path $home2 'mod\t3-mod.ps1') -Value "Write-Output ('shim-ok ' + (`$args -join ','))"
    $output = & cmd.exe /c "`"$(Join-Path $home2 'bin\t3-mod.cmd')`" one two" | Out-String
    Assert-True ($output -like '*shim-ok one,two*') "the script to run, got: $output"
  }

  function New-InstalledMod {
    Remove-Folder $Root
    New-Item -ItemType Directory -Force -Path $BinDir, $ModCopy, $OverlayDir | Out-Null
    Set-Content -LiteralPath (Join-Path $ModCopy 't3-mod.ps1') -Value '# copy'
    Set-Config 'sourceDir' 'C:\somewhere'
    $script:ShortcutPath = Join-Path $sandbox 'Brew & Build (Mod).lnk'
    Set-Content -LiteralPath $script:ShortcutPath -Value 'link'
    $stock = Join-Path $sandbox 'stock-t3-code'
    $userData = Join-Path $sandbox 'dot-t3'
    New-Item -ItemType Directory -Force -Path $stock, $userData | Out-Null
    Set-Content -LiteralPath (Join-Path $stock 'T3 Code.exe') -Value 'stock'
    Set-Content -LiteralPath (Join-Path $userData 'state.sqlite') -Value 'data'
    $script:userPath = "C:\Other\bin;$BinDir;C:\Last"
    return @($stock, $userData)
  }

  Test-Case 'uninstall removes the mod and its PATH entry and leaves T3 Code and its data alone' {
    $keep = New-InstalledMod
    Invoke-Uninstall
    Assert-True (-not (Test-Path -LiteralPath $Root)) 'the mod folder to be gone'
    Assert-True (-not (Test-Path -LiteralPath $script:ShortcutPath)) 'the shortcut to be gone'
    Assert-Equal 'C:\Other\bin;C:\Last' $script:userPath 'the user PATH without the mod'
    foreach ($path in $keep) { Assert-True (Test-Path -LiteralPath $path) "$path to be untouched" }
    Assert-True (Test-Path -LiteralPath (Join-Path $keep[0] 'T3 Code.exe')) 'the stock app file'
    Assert-True (Test-Path -LiteralPath (Join-Path $keep[1] 'state.sqlite')) 'the T3 Code data'
  }

  Test-Case 'uninstall changes nothing while the mod is running' {
    New-InstalledMod | Out-Null
    $pathBefore = $script:userPath
    $realLookup = ${function:Get-RunningUnder}
    function Get-RunningUnder([string] $Dir) { @([pscustomobject]@{ ProcessId = 1 }) }
    try {
      $failure = Get-Failure { Invoke-Uninstall }
    } finally {
      ${function:Get-RunningUnder} = $realLookup
    }
    Assert-True ($failure.Message -like '*is running*') "a stop, got: $($failure.Message)"
    Assert-True (Test-Path -LiteralPath $Root) 'the mod folder to stay'
    Assert-True (Test-Path -LiteralPath $script:ShortcutPath) 'the shortcut to stay'
    Assert-Equal $pathBefore $script:userPath 'the user PATH'
  }

  # Needs the pinned scanner, which only whoever releases the mod has to have.
  $scanner = Join-Path $realEnv.LOCALAPPDATA 'Programs\safe-anything\1.2.1\safe-anything.exe'
  if (Test-Path -LiteralPath $scanner) {
    Test-Case 'the safety check passes a clean package and stops one with a token in a patch' {
      $package = Join-Path $sandbox 'package'
      New-Item -ItemType Directory -Force -Path (Join-Path $package 'patches\0.1.16') | Out-Null
      $patch = Join-Path $package 'patches\0.1.16\brew-and-build.patch'
      $check = Join-Path $repo 'installer\safety-check.ps1'
      $header = @('diff --git a/a.ts b/a.ts', '--- a/a.ts', '+++ b/a.ts', '@@ -0,0 +1 @@')
      Set-Content -LiteralPath $patch -Value ($header + '+export const answer = 42;')
      & $check -Package $package -Scanner $scanner
      # Built here so that no token-shaped text is in this file.
      Set-Content -LiteralPath $patch -Value ($header + ('+const t = "ghp_' + 'A1b2C3d4E5f6G7h8I9j0K1l2M3n4O5p6Q7r8";'))
      $failure = Get-Failure { & $check -Package $package -Scanner $scanner }
      Assert-True ($failure.Message -like '*high severity*') "the check to stop, got: $($failure.Message)"
      $absent = Get-Failure { & $check -Package (Join-Path $sandbox 'no-such-package') -Scanner $scanner }
      Assert-True ($absent.Message -like '*does not exist*') "a missing package to stop it, got: $($absent.Message)"
    }
  }
  Test-Case 'a check that builds nothing leaves update.log alone' {
    Remove-Item -LiteralPath $UpdateLog -Force -ErrorAction SilentlyContinue
    $script:LogRotated = $false
    Start-StepLog 'prepare check'
    Switch-StepPhase 'Reading the installed T3 Code'
    Stop-StepLog 'done'
    Assert-True (-not (Test-Path -LiteralPath $UpdateLog)) 'no update.log for a check that found nothing'
  }

  Test-Case 'a build logs each phase with its times, exit code and the end of a failed command' {
    Remove-Item -LiteralPath $UpdateLog -Force -ErrorAction SilentlyContinue
    $script:LogRotated = $false
    Start-StepLog 'prepare build'
    Switch-StepPhase 'Reading the installed T3 Code'
    Open-StepLog
    Write-Step 'Building the bundles'
    # Stderr output must neither stop the script nor be lost: errors are set to Stop here, as in t3-mod.
    $code = Invoke-Native 'cmd.exe' @('/c', 'echo first line& echo the reason 1>&2& exit 3') -AllowFailure
    Assert-Equal 3 $code 'the exit code'
    Stop-StepLog 'failed'
    $log = Get-Content -LiteralPath $UpdateLog -Raw
    Assert-True ($log -match 'START  Reading the installed T3 Code') 'the first phase to start'
    Assert-True ($log -match 'END    Reading the installed T3 Code \| start \d\d:\d\d:\d\d\.\d+ \| end \d\d:\d\d:\d\d\.\d+ \| [\d.,]+s \| exit 0 \| ok') "the first phase to end with times, got: $log"
    Assert-True ($log -match 'END    Building the bundles .* exit 3 \| failed') "the second phase to end with the failure, got: $log"
    Assert-True ($log -match 'CMD  cmd\.exe .* exit 3') 'the command line with its exit code'
    Assert-True ($log -match '\| the reason') 'the end of the output after the failure'
    Assert-True ($log -match 'phases: Reading the installed T3 Code') 'the phase summary'
  }

  Test-Case 'a wait for the prepare lock names the process that holds it' {
    Remove-Item -LiteralPath $UpdateLog -Force -ErrorAction SilentlyContinue
    $script:LogRotated = $false
    New-Item -ItemType Directory -Force -Path (Split-Path $PrepareLockFile) | Out-Null
    $held = Lock-Prepare 0
    try {
      Assert-True ($held) 'the first lock to be taken'
      $holder = Get-LockHolder
      Assert-True ($holder -like "*process $PID*") "the holder to be this process, got: $holder"
      Assert-True ($null -eq (Lock-Prepare 1)) 'a second lock to give up'
      Assert-True ((Get-Content -LiteralPath $UpdateLog -Raw) -match 'Gave up waiting for the prepare lock.*held by') 'the log to say who held it'
    } finally { Unlock-Prepare $held }
  }
} finally {
  foreach ($name in $realEnv.Keys) { [Environment]::SetEnvironmentVariable($name, $realEnv[$name], 'Process') }
  Remove-Item -LiteralPath $sandbox -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Host ''
Write-Host "$($script:passed) passed, $($script:failed) failed"
if ($script:failed) { exit 1 }
