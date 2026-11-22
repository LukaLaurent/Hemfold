# MouseFence

Created by **Luka LAURENT**.

Keeps your mouse on one screen. Press a shortcut and the mouse stays on the screen it is on; press it again to free it.
Made for Windows 11 PCs with two or more screens. Lives in the system tray.

## Start it

Download the repository (green **Code** button, then **Download ZIP**), unzip it anywhere, and double-click
**`MouseFence.cmd`**. The MouseFence window opens and the icon appears in the tray.

MouseFence runs through Windows' own PowerShell (`app\MouseFence.ps1` contains the whole program), so it works
even on PCs where Smart App Control blocks unsigned `.exe` files. No console window appears.

## Use it

| Default shortcut | Action |
|---|---|
| `Ctrl + Alt + L` | Lock the mouse to the current screen, or free it |

- Change the shortcut on the **Home** tab: click the box, then press a key combination. Backspace removes it.
  If another program already uses the combination, MouseFence tells you.
- The **Active** switch turns MouseFence on or off. Turning it off frees the mouse.
- A short message shows on screen when the mouse is locked or freed. Screens are numbered from left to right.
- Left-click the tray icon to open the window; right-click it to lock, free, turn on or off, or quit.
- The tray icon shows the state: orange screen when locked, outline when free, grey when off.

If Windows drops the lock on its own (lock screen, security prompt), MouseFence puts it back. If the locked screen
is unplugged, the mouse is freed.

## Settings

English or Français, Light, System or Dark theme, start with Windows, and the on-screen message.
The **About** tab shows the version.

## Command line

```
powershell -ExecutionPolicy Bypass -File app\MouseFence.ps1 [--autostart] [--exit]
```

`--autostart` starts in the tray without opening the window, `--exit` stops a running MouseFence.
Starting it again while it runs opens the window.

## Files

- Settings: `data\settings.ini`
- Logs: `logs\MouseFence.log`

Both folders are created next to `MouseFence.cmd` the first time it runs.

## Build

```
powershell -ExecutionPolicy Bypass -File app\build.ps1
```

This uses the C# compiler built into Windows (.NET Framework 4.8), so no SDK is needed. Sources are in `app\src\`.
The build checks that everything compiles, then writes `app\MouseFence.ps1` and `MouseFence.cmd`.

## License

MIT, see [LICENSE](LICENSE).
