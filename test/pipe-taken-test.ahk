#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

messages := []
MsgBox(text := "", *) {
  global messages
  messages.Push(text)
}

#Include ..\lib\KomorebiEvents.ahk

class TakenPipe
{
  create() => ""
  connect() => 0
}

subscribeCalls := 0
listenCalls := 0

subscribeStub(*) {
  global subscribeCalls
  subscribeCalls++
}

listenStub(*) {
  global listenCalls
  listenCalls++
}

; start() must exit the app: check what it did before exiting.
checkExit(*) {
  failures := []
  if (subscribeCalls) {
    failures.Push("subscribe called " subscribeCalls " times")
  }
  if (listenCalls) {
    failures.Push("listener ran " listenCalls " times")
  }
  if (messages.Length != 1 or not InStr(messages[1], "\\.\pipe\komorebi-tray")) {
    failures.Push("expected one message naming the pipe")
  }
  for failure in failures {
    FileAppend("FAIL: " failure "`n", "*")
  }
  if (not failures.Length) {
    FileAppend("PASS: a taken pipe shows a message and exits.`n", "*")
  }
  ExitApp(failures.Length ? 1 : 0)
}

Komorebi.DefineProp("subscribe", { Call: subscribeStub })
KomorebiEvents.pipe := TakenPipe()
KomorebiEvents.listener := listenStub
OnExit(checkExit)

KomorebiEvents.start()
Sleep(200)
SetTimer(listenStub, 0)
OnExit(checkExit, 0)
FileAppend("FAIL: start() returned (subscribe=" subscribeCalls
  . ", listen=" listenCalls ", messages=" messages.Length ")`n", "*")
ExitApp(1)
