<#
.SYNOPSIS
  Keeps README.md and docs\features.md in step with the feature list the app shows.

.DESCRIPTION
  The list is brewFeatures.json in the newest patch, so the docs describe what ships. Without -Write
  this fails when a table is out of date, a feature points at a section that does not exist, or a
  section of the features guide belongs to no feature.

.EXAMPLE
  .\installer\feature-list.ps1 -Write
#>
param(
  [string] $Root = (Split-Path $PSScriptRoot),
  # Rewrite the tables instead of checking them.
  [switch] $Write
)
$ErrorActionPreference = 'Stop'
. (Join-Path $PSScriptRoot 'patch-lines.ps1')

# The heading over the generated table, which is about the list and is not itself a feature.
$overview = 'All features in one place'
$source = 'apps/web/src/components/brew/brewFeatures.json'
$utf8 = New-Object Text.UTF8Encoding $false

$newest = Get-ChildItem -LiteralPath (Join-Path $Root 'patches') -Directory |
  Sort-Object { [version] $_.Name } | Select-Object -Last 1
$json = (Get-PatchAddedText (Join-Path $newest.FullName 'brew-and-build.patch'))[$source]
if (-not $json) { throw "The $($newest.Name) patch has no $source." }
$features = ConvertFrom-Json $json

function Get-Anchor([string] $Heading) {
  return ($Heading.ToLowerInvariant() -replace '[^a-z0-9 \-]', '') -replace ' ', '-'
}

$guidePath = Join-Path $Root 'docs\features.md'
$guide = [IO.File]::ReadAllText($guidePath, $utf8)
$headings = @([regex]::Matches($guide, '(?m)^(#{2,3}) +(.+?)\s*$') | ForEach-Object {
    [pscustomobject]@{ level = $_.Groups[1].Length; title = $_.Groups[2].Value; anchor = Get-Anchor $_.Groups[2].Value }
  })

$problems = @()
foreach ($feature in $features) {
  if (@($headings.anchor) -cnotcontains $feature.docs) {
    $problems += "docs\features.md has no section #$($feature.docs), which '$($feature.title)' points at."
  }
}
foreach ($heading in $headings) {
  if ($heading.level -eq 2 -and $heading.title -ne $overview -and @($features.docs) -cnotcontains $heading.anchor) {
    $problems += "The section '$($heading.title)' of docs\features.md is missing from the feature list."
  }
}

function Update-Table([string] $Path, [string[]] $Rows) {
  $text = [IO.File]::ReadAllText($Path, $utf8)
  $newline = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
  $block = [regex] '(?s)(<!-- features:start -->).*?(<!-- features:end -->)'
  $name = $Path.Substring($Root.Length).TrimStart('\')
  if (-not $block.IsMatch($text)) { throw "$name has no <!-- features:start --> and <!-- features:end --> markers." }
  $table = $newline + ($Rows -join $newline) + $newline
  $updated = $block.Replace($text, { param($m) $m.Groups[1].Value + $table + $m.Groups[2].Value }, 1)
  if ($updated -ceq $text) { return }
  if ($Write) { [IO.File]::WriteAllText($Path, $updated, $utf8); Write-Host "Updated $name" }
  else { $script:problems += "The feature table in $name is out of date. Run installer\feature-list.ps1 -Write." }
}

$short = @('| Feature | What it does |', '| --- | --- |')
$full = @('| Feature | What it does | Where |', '| --- | --- | --- |')
foreach ($feature in $features) {
  $short += "| [$($feature.title)](docs/features.md#$($feature.docs)) | $($feature.summary) |"
  $full += "| [$($feature.title)](#$($feature.docs)) | $($feature.summary) | $($feature.where) |"
}
Update-Table (Join-Path $Root 'README.md') $short
Update-Table $guidePath $full

if ($problems) { throw ($problems -join [Environment]::NewLine) }
Write-Host "Feature list: $(@($features).Count) features, docs in step." -ForegroundColor Green
