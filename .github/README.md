# Hemfold

Made by **NovaFox**. Formerly called MouseFence.

Keeps your mouse on one screen. Press a shortcut and the mouse stays on the screen it is on; press it again to free it.
Made for Windows 11 PCs with two or more screens. Lives in the system tray.

## Start it

1. Download the latest release zip (or the green **Code** button, then **Download ZIP**).
2. Right-click the zip, choose **Properties**, tick **Unblock** and press OK. Without this, Windows Smart App Control
   blocks apps that come from the internet.
3. Extract it and double-click **`Hemfold.cmd`**. A loading screen shows, then the welcome window.
4. Choose **Install on this PC** (default folder `%LOCALAPPDATA%\Programs\Hemfold`, **Change** picks another one)
   or **Run from this folder**. Installing adds Hemfold to the Start menu and to Windows Apps, with an optional
   desktop shortcut and start with Windows.

Hemfold runs through Windows' own PowerShell (`app\Hemfold.ps1` contains the whole program), so it works
even on PCs where Smart App Control blocks unsigned `.exe` files. No console window appears.

## Use it

| Default shortcut | Action |
|---|---|
| `Ctrl + Alt + L` | Lock the mouse to the current screen, or free it |

- Change the shortcut on the **Home** tab: click the box, then press a key combination. Backspace removes it.
  If another program already uses the combination, Hemfold tells you.
- The **Active** switch turns Hemfold on or off. Turning it off frees the mouse.
- A short message shows on screen when the mouse is locked or freed. Screens are numbered from left to right.
- Left-click the tray icon to open the window; right-click it to lock, free, turn on or off, or quit.
- The tray icon shows the state: orange screen when locked, outline when free, grey when off.

If Windows drops the lock on its own (lock screen, security prompt), Hemfold puts it back. If the locked screen
is unplugged, the mouse is freed.

## Settings

English or Français, Light, System or Dark theme, start with Windows, the on-screen message and the logs folder.
**Uninstall** removes Hemfold, its shortcuts and its settings (also available from Windows Settings, Apps).
When Hemfold runs from a folder, the same place offers **Install** instead. The **About** tab shows the version.

## Command line

```
powershell -ExecutionPolicy Bypass -File app\Hemfold.ps1 [--autostart] [--exit]
```

`--autostart` starts in the tray without opening the window, `--exit` stops a running Hemfold,
`--uninstall` removes an installed copy.
Starting it again while it runs opens the window.

## Files

- Settings: `data\settings.ini`
- Logs: `logs\Hemfold.log`

Both folders are created next to `Hemfold.cmd` the first time it runs.

## Build

```
powershell -ExecutionPolicy Bypass -File app\build.ps1
```

This uses the C# compiler built into Windows (.NET Framework 4.8), so no SDK is needed. Sources are in `app\src\`.
The build checks that everything compiles, then writes `app\Hemfold.ps1` and `Hemfold.cmd`.

## License

MIT, see [LICENSE](LICENSE).
