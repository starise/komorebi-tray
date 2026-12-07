#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

TraySetIcon(*) {
}

#Include ..\lib\KomorebiTray.ahk

fail(message) {
  FileAppend("FAIL: " message "`n", "*")
  ExitApp(1)
}

isChecked(menu, position) {
  ; GetMenuState with MF_BYPOSITION; MF_CHECKED is 0x8.
  state := DllCall(
    "GetMenuState", "Ptr", menu.Handle, "UInt", position - 1, "UInt", 0x400, "UInt"
  )
  return state & 0x8
}

popupMessage := ""
popupStub(this, message, *) {
  global popupMessage
  popupMessage := message
}
Popup.DefineProp("new", { Call: popupStub })

testDir := A_Temp "\komorebi-tray-profile-selection-test"
DirCreate(testDir)
Settings.configFile := testDir "\komorebi-tray.ini"
KomorebiProfile.DefineProp("folder", { Get: (*) => testDir })

; A missing key behaves like no saved profile.
FileOpen(Settings.configFile, "w").Write("[profiles]`n")
if (Settings.load("active", "profiles") != "") {
  fail("missing key did not return an empty string")
}

; Selecting a missing profile leaves the active one untouched.
Settings.save("a.ahk", "active", "profiles")
KomorebiProfile.active := "a.ahk"
KomorebiTray.profileMenu.Add("a.ahk", (*) => 0)
KomorebiTray.profileMenu.Add("missing.ahk", (*) => 0)
KomorebiTray.profileMenu.Check("a.ahk")

KomorebiTray.enableProfile("missing.ahk")

if (KomorebiProfile.active != "a.ahk"
  or Settings.load("active", "profiles") != "a.ahk"
  or not isChecked(KomorebiTray.profileMenu, 1)
  or isChecked(KomorebiTray.profileMenu, 2)
  or not InStr(popupMessage, "missing.ahk")) {
  fail("missing profile changed state (active=" KomorebiProfile.active
    " popup=" popupMessage ")")
}

DirDelete(testDir, true)
FileAppend("PASS: profile selection is robust.`n", "*")
ExitApp(0)
