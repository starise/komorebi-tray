Class Komorebi
{
  ; Userprofile folder path.
  static USERPROFILE := EnvGet("USERPROFILE")
  ; Komorebi config home folder path.
  static CONFIG_HOME := EnvGet("KOMOREBI_CONFIG_HOME")

  ; Userprofile komorebi.json file path.
  static userProfileJson => this.USERPROFILE "\komorebi.json"

  ; Default komorebi.json file path.
  static configJson => this.CONFIG_HOME "\komorebi.json"

  ; Return true if komorebi.exe is running in background
  static isRunning => ProcessExist("komorebi.exe")
  ; True if komorebi is paused.
  static isPaused := false
  ; Process ID of the active autohotkey profile.
  static configAhkPid := 0
  ; Number of current focused display.
  static display := 0
  ; Number of last focused display.
  static displayLast := 0
  ; Name of current focused display.
  static displayName := ""
  ; Work area of the focused display: {left, top, right, bottom} edges.
  static workArea := ""
  ; Number of current focused workspace.
  static workspace := 0
  ; Name of the current workspace.
  static workspaceName := ""
  ; Number of max supported workspaces.
  static workspaceMax := 8
  ; Number of last focused workspace.
  static workspaceLast := 0

  ; Send a command to komorebic executable.
  static command(cmd) {
    RunWait(Format("komorebic.exe {}", cmd), , "Hide")
  }

  ; Start komorebi.exe.
  static start() {
    this.command("start")
  }

  ; Stop komorebi.exe process.
  static stop() {
    this.command("stop")
  }

  ; Toggle on/off window tiling management.
  static togglePause() {
    this.command("toggle-pause")
  }

  ; Start the active autohotkey profile.
  static startConfigAhk(profilePath) {
    if (not FileExist(profilePath)) {
      throw Error("AutoHotkey profile not found: " profilePath)
    }
    this.stopConfigAhk()
    command := A_IsCompiled
      ? Format('"{}" /script "{}"', A_ScriptFullPath, profilePath)
      : Format('"{}" "{}"', A_AhkPath, profilePath)
    Run(command, , "Hide", &pid)
    this.configAhkPid := pid
  }

  ; Stop the active autohotkey profile.
  static stopConfigAhk() {
    pid := this.configAhkPid
    if (not pid or not ProcessExist(pid)) {
      return
    }
    hiddenWindows := DetectHiddenWindows(true)
    hwnd := WinExist("ahk_pid " pid " ahk_class AutoHotkey")
    DetectHiddenWindows(hiddenWindows)
    if (hwnd) {
      try WinClose(hwnd)
      ProcessWaitClose(pid, 1)
    }
    if (ProcessExist(pid)) {
      ProcessClose(pid)
      ProcessWaitClose(pid, 1)
    }
    this.configAhkPid := 0
  }

  ; Subscribe komorebi to a named pipe.
  static subscribe(pipe_name) {
    this.command(Format("subscribe-pipe {}", pipe_name))
  }

  ; Unsubscribe komorebi from a named pipe.
  static unsubscribe(pipe_name) {
    this.command(Format("unsubscribe-pipe {}", pipe_name))
  }

  ; Fetch and create needed configuration files
  static newConfigFiles() {
    ; Download latest komorebi.json example
    Download(
      "https://raw.githubusercontent.com/LGUG2Z/komorebi/master/docs/komorebi.example.json",
      this.configJson
    )
    ; Use `KOMOREBI_CONFIG_HOME` as root for applications.json
    jsonConfig := FileRead(this.configJson)
    jsonConfig := StrReplace(jsonConfig, "$Env:USERPROFILE", "$Env:KOMOREBI_CONFIG_HOME")
    FileDelete(this.configJson)
    FileAppend(jsonConfig, this.configJson)
    ; Fetch the latest version of applications.json
    this.command("fetch-app-specific-configuration")
  }
}
