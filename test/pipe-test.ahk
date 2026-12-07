#Requires AutoHotkey v2.0
#SingleInstance Force
#ErrorStdOut

; Runtime errors still open a dialog under #ErrorStdOut: fail instead.
OnError((e, *) => (FileAppend("FAIL: " e.Message "`n", "*"), ExitApp(1)))

#Include ..\lib\Komorebi.ahk
#Include ..\lib\NamedPipe.ahk

; Test komorebi pipe connection (requires a running komorebi)

PIPE_NAME := A_ScriptName
testPipe := NamedPipe(PIPE_NAME)
subscribed := false

; Always release komorebi and the pipe, even on failure
cleanup(*) {
  if (subscribed) {
    Komorebi.unsubscribe(PIPE_NAME)
  }
  if (testPipe.pipeHandle != -1) {
    testPipe.disconnect()
    testPipe.closeHandle()
  }
}
OnExit(cleanup)

fail(message) {
  FileAppend("FAIL: " message "`n", "*")
  ExitApp(1)
}

expectConnect(expected) {
  testPipe.connect()
  code := testPipe.lastErrorCode
  if (code != expected) {
    fail("connect() error " code ", expected " expected ".")
  }
}

if (not Komorebi.isRunning) {
  fail("komorebi is not running.")
}

; Try to Connect to unexisting named pipe
expectConnect(6) ; ERROR_INVALID_HANDLE

; Create a new named pipe
testPipe.create()

; The pipe is waiting for connection
expectConnect(536) ; ERROR_PIPE_LISTENING

; Connect komorebi to the new pipe
Komorebi.subscribe(PIPE_NAME)
subscribed := true

; The pipe is now connected
expectConnect(535) ; ERROR_PIPE_CONNECTED

; Unsubscribe komorebi from the pipe
; Disconnect and close the handle
Komorebi.unsubscribe(PIPE_NAME)
subscribed := false
testPipe.disconnect()
testPipe.closeHandle()

Sleep(500)

; Initialize a new pipe with a new handle
; Subscribe komorebi to the new pipe
testPipe.create()
Komorebi.subscribe(PIPE_NAME)
subscribed := true

; Wait for the first komorebi event
deadline := A_TickCount + 5000
while (not pipeData := testPipe.getData()) {
  if (A_TickCount > deadline) {
    fail("no komorebi event within 5 s.")
  }
  Sleep(100)
}

FileAppend("PASS: received a komorebi event.`n", "*")
ExitApp(0)
