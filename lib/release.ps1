# Mod updates from GitHub Releases. Dot-sourced by t3-mod.ps1, which sets $Root and $ConfigFile.
#
# Every release carries update.json ({ version, asset, sha256 }) and the zip it names. A newer one
# is downloaded, checked against that SHA-256, and unpacked under %LOCALAPPDATA%. The folder you
# installed from is never written to. The hash catches a broken or altered download; it is not a
# signature, so it trusts whoever can publish releases to this repository.

$ReleaseRepo = 'jeanseenivasagam/brew-and-build'
$ReleaseBaseUrl = "https://github.com/$ReleaseRepo/releases"
$ReleasesDir = Join-Path $Root 'releases'
$ReleaseTagPattern = '^v(\d+\.\d+\.\d+)-mod\.(\d+)$'

# v0.1.15-mod.4 compares as 0.1.15.4; $null for anything else.
function ConvertTo-ReleaseNumber([string] $Tag) {
  if ($Tag -notmatch $ReleaseTagPattern) { return $null }
  return [version] "$($Matches[1]).$($Matches[2])"
}

# True when $Candidate is a release newer than $Than. Any release is newer than none.
function Test-NewerRelease([string] $Candidate, [string] $Than) {
  $new = ConvertTo-ReleaseNumber $Candidate
  if (-not $new) { return $false }
  $old = ConvertTo-ReleaseNumber $Than
  return (-not $old) -or ($new -gt $old)
}

# The mod's own release, such as v0.1.15-mod.4, from the manifest in a folder.
function Get-ReleaseVersion([string] $Dir) {
  if (-not $Dir) { return $null }
  $manifest = Read-JsonFile (Join-Path $Dir 'RELEASE_MANIFEST.json')
  if ($manifest) { return [string] $manifest.releases[0].version }
  return $null
}

function Get-ConfigValue([string] $Name) {
  $config = Read-JsonFile $ConfigFile
  if ($config -and $config.PSObject.Properties[$Name]) { return [string] $config.$Name }
  return ''
}

# Where mod updates are read from: the folder you installed from or the newest downloaded release,
# whichever is newer.
function Get-SourceDir {
  $best = $null
  foreach ($name in @('sourceDir', 'releaseDir')) {
    $dir = Get-ConfigValue $name
    if (-not $dir -or -not (Test-Path -LiteralPath (Join-Path $dir 'patches'))) { continue }
    if (-not $best -or (Test-NewerRelease (Get-ReleaseVersion $dir) (Get-ReleaseVersion $best))) { $best = $dir }
  }
  return $best
}

# The only network access in this file, so tests can replace it.
function Save-ReleaseFile([string] $Url, [string] $Path) {
  [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
  # Windows PowerShell's progress bar slows downloads many times over.
  $ProgressPreference = 'SilentlyContinue'
  Invoke-WebRequest -Uri $Url -OutFile $Path -UseBasicParsing -TimeoutSec 60
}

function New-ReleaseResult([string] $Status, [string] $Version = '', [string] $Message = '') {
  return [pscustomobject]@{ status = $Status; version = $Version; message = $Message }
}

# Downloads the latest published release when it is newer than what is here. Returns a status of
# off, offline (could not ask; not a failure), current, or downloaded. Throws when a release was
# published but cannot be trusted, which is a real failure.
function Sync-ModRelease {
  if ((Get-ConfigValue 'releaseUpdates') -eq 'off') { return New-ReleaseResult 'off' }
  New-Item -ItemType Directory -Force -Path $ReleasesDir | Out-Null

  $manifestFile = Join-Path $ReleasesDir 'update.json'
  try {
    Remove-Item -LiteralPath $manifestFile -Force -ErrorAction SilentlyContinue
    try { Save-ReleaseFile "$ReleaseBaseUrl/latest/download/update.json" $manifestFile }
    catch { return New-ReleaseResult 'offline' '' $_.Exception.Message }
    $offer = $null
    try { $offer = Read-JsonFile $manifestFile } catch {}
  } finally {
    Remove-Item -LiteralPath $manifestFile -Force -ErrorAction SilentlyContinue
  }
  $valid = $offer -and $offer.PSObject.Properties['version'] -and $offer.PSObject.Properties['asset'] -and
    $offer.PSObject.Properties['sha256'] -and "$($offer.version)" -match $ReleaseTagPattern -and
    "$($offer.asset)" -match '^[A-Za-z0-9][A-Za-z0-9._-]*\.zip$' -and "$($offer.sha256)" -match '^[0-9a-fA-F]{64}$'
  if (-not $valid) { Stop-Mod "The update information published at github.com/$ReleaseRepo is not valid. Nothing was changed." }

  $version = [string] $offer.version
  if (-not (Test-NewerRelease $version (Get-ReleaseVersion (Get-SourceDir)))) { return New-ReleaseResult 'current' $version }

  $zip = Join-Path $ReleasesDir $offer.asset
  $target = Join-Path $ReleasesDir $version
  $staging = "$target.new"
  try {
    Write-Step "Downloading Brew & Build $version"
    try { Save-ReleaseFile "$ReleaseBaseUrl/download/$version/$($offer.asset)" $zip }
    catch { return New-ReleaseResult 'offline' $version $_.Exception.Message }
    $actual = Get-FileSha $zip
    if ($actual -ne "$($offer.sha256)".ToLowerInvariant()) {
      Stop-Mod "The download of Brew & Build $version failed its SHA-256 check, so it was thrown away. Nothing was changed."
    }
    Remove-Folder $staging
    $ProgressPreference = 'SilentlyContinue'
    Expand-Archive -LiteralPath $zip -DestinationPath $staging -Force
    if ((Get-ReleaseVersion $staging) -ne $version -or -not (Test-Path -LiteralPath (Join-Path $staging 't3-mod.ps1')) -or
      -not (Test-Path -LiteralPath (Join-Path $staging 'patches'))) {
      Stop-Mod "The package of Brew & Build $version is incomplete. Nothing was changed."
    }
    Remove-Folder $target
    Move-Folder $staging $target
    Set-Config 'releaseDir' $target
    # Only the newest download is ever used.
    Get-ChildItem -LiteralPath $ReleasesDir -Directory | Where-Object { $_.FullName -ne $target } |
      ForEach-Object { Remove-Folder $_.FullName }
    return New-ReleaseResult 'downloaded' $version
  } finally {
    Remove-Item -LiteralPath $zip -Force -ErrorAction SilentlyContinue
    Remove-Folder $staging
  }
}
