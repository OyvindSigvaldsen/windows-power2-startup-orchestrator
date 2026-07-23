[CmdletBinding()]
param()

$ErrorActionPreference = 'Continue'

$ProjectRoot = Split-Path -Parent $PSScriptRoot
$LogDirectory = Join-Path $ProjectRoot 'logs'
$ReportPath = Join-Path $LogDirectory 'application-discovery.txt'

New-Item -ItemType Directory -Path $LogDirectory -Force | Out-Null

$TargetPatterns = @(
    'Obsidian',
    'Proton',
    'Thunderbird',
    'Brave',
    'Phone Link',
    'PhoneExperienceHost',
    'Spotify',
    'Photos',
    'iCloud',
    'Docker',
    'Ollama',
    'ChatGPT',
    'PDF-XChange',
    'PDFX',
    'Flameshot',
    'WhatsApp'
)

function Test-TargetName {
    param(
        [AllowNull()]
        [AllowEmptyString()]
        [string] $Text
    )

    if ([string]::IsNullOrWhiteSpace($Text)) {
        return $false
    }

    foreach ($Pattern in $TargetPatterns) {
        if ($Text -like "*$Pattern*") {
            return $true
        }
    }

    return $false
}

function Convert-ToSafeText {
    param(
        [AllowNull()]
        [AllowEmptyString()]
        $Value
    )

    if ($null -eq $Value) {
        return ''
    }

    return [string] $Value
}

function Write-Section {
    param(
        [Parameter(Mandatory)]
        [string] $Title
    )

    Add-Content -Path $ReportPath -Value ''
    Add-Content -Path $ReportPath -Value ('=' * 80)
    Add-Content -Path $ReportPath -Value $Title
    Add-Content -Path $ReportPath -Value ('=' * 80)
}

function Write-Record {
    param(
        [Parameter(Mandatory)]
        [hashtable] $Values
    )

    foreach ($Key in $Values.Keys) {
        $SafeValue = Convert-ToSafeText $Values[$Key]

        Add-Content `
            -Path $ReportPath `
            -Value ('{0}: {1}' -f $Key, $SafeValue)
    }

    Add-Content -Path $ReportPath -Value ('-' * 80)
}

Set-Content -Path $ReportPath -Value @"
Windows Power2 Startup Orchestrator
Application discovery report

Generated: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')
Computer: $env:COMPUTERNAME
User: $env:USERNAME

This report is read-only.
No applications were launched, closed, moved, resized, or changed.
"@

# ---------------------------------------------------------------------------
# Running processes
# ---------------------------------------------------------------------------

Write-Section 'RUNNING TARGET PROCESSES'

