# Dot-sourced first by every entry script.
#
# Windows hands some accounts 8.3 paths (C:\Users\JANEDO~1\...), and Windows PowerShell's Remove-Item
# throws on an existing file or folder under one, whatever -ErrorAction says. Spell them out.

function Expand-ShortPath([string] $Path) {
  # A relative path would be resolved against the process folder, not PowerShell's location.
  if (-not $Path -or -not [IO.Path]::IsPathRooted($Path)) { return $Path }
  try { return [IO.Path]::GetFullPath($Path) } catch { return $Path }
}

# The folders the scripts build their own paths under. Programs they start inherit these too.
foreach ($name in 'TEMP', 'TMP', 'LOCALAPPDATA') {
  [Environment]::SetEnvironmentVariable($name, (Expand-ShortPath ([Environment]::GetEnvironmentVariable($name))), 'Process')
}
