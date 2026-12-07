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

; Each komorebi display name maps to its Windows monitor work area.
expectPlaced(display, monitor) {
  Popup.new("Display " display, 50, display)
  MonitorGetWorkArea(monitor, &left, &top, &right, &bottom)
  WinGetPos(&x, &y, &width, &height, "ahk_id " Popup.hwnd)
  if (x != Round((left + right - width) / 2)
    or y != bottom - height - Popup.BOTTOM_OFFSET) {
    throw Error("Popup for '" display "' was not on monitor " monitor ".")
  }
  ; Ask Windows which monitor holds the popup: independent of DPI coordinates.
  info := Buffer(104, 0) ; MONITORINFOEXW
  NumPut("UInt", info.Size, info)
  DllCall("User32\GetMonitorInfoW", "Ptr",
    DllCall("User32\MonitorFromWindow", "Ptr", Popup.hwnd, "UInt", 0, "Ptr"),
    "Ptr", info)
  if (StrGet(info.Ptr + 40, "UTF-16") != MonitorGetName(monitor)) {
    throw Error("Windows puts the popup for '" display "' on "
      . StrGet(info.Ptr + 40, "UTF-16") ".")
  }
}
loop MonitorGetCount() {
  expectPlaced(SubStr(MonitorGetName(A_Index), 5), A_Index)
}

; Unknown or missing names use the primary display.
expectPlaced("NO-SUCH-DISPLAY", MonitorGetPrimary())
expectPlaced("", MonitorGetPrimary())

Popup.new("Message 1", 2000)

Sleep(500)

Popup.new("Message changed`nbefore timeout", 2000)

Sleep(2500)

Popup.new("Message after timeout", 2000)

Sleep(2000)

Popup.destroy()
