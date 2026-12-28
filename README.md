# Windows Startup Orchestrator

An AutoHotkey v2 script that sets up a Windows 11 workspace in one run. It creates named virtual desktops, opens each app on the right one, arranges the windows and starts background services.

## What it does

1. Creates any missing virtual desktops and names them.
2. Moves apps that are already open to their desktop, and launches the rest.
3. Starts background services, either as a process (such as Ollama) or as an existing Docker container.
4. Tiles, maximizes or minimizes each app's window.
5. Returns to desktop 1 and shows a summary.

If one app or service fails, the rest still run. Details are written to `logs/`.

## Requirements

- Windows 11. The bundled DLL depends on the Windows version, see [Bundled DLL](#bundled-dll).
- 64-bit [AutoHotkey v2](https://www.autohotkey.com/)
- Docker, only if you start containers

## Usage

1. Edit `config/workspace.ahk`. It holds my own setup, so replace the desktops, apps and services with yours.
2. Go to desktop 1. The script stops if you start it from another desktop.
3. Run `scripts/main.ahk`.

To run it when you sign in, put a shortcut to `scripts/main.ahk` in the Startup folder (`Win+R`, then `shell:startup`).

## Configuration

Desktops are created in the order they are listed. Each app needs these settings:

| Setting | Meaning |
|---|---|
| `Id`, `Name` | Identifier, and the name shown in the summary |
| `Enabled` | `false` skips the app |
| `Commands` | Launch commands, tried in order until one works |
| `ProcessNames` | Process names used to find the app's windows |
| `DesktopId` | The desktop the app belongs to |
| `State` | `tile`, `maximized` or `minimized` |
| `WindowTimeoutSeconds` | How long to wait for a window |
| `PostLaunchDelayMs` | Pause after the window appears |

Optional settings:

| Setting | Meaning |
|---|---|
| `WindowTitleContains` | Also match windows by title |
| `AlwaysLaunchNewWindow` | Open a new window even if the app is running |
| `AlwaysRunFirstCommand` | Run the first command even if the app is running |

Docker containers must already exist. The script starts them but does not create them.

Tiled windows are placed on monitor 1.

## Other scripts

- `scripts/discover-apps.ps1` helps you find launch paths and process names. Edit `$TargetPatterns` first. The report is saved to `logs/application-discovery.txt`.
- `tests/virtual-desktops-smoke-test.ahk` checks that the DLL works on your Windows version. It creates a temporary desktop and removes it again.

## Bundled DLL

`libs/VirtualDesktopAccessor.dll` is made by Jari Pennanen and comes from [Ciantic/VirtualDesktopAccessor](https://github.com/Ciantic/VirtualDesktopAccessor). It is under the MIT license, see [`libs/VirtualDesktopAccessor.LICENSE.txt`](libs/VirtualDesktopAccessor.LICENSE.txt).

Windows updates can break it. If the smoke test fails, look for a newer version in that project's releases.
