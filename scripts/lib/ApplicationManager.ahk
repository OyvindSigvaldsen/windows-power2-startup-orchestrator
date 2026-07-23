#Requires AutoHotkey v2.0

class ApplicationManager {
    __New(desktopManager, appLogger) {
        this.desktopManager := desktopManager
        this.appLogger := appLogger
    }

    ReconcileApplications(applicationDefinitions, desktopIndexesById) {
        results := []

        for definition in applicationDefinitions {
            try {
                result := this.ReconcileApplication(
                    definition,
                    desktopIndexesById
                )
            } catch Error as err {
                this.appLogger.Error(
                    "Application failed: "
                    . definition.Name
                    . "`n"
                    . err.Message
                    . "`n"
                    . err.Stack
                )

                result := {
                    Id: definition.Id,
                    Name: definition.Name,
                    Status: "failed",
                    Message: err.Message
                }
            }

            results.Push(result)
        }

        return results
    }

    ReconcileApplication(definition, desktopIndexesById) {
        this.ValidateApplicationDefinition(
            definition,
            desktopIndexesById
        )

        if !definition.Enabled {
            return {
                Id: definition.Id,
                Name: definition.Name,
                Status: "disabled",
                Message: "Disabled in configuration"
            }
        }

        targetDesktop := desktopIndexesById[definition.DesktopId]
        alwaysLaunchNew := this.GetOptionalBoolean(
            definition,
            "AlwaysLaunchNewWindow",
            false
        )

        alwaysRunFirst := this.GetOptionalBoolean(
            definition,
            "AlwaysRunFirstCommand",
            false
        )

        if alwaysRunFirst {
            this.RunCommand(definition.Commands[1], definition.Name)
            Sleep(800)
        }

        existingWindows := alwaysLaunchNew
            ? []
            : this.FindApplicationWindows(definition)

        if existingWindows.Length > 0 {
            movedCount := this.MoveWindowsToDesktop(
                existingWindows,
                targetDesktop,
                definition.Name
            )

            return {
                Id: definition.Id,
                Name: definition.Name,
                Status: "moved",
                Message: "Reconciled "
                    . movedCount
                    . " existing window(s) to desktop index "
                    . targetDesktop
            }
        }

        windowsBeforeLaunch := this.GetWindowSet()
        commandStartIndex := alwaysRunFirst ? 2 : 1

        launchResult := this.LaunchUsingFirstAvailableCommand(
            definition,
            commandStartIndex
        )

        applicationWindows := this.WaitForApplicationWindows(
            definition,
            launchResult.ProcessId,
            windowsBeforeLaunch,
            alwaysLaunchNew
        )

        if applicationWindows.Length = 0 {
            throw Error(
                "No visible matching window appeared for "
                . definition.Name
                . " within "
                . definition.WindowTimeoutSeconds
                . " seconds."
            )
        }

        if definition.PostLaunchDelayMs > 0 {
            Sleep(definition.PostLaunchDelayMs)
        }

        /*
            Repeated Explorer definitions must move only the newly-created
            Explorer window, not every Explorer window on the machine.
        */
        windowsToMove := alwaysLaunchNew
            ? [this.SelectLargestWindow(applicationWindows)]
            : applicationWindows

        movedCount := this.MoveWindowsToDesktop(
            windowsToMove,
            targetDesktop,
            definition.Name
        )

        return {
            Id: definition.Id,
            Name: definition.Name,
            Status: "launched",
            Message: "Launched and moved "
                . movedCount
                . " window(s) to desktop index "
                . targetDesktop
        }
    }

