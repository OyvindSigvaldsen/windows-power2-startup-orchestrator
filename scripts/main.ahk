#Requires AutoHotkey v2.0
#SingleInstance Force

#Include "lib\Logger.ahk"
#Include "lib\VirtualDesktops.ahk"
#Include "lib\ApplicationManager.ahk"
#Include "lib\ServiceManager.ahk"
#Include "..\config\workspace.ahk"

projectRoot := A_ScriptDir . "\.."
logDirectory := projectRoot . "\logs"
dllPath := projectRoot . "\libs\VirtualDesktopAccessor.dll"

appLogger := Logger(logDirectory)
desktopManager := ""
appManager := ""
serviceManager := ""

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

    if originalDesktop != 0 {
        throw Error(
            "Safety check stopped the orchestrator.`n`n"
            . "Open Infrastructure/Desktop 1 and run it again."
            . "`nExpected desktop index: 0"
            . "`nCurrent desktop index: "
            . originalDesktop
        )
    }

    desktopManager.EnsureDesktops(
        WorkspaceConfig.Desktops
    )

    desktopIndexesById := BuildDesktopIndexMap(
        WorkspaceConfig.Desktops
    )

    appManager := ApplicationManager(
        desktopManager,
        appLogger
    )

    serviceManager := ServiceManager(
        appLogger
    )

    applicationResults := appManager.ReconcileApplications(
        WorkspaceConfig.Applications,
        desktopIndexesById
    )

    serviceResults := serviceManager.EnsureServices(
        WorkspaceConfig.Services
    )

    layoutResults := appManager.ArrangeApplications(
        WorkspaceConfig.Desktops,
        WorkspaceConfig.Applications,
        desktopIndexesById
    )

    if !WaitForDesktop(
        desktopManager,
        originalDesktop,
        5000
    ) {
        desktopManager.GoToDesktop(originalDesktop)

        if !WaitForDesktop(
            desktopManager,
            originalDesktop,
            5000
        ) {
            throw Error(
                "The orchestrator failed to return to Infrastructure "
                . "after arranging the virtual desktops."
            )
        }
    }

    summary := BuildRunSummary(
        applicationResults,
        serviceResults,
        layoutResults
    )

    appLogger.Info(
        "Orchestrator completed`n"
        . summary
    )

    MsgBox(
        "Workspace startup completed.`n`n"
        . summary
        . "`nActive desktop returned to Infrastructure.",
        "Startup Orchestrator",
        "Iconi"
    )
} catch Error as err {
    appLogger.Error(
        err.Message
        . "`n"
        . err.Stack
    )

    if IsObject(desktopManager) {
        try {
            desktopManager.GoToDesktop(0)
            WaitForDesktop(desktopManager, 0, 5000)
        }
    }

    MsgBox(
        "The orchestrator stopped.`n`n"
        . err.Message
        . "`n`n"
        . "See the logs directory for details.",
        "Startup Orchestrator",
        "Iconx"
    )
} finally {
    if IsObject(desktopManager) {
        desktopManager.Close()
    }
}

WaitForDesktop(desktopManager, expectedDesktop, timeoutMilliseconds) {
    deadline := A_TickCount + timeoutMilliseconds

    while A_TickCount < deadline {
        try {
            if desktopManager.GetCurrentDesktopNumber() = expectedDesktop {
                return true
            }
        }

        Sleep(200)
    }

    return false
}

BuildDesktopIndexMap(desktopDefinitions) {
    desktopIndexesById := Map()

    for oneBasedIndex, definition in desktopDefinitions {
        desktopId := Trim(definition.Id)

        if desktopId = "" {
            throw Error("Desktop ID cannot be empty.")
        }

        if desktopIndexesById.Has(desktopId) {
            throw Error(
                "Duplicate desktop ID: "
                . desktopId
            )
        }

        desktopIndexesById[desktopId] := oneBasedIndex - 1
    }

    return desktopIndexesById
}

BuildRunSummary(
    applicationResults,
    serviceResults,
    layoutResults
) {
    summary := "Applications:`n"

    applicationCounts := Map(
        "launched", 0,
        "moved", 0,
        "disabled", 0,
        "failed", 0
    )

    for result in applicationResults {
        statusLabel := StrUpper(result.Status)

        if applicationCounts.Has(result.Status) {
            applicationCounts[result.Status] += 1
        }

        summary .= "["
            . statusLabel
            . "] "
            . result.Name
            . "`n    "
            . result.Message
            . "`n"
    }

    summary .= "`nServices:`n"

    serviceRunningCount := 0
    serviceStartedCount := 0
    serviceFailedCount := 0
    serviceDisabledCount := 0

    for result in serviceResults {
        switch result.Status {
            case "running":
                serviceRunningCount += 1
            case "started":
                serviceStartedCount += 1
            case "failed":
                serviceFailedCount += 1
            case "disabled":
                serviceDisabledCount += 1
        }

        summary .= "["
            . StrUpper(result.Status)
            . "] "
            . result.Name
            . "`n    "
            . result.Message
            . "`n"
    }

    summary .= "`nLayout:`n"
        . "    "
        . layoutResults.TiledCount
        . " tiled, "
        . layoutResults.MaximizedCount
        . " maximized, "
        . layoutResults.MinimizedCount
        . " minimized, "
        . layoutResults.SkippedCount
        . " skipped, "
        . layoutResults.FailedCount
        . " failed.`n"

    summary .= "`nTotals:`n"
        . "    Applications: "
        . applicationCounts["launched"]
        . " launched, "
        . applicationCounts["moved"]
        . " moved, "
        . applicationCounts["disabled"]
        . " disabled, "
        . applicationCounts["failed"]
        . " failed.`n"
        . "    Services: "
        . serviceStartedCount
        . " started, "
        . serviceRunningCount
        . " already running, "
        . serviceDisabledCount
        . " disabled, "
        . serviceFailedCount
        . " failed.`n"

    return summary
}
