Option Explicit

Dim shell, fso, desktop, programs

Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
desktop = shell.SpecialFolders("Desktop")
programs = shell.SpecialFolders("Programs")

Drop desktop & "\Focus Lock.lnk"
Drop programs & "\Focus Lock.lnk"
WScript.Echo "Shortcuts removed."

Sub Drop(path)
	If fso.FileExists(path) Then fso.DeleteFile path, True
End Sub
