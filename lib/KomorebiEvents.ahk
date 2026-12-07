#Include Komorebi.ahk
#Include KomorebiTray.ahk
#Include NamedPipe.ahk
#Include JSON.ahk

Class KomorebiEvents
{
  ; Name of the pipe.
  static pipeName := "komorebi-tray"
  ; Current named pipe instance.
  static pipe := NamedPipe(this.pipeName)
  ; Last valid event as json object.
  static lastEvent := ""
  ; Method for komorebi event listening.
  static listener := ObjBindMethod(this, "listen")
  ; Method to wait for komorebi to be launched.
  static waiter := ObjBindMethod(this, "wait")
  ; Consecutive connections that komorebi never joined.
  static badPipeCount := 0

  ; Start listening to komorebi named pipe.
  static start() {
    ; The pipe allows one instance: another tray already owns it.
    if (not this.pipe.create()) {
      MsgBox("Another Komorebi Tray seems to be running: the pipe "
        . "\\.\pipe\" this.pipeName " is in use.", "Komorebi Tray", "Iconx")
      ExitApp(1)
    }
    this.openConnection()
    SetTimer(this.listener, 10)
  }

  ; Stop listening and close the named pipe.
  static stop() {
    SetTimer(this.listener, 0)
    this.closeConnection()
  }

  ; Create and connect to a new named pipe.
  static openConnection() {
    Komorebi.subscribe(this.pipeName)
    this.pipe.connect()
  }

  ; Disconnect and close active named pipe.
  static closeConnection() {
    this.pipe.disconnect()
    this.pipe.closeHandle()
  }

  ; Wait for komorebi to exit the waiting state.
  static wait() {
    if (Komorebi.isRunning) {
      KomorebiEvents.start()
      KomorebiTray.start()
      SetTimer(this.waiter, 0)
    }
  }

  ; Listen to komorebi messages on the pipe.
  static listen() {
    ; Drain every queued event: only the latest state matters.
    event := ""
    while (data := this.pipe.getData()) {
      event := data
    }
    ; The last read ended the loop, so its error is the current one.
    pipeError := this.pipe.lastErrorCode

    ; The connection has been lost, maybe komorebi has been stopped.
    ; Stop listening and wait for komorebi to be started.
    if (pipeError = this.pipe.ERROR_BROKEN_PIPE
      or pipeError = this.pipe.ERROR_BAD_PIPE) {
      KomorebiEvents.stop()
      KomorebiTray.waiting()
      ; A paused komorebi ignores subscribe-pipe, but so does one that is
      ; still starting. Only a repeated failure means it is paused.
      if (pipeError = this.pipe.ERROR_BAD_PIPE) {
        this.badPipeCount := Komorebi.isRunning ? this.badPipeCount + 1 : 0
        if (this.badPipeCount >= 2) {
          this.badPipeCount := 0
          Komorebi.togglePause()
        }
      }
      SetTimer(this.waiter, 2000)
      return
    }
    ; If the event is not empty and contains new data
    if (event and event != this.lastEvent) {
      try {
        state := JSON.Load(event)["state"]
        display := state["monitors"]["focused"] + 1
        displayData := state["monitors"]["elements"][display]
        workspace := displayData["workspaces"]["focused"] + 1
        workspaceData := displayData["workspaces"]["elements"][workspace]
        ; Read every value before assigning any, so a bad event changes nothing.
        isPaused := state["is_paused"]
        displayName := displayData["name"]
        workspaceName := workspaceData["name"]
        ; komorebi sizes are physical pixels; right/bottom are width/height.
        size := displayData["work_area_size"]
        workArea := {
          left: size["left"],
          top: size["top"],
          right: size["left"] + size["right"],
          bottom: size["top"] + size["bottom"]
        }

        this.lastEvent := event
        this.badPipeCount := 0
        Komorebi.isPaused := isPaused
        Komorebi.display := display
        Komorebi.displayName := displayName
        Komorebi.workArea := workArea
        Komorebi.workspace := workspace
        Komorebi.workspaceName := workspaceName
          ? workspaceName
          : "Workspace " workspace
        KomorebiTray.updateStatus()
      } catch Error as e {
        OutputDebug("Invalid komorebi event: " e.Message)
      }
    }
  }
}
