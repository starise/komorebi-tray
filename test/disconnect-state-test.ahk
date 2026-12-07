#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

TraySetIcon(*) {
}

#Include ..\lib\KomorebiTray.ahk

popups := []

popupStub(this, text, *) {
  popups.Push(text)
}

noop(*) {
}

; Return true if the tray menu has an item with this name.
hasItem(name) {
  try {
    KomorebiTray.mainMenu.Disable(name)
    return true
  } catch {
    return false
  }
}

Popup.DefineProp("new", { Call: popupStub })
KomorebiTray.mainMenu.Delete()
KomorebiTray.mainMenu.Add("Pause", noop)

; Paused on workspace 3 before komorebi disconnects.
Komorebi.display := 1
Komorebi.workspace := 3
Komorebi.workspaceName := "workspace 3"
Komorebi.isPaused := true
KomorebiTray.updateStatus()

KomorebiTray.waiting()
popups := []

failures := []
if (Komorebi.display or Komorebi.workspace or Komorebi.isPaused) {
  failures.Push("state display=" Komorebi.display
    " workspace=" Komorebi.workspace " paused=" Komorebi.isPaused)
}
for (text in popups) {
  failures.Push("popup=" text)
}
if (KomorebiTray.currentIcon != "app") {
  failures.Push("icon=" KomorebiTray.currentIcon)
}
if (KomorebiTray.menuPaused or not hasItem("Pause") or hasItem("Resume")) {
  failures.Push("menu still paused")
}

if (failures.Length) {
  for (failure in failures) {
    FileAppend("FAIL: " failure "`n", "*")
  }
  ExitApp(1)
}

FileAppend("PASS: disconnect clears tray state.`n", "*")
ExitApp(0)