    ArrangeApplications(
        desktopDefinitions,
        applicationDefinitions,
        desktopIndexesById
    ) {
        originalDesktop := this.desktopManager.GetCurrentDesktopNumber()

        tiledCount := 0
        maximizedCount := 0
        minimizedCount := 0
        skippedCount := 0
        failedCount := 0

        try {
            for desktopDefinition in desktopDefinitions {
                desktopId := desktopDefinition.Id
                desktopNumber := desktopIndexesById[desktopId]

                if this.desktopManager.GetCurrentDesktopNumber()
                    != desktopNumber {
                    this.desktopManager.GoToDesktop(desktopNumber)
                    this.WaitForDesktopNumber(desktopNumber, 5000)
                    Sleep(500)
                }

                tileWindows := []

                for definition in applicationDefinitions {
                    if !definition.Enabled
                        || definition.DesktopId != desktopId {
                        continue
                    }

                    windowHandle := this.FindPrimaryApplicationWindow(
                        definition
                    )

                    if !windowHandle {
                        skippedCount += 1
                        this.appLogger.Info(
                            "No window found while arranging "
                            . definition.Name
                            . " on desktop index "
                            . desktopNumber
                        )
                        continue
                    }

                    try {
                        switch StrLower(definition.State) {
                            case "minimized":
                                WinMinimize("ahk_id " . windowHandle)
                                minimizedCount += 1

                            case "maximized":
                                WinRestore("ahk_id " . windowHandle)
                                Sleep(150)
                                WinMaximize("ahk_id " . windowHandle)
                                maximizedCount += 1

                            case "tile":
                                tileWindows.Push({
                                    Handle: windowHandle,
                                    Name: definition.Name
                                })

                            default:
                                throw Error(
                                    "Unknown State '"
                                    . definition.State
                                    . "' for "
                                    . definition.Name
                                )
                        }
                    } catch Error as err {
                        failedCount += 1
                        this.appLogger.Error(
                            "Could not arrange "
                            . definition.Name
                            . ": "
                            . err.Message
                        )
                    }
                }

                if tileWindows.Length > 0 {
                    tileResult := this.TileWindows(
                        tileWindows,
                        desktopNumber
                    )

                    tiledCount += tileResult.PositionedCount
                    failedCount += tileResult.FailedCount
                }

                Sleep(350)
            }
        } finally {
            if this.desktopManager.GetCurrentDesktopNumber()
                != originalDesktop {
                this.desktopManager.GoToDesktop(originalDesktop)
            }

            this.WaitForDesktopNumber(originalDesktop, 5000)
        }

        return {
            TiledCount: tiledCount,
            MaximizedCount: maximizedCount,
            MinimizedCount: minimizedCount,
            SkippedCount: skippedCount,
            FailedCount: failedCount
        }
    }

    TileWindows(windowDefinitions, desktopNumber) {
        MonitorGetWorkArea(
            1,
            &left,
            &top,
            &right,
            &bottom
        )

        width := right - left
        height := bottom - top
        gap := 8
        count := windowDefinitions.Length

        rectangles := []

        if count = 1 {
            rectangles.Push({
                X: left,
                Y: top,
                Width: width,
                Height: height
            })
        } else if count = 2 {
            leftWidth := Floor((width - gap) / 2)

            rectangles.Push({
                X: left,
                Y: top,
                Width: leftWidth,
                Height: height
            })

            rectangles.Push({
                X: left + leftWidth + gap,
                Y: top,
                Width: width - leftWidth - gap,
                Height: height
            })
        } else {
            columns := Ceil(Sqrt(count))
            rows := Ceil(count / columns)
            cellWidth := Floor(
                (width - gap * (columns - 1)) / columns
            )
            cellHeight := Floor(
                (height - gap * (rows - 1)) / rows
            )

            Loop count {
                zeroIndex := A_Index - 1
                column := Mod(zeroIndex, columns)
                row := Floor(zeroIndex / columns)

                rectangles.Push({
                    X: left + column * (cellWidth + gap),
                    Y: top + row * (cellHeight + gap),
                    Width: column = columns - 1
                        ? width - column * (cellWidth + gap)
                        : cellWidth,
                    Height: row = rows - 1
                        ? height - row * (cellHeight + gap)
                        : cellHeight
                })
            }
        }

        positionedCount := 0
        failedCount := 0

        for index, windowDefinition in windowDefinitions {
            rectangle := rectangles[index]

            if this.PositionWindow(
                windowDefinition,
                rectangle,
                desktopNumber
            ) {
                positionedCount += 1
            } else {
                failedCount += 1
            }
        }

        return {
            PositionedCount: positionedCount,
            FailedCount: failedCount
        }
    }

