Dim sh, i, cmd
Set sh = CreateObject("WScript.Shell")
cmd = "powershell.exe -NoProfile -NonInteractive -ExecutionPolicy Bypass -WindowStyle Hidden -File"
For i = 0 To WScript.Arguments.Count - 1
  cmd = cmd & " """ & Replace(WScript.Arguments(i), """", """""") & """"
Next
sh.Run cmd, 0, False
