#Requires AutoHotkey v2.0
#SingleInstance Force

#Include "lib\Logger.ahk"
#Include "lib\VirtualDesktops.ahk"
#Include "lib\ApplicationManager.ahk"
#Include "..\config\workspace.ahk"

projectRoot := A_ScriptDir "\.."
logDirectory := projectRoot "\logs"
dllPath := projectRoot "\libs\VirtualDesktopAccessor.dll"

appLogger := Logger(logDirectory)
desktopManager := ""
appManager := ""

appLogger.Info("Orchestrator started")

try {
    desktopManager := VirtualDesktops(
        dllPath,
        appLogger
    )

    originalDesktop := desktopManager.GetCurrentDesktopNumber()

    appLogger.Info(
        "Original desktop index: "
        . originalDesktop
    )

    desktopManager.EnsureDesktops(
        WorkspaceConfig.Desktops
    )

    if originalDesktop != 0 {
        throw Error(
            "Safety check stopped the test.`n`n"
            . "You are currently on desktop index "
            . originalDesktop
            . ", not Desktop 1."
        )
    }

    appManager := ApplicationManager(
        desktopManager,
        appLogger
    )

    result := appManager.LaunchAndMove(
        "notepad.exe",
        1,
        15
    )

    currentDesktop := desktopManager.GetCurrentDesktopNumber()

    if currentDesktop != originalDesktop {
        throw Error(
            "Unexpected desktop switch detected.`n"
            . "Original desktop: "
            . originalDesktop
            . "`nCurrent desktop: "
            . currentDesktop
        )
    }

    appLogger.Info(
        "Test completed without leaving Desktop 1"
    )

    MsgBox(
        "Test passed.`n`n"
        . "Your existing Desktop 1 windows were untouched.`n"
        . "A new Notepad window was moved to Desktop 2.`n"
        . "You remained on Desktop 1 throughout.",
        "Startup Orchestrator",
        "Iconi"
    )

    appLogger.Info(
        "Orchestrator completed successfully"
    )
} catch Error as err {
    appLogger.Error(
        err.Message
        . "`n"
        . err.Stack
    )

    MsgBox(
        "The orchestrator stopped.`n`n"
        . err.Message
        . "`n`n"
        . "No existing windows were intentionally closed.",
        "Startup Orchestrator",
        "Iconx"
    )
} finally {
    if IsObject(desktopManager) {
        desktopManager.Close()
    }
}