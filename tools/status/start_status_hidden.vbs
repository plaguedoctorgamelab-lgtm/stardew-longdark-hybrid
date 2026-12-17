' Starts the Strange Ranger status page (tools/status/server.py) with no window.
' A shortcut to this file in the Windows Startup folder runs it at log-on.
Set fso = CreateObject("Scripting.FileSystemObject")
root = fso.GetParentFolderName(fso.GetParentFolderName(fso.GetParentFolderName(WScript.ScriptFullName)))
Set sh = CreateObject("WScript.Shell")
sh.CurrentDirectory = root
sh.Run "pythonw """ & root & "\tools\status\server.py""", 0, False
