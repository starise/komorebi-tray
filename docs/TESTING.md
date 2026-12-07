# Testing

There is no unified test command. Report scripts run, manual checks, and
untested paths. Use a disposable configuration for startup/profile work:

```powershell
$env:KOMOREBI_CONFIG_HOME = "$PWD\.local-test\komorebi"
AutoHotkey.exe .\komorebi-tray.ahk
```

## Scripts

| Change      | Run                                      | Also verify                                                                   |
| ----------- | ---------------------------------------- | ----------------------------------------------------------------------------- |
| Popup       | `test/popup-test.ahk`                    | focus retention, placement/DPI, no AppStarting cursor                         |
| Pipe errors | `test/events-test.ahk`                    | waiting state; a paused komorebi is resumed only after a repeated bad pipe    |
| Pipe taken  | `test/pipe-taken-test.ahk`               | a second copy from another folder shows a message and exits; the first works |
| Events      | `test/event-state-test.ahk`              | a valid event updates all state; a bad event changes none                     |
| Disconnect  | `test/disconnect-state-test.ahk`         | stop while paused, start externally: neutral icon and "Pause", no popup       |
| Pipe/events | `test/pipe-test.ahk` (requires komorebi) | external stop/restart reconnects; malformed/large events do not corrupt state |
| Settings    | `test/settings-test.ahk`                 | expected key only changes                                                     |
| Profiles    | `test/profile-selection-test.ahk`        | missing key falls back to the first profile; missing profile shows a popup    |
| Theme/icons | `test/theme-test.ahk`                    | switch Windows light/dark mode and open the tray menu                         |

Run one script at a time from PowerShell (Git Bash rewrites `/ErrorStdOut`
into a path). Every script exits non-zero on failure and prints the reason;
runtime errors fail the same way instead of opening a dialog:

```powershell
AutoHotkey.exe /ErrorStdOut .\test\settings-test.ahk | Out-String; $LASTEXITCODE
```

The pipe test fails if komorebi is not running or sends no event within 5 s.

## By area

- Startup/profile: test with empty config; saved valid/invalid profile;
  profile switching; missing profile leaves the active process and settings
  unchanged.
- Tray: pause/resume label and icon, waiting state, tooltip, profile checkmark,
  and launch from a different working directory.
- Build: run the changed target. For release/package changes, inspect ZIP and
  install/uninstall the MSI independently.
- Icons: run `pnpm install; pnpm run genicons`; verify generated tray icons exist.

For cross-cutting changes: start with empty config, switch workspace, pause and
resume, switch profile, then externally stop and restart komorebi.
