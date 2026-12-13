<#
.SYNOPSIS
  Builds the files of a release into dist\release\<version>\, and with -Publish creates the GitHub
  Release that installed copies of the mod update from.

.DESCRIPTION
  The version comes from RELEASE_MANIFEST.json and CHANGELOG.md. Only files tracked by Git are
  packaged, so scratch files cannot ship. See docs\releasing.md.

.EXAMPLE
  .\installer\release.ps1
.EXAMPLE
  .\installer\release.ps1 -Publish
#>
param(
  # Upload to GitHub. Without it nothing leaves this PC.
  [switch] $Publish
)
$ErrorActionPreference = 'Stop'

$repo = Split-Path $PSScriptRoot
# For $ModMarkerFiles, the files a copy of the mod consists of. Dot-sourcing runs no command.
. (Join-Path $repo 't3-mod.ps1')
function Invoke-Git { & git -C $repo @args; if ($LASTEXITCODE -ne 0) { throw "git $($args -join ' ') failed" } }

$manifest = Get-Content -LiteralPath (Join-Path $repo 'RELEASE_MANIFEST.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$version = [string] $manifest.releases[0].version
if ($version -notmatch '^v\d+\.\d+\.\d+-mod\.\d+$') { throw "Not a release version: $version" }
$slug = ([Uri] $manifest.repository).AbsolutePath.Trim('/')
$updater = Get-Content -LiteralPath (Join-Path $repo 'lib\release.ps1') -Raw
if ($updater -notmatch "\`$ReleaseRepo = '$([regex]::Escape($slug))'") { throw "lib\release.ps1 does not update from $slug." }

if ($Publish) {
  if (Invoke-Git status --porcelain) { throw 'Commit your changes before publishing.' }
}

# Throws when README.md or docs\features.md no longer match the list in the newest patch.
& (Join-Path $PSScriptRoot 'feature-list.ps1')

Write-Host "Testing $version" -ForegroundColor Cyan
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $repo 'tests\mod.tests.ps1')
if ($LASTEXITCODE -ne 0) { throw 'The script tests failed.' }
# Runs the Rust tests and clippy, then builds the setup program.
& powershell.exe -NoProfile -ExecutionPolicy Bypass -File (Join-Path $PSScriptRoot 'build-installer.ps1')
if ($LASTEXITCODE -ne 0) { throw 'Building the setup program failed.' }

$out = Join-Path $repo "dist\release\$version"
$stage = Join-Path $out 'package'
if (Test-Path -LiteralPath $out) { Remove-Item -LiteralPath $out -Recurse -Force }
New-Item -ItemType Directory -Force -Path $stage | Out-Null

# The same set an installed copy holds, tracked files only.
$files = @(Invoke-Git ls-files -- @ModMarkerFiles)
foreach ($item in $ModMarkerFiles) {
  if (-not ($files | Where-Object { $_ -eq $item -or $_.StartsWith("$item/") })) { throw "$item is not tracked by Git." }
}
foreach ($file in $files) {
  $target = Join-Path $stage $file
  New-Item -ItemType Directory -Force -Path (Split-Path $target) | Out-Null
  Copy-Item -LiteralPath (Join-Path $repo $file) -Destination $target
}

# Nothing from this PC, and no AI attribution lines, may ship.
$private = @($env:USERPROFILE, $env:COMPUTERNAME, 'noreply@anthropic.com') | Where-Object { $_ }
$leaks = @(Get-ChildItem -LiteralPath $stage -Recurse -File | Select-String -SimpleMatch -Pattern $private)
if ($leaks.Count -gt 0) { throw "Private details or attribution lines are in: $(($leaks.Path | Sort-Object -Unique) -join ', ')" }

# Secrets and risky code, before there is anything to upload.
& (Join-Path $PSScriptRoot 'safety-check.ps1') -Package $stage

$asset = "BrewAndBuild-$version.zip"
$zip = Join-Path $out $asset
Compress-Archive -Path (Join-Path $stage '*') -DestinationPath $zip -Force
Remove-Item -LiteralPath $stage -Recurse -Force
$setup = Join-Path $out 'BrewAndBuild-Setup.exe'
Copy-Item -LiteralPath (Join-Path $repo 'dist\BrewAndBuild-Setup.exe') -Destination $setup

$sha = (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash.ToLowerInvariant()
$utf8 = New-Object Text.UTF8Encoding $false
$update = Join-Path $out 'update.json'
[IO.File]::WriteAllText($update, ([ordered]@{ version = $version; asset = $asset; sha256 = $sha } | ConvertTo-Json), $utf8)
$sums = Join-Path $out 'SHA256SUMS.txt'
$setupSha = (Get-FileHash -LiteralPath $setup -Algorithm SHA256).Hash.ToLowerInvariant()
[IO.File]::WriteAllText($sums, "$setupSha  BrewAndBuild-Setup.exe`n$sha  $asset`n", $utf8)

# This version's changelog section is the release description.
$notes = Join-Path $out 'NOTES.md'
$section = New-Object Collections.Generic.List[string]
$inside = $false
foreach ($line in Get-Content -LiteralPath (Join-Path $repo 'CHANGELOG.md') -Encoding UTF8) {
  if ($line -match '^## ') {
    if ($inside) { break }
    $inside = $line -match "^## $([regex]::Escape($version))\b"
    continue
  }
  if ($inside) { $section.Add($line) }
}
if ($section.Count -eq 0) { throw "CHANGELOG.md has no section for $version." }
$section.Add('')
$section.Add('Unofficial mod for [T3 Code](https://github.com/pingdotgg/t3code). Not affiliated with T3 Tools, Inc.')
[IO.File]::WriteAllLines($notes, $section, $utf8)

Write-Host "Release files are in $out" -ForegroundColor Green
if (-not $Publish) {
  Write-Host 'Nothing was uploaded. Add -Publish to create the GitHub Release.'
  return
}

# --target ties the tag to the commit that was just built, which must already be pushed.
$commit = (Invoke-Git rev-parse HEAD).Trim()
& gh release create $version $setup $zip $update $sums --repo $slug --target $commit --title "Brew & Build $version" --notes-file $notes --latest
if ($LASTEXITCODE -ne 0) { throw 'gh release create failed. Push this commit first, and check that you are signed in with gh auth login.' }
Write-Host "Published $version. Installed copies pick it up within a few minutes of being open." -ForegroundColor Green