    PositionWindow(windowDefinition, rectangle, desktopNumber) {
        windowHandle := windowDefinition.Handle
        selector := "ahk_id " . windowHandle

        try {
            if this.desktopManager.GetWindowDesktopNumber(windowHandle)
                != desktopNumber {
                return false
            }

            if WinGetMinMax(selector) != 0 {
                WinRestore(selector)
                Sleep(250)
            }

            WinMove(
                rectangle.X,
                rectangle.Y,
                rectangle.Width,
                rectangle.Height,
                selector
            )

            Sleep(200)

            flags := 0x0004 | 0x0010 | 0x0020 | 0x0040

            if !DllCall(
                "SetWindowPos",
                "Ptr", windowHandle,
                "Ptr", 0,
                "Int", rectangle.X,
                "Int", rectangle.Y,
                "Int", rectangle.Width,
                "Int", rectangle.Height,
                "UInt", flags,
                "Int"
            ) {
                throw Error(
                    "SetWindowPos failed with Windows error "
                    . A_LastError
                )
            }

            return true
        } catch Error as err {
            this.appLogger.Error(
                "Could not tile "
                . windowDefinition.Name
                . ": "
                . err.Message
            )
            return false
        }
    }

    MoveWindowsToDesktop(windowHandles, targetDesktop, applicationName) {
        movedCount := 0

        for windowHandle in windowHandles {
            if !windowHandle
                || !WinExist("ahk_id " . windowHandle) {
                continue
            }

            currentDesktop := this.desktopManager.GetWindowDesktopNumber(
                windowHandle
            )

            if currentDesktop != targetDesktop {
                this.desktopManager.MoveWindowToDesktop(
                    windowHandle,
                    targetDesktop
                )

                Sleep(350)

                actualDesktop := this.desktopManager.GetWindowDesktopNumber(
                    windowHandle
                )

                if actualDesktop != targetDesktop {
                    throw Error(
                        "Failed to move "
                        . applicationName
                        . " window "
                        . windowHandle
                        . " to desktop "
                        . targetDesktop
                        . "."
                    )
                }
            }

            movedCount += 1
        }

        return movedCount
    }

    FindPrimaryApplicationWindow(definition) {
        return this.SelectLargestWindow(
            this.FindApplicationWindows(definition)
        )
    }

    SelectLargestWindow(windowHandles) {
        bestWindow := 0
        bestArea := -1

        for windowHandle in windowHandles {
            try {
                WinGetPos(
                    &x,
                    &y,
                    &width,
                    &height,
                    "ahk_id " . windowHandle
                )

                /*
                    Minimized windows may report unusual coordinates but
                    retain useful dimensions. Prefer the largest candidate.
                */
                area := Max(1, width) * Max(1, height)

                if area > bestArea {
                    bestArea := area
                    bestWindow := windowHandle
                }
            }
        }

        return bestWindow
    }

    FindApplicationWindows(definition) {
        matchingWindows := []

        for windowHandle in WinGetList() {
            if !this.IsUsableTopLevelWindow(windowHandle) {
                continue
            }

            try {
                selector := "ahk_id " . windowHandle
                processName := WinGetProcessName(selector)

                processMatches := this.ProcessNameMatches(
                    processName,
                    definition.ProcessNames
                )

                titleMatches := false

                if definition.HasOwnProp("WindowTitleContains") {
                    titleMatches := this.WindowTitleMatches(
                        WinGetTitle(selector),
                        definition.WindowTitleContains
                    )
                }

                if processMatches || titleMatches {
                    matchingWindows.Push(windowHandle)
                }
            }
        }

        return matchingWindows
    }

    WaitForApplicationWindows(
        definition,
        launchedProcessId,
        windowsBeforeLaunch,
        requireNewWindow
    ) {
        deadline := A_TickCount
            + definition.WindowTimeoutSeconds * 1000

        while A_TickCount < deadline {
            candidates := this.FindApplicationWindows(definition)

            if requireNewWindow {
                candidates := this.FilterNewWindows(
                    candidates,
                    windowsBeforeLaunch
                )
            }

            if candidates.Length > 0 {
                Sleep(400)
                return candidates
            }

            if launchedProcessId {
                for windowHandle in WinGetList() {
                    if !this.IsUsableTopLevelWindow(windowHandle) {
                        continue
                    }

                    try {
                        if WinGetPID("ahk_id " . windowHandle)
                            = launchedProcessId {
                            if !requireNewWindow
                                || !windowsBeforeLaunch.Has(windowHandle) {
                                return [windowHandle]
                            }
                        }
                    }
                }
            }

            Sleep(250)
        }

        return []
    }

