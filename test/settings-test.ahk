#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

#Include ..\lib\Settings.ahk

Settings.configFile := A_Temp "\komorebi-tray-settings-test-" A_TickCount ".ini"

Settings.save("default.ahk", "active", "profiles")
currentProfile := Settings.load("active", "profiles")
FileDelete(Settings.configFile)

if (currentProfile != "default.ahk") {
  FileAppend("FAIL: read back '" currentProfile "'.`n", "*")
  ExitApp(1)
}

FileAppend("PASS: settings round trip.`n", "*")
ExitApp(0)
