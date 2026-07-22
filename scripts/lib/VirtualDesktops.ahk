#Requires AutoHotkey v2.0

class VirtualDesktops {
    __New(dllPath, logger) {
        this.dllPath := dllPath
        this.logger := logger
        this.dllHandle := 0

        this.Load()
    }

    Load() {
        if !FileExist(this.dllPath) {
            throw Error(
                "VirtualDesktopAccessor.dll was not found: "
                . this.dllPath
            )
        }

        this.dllHandle := DllCall(
            "LoadLibrary",
            "Str", this.dllPath,
            "Ptr"
        )

        if !this.dllHandle {
            throw OSError(
                A_LastError,
                "Windows could not load VirtualDesktopAccessor.dll"
            )
        }

        this.logger.Info(
            "Loaded VirtualDesktopAccessor.dll from "
            . this.dllPath
        )
    }

    Close() {
        if this.dllHandle {
            DllCall(
                "FreeLibrary",
                "Ptr", this.dllHandle
            )

            this.dllHandle := 0
            this.logger.Debug("Released VirtualDesktopAccessor.dll")
        }
    }

    GetDesktopCount() {
        return this.Call("GetDesktopCount", "Int")
    }

    GetCurrentDesktopNumber() {
        return this.Call("GetCurrentDesktopNumber", "Int")
    }

    CreateDesktop() {
        result := this.Call("CreateDesktop", "Int")
        this.logger.Info("Created virtual desktop")
        return result
    }

    GoToDesktop(desktopNumber) {
        this.ValidateDesktopNumber(desktopNumber)

        result := this.Call(
            "GoToDesktopNumber",
            "Int", desktopNumber,
            "Int"
        )

        this.logger.Info(
            "Switched to desktop "
            . desktopNumber
        )

        return result
    }

    SetDesktopName(desktopNumber, desktopName) {
        this.ValidateDesktopNumber(desktopNumber)

        if Trim(desktopName) = "" {
            throw ValueError("Desktop name cannot be empty")
        }

        requiredBytes := StrPut(desktopName, "UTF-8")
        encodedName := Buffer(requiredBytes, 0)

        StrPut(
            desktopName,
            encodedName,
            "UTF-8"
        )

        result := this.Call(
            "SetDesktopName",
            "Int", desktopNumber,
            "Ptr", encodedName.Ptr,
            "Int"
        )

        this.logger.Info(
            "Named desktop "
            . desktopNumber
            . " '"
            . desktopName
            . "'"
        )

        return result
    }

    GetWindowDesktopNumber(windowHandle) {
        if !windowHandle {
            throw ValueError("A valid window handle is required")
        }

        return this.Call(
            "GetWindowDesktopNumber",
            "Ptr", windowHandle,
            "Int"
        )
    }

    MoveWindowToDesktop(windowHandle, desktopNumber) {
        if !windowHandle {
            throw ValueError("A valid window handle is required")
        }

        this.ValidateDesktopNumber(desktopNumber)

        result := this.Call(
            "MoveWindowToDesktopNumber",
            "Ptr", windowHandle,
            "Int", desktopNumber,
            "Int"
        )

        this.logger.Info(
            "Moved window "
            . windowHandle
            . " to desktop "
            . desktopNumber
        )

        return result
    }

    EnsureDesktops(desktopDefinitions) {
        requiredCount := desktopDefinitions.Length
        currentCount := this.GetDesktopCount()

        this.logger.Info(
            "Ensuring "
            . requiredCount
            . " desktops; currently found "
            . currentCount
        )

        while currentCount < requiredCount {
            this.CreateDesktop()
            Sleep(500)

            newCount := this.GetDesktopCount()

            if newCount <= currentCount {
                throw Error(
                    "Desktop count did not increase after CreateDesktop"
                )
            }

            currentCount := newCount
        }

        for desktopNumber, definition in desktopDefinitions {
            zeroBasedNumber := desktopNumber - 1

            this.SetDesktopName(
                zeroBasedNumber,
                definition.Name
            )
        }

        this.logger.Info(
            "Desktop configuration successfully reconciled"
        )
    }

    ValidateDesktopNumber(desktopNumber) {
        desktopCount := this.GetDesktopCount()

        if desktopNumber < 0 || desktopNumber >= desktopCount {
            throw ValueError(
                "Desktop number "
                . desktopNumber
                . " is outside the valid range 0-"
                . desktopCount - 1
            )
        }
    }

    Call(functionName, parameters*) {
        try {
            result := DllCall(
                this.dllPath . "\" . functionName,
                parameters*
            )
        } catch Error as err {
            this.logger.Error(
                "DLL call failed: "
                . functionName
                . " | "
                . err.Message
            )

            throw Error(
                "VirtualDesktopAccessor call failed: "
                . functionName
                . "`n"
                . err.Message
            )
        }

        if result = -1 {
            this.logger.Error(
                "VirtualDesktopAccessor returned -1: "
                . functionName
            )

            throw Error(
                "VirtualDesktopAccessor returned an error for: "
                . functionName
            )
        }

        return result
    }

    __Delete() {
        this.Close()
    }
}