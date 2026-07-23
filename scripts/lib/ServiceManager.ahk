#Requires AutoHotkey v2.0

class ServiceManager {
    __New(appLogger) {
        this.appLogger := appLogger
    }

    EnsureServices(serviceDefinitions) {
        results := []

        for definition in serviceDefinitions {
            if !definition.Enabled {
                results.Push({
                    Id: definition.Id,
                    Name: definition.Name,
                    Status: "disabled",
                    Message: "Disabled in configuration"
                })
                continue
            }

            try {
                switch definition.Type {
                    case "process":
                        result := this.EnsureProcessService(definition)

                    case "docker-container":
                        result := this.EnsureDockerContainer(definition)

                    default:
                        throw Error(
                            "Unsupported service type '"
                            . definition.Type
                            . "'."
                        )
                }
            } catch Error as err {
                this.appLogger.Error(
                    "Service failed: "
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

    EnsureProcessService(definition) {
        if this.AnyProcessRunning(definition.ProcessNames) {
            return {
                Id: definition.Id,
                Name: definition.Name,
                Status: "running",
                Message: "Process is already running"
            }
        }

        failures := []

        for command in definition.Commands {
            processId := 0

            try {
                /*
                    Hide the console window. The service process continues
                    after the PowerShell/cmd launcher exits.
                */
                Run(
                    A_ComSpec
                    . " /d /c "
                    . command,
                    ,
                    "Hide",
                    &processId
                )

                if this.WaitForAnyProcess(
                    definition.ProcessNames,
                    definition.StartupTimeoutSeconds * 1000
                ) {
                    this.appLogger.Info(
                        definition.Name
                        . " started successfully"
                    )

                    return {
                        Id: definition.Id,
                        Name: definition.Name,
                        Status: "started",
                        Message: "Started with command: " . command
                    }
                }

                failures.Push(
                    command
                    . ": process did not appear before timeout"
                )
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
            "No startup command succeeded."
            . failureText
        )
    }

    EnsureDockerContainer(definition) {
        timeoutMilliseconds :=
            definition.DockerReadyTimeoutSeconds * 1000

        if !this.WaitForDocker(timeoutMilliseconds) {
            throw Error(
                "Docker did not become ready within "
                . definition.DockerReadyTimeoutSeconds
                . " seconds."
            )
        }

        containerName := definition.ContainerName

        inspectExitCode := RunWait(
            A_ComSpec
            . " /d /c docker inspect "
            . this.QuoteForCmd(containerName)
            . " >nul 2>&1",
            ,
            "Hide"
        )

        if inspectExitCode != 0 {
            throw Error(
                "Docker container '"
                . containerName
                . "' does not exist. Create it once, or change "
                . "ContainerName in config\workspace.ahk."
            )
        }

        runningExitCode := RunWait(
            A_ComSpec
            . " /d /c docker inspect -f "
            . this.QuoteForCmd("{{.State.Running}}")
            . " "
            . this.QuoteForCmd(containerName)
            . " 2>nul | findstr /i /x true >nul",
            ,
            "Hide"
        )

        if runningExitCode = 0 {
            return {
                Id: definition.Id,
                Name: definition.Name,
                Status: "running",
                Message: "Container '" . containerName . "' is already running"
            }
        }

        startExitCode := RunWait(
            A_ComSpec
            . " /d /c docker start "
            . this.QuoteForCmd(containerName)
            . " >nul 2>&1",
            ,
            "Hide"
        )

        if startExitCode != 0 {
            throw Error(
                "docker start failed for container '"
                . containerName
                . "'."
            )
        }

        if !this.WaitForContainerRunning(
            containerName,
            30000
        ) {
            throw Error(
                "Container '"
                . containerName
                . "' did not enter the running state."
            )
        }

        return {
            Id: definition.Id,
            Name: definition.Name,
            Status: "started",
            Message: "Started Docker container '" . containerName . "'"
        }
    }

    WaitForDocker(timeoutMilliseconds) {
        deadline := A_TickCount + timeoutMilliseconds

        while A_TickCount < deadline {
            exitCode := RunWait(
                A_ComSpec
                . " /d /c docker info >nul 2>&1",
                ,
                "Hide"
            )

            if exitCode = 0 {
                return true
            }

            Sleep(1000)
        }

        return false
    }

    WaitForContainerRunning(containerName, timeoutMilliseconds) {
        deadline := A_TickCount + timeoutMilliseconds

        while A_TickCount < deadline {
            exitCode := RunWait(
                A_ComSpec
                . " /d /c docker inspect -f "
                . this.QuoteForCmd("{{.State.Running}}")
                . " "
                . this.QuoteForCmd(containerName)
                . " 2>nul | findstr /i /x true >nul",
                ,
                "Hide"
            )

            if exitCode = 0 {
                return true
            }

            Sleep(500)
        }

        return false
    }

    WaitForAnyProcess(processNames, timeoutMilliseconds) {
        deadline := A_TickCount + timeoutMilliseconds

        while A_TickCount < deadline {
            if this.AnyProcessRunning(processNames) {
                return true
            }

            Sleep(250)
        }

        return false
    }

    AnyProcessRunning(processNames) {
        for processName in processNames {
            try {
                if ProcessExist(processName) {
                    return true
                }
            }
        }

        return false
    }

    QuoteForCmd(value) {
        return '"'
            . StrReplace(value, '"', '\"')
            . '"'
    }
}
