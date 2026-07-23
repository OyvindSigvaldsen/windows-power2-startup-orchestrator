#Requires AutoHotkey v2.0

userHome := EnvGet("USERPROFILE")

WorkspaceConfig := {
    Desktops: [
        {
            Id: "infrastructure",
            Name: "Infrastructure"
        },
        {
            Id: "communication",
            Name: "Communication"
        },
        {
            Id: "knowledge",
            Name: "Knowledge"
        },
        {
            Id: "research",
            Name: "Research"
        },
        {
            Id: "utilities",
            Name: "Utilities"
        }
    ],

    Applications: [
        ; ================================================================
        ; DESKTOP 1 — INFRASTRUCTURE
        ; ================================================================

        {
            Id: "proton-vpn",
            Name: "Proton VPN",
            Enabled: true,
            Commands: [
                "C:\Program Files\Proton\VPN\v5.1.5\ProtonVPN.Client.exe"
            ],
            ProcessNames: [
                "ProtonVPN.Client.exe"
            ],
            DesktopId: "infrastructure",
            State: "maximized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "proton-drive",
            Name: "Proton Drive",
            Enabled: true,
            Commands: [
                userHome . "\AppData\Local\Programs\Proton\Drive\ProtonDrive.exe"
            ],
            ProcessNames: [
                "ProtonDrive.exe"
            ],
            DesktopId: "infrastructure",
            State: "minimized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "proton-mail-bridge",
            Name: "Proton Mail Bridge",
            Enabled: true,
            Commands: [
                "powershell.exe -NoProfile -WindowStyle Hidden -Command `"$app = Get-StartApps | Where-Object Name -eq 'Proton Mail Bridge' | Select-Object -First 1; if (-not $app) { exit 1 }; Start-Process explorer.exe ('shell:AppsFolder\' + $app.AppID)`""
            ],
            ProcessNames: [
                "Proton Mail Bridge.exe",
                "bridge.exe",
                "proton-bridge.exe"
            ],
            WindowTitleContains: [
                "Proton Mail Bridge"
            ],
            DesktopId: "infrastructure",
            State: "minimized",
            WindowTimeoutSeconds: 40,
            PostLaunchDelayMs: 2000
        },

        {
            Id: "docker-desktop",
            Name: "Docker Desktop",
            Enabled: true,
            Commands: [
                "C:\Program Files\Docker\Docker\Docker Desktop.exe"
            ],
            ProcessNames: [
                "Docker Desktop.exe"
            ],
            WindowTitleContains: [
                "Docker Desktop"
            ],
            DesktopId: "infrastructure",
            State: "minimized",
            WindowTimeoutSeconds: 60,
            PostLaunchDelayMs: 2500
        },

        {
            Id: "explorer-infrastructure",
            Name: "File Explorer — Infrastructure",
            Enabled: true,
            Commands: [
                "explorer.exe /n,`"" . userHome . "\IdeaProjects`""
            ],
            ProcessNames: [
                "explorer.exe"
            ],
            DesktopId: "infrastructure",
            State: "minimized",
            AlwaysLaunchNewWindow: true,
            WindowTimeoutSeconds: 20,
            PostLaunchDelayMs: 700
        },

        ; ================================================================
        ; DESKTOP 2 — COMMUNICATION
        ; ================================================================

        {
            Id: "thunderbird",
            Name: "Thunderbird",
            Enabled: true,
            Commands: [
                "C:\Program Files\Mozilla Thunderbird\thunderbird.exe"
            ],
            ProcessNames: [
                "thunderbird.exe"
            ],
            DesktopId: "communication",
            State: "maximized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1000
        },

        {
            Id: "whatsapp",
            Name: "WhatsApp",
            Enabled: true,
            Commands: [
                "powershell.exe -NoProfile -WindowStyle Hidden -Command `"$app = Get-StartApps | Where-Object Name -like 'WhatsApp*' | Select-Object -First 1; if (-not $app) { exit 1 }; Start-Process explorer.exe ('shell:AppsFolder\' + $app.AppID)`""
            ],
            ProcessNames: [
                "WhatsApp.Root.exe"
            ],
            WindowTitleContains: [
                "WhatsApp"
            ],
            DesktopId: "communication",
            State: "minimized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "phone-link",
            Name: "Phone Link",
            Enabled: true,
            Commands: [
                "explorer.exe shell:AppsFolder\Microsoft.YourPhone_8wekyb3d8bbwe!App"
            ],
            ProcessNames: [
                "PhoneExperienceHost.exe",
                "ApplicationFrameHost.exe"
            ],
            WindowTitleContains: [
                "Phone Link"
            ],
            DesktopId: "communication",
            State: "minimized",
            WindowTimeoutSeconds: 40,
            PostLaunchDelayMs: 1800
        },

        {
            Id: "explorer-communication",
            Name: "File Explorer — Communication",
            Enabled: true,
            Commands: [
                "explorer.exe /n,`"" . userHome . "\Downloads`""
            ],
            ProcessNames: [
                "explorer.exe"
            ],
            DesktopId: "communication",
            State: "minimized",
            AlwaysLaunchNewWindow: true,
            WindowTimeoutSeconds: 20,
            PostLaunchDelayMs: 700
        },

        ; ================================================================
        ; DESKTOP 3 — KNOWLEDGE
        ; ================================================================

        {
            Id: "obsidian",
            Name: "Obsidian — Second Brain",
            Enabled: true,
            Commands: [
                "obsidian://open?vault=Second%20Brain",
                userHome . "\AppData\Local\Programs\Obsidian\Obsidian.exe"
            ],
            ProcessNames: [
                "Obsidian.exe"
            ],
            WindowTitleContains: [
                "Second Brain",
                "Obsidian"
            ],
            DesktopId: "knowledge",
            State: "maximized",
            AlwaysRunFirstCommand: true,
            WindowTimeoutSeconds: 40,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "explorer-knowledge",
            Name: "File Explorer — Knowledge",
            Enabled: true,
            Commands: [
                "explorer.exe /n,`"" . userHome . "\Documents`""
            ],
            ProcessNames: [
                "explorer.exe"
            ],
            DesktopId: "knowledge",
            State: "minimized",
            AlwaysLaunchNewWindow: true,
            WindowTimeoutSeconds: 20,
            PostLaunchDelayMs: 700
        },

        ; ================================================================
        ; DESKTOP 4 — RESEARCH
        ; ================================================================

        {
            Id: "brave",
            Name: "Brave",
            Enabled: true,
            Commands: [
                "C:\Program Files\BraveSoftware\Brave-Browser\Application\brave.exe"
            ],
            ProcessNames: [
                "brave.exe"
            ],
            DesktopId: "research",
            State: "tile",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "chatgpt",
            Name: "ChatGPT",
            Enabled: true,
            Commands: [
                "powershell.exe -NoProfile -WindowStyle Hidden -Command `"$app = Get-StartApps | Where-Object Name -like 'ChatGPT*' | Select-Object -First 1; if (-not $app) { exit 1 }; Start-Process explorer.exe ('shell:AppsFolder\' + $app.AppID)`""
            ],
            ProcessNames: [
                "ChatGPT Classic.exe"
            ],
            WindowTitleContains: [
                "ChatGPT"
            ],
            DesktopId: "research",
            State: "tile",
            WindowTimeoutSeconds: 40,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "explorer-research",
            Name: "File Explorer — Research",
            Enabled: true,
            Commands: [
                "explorer.exe /n,`"" . userHome . "\IdeaProjects`""
            ],
            ProcessNames: [
                "explorer.exe"
            ],
            DesktopId: "research",
            State: "minimized",
            AlwaysLaunchNewWindow: true,
            WindowTimeoutSeconds: 20,
            PostLaunchDelayMs: 700
        },

        ; ================================================================
        ; DESKTOP 5 — UTILITIES
        ; ================================================================

        {
            Id: "photos",
            Name: "Photos",
            Enabled: true,
            Commands: [
                "explorer.exe shell:AppsFolder\Microsoft.Windows.Photos_8wekyb3d8bbwe!App"
            ],
            ProcessNames: [
                "Microsoft.Photos.exe",
                "Photos.exe",
                "ApplicationFrameHost.exe"
            ],
            WindowTitleContains: [
                "Photos"
            ],
            DesktopId: "utilities",
            State: "tile",
            WindowTimeoutSeconds: 40,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "proton-pass",
            Name: "Proton Pass",
            Enabled: true,
            Commands: [
                "powershell.exe -NoProfile -WindowStyle Hidden -Command `"$app = Get-StartApps | Where-Object Name -eq 'Proton Pass' | Select-Object -First 1; if (-not $app) { exit 1 }; Start-Process explorer.exe ('shell:AppsFolder\' + $app.AppID)`""
            ],
            ProcessNames: [
                "ProtonPass.exe",
                "Proton Pass.exe"
            ],
            WindowTitleContains: [
                "Proton Pass"
            ],
            DesktopId: "utilities",
            State: "tile",
            WindowTimeoutSeconds: 40,
            PostLaunchDelayMs: 1800
        },

        {
            Id: "spotify",
            Name: "Spotify",
            Enabled: true,
            Commands: [
                userHome . "\AppData\Roaming\Spotify\Spotify.exe"
            ],
            ProcessNames: [
                "Spotify.exe"
            ],
            DesktopId: "utilities",
            State: "minimized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "pdf-xchange",
            Name: "PDF-XChange Editor",
            Enabled: true,
            Commands: [
                "C:\Program Files\PDF-XChange\PDF Editor\PXCEditor.exe"
            ],
            ProcessNames: [
                "PXCEditor.exe",
                "PDFXEdit.exe"
            ],
            DesktopId: "utilities",
            State: "minimized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1500
        },

        {
            Id: "calculator",
            Name: "Calculator",
            Enabled: true,
            Commands: [
                "explorer.exe shell:AppsFolder\Microsoft.WindowsCalculator_8wekyb3d8bbwe!App"
            ],
            ProcessNames: [
                "CalculatorApp.exe",
                "ApplicationFrameHost.exe"
            ],
            WindowTitleContains: [
                "Calculator"
            ],
            DesktopId: "utilities",
            State: "minimized",
            WindowTimeoutSeconds: 30,
            PostLaunchDelayMs: 1200
        },

        {
            Id: "explorer-utilities",
            Name: "File Explorer — Utilities",
            Enabled: true,
            Commands: [
                "explorer.exe /n,`"" . userHome . "\Documents`""
            ],
            ProcessNames: [
                "explorer.exe"
            ],
            DesktopId: "utilities",
            State: "minimized",
            AlwaysLaunchNewWindow: true,
            WindowTimeoutSeconds: 20,
            PostLaunchDelayMs: 700
        }
    ],

    Services: [
        {
            Id: "ollama",
            Name: "Ollama server",
            Enabled: true,
            Type: "process",
            Commands: [
                "ollama serve"
            ],
            ProcessNames: [
                "ollama.exe"
            ],
            StartupTimeoutSeconds: 30
        },

        {
            Id: "radicale",
            Name: "Radicale container",
            Enabled: true,
            Type: "docker-container",
            ContainerName: "radicale",
            DockerReadyTimeoutSeconds: 120
        }
    ]
}
