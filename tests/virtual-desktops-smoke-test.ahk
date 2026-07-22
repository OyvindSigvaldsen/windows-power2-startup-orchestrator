#Requires AutoHotkey v2.0
#SingleInstance Force

dllPath := A_ScriptDir "\..\libs\VirtualDesktopAccessor.dll"

if !FileExist(dllPath) {
    MsgBox(
        "VirtualDesktopAccessor.dll was not found.`n`nExpected:`n" dllPath,
        "Smoke test failed",
        "Iconx"
    )
    ExitApp
}

try {
    dllHandle := DllCall("LoadLibrary", "Str", dllPath, "Ptr")
} catch Error as err {
    MsgBox(
        "Windows could not load the DLL.`n`n" err.Message,
        "Smoke test failed",
        "Iconx"
    )
    ExitApp
}

if !dllHandle {
    MsgBox(
        "LoadLibrary returned an empty handle.`n`nDLL:`n" dllPath,
        "Smoke test failed",
        "Iconx"
    )
    ExitApp
}

CallVDA(functionName, parameters*) {
    global dllPath

    try {
        result := DllCall(dllPath "\" functionName, parameters*)
    } catch Error as err {
        throw Error(
            "VirtualDesktopAccessor call failed: " functionName
            . "`n" err.Message
        )
    }

    if result = -1 {
        throw Error(
            "VirtualDesktopAccessor returned -1 for: " functionName
        )
    }

    return result
}

try {
    originalDesktop := CallVDA("GetCurrentDesktopNumber", "Int")
    originalCount := CallVDA("GetDesktopCount", "Int")

    answer := MsgBox(
        "VirtualDesktopAccessor loaded successfully.`n`n"
        . "Current desktop index: " originalDesktop "`n"
        . "Desktop count: " originalCount "`n`n"
        . "Create a temporary test desktop?",
        "Virtual desktop smoke test",
        "YesNo Iconi"
    )

    if answer != "Yes" {
        ExitApp
    }

    createdDesktop := CallVDA("CreateDesktop", "Int")
    Sleep 1000

    newCount := CallVDA("GetDesktopCount", "Int")

    if newCount <= originalCount {
        throw Error(
            "CreateDesktop returned successfully, but the desktop count "
            . "did not increase."
        )
    }

    testDesktop := newCount - 1

    CallVDA(
        "SetDesktopName",
        "Int", testDesktop,
        "AStr", "Orchestrator Test",
        "Int"
    )

    CallVDA("GoToDesktopNumber", "Int", testDesktop, "Int")
    Sleep 1500

    MsgBox(
        "You should now be on a temporary desktop named:`n`n"
        . "Orchestrator Test`n`n"
        . "Press OK to return and remove it.",
        "Check the desktop",
        "Iconi"
    )

    CallVDA("GoToDesktopNumber", "Int", originalDesktop, "Int")
    Sleep 1000

    CallVDA(
        "RemoveDesktop",
        "Int", testDesktop,
        "Int", originalDesktop,
        "Int"
    )

    finalCount := CallVDA("GetDesktopCount", "Int")

    if finalCount != originalCount {
        throw Error(
            "The temporary desktop was not removed correctly.`n"
            . "Original count: " originalCount "`n"
            . "Final count: " finalCount
        )
    }

    MsgBox(
        "All core virtual-desktop operations passed:`n`n"
        . "• DLL loading`n"
        . "• Desktop inspection`n"
        . "• Desktop creation`n"
        . "• Desktop naming`n"
        . "• Desktop switching`n"
        . "• Desktop removal",
        "Smoke test passed",
        "Iconi"
    )
} catch Error as err {
    MsgBox(
        err.Message,
        "Smoke test failed",
        "Iconx"
    )
} finally {
    if dllHandle {
        DllCall("FreeLibrary", "Ptr", dllHandle)
    }
}