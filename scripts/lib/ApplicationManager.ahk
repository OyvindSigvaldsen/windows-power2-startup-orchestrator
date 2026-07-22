#Requires AutoHotkey v2.0

class ApplicationManager {
    __New(desktopManager, appLogger) {
        this.desktopManager := desktopManager
        this.appLogger := appLogger
    }

    LaunchAndMove(
        command,
        targetDesktop,
        windowTimeoutSeconds := 15
    ) {
        this.appLogger.Info(
            "Launching application: "
            . command
        )

        processId := 0

        try {
            Run(command, , , &processId)
        } catch Error as err {
            throw Error(
                "Failed to launch application: "
                . command
                . "`n"
                . err.Message
            )
        }

        if !processId {
            throw Error(
                "Application launched without returning a process ID: "
                . command
            )
        }

        this.appLogger.Info(
            "Application process ID: "
            . processId
        )

        windowHandle := this.WaitForWindowByPid(
            processId,
            windowTimeoutSeconds
        )

        this.appLogger.Info(
            "Application window handle: "
            . windowHandle
        )

        this.desktopManager.MoveWindowToDesktop(
            windowHandle,
            targetDesktop
        )

        Sleep(500)

        actualDesktop :=
            this.desktopManager.GetWindowDesktopNumber(
                windowHandle
            )

        if actualDesktop != targetDesktop {
            throw Error(
                "Window move verification failed. "
                . "Expected desktop "
                . targetDesktop
                . ", but found "
                . actualDesktop
            )
        }

        this.appLogger.Info(
            "Verified window on desktop "
            . targetDesktop
        )

        return {
            ProcessId: processId,
            WindowHandle: windowHandle,
            DesktopNumber: actualDesktop
        }
    }

    WaitForWindowByPid(
        processId,
        timeoutSeconds := 15
    ) {
        deadline := A_TickCount + timeoutSeconds * 1000
        windowSelector := "ahk_pid " . processId

        while A_TickCount < deadline {
            windowHandles := WinGetList(windowSelector)

            for windowHandle in windowHandles {
                if this.IsUsableTopLevelWindow(windowHandle) {
                    return windowHandle
                }
            }

            Sleep(200)
        }

        throw Error(
            "No usable window appeared for process ID "
            . processId
            . " within "
            . timeoutSeconds
            . " seconds."
        )
    }

    IsUsableTopLevelWindow(windowHandle) {
        if !windowHandle {
            return false
        }

        try {
            if !WinExist("ahk_id " . windowHandle) {
                return false
            }

            style := WinGetStyle(
                "ahk_id " . windowHandle
            )

            extendedStyle := WinGetExStyle(
                "ahk_id " . windowHandle
            )

            owner :=
                DllCall(
                    "GetWindow",
                    "Ptr", windowHandle,
                    "UInt", 4,
                    "Ptr"
                )

            isVisible := style & 0x10000000
            isToolWindow := extendedStyle & 0x80

            return (
                isVisible
                && !isToolWindow
                && !owner
            )
        } catch {
            return false
        }
    }
}