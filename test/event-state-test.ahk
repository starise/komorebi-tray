#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

#Include ..\lib\KomorebiEvents.ahk

; Serves queued events without a real pipe or komorebi.
class FakePipe
{
  ERROR_BROKEN_PIPE := 109
  ERROR_BAD_PIPE := 230
  lastErrorCode := 0
  ; Error code set once the queue is empty.
  endError := 0
  events := []

  disconnect() => 0
  closeHandle() => 0

  getData() {
    this.lastErrorCode := this.events.Length ? 0 : this.endError
    return this.events.Length ? this.events.RemoveAt(1) : false
  }
}

failures := []

; Builds a minimal komorebi notification; omitted names leave the key out.
stateEvent(paused, display, workspace, displayName?, workspaceName?) {
  workspaces := []
  loop 3 {
    ws := Map()
    if (IsSet(workspaceName)) {
      ws["name"] := workspaceName
    }
    workspaces.Push(ws)
  }
  monitors := []
  loop 2 {
    ; Side-by-side 1920x1080 displays; komorebi's right/bottom are sizes.
    monitor := Map("workspaces", Map(
      "focused", workspace - 1,
      "elements", workspaces
    ), "work_area_size", Map(
      "left", (A_Index - 1) * 1920, "top", 0, "right", 1920, "bottom", 1080
    ))
    if (IsSet(displayName)) {
      monitor["name"] := displayName
    }
    monitors.Push(monitor)
  }
  return JSON.Dump(Map("state", Map(
    "is_paused", paused ? JSON.True : JSON.False,
    "monitors", Map("focused", display - 1, "elements", monitors)
  )))
}

applyEvent(event) {
  KomorebiEvents.pipe.events.Push(event)
  KomorebiEvents.listen()
}

expectState(label, paused, display, displayName, workspace, workspaceName) {
  global failures
  actual := Komorebi.isPaused "|" Komorebi.display "|" Komorebi.displayName
    . "|" Komorebi.workspace "|" Komorebi.workspaceName
  expected := paused "|" display "|" displayName "|" workspace "|" workspaceName
  if (actual != expected) {
    failures.Push(label ": expected " expected ", got " actual)
  }
}

updateCalls := 0
updateStub(*) {
  global updateCalls
  updateCalls++
}

expectUpdates(label, expected) {
  global failures, updateCalls
  if (updateCalls != expected) {
    failures.Push(label ": updateStatus=" updateCalls ", expected " expected)
  }
  updateCalls := 0
}

KomorebiEvents.pipe := FakePipe()
KomorebiTray.DefineProp("updateStatus", { Call: updateStub })

applyEvent(stateEvent(false, 2, 3, "DISPLAY2", "Code"))
expectState("valid event", 0, 2, "DISPLAY2", 3, "Code")
area := Komorebi.workArea
if (area.left != 1920 or area.top != 0 or area.right != 3840
  or area.bottom != 1080) {
  failures.Push("work area: " area.left "," area.top "," area.right ","
    . area.bottom ", expected 1920,0,3840,1080")
}
expectUpdates("valid event", 1)

applyEvent(stateEvent(true, 1, 2, "DISPLAY1", ""))
expectState("unnamed workspace", 1, 1, "DISPLAY1", 2, "Workspace 2")

good := stateEvent(false, 2, 3, "DISPLAY2", "Code")
applyEvent(good)
updateCalls := 0
applyEvent(SubStr(good, 1, StrLen(good) // 2))
expectState("truncated event", 0, 2, "DISPLAY2", 3, "Code")
applyEvent(good)
expectUpdates("truncated or unchanged event", 0)

applyEvent(stateEvent(true, 1, 1, , "Mail"))
expectState("monitor without name", 0, 2, "DISPLAY2", 3, "Code")

applyEvent(stateEvent(true, 1, 1, "DISPLAY1"))
expectState("workspace without name", 0, 2, "DISPLAY2", 3, "Code")

KomorebiEvents.pipe.events.Push(stateEvent(false, 1, 1, "DISPLAY1", "Mail"))
KomorebiEvents.pipe.events.Push(stateEvent(true, 2, 2, "DISPLAY2", "Web"))
applyEvent(stateEvent(false, 1, 3, "DISPLAY1", "Chat"))
expectState("queued events", 0, 1, "DISPLAY1", 3, "Chat")

waitingCalls := 0
waitingStub(*) {
  global waitingCalls
  waitingCalls++
}
notRunningStub(*) => false
Komorebi.DefineProp("isRunning", { Get: notRunningStub })
KomorebiTray.DefineProp("waiting", { Call: waitingStub })
KomorebiEvents.pipe.endError := KomorebiEvents.pipe.ERROR_BROKEN_PIPE
applyEvent(stateEvent(true, 2, 2, "DISPLAY2", "Web"))
if (waitingCalls != 1) {
  failures.Push("queue ending on broken pipe: waiting=" waitingCalls)
}

SetTimer(KomorebiEvents.listener, 0)
SetTimer(KomorebiEvents.waiter, 0)

if (failures.Length) {
  for failure in failures {
    FileAppend("FAIL: " failure "`n", "*")
  }
  ExitApp(1)
}

FileAppend("PASS: events update all state or none.`n", "*")
ExitApp(0)
