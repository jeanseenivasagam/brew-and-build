# The lines a patch adds, by file. A file the patch creates is complete in them.
function Get-PatchAddedText([string] $Patch) {
  $files = @{}
  $file = $null
  $inHunk = $false
  foreach ($line in [IO.File]::ReadLines($Patch)) {
    if ($line.StartsWith('diff --git ')) { $file = $null; $inHunk = $false }
    # Git quotes a path with unusual characters; its escapes only need to stay a usable file name.
    elseif (-not $inHunk -and $line -match '^\+\+\+ "?b/(.+?)"?\s*$') { $file = $Matches[1] -replace '\\[0-7]{3}|\\.', '_' }
    elseif ($line.StartsWith('@@')) { $inHunk = $true }
    elseif ($inHunk -and $file -and $line.StartsWith('+')) {
      if (-not $files.ContainsKey($file)) { $files[$file] = New-Object Text.StringBuilder }
      [void] $files[$file].Append($line.Substring(1)).Append("`n")
    }
  }
  $text = @{}
  foreach ($name in $files.Keys) { $text[$name] = $files[$name].ToString() }
  return $text
}