    FilterNewWindows(windowHandles, windowsBeforeLaunch) {
        newWindows := []

        for windowHandle in windowHandles {
            if !windowsBeforeLaunch.Has(windowHandle) {
                newWindows.Push(windowHandle)
            }
        }

        return newWindows
    }

    GetWindowSet() {
        windowSet := Map()

        for windowHandle in WinGetList() {
            windowSet[windowHandle] := true
        }

        return windowSet
    }

    LaunchUsingFirstAvailableCommand(definition, startIndex := 1) {
        failures := []

        Loop definition.Commands.Length - startIndex + 1 {
            commandIndex := startIndex + A_Index - 1
            command := definition.Commands[commandIndex]

            try {
                processId := this.RunCommand(
                    command,
                    definition.Name
                )

                return {
                    Command: command,
                    ProcessId: processId
                }
            } catch Error as err {
                failures.Push(
                    command
                    . ": "
                    . err.Message
                )
            }
        }

        failureText := ""

        for failure in failures {
            failureText .= "`n- " . failure
        }

        throw Error(
            "No launch command succeeded for "
            . definition.Name
            . "."
            . failureText
        )
    }

    RunCommand(command, applicationName) {
        command := Trim(command)

        if command = "" {
            throw Error("Launch command is empty.")
        }

        processId := 0
        runTarget := this.PrepareRunTarget(command)

        this.appLogger.Info(
            "Trying command for "
            . applicationName
            . ": "
            . runTarget
        )

        Run(runTarget, , , &processId)
        return processId
    }

    PrepareRunTarget(command) {
        if FileExist(command) && InStr(command, " ") {
            return '"' . command . '"'
        }

        return command
    }

    ProcessNameMatches(actualProcessName, configuredProcessNames) {
        actualProcessName := StrLower(actualProcessName)

        for configuredProcessName in configuredProcessNames {
            if actualProcessName = StrLower(configuredProcessName) {
                return true
            }
        }

        return false
    }

    WindowTitleMatches(actualTitle, titleFragments) {
        actualTitle := StrLower(actualTitle)

        for fragment in titleFragments {
            fragment := StrLower(Trim(fragment))

            if fragment != "" && InStr(actualTitle, fragment) {
                return true
            }
        }

        return false
    }

    IsUsableTopLevelWindow(windowHandle) {
        try {
            selector := "ahk_id " . windowHandle

            if !WinExist(selector) {
                return false
            }

            style := WinGetStyle(selector)
            extendedStyle := WinGetExStyle(selector)

            owner := DllCall(
                "GetWindow",
                "Ptr", windowHandle,
                "UInt", 4,
                "Ptr"
            )

            isVisible := (style & 0x10000000) != 0
            isToolWindow := (extendedStyle & 0x80) != 0

            return isVisible && !isToolWindow && !owner
        } catch {
            return false
        }
    }

    WaitForDesktopNumber(expectedDesktop, timeoutMilliseconds) {
        deadline := A_TickCount + timeoutMilliseconds

        while A_TickCount < deadline {
            try {
                if this.desktopManager.GetCurrentDesktopNumber()
                    = expectedDesktop {
                    return true
                }
            }

            Sleep(200)
        }

        return false
    }

    GetOptionalBoolean(definition, propertyName, defaultValue) {
        return definition.HasOwnProp(propertyName)
            ? definition.%propertyName%
            : defaultValue
    }

    ValidateApplicationDefinition(definition, desktopIndexesById) {
        requiredProperties := [
            "Id",
            "Name",
            "Enabled",
            "Commands",
            "ProcessNames",
            "DesktopId",
            "State",
            "WindowTimeoutSeconds",
            "PostLaunchDelayMs"
        ]

        for propertyName in requiredProperties {
            if !definition.HasOwnProp(propertyName) {
                throw Error(
                    definition.Name
                    . " is missing property '"
                    . propertyName
                    . "'."
                )
            }
        }

        if !desktopIndexesById.Has(definition.DesktopId) {
            throw Error(
                definition.Name
                . " refers to unknown desktop ID '"
                . definition.DesktopId
                . "'."
            )
        }

        state := StrLower(definition.State)

        if state != "tile"
            && state != "maximized"
            && state != "minimized" {
            throw Error(
                "Invalid State '"
                . definition.State
                . "' for "
                . definition.Name
                . "."
            )
        }
    }
}
