#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

#Include ..\lib\KomorebiEvents.ahk

class BadPipe
{
  ERROR_BROKEN_PIPE := 109
  ERROR_BAD_PIPE := 230
  lastErrorCode := this.ERROR_BAD_PIPE
  event := false

  create() => 0
  connect() => 0
  disconnect() => 0
  closeHandle() => 0
  ; Serve the event once, like a real pipe read.
  getData() {
    event := this.event
    this.event := false
    return event
  }
}

commandCalls := 0
waitingCalls := 0
running := false
failures := []

isRunningStub(*) => running
noopStub(*) => 0

togglePauseStub(*) {
  global commandCalls
  commandCalls++
}

subscribeStub(*) {
  global commandCalls
  commandCalls++
}

waitingStub(*) {
  global waitingCalls
  waitingCalls++
  KomorebiTray.currentIcon := "app"
}

expect(label, waiting, commands) {
  global failures, waitingCalls, commandCalls
  if (waitingCalls != waiting or commandCalls != commands) {
    failures.Push(label ": waiting=" waitingCalls " commands=" commandCalls
      . ", expected waiting=" waiting " commands=" commands)
  }
}

Komorebi.DefineProp("isRunning", { Get: isRunningStub })
Komorebi.DefineProp("togglePause", { Call: togglePauseStub })
Komorebi.DefineProp("subscribe", { Call: subscribeStub })
KomorebiTray.DefineProp("waiting", { Call: waitingStub })
KomorebiTray.DefineProp("updateStatus", { Call: noopStub })
pipe := BadPipe()
KomorebiEvents.pipe := pipe
KomorebiTray.currentIcon := "d-1"

; komorebi is gone: wait without sending commands.
KomorebiEvents.listen()
if (KomorebiTray.currentIcon != "app") {
  failures.Push("icon=" KomorebiTray.currentIcon ", expected app")
}
expect("absent komorebi", 1, 0)

; komorebi is running but did not join: it may still be starting.
running := true
KomorebiEvents.listen()
expect("first bad pipe", 2, 0)

; It still did not join on retry: it is paused, so resume it once.
KomorebiEvents.listen()
expect("second bad pipe", 3, 1)

; The count restarts after a resume.
KomorebiEvents.listen()
expect("bad pipe after resume", 4, 1)

; A valid event proves the connection worked and restarts the count.
pipe.lastErrorCode := 0
pipe.event := '{"state":{"is_paused":false,"monitors":{"focused":0,"elements":'
  . '[{"name":"D","work_area_size":{"left":0,"top":0,"right":1,"bottom":1},'
  . '"workspaces":{"focused":0,"elements":[{"name":"W"}]}}]}}}'
KomorebiEvents.listen()
pipe.lastErrorCode := pipe.ERROR_BAD_PIPE
KomorebiEvents.listen()
expect("bad pipe after an event", 5, 1)

SetTimer(KomorebiEvents.listener, 0)
SetTimer(KomorebiEvents.waiter, 0)

if (failures.Length) {
  for failure in failures {
    FileAppend("FAIL: " failure "`n", "*")
  }
  ExitApp(1)
}

FileAppend("PASS: bad pipe waits, then resumes a paused komorebi once.`n", "*")
ExitApp(0)
