#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

#Include ..\lib\KomorebiEvents.ahk

; Serves queued events without a real pipe or komorebi.
class FakePipe
{
  ERROR_BROKEN_PIPE := 109
  ERROR_BAD_PIPE := 230
  lastErrorCode := 0
  events := []

  getData() => this.events.Length ? this.events.RemoveAt(1) : false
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
    monitor := Map("workspaces", Map(
      "focused", workspace - 1,
      "elements", workspaces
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

KomorebiEvents.pipe := FakePipe()

applyEvent(stateEvent(false, 2, 3, "DISPLAY2", "Code"))
expectState("valid event", 0, 2, "DISPLAY2", 3, "Code")

applyEvent(stateEvent(true, 1, 2, "DISPLAY1", ""))
expectState("unnamed workspace", 1, 1, "DISPLAY1", 2, "Workspace 2")

good := stateEvent(false, 2, 3, "DISPLAY2", "Code")
applyEvent(good)
applyEvent(SubStr(good, 1, StrLen(good) // 2))
expectState("truncated event", 0, 2, "DISPLAY2", 3, "Code")

applyEvent(stateEvent(true, 1, 1, , "Mail"))
expectState("monitor without name", 0, 2, "DISPLAY2", 3, "Code")

applyEvent(stateEvent(true, 1, 1, "DISPLAY1"))
expectState("workspace without name", 0, 2, "DISPLAY2", 3, "Code")

SetTimer(KomorebiEvents.listener, 0)

if (failures.Length) {
  for failure in failures {
    FileAppend("FAIL: " failure "`n", "*")
  }
  ExitApp(1)
}

FileAppend("PASS: events update all state or none.`n", "*")
ExitApp(0)