try {
    $RunningProcesses = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue |
            Where-Object {
                $Name = Convert-ToSafeText $_.Name
                $ExecutablePath = Convert-ToSafeText $_.ExecutablePath
                $CommandLine = Convert-ToSafeText $_.CommandLine

                (Test-TargetName $Name) -or
                        (Test-TargetName $ExecutablePath) -or
                        (Test-TargetName $CommandLine)
            } |
            Sort-Object Name, ProcessId

    if ($RunningProcesses) {
        foreach ($Process in $RunningProcesses) {
            Write-Record @{
                Name           = $Process.Name
                ProcessId      = $Process.ProcessId
                ExecutablePath = $Process.ExecutablePath
                CommandLine    = $Process.CommandLine
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching running processes found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Running-process discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Visible top-level windows
# ---------------------------------------------------------------------------

Write-Section 'VISIBLE TARGET WINDOWS'

try {
    $WindowProcesses = Get-Process -ErrorAction SilentlyContinue |
            Where-Object {
                $ProcessName = Convert-ToSafeText $_.ProcessName
                $WindowTitle = Convert-ToSafeText $_.MainWindowTitle

                $_.MainWindowHandle -ne 0 -and (
                (Test-TargetName $ProcessName) -or
                        (Test-TargetName $WindowTitle)
                )
            } |
            Sort-Object ProcessName, Id

    if ($WindowProcesses) {
        foreach ($Process in $WindowProcesses) {
            $ExecutablePath = ''

            try {
                $ExecutablePath = Convert-ToSafeText $Process.Path
            }
            catch {
                $ExecutablePath = '<unavailable>'
            }

            Write-Record @{
                ProcessName     = $Process.ProcessName
                ProcessId       = $Process.Id
                MainWindowTitle = $Process.MainWindowTitle
                MainWindowHwnd  = ('0x{0:X}' -f $Process.MainWindowHandle)
                ExecutablePath  = $ExecutablePath
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching visible windows found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Visible-window discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Registry App Paths
# ---------------------------------------------------------------------------

Write-Section 'REGISTERED APP PATHS'

$AppPathRoots = @(
    'Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\App Paths',
    'Registry::HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\App Paths',
    'Registry::HKEY_LOCAL_MACHINE\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\App Paths'
)

try {
    $RegisteredAppPaths = foreach ($Root in $AppPathRoots) {
        if (-not (Test-Path $Root)) {
            continue
        }

        Get-ChildItem $Root -ErrorAction SilentlyContinue |
                ForEach-Object {
                    $Properties = Get-ItemProperty `
                    -Path $_.PSPath `
                    -ErrorAction SilentlyContinue

                    $ExecutableName = Convert-ToSafeText $_.PSChildName
                    $ExecutablePath = Convert-ToSafeText $Properties.'(default)'

                    if (
                    (Test-TargetName $ExecutableName) -or
                            (Test-TargetName $ExecutablePath)
                    ) {
                        [PSCustomObject] @{
                            ExecutableName = $ExecutableName
                            ExecutablePath = $ExecutablePath
                            RegistryPath   = $_.Name
                        }
                    }
                }
    }

    if ($RegisteredAppPaths) {
        foreach (
        $Entry in $RegisteredAppPaths |
                Sort-Object ExecutableName, ExecutablePath -Unique
        ) {
            Write-Record @{
                ExecutableName = $Entry.ExecutableName
                ExecutablePath = $Entry.ExecutablePath
                RegistryPath   = $Entry.RegistryPath
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching registered App Paths found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Registered App Paths discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Start Menu shortcuts
# ---------------------------------------------------------------------------

Write-Section 'START MENU SHORTCUTS'

$StartMenuRoots = @(
    (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
)

try {
    $Shell = New-Object -ComObject WScript.Shell

    $Shortcuts = foreach ($Root in $StartMenuRoots) {
        if (-not (Test-Path $Root)) {
            continue
        }

        Get-ChildItem `
            -Path $Root `
            -Filter '*.lnk' `
            -File `
            -Recurse `
            -ErrorAction SilentlyContinue |
                Where-Object {
                    Test-TargetName $_.BaseName
                } |
                ForEach-Object {
                    try {
                        $Shortcut = $Shell.CreateShortcut($_.FullName)

                        [PSCustomObject] @{
                            Name             = $_.BaseName
                            ShortcutPath     = $_.FullName
                            TargetPath       = $Shortcut.TargetPath
                            Arguments        = $Shortcut.Arguments
                            WorkingDirectory = $Shortcut.WorkingDirectory
                        }
                    }
                    catch {
                        [PSCustomObject] @{
                            Name             = $_.BaseName
                            ShortcutPath     = $_.FullName
                            TargetPath       = '<could not resolve>'
                            Arguments        = ''
                            WorkingDirectory = ''
                        }
                    }
                }
    }

    if ($Shortcuts) {
        foreach (
        $Shortcut in $Shortcuts |
                Sort-Object Name, ShortcutPath
        ) {
            Write-Record @{
                Name             = $Shortcut.Name
                ShortcutPath     = $Shortcut.ShortcutPath
                TargetPath       = $Shortcut.TargetPath
                Arguments        = $Shortcut.Arguments
                WorkingDirectory = $Shortcut.WorkingDirectory
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching Start Menu shortcuts found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Start Menu shortcut discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Installed programs from uninstall registry
# ---------------------------------------------------------------------------

Write-Section 'INSTALLED PROGRAMS'

$UninstallRoots = @(
    'Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'Registry::HKEY_LOCAL_MACHINE\Software\Microsoft\Windows\CurrentVersion\Uninstall\*',
    'Registry::HKEY_LOCAL_MACHINE\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
)

try {
    $InstalledPrograms = foreach ($Root in $UninstallRoots) {
        Get-ItemProperty $Root -ErrorAction SilentlyContinue |
                Where-Object {
                    $DisplayName = Convert-ToSafeText $_.DisplayName

                    (Test-TargetName $DisplayName)
                } |
                Select-Object `
                DisplayName,
        DisplayVersion,
        Publisher,
        InstallLocation,
        DisplayIcon
    }

    if ($InstalledPrograms) {
        foreach (
        $Program in $InstalledPrograms |
                Sort-Object DisplayName, DisplayVersion -Unique
        ) {
            Write-Record @{
                DisplayName     = $Program.DisplayName
                DisplayVersion  = $Program.DisplayVersion
                Publisher       = $Program.Publisher
                InstallLocation = $Program.InstallLocation
                DisplayIcon     = $Program.DisplayIcon
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching installed-program records found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Installed-program discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Microsoft Store / packaged applications
# ---------------------------------------------------------------------------

Write-Section 'PACKAGED APPLICATIONS'

try {
    $Packages = Get-AppxPackage -ErrorAction SilentlyContinue |
            Where-Object {
                $Name = Convert-ToSafeText $_.Name
                $PackageFullName = Convert-ToSafeText $_.PackageFullName

                (Test-TargetName $Name) -or
                        (Test-TargetName $PackageFullName)
            } |
            Sort-Object Name

    if ($Packages) {
        foreach ($Package in $Packages) {
            Write-Record @{
                Name            = $Package.Name
                PackageFullName = $Package.PackageFullName
                InstallLocation = $Package.InstallLocation
                Status          = $Package.Status
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching packaged applications found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Packaged-application discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Executable file search
# ---------------------------------------------------------------------------

Write-Section 'EXECUTABLE FILE SEARCH'

$SearchRoots = @(
    $env:LOCALAPPDATA,
    $env:APPDATA,
    $env:ProgramFiles,
    ${env:ProgramFiles(x86)}
) |
        Where-Object {
            -not [string]::IsNullOrWhiteSpace($_) -and
                    (Test-Path $_)
        } |
        Select-Object -Unique

try {
    $ExecutableMatches = foreach ($Root in $SearchRoots) {
        Get-ChildItem `
            -Path $Root `
            -Filter '*.exe' `
            -File `
            -Recurse `
            -Depth 5 `
            -ErrorAction SilentlyContinue |
                Where-Object {
                    Test-TargetName $_.FullName
                } |
                Select-Object `
                FullName,
        Name,
        Length,
        LastWriteTime
    }

    if ($ExecutableMatches) {
        foreach (
        $Executable in $ExecutableMatches |
                Sort-Object FullName -Unique
        ) {
            Write-Record @{
                Name          = $Executable.Name
                FullName      = $Executable.FullName
                SizeBytes     = $Executable.Length
                LastWriteTime = $Executable.LastWriteTime
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching executable files found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Executable-file discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Windows services
# ---------------------------------------------------------------------------

Write-Section 'TARGET WINDOWS SERVICES'

try {
    $Services = Get-CimInstance Win32_Service -ErrorAction SilentlyContinue |
            Where-Object {
                $Name = Convert-ToSafeText $_.Name
                $DisplayName = Convert-ToSafeText $_.DisplayName
                $PathName = Convert-ToSafeText $_.PathName

                (Test-TargetName $Name) -or
                        (Test-TargetName $DisplayName) -or
                        (Test-TargetName $PathName)
            } |
            Sort-Object DisplayName

    if ($Services) {
        foreach ($Service in $Services) {
            Write-Record @{
                Name        = $Service.Name
                DisplayName = $Service.DisplayName
                State       = $Service.State
                StartMode   = $Service.StartMode
                PathName    = $Service.PathName
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching Windows services found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Windows-service discovery failed: $($_.Exception.Message)"
}

# ---------------------------------------------------------------------------
# Scheduled tasks
# ---------------------------------------------------------------------------

Write-Section 'TARGET SCHEDULED TASKS'

try {
    $ScheduledTasks = Get-ScheduledTask -ErrorAction SilentlyContinue |
            Where-Object {
                $TaskName = Convert-ToSafeText $_.TaskName
                $TaskPath = Convert-ToSafeText $_.TaskPath
                $ActionText = Convert-ToSafeText (
                $_.Actions |
                        ForEach-Object {
                            "$($_.Execute) $($_.Arguments)"
                        }
                )

                (Test-TargetName $TaskName) -or
                        (Test-TargetName $TaskPath) -or
                        (Test-TargetName $ActionText)
            } |
            Sort-Object TaskPath, TaskName

    if ($ScheduledTasks) {
        foreach ($Task in $ScheduledTasks) {
            $Actions = $Task.Actions |
                    ForEach-Object {
                        $Execute = Convert-ToSafeText $_.Execute
                        $Arguments = Convert-ToSafeText $_.Arguments

                        "$Execute $Arguments".Trim()
                    }

            Write-Record @{
                TaskName = $Task.TaskName
                TaskPath = $Task.TaskPath
                State    = $Task.State
                Actions  = ($Actions -join ' | ')
            }
        }
    }
    else {
        Add-Content `
            -Path $ReportPath `
            -Value 'No matching scheduled tasks found.'
    }
}
catch {
    Add-Content `
        -Path $ReportPath `
        -Value "Scheduled-task discovery failed: $($_.Exception.Message)"
}

Write-Section 'DISCOVERY COMPLETE'

Add-Content -Path $ReportPath -Value @"
Report written to:

$ReportPath
"@

Write-Host ''
Write-Host 'Application discovery completed.'
Write-Host "Report: $ReportPath"
Write-Host ''