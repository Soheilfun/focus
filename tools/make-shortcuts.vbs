Option Explicit

Dim shell, target, folder, desktop, programs

If WScript.Arguments.Count < 1 Then
	WScript.Echo "usage: make-shortcuts.vbs <full path to FocusLock.exe>"
	WScript.Quit 1
End If

target = WScript.Arguments(0)
Set shell = CreateObject("WScript.Shell")
folder = Left(target, InStrRev(target, "\") - 1)
desktop = shell.SpecialFolders("Desktop")
programs = shell.SpecialFolders("Programs")

MakeLink desktop & "\Focus Lock.lnk"
MakeLink programs & "\Focus Lock.lnk"
WScript.Echo "Shortcuts created."

Sub MakeLink(path)
	Dim link
	Set link = shell.CreateShortcut(path)
	link.TargetPath = target
	link.WorkingDirectory = folder
	link.IconLocation = target & ",0"
	link.Description = "Focus Lock"
	link.Save
End Sub
