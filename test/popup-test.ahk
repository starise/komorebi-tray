#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

#Include ..\lib\Popup.ahk

Popup.initialize()
popupHwnd := Popup.hwnd
Popup.new("Lifecycle check", 50)
if (Popup.hwnd != popupHwnd) {
  throw Error("Popup HWND was recreated.")
}
Sleep(100)
if (WinGetTransparent("ahk_id " popupHwnd) != 0) {
  throw Error("Popup did not become transparent.")
}

singleLine := Popup.measure("Message")
multipleLines := Popup.measure("Message`nMessage")
if (multipleLines.height <= singleLine.height) {
  throw Error("Popup multiline measurement failed.")
}

; The popup centres on the work area komorebi reports for its display.
area := {left: 200, top: 100, right: 1000, bottom: 700}
Popup.new("Given area", 50, area)
WinGetPos(&x, &y, &width, &height, "ahk_id " popupHwnd)
if (x != Round((area.left + area.right - width) / 2)
  or y != area.bottom - height - Popup.BOTTOM_OFFSET) {
  throw Error("Popup was not placed on the given work area.")
}

; Without an area, messages use the primary display.
Popup.new("Primary display", 50)
MonitorGetWorkArea(MonitorGetPrimary(), &left, &top, &right, &bottom)
WinGetPos(&x, &y, &width, &height, "ahk_id " popupHwnd)
if (x != Round((left + right - width) / 2)
  or y != bottom - height - Popup.BOTTOM_OFFSET) {
  throw Error("Popup did not use the primary display.")
}

Popup.new("Message 1", 2000)

Sleep(500)

Popup.new("Message changed`nbefore timeout", 2000)

Sleep(2500)

Popup.new("Message after timeout", 2000)

Sleep(2000)

Popup.destroy()
