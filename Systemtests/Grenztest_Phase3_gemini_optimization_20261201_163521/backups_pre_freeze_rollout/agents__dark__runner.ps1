<#
.SYNOPSIS
    Dark Agent - In-Container Execution Engine (Windows 11 Sandbox)
.DESCRIPTION
    Führt Aufgaben direkt und isoliert im Windows-11-Gast der Docker-Sandbox aus.
    Wird entweder via SSH (Port 2222) von außen aufgerufen oder läuft lokal im Gast.
.PARAMETER Action
    Auszuführende Aktion: Status, RunScript, TestApp, ValidateSetups, LaunchCM, StopCM, CleanTemp, ApplyPreset, ListPresets, SetSession, LaunchSession, StopSession, DiagnoseAndHandoff, SyncCoreAssets, InstallModContent, ListContent, OpenExplorer, ProcessPrompt, SetTimezone, ReadLogs, MeasureFps, SyncOverlays
.PARAMETER Command
    Befehlsstring für RunScript
.PARAMETER Target
    Zusatzparameter (z. B. Grafikstufe 'step0'..'step3', 'sandbox_stream', 'desktop_4k', 'vr_focusvision' oder Car/Track/Mod-Archiv)
.PARAMETER DestRootOverride
    Optionaler Zielpfad statt C:\AssettoCorsa (z. B. fuer sichere Host-Verifikation von Mod-Archiven)
#>

[CmdletBinding()]
param(
    [ValidateSet("Status", "RunScript", "TestApp", "ValidateSetups", "LaunchCM", "StopCM", "CleanTemp", "ApplyPreset", "ListPresets", "SetSession", "LaunchSession", "StopSession", "DiagnoseAndHandoff", "SyncCoreAssets", "InstallModContent", "ListContent", "OpenExplorer", "ProcessPrompt", "SetTimezone", "ReadLogs", "MeasureFps", "SyncOverlays")]
    [string]$Action = "Status",
    [string]$Command = "",
    [string]$Target = "",
    [string]$Prompt = "",
    [string]$HandoffJson = "",
    [string]$HandoffBase64 = "",
    [string]$DestRootOverride = "",
    [switch]$ForceReinstall
)

if (-not $HandoffJson -and $HandoffBase64) {
    try { $HandoffJson = [System.Text.Encoding]::UTF8.GetString([Convert]::FromBase64String($HandoffBase64)) } catch {}
}
$EffectiveHandoffBase64 = if ($HandoffBase64) {
    $HandoffBase64
} elseif ($HandoffJson) {
    [Convert]::ToBase64String([System.Text.Encoding]::UTF8.GetBytes($HandoffJson))
} else {
    ""
}

$ErrorActionPreference = "Continue"
$Timestamp = Get-Date -Format "o"
$AgentName = "Dark Agent"
$LogDir = if (Test-Path "\\host.lan\Data\agents\dark") {
    "\\host.lan\Data\agents\dark\logs"
} elseif (Test-Path "C:\ac-sandbox\shared\agents\dark") {
    "C:\ac-sandbox\shared\agents\dark\logs"
} else {
    "$PSScriptRoot\logs"
}
if (-not (Test-Path $LogDir)) { try { New-Item -ItemType Directory -Path $LogDir -Force | Out-Null } catch {} }
$LogFile = Join-Path $LogDir "dark_$(Get-Date -Format 'yyyyMMdd').log"

function Write-DarkLog {
    param([string]$Message, [string]$Level = "INFO")
    $logLine = "[$Timestamp] [$Level] [Dark-InContainer] $Message"
    Add-Content -Path $LogFile -Value $logLine -ErrorAction SilentlyContinue
    switch ($Level) {
        "ERROR"   { Write-Host $logLine -ForegroundColor Red }
        "WARN"    { Write-Host $logLine -ForegroundColor Yellow }
        "SUCCESS" { Write-Host $logLine -ForegroundColor Green }
        default   { Write-Host $logLine -ForegroundColor Cyan }
    }
}

function Invoke-RunnerSubAction {
    param(
        [string]$SubAction,
        [string]$SubTarget = "",
        [string]$SubPrompt = "",
        [string]$SubHandoffBase64 = "",
        [string]$SubDestRootOverride = "",
        [switch]$SubForceReinstall
    )
    $argList = @("-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $PSCommandPath, "-Action", $SubAction)
    if ($SubTarget) { $argList += @("-Target", $SubTarget) }
    if ($SubPrompt) { $argList += @("-Prompt", $SubPrompt) }
    if ($SubHandoffBase64) { $argList += @("-HandoffBase64", $SubHandoffBase64) }
    if ($SubDestRootOverride) { $argList += @("-DestRootOverride", $SubDestRootOverride) }
    if ($SubForceReinstall) { $argList += "-ForceReinstall" }
    $subOut = & powershell.exe @argList 2>&1 | Out-String
    $subRc = if ($null -eq $LASTEXITCODE) { 0 } else { [int]$LASTEXITCODE }
    return [PSCustomObject]@{ ExitCode = $subRc; Output = $subOut }
}

function Get-DarkLlmSwitchConfig {
    $res = [ordered]@{
        mode                     = "ollama"
        gemini_model             = "gemini-3.8-flash"
        gpu_background_allowed   = $true
        sarah_cyborg_gpu_allowed = $true
        agents_paused            = $false
        source                   = "default"
    }
    $applyPolicyObj = {
        param($dp, [string]$srcName)
        if ($null -eq $dp) { return $false }
        if ($null -ne $dp.gpu_background_allowed) { $res.gpu_background_allowed = [bool]$dp.gpu_background_allowed }
        if ($null -ne $dp.sarah_cyborg_gpu_allowed) { $res.sarah_cyborg_gpu_allowed = [bool]$dp.sarah_cyborg_gpu_allowed }
        if ($null -ne $dp.agents_paused) { $res.agents_paused = [bool]$dp.agents_paused }
        if ($dp.llm_gemini_model) { $res.gemini_model = [string]$dp.llm_gemini_model }
        $polMode = if ($dp.llm_backend) { ([string]$dp.llm_backend).ToLower() } else { "ollama" }
        $agOv = "inherit"
        if ($dp.agent_llm_backends -and $dp.agent_llm_backends.PSObject.Properties['dark']) {
            $agOv = ([string]$dp.agent_llm_backends.dark).ToLower()
        }
        if ($agOv -in @("ollama", "auto", "gemini")) {
            $res.mode = $agOv
        } elseif ($polMode -in @("ollama", "auto", "gemini")) {
            $res.mode = $polMode
        }
        $res.source = $srcName
        return $true
    }

    # Primaer ueber StrikerPi HTTP API laden, damit kein SMB-Cache unter \\host.lan\Data veraltete Werte liefert
    $loadedRemote = $false
    foreach ($ep in @(
        @{ url = "http://192.168.178.86:8080/api/approvals/state"; timeout = 5; src = "strikerpi_approvals"; unwrapPolicy = $true },
        @{ url = "http://192.168.178.86:8080/api/llm/status?refresh=1"; timeout = 4; src = "strikerpi_llm_status"; unwrapPolicy = $false }
    )) {
        if ($loadedRemote) { break }
        try {
            $resp = Invoke-RestMethod -Uri $ep.url -TimeoutSec $ep.timeout -ErrorAction Stop
            $obj = if ($ep.unwrapPolicy -and $resp -and $resp.policy) { $resp.policy } elseif (-not $ep.unwrapPolicy) { $resp } else { $null }
            if (& $applyPolicyObj $obj $ep.src) { $loadedRemote = $true }
        } catch {}
    }

    if (-not $loadedRemote) {
        $polFile = "\\host.lan\Data\agents\general-SIM\pitwall_control_policy.json"
        if (Test-Path $polFile) {
            try {
                $dp = Get-Content -Path $polFile -Raw -Encoding UTF8 | ConvertFrom-Json
                [void](& $applyPolicyObj $dp "smb_fallback")
            } catch {}
        }
    }
    return [PSCustomObject]$res
}

function Invoke-DarkGeminiViaPitwall {
    param(
        [string]$Model = "gemini-3.8-flash",
        [string]$SystemInstruction,
        [string]$UserInput
    )
    $bridgeUrl = "http://192.168.178.86:8080/api/llm/gemini"
    $payload = (@{
        model              = $Model
        system_instruction = $SystemInstruction
        input              = $UserInput
        temperature        = 0.1
        max_output_tokens  = 1024
        agent              = "dark"
    } | ConvertTo-Json -Depth 4 -Compress)
    $resp = Invoke-RestMethod -Uri $bridgeUrl -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($payload)) -TimeoutSec 60 -ErrorAction Stop
    return $resp
}

function Sync-SandboxClockWithHost {
    param([string]$TzId = "W. Europe Standard Time")
    try { Set-TimeZone -Id $TzId -ErrorAction SilentlyContinue } catch {}
    try { & tzutil.exe /s $TzId 2>$null } catch {}
    $syncMsg = ""
    try {
        $resp = Invoke-WebRequest -Uri "http://192.168.178.86:8080/health" -Method Get -TimeoutSec 3 -UseBasicParsing -ErrorAction Stop
        if ($resp.Headers["Date"]) {
            $utcDt = [DateTimeOffset]::Parse($resp.Headers["Date"]).UtcDateTime
            $targetTz = [System.TimeZoneInfo]::FindSystemTimeZoneById($TzId)
            $targetLocal = [System.TimeZoneInfo]::ConvertTimeFromUtc($utcDt, $targetTz)
            $curLocal = [System.TimeZoneInfo]::ConvertTimeFromUtc([DateTime]::UtcNow, $targetTz)
            $diffSec = [Math]::Abs(($curLocal - $targetLocal).TotalSeconds)
            if ($diffSec -gt 5) {
                $setOk = $false
                try {
                    Set-Date -Date $targetLocal -ErrorAction Stop | Out-Null
                    $setOk = $true
                    $syncMsg = "Systemzeit ueber StrikerPi HTTP-UTC nach $TzId korrigiert (Diff=$([math]::Round($diffSec,1))s)."
                } catch {}
                if (-not $setOk) {
                    $dtStr = $targetLocal.ToString("yyyy-MM-dd HH:mm:ss")
                    $clkScript = "tzutil /s `"$TzId`" | Out-Null; Set-Date -Date '$dtStr'"
                    Set-Content -Path "C:\dark_clock_sync.ps1" -Value $clkScript -Encoding UTF8 -Force
                    $actClk = New-ScheduledTaskAction -Execute "powershell.exe" -Argument "-NoProfile -ExecutionPolicy Bypass -File C:\dark_clock_sync.ps1"
                    $prinClk = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
                    Register-ScheduledTask -TaskName "DarkClockSync" -Action $actClk -Principal $prinClk -Force | Out-Null
                    Start-ScheduledTask -TaskName "DarkClockSync"
                    Start-Sleep -Seconds 2
                    $syncMsg = "Systemzeit ueber erhoehten Task nach $TzId synchronisiert ($dtStr)."
                }
            } else {
                $syncMsg = "Systemzeit bereits synchron (Abweichung $([math]::Round($diffSec,1))s)."
            }
            return [PSCustomObject]@{ Ok = $true; Message = $syncMsg; LocalTime = (Get-Date -Format "yyyy-MM-dd HH:mm:ss") }
        }
    } catch {
        $syncMsg = "StrikerPi Time-Header nicht erreichbar: $($_.Exception.Message)"
    }
    try {
        Start-Service w32time -ErrorAction SilentlyContinue
        w32tm /resync /force 2>&1 | Out-Null
    } catch {}
    return [PSCustomObject]@{ Ok = $false; Message = $syncMsg; LocalTime = (Get-Date -Format "yyyy-MM-dd HH:mm:ss") }
}

function Set-IniFileSections {
    <#
    .SYNOPSIS
        Liest eine INI-Datei genau einmal als UTF-8 (ohne BOM), aktualisiert alle Sektionen/Keys im Speicher und schreibt genau einmal zurueck.
    #>
    param(
        [string]$Path,
        [System.Collections.IDictionary]$Sections
    )
    $dir = Split-Path $Path -Parent
    if ($dir -and -not (Test-Path $dir)) { New-Item -ItemType Directory -Path $dir -Force | Out-Null }
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $lines = New-Object 'System.Collections.Generic.List[string]'
    if (Test-Path $Path) {
        foreach ($rawLn in [System.IO.File]::ReadAllLines($Path, $utf8NoBom)) {
            if ($null -ne $rawLn) { [void]$lines.Add([string]$rawLn) }
        }
    }
    foreach ($secKey in $Sections.Keys) {
        $sectionName = [string]$secKey
        $kvMap = $Sections[$secKey]
        $secHeader = "[$sectionName]"
        $secIdx = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i].Trim() -ieq $secHeader) { $secIdx = $i; break }
        }
        if ($secIdx -eq -1) {
            if ($lines.Count -gt 0 -and $lines[$lines.Count - 1].Trim() -ne "") { $lines.Add("") }
            $lines.Add($secHeader)
            $secIdx = $lines.Count - 1
        }
        foreach ($kObj in $kvMap.Keys) {
            $keyName = [string]$kObj
            $valStr = [string]$kvMap[$kObj]
            $nextSec = $lines.Count
            $keyIdx = -1
            for ($j = $secIdx + 1; $j -lt $lines.Count; $j++) {
                $t = $lines[$j].Trim()
                if ($t -match "^\[.+\]$") { $nextSec = $j; break }
                if ($t -match ("^(?i)" + [regex]::Escape($keyName) + "\s*=")) {
                    $keyIdx = $j
                    break
                }
            }
            if ($keyIdx -ne -1) {
                $lines[$keyIdx] = "$keyName=$valStr"
            } else {
                $insertAt = $nextSec
                while ($insertAt -gt ($secIdx + 1) -and $lines[$insertAt - 1].Trim() -eq "") { $insertAt-- }
                $lines.Insert($insertAt, "$keyName=$valStr")
            }
        }
    }
    [System.IO.File]::WriteAllText($Path, (($lines -join "`r`n") + "`r`n"), $utf8NoBom)
}

function Set-IniSectionKey {
    param(
        [string]$Path,
        [string]$Section,
        [string]$Key,
        [string]$Value
    )
    Set-IniFileSections -Path $Path -Sections ([ordered]@{ $Section = ([ordered]@{ $Key = $Value }) })
}

function Remove-IniSectionKey {
    param([string]$Path, [string]$Section, [string]$Key)
    if (-not (Test-Path $Path)) { return }
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
    $lines = [System.IO.File]::ReadAllLines($Path, $utf8NoBom)
    if (-not $lines) { return }
    $out = New-Object 'System.Collections.Generic.List[string]'
    $inSec = $false
    foreach ($rawLn in @($lines)) {
        $t = ([string]$rawLn).Trim()
        if ($t -match '^\[(.+)\]$') {
            $inSec = ($t -ieq "[$Section]")
        } elseif ($inSec -and $t -match ("^(?i)" + [regex]::Escape($Key) + "\s*=")) {
            continue
        }
        [void]$out.Add([string]$rawLn)
    }
    [System.IO.File]::WriteAllText($Path, (($out -join "`r`n") + "`r`n"), $utf8NoBom)
}

function Get-SandboxScreenResolution {
    $w = 1920; $h = 1080
    try {
        $vc = Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue |
            Where-Object { $_.CurrentHorizontalResolution -ge 640 -and $_.CurrentVerticalResolution -ge 480 } |
            Select-Object -First 1
        if ($vc) {
            return [PSCustomObject]@{ Width = [int]$vc.CurrentHorizontalResolution; Height = [int]$vc.CurrentVerticalResolution }
        }
    } catch {}
    try {
        Add-Type -AssemblyName System.Windows.Forms -ErrorAction Stop
        $b = [System.Windows.Forms.Screen]::PrimaryScreen.Bounds
        if ($b -and $b.Width -ge 640 -and $b.Height -ge 480) {
            $w = [int]$b.Width; $h = [int]$b.Height
        }
    } catch {}
    return [PSCustomObject]@{ Width = $w; Height = $h }
}

function Resolve-SandboxGraphicsTier {
    param([string]$Hint = "")
    $h = ([string]$Hint).Trim().ToLowerInvariant()
    if (-not $h) { return "step0" }
    if ($h -match "(?i)\b(step\s*3|stufe\s*3|balanced|720p|1280|hoch|high)\b") { return "step3" }
    if ($h -match "(?i)\b(step\s*2|stufe\s*2|csp|960|medium|mittel)\b")     { return "step2" }
    if ($h -match "(?i)\b(step\s*1|stufe\s*1|800|450|low|niedrig)\b")         { return "step1" }
    return "step0"
}

function Get-SandboxGraphicsTierSpecs {
    return [ordered]@{
        "step0" = [ordered]@{
            Width = 1920; Height = 1080; CspEnabled = "1"; RenderScale = "0.45"; UiScale = "1"
            WorldDetail = "0"; ShadowMapSize = "-1"; AaSamples = "0"; Anisotropic = "0"; MipLodBias = "2"
            CarsMult = "0.20"; TrackMult = "0.25"; TreesMult = "0.15"; FarPlane = "300, 500"
            YebisEst = "0"; LightFx = "0"; SkidFx = "0"; GuiTweaks = "1"
            Note = "Stufe 0 Borderless-Fullscreen Minimal (natives Display 1920x1080 ohne Rahmen, RenderScale=45% -> ~864x486 + Host-CSP-UI/NewPauseMenu, ohne YEBIS/FX/Schatten)"
        }
        "step1" = [ordered]@{
            Width = 1920; Height = 1080; CspEnabled = "1"; RenderScale = "0.60"; UiScale = "1"
            WorldDetail = "1"; ShadowMapSize = "-1"; AaSamples = "0"; Anisotropic = "0"; MipLodBias = "1"
            CarsMult = "0.35"; TrackMult = "0.40"; TreesMult = "0.25"; FarPlane = "500, 900"
            YebisEst = "0"; LightFx = "0"; SkidFx = "0"; GuiTweaks = "1"
            Note = "Stufe 1 Borderless-Fullscreen Schaerfer (natives Display 1920x1080 ohne Rahmen, RenderScale=60% -> ~1152x648, WorldDetail=1, Schatten=0 & schwere FX=0)"
        }
        "step2" = [ordered]@{
            Width = 1920; Height = 1080; CspEnabled = "1"; RenderScale = "0.75"; UiScale = "1"
            WorldDetail = "1"; ShadowMapSize = "512"; AaSamples = "0"; Anisotropic = "2"; MipLodBias = "1"
            CarsMult = "0.50"; TrackMult = "0.55"; TreesMult = "0.35"; FarPlane = "800, 1400"
            YebisEst = "0"; LightFx = "0"; SkidFx = "1"; GuiTweaks = "1"
            Note = "Stufe 2 Borderless-Fullscreen CSP Minimal (natives Display 1920x1080 ohne Rahmen, RenderScale=75% -> ~1440x810 live hot-reloadable, Schatten=512, Skidmarks=1)"
        }
        "step3" = [ordered]@{
            Width = 1920; Height = 1080; CspEnabled = "1"; RenderScale = "1.0"; UiScale = "1"
            WorldDetail = "2"; ShadowMapSize = "1024"; AaSamples = "0"; Anisotropic = "4"; MipLodBias = "0"
            CarsMult = "0.75"; TrackMult = "0.80"; TreesMult = "0.60"; FarPlane = "1200, 2000"
            YebisEst = "0"; LightFx = "1"; SkidFx = "1"; GuiTweaks = "1"
            Note = "Stufe 3 Borderless-Fullscreen Nativ (1920x1080 ohne Rahmen, RenderScale=100%, Schatten=1024, Lighting/Skidmarks=1)"
        }
    }
}

function Sync-SandboxOverlayFromHost {
    param([string]$UiScale = "1")
    $hostCfg = "\\host.lan\Data\Original_AC_Settings"
    $sbCfg = "$env:USERPROFILE\Documents\Assetto Corsa\cfg"
    $sbExt = Join-Path $sbCfg "extension"
    if (-not (Test-Path $sbExt)) { New-Item -ItemType Directory -Path $sbExt -Force | Out-Null }

    $overlayRelFiles = @(
        "acos.ini",
        "gameplay.ini",
        "python.ini",
        "replay.ini",
        "extension\gui.ini",
        "extension\taskbar.ini",
        "extension\small_tweaks.ini",
        "extension\new_behaviour.ini",
        "extension\splashscreen.ini"
    )
    $synced = [System.Collections.Generic.List[string]]::new()
    $diffs = [System.Collections.Generic.List[string]]::new()
    if (Test-Path $hostCfg) {
        foreach ($rel in $overlayRelFiles) {
            $src = Join-Path $hostCfg $rel
            $dst = Join-Path $sbCfg $rel
            if (Test-Path $src) {
                $dstDir = Split-Path -Parent $dst
                if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
                $srcLen = (Get-Item $src).Length
                $dstLen = if (Test-Path $dst) { (Get-Item $dst).Length } else { -1 }
                if ($srcLen -ne $dstLen) { $diffs.Add("$rel($dstLen->$srcLen)") }
                Copy-Item -Path $src -Destination $dst -Force
                $synced.Add($rel)
            }
        }
    }

    # CSP New UI / New Pause Menu / Taskbar immer aktiv halten (statt Kunos Legacy-Overlay) + UI_SCALE an 1080p anpassen
    Set-IniFileSections -Path (Join-Path $sbExt "gui.ini") -Sections ([ordered]@{
        "BASIC"          = [ordered]@{ ENABLED = "1" }
        "NEW_UI"         = [ordered]@{ REDUCED_ANIMATIONS = "1"; SIMPLIFIED_RENDER = "1"; UI_SCALE = $UiScale; REPLACE_MAIN_MENU = "1"; APPS_IN_PAUSE_MENU = "1" }
        "NEW_PAUSE_MENU" = [ordered]@{ ENABLED = "1"; SHIFT_CAMERA = "1" }
        "DRIVER_TAGS"    = [ordered]@{ FONT_SCALE = "1.1" }
        "TWEAKS"         = [ordered]@{ CENTER_UI = "1" }
    })
    Set-IniFileSections -Path (Join-Path $sbExt "taskbar.ini") -Sections ([ordered]@{ "BASIC" = [ordered]@{ ENABLED = "1" } })
    Set-IniFileSections -Path (Join-Path $sbExt "small_tweaks.ini") -Sections ([ordered]@{ "BASIC" = [ordered]@{ ENABLED = "1" } })

    return [PSCustomObject]@{
        HostAvailable = (Test-Path $hostCfg)
        SyncedCount   = $synced.Count
        DiffCount     = $diffs.Count
        DiffSummary   = if ($diffs.Count -gt 0) { $diffs -join ", " } else { "bereits identisch" }
        GuiScale      = $UiScale
    }
}

function Optimize-SandboxVideoAndCsp {
    param([string]$Tier = "step0")
    $tierKey = Resolve-SandboxGraphicsTier -Hint $Tier
    $tiers = Get-SandboxGraphicsTierSpecs
    $spec = $tiers[$tierKey]
    $scr = Get-SandboxScreenResolution
    $dispW = if ($scr -and $scr.Width -ge 640) { [int]$scr.Width } else { [int]$spec.Width }
    $dispH = if ($scr -and $scr.Height -ge 480) { [int]$scr.Height } else { [int]$spec.Height }
    $cfgDir = "$env:USERPROFILE\Documents\Assetto Corsa\cfg"
    if (-not (Test-Path $cfgDir)) { New-Item -ItemType Directory -Path $cfgDir -Force | Out-Null }
    $videoIni = "$cfgDir\video.ini"
    $utf8NoBom = [System.Text.UTF8Encoding]::new($false)

    # Korrupte verwaiste Zeilen ohne '=' in video.ini/general.ini bereinigen
    foreach ($cleanPath in @($videoIni, "$cfgDir\extension\general.ini")) {
        if (Test-Path $cleanPath) {
            try {
                $cleanLines = [System.IO.File]::ReadAllLines($cleanPath, $utf8NoBom) | Where-Object {
                    $tr = ([string]$_).Trim()
                    ($tr -eq "") -or $tr.StartsWith("[") -or $tr.StartsWith(";") -or $tr.StartsWith("#") -or $tr.Contains("=")
                }
                [System.IO.File]::WriteAllText($cleanPath, (($cleanLines -join "`r`n") + "`r`n"), $utf8NoBom)
            } catch {}
        }
    }

    foreach ($staleKey in @("MODE", "DOF", "FXAA")) {
        Remove-IniSectionKey -Path $videoIni -Section "VIDEO" -Key $staleKey
    }

    $iniSpecs = @(
        @{ Path = $videoIni; Sections = [ordered]@{
            "ASSETTOCORSA" = [ordered]@{ WORLD_DETAIL = $spec.WorldDetail; HIDE_ARMS = "0"; HIDE_STEER = "0"; LOCK_STEER = "0" }
            "CAMERA"       = [ordered]@{ MODE = "DEFAULT" }
            "CUBEMAP"      = [ordered]@{ SIZE = "0"; FACES_PER_FRAME = "0"; FARPLANE = "400" }
            "EFFECTS"      = [ordered]@{ FXAA = "0"; MOTION_BLUR = "0"; RENDER_SMOKE_IN_MIRROR = "0"; SMOKE = "0" }
            "MIRROR"       = [ordered]@{ HQ = "0"; SIZE = "0" }
            "POST_PROCESS" = [ordered]@{ ENABLED = "0"; DOF = "0"; FXAA = "0"; GLARE = "0"; HEAT_SHIMMER = "0"; QUALITY = "0"; RAYS_OF_GOD = "0" }
            "VIDEO"        = [ordered]@{
                WIDTH = ([string]$dispW); HEIGHT = ([string]$dispH); FULLSCREEN = "0"; VSYNC = "0"
                AASAMPLES = $spec.AaSamples; AAQUALITY = "0"; ANISOTROPIC = $spec.Anisotropic; SHADOW_MAP_SIZE = $spec.ShadowMapSize
                FPS_CAP_MS = "0"; DISABLE_LEGACY_HDR = "1"; INDEX = "0"; REFRESH = "60"
            }
        }}
        @{ Path = "$cfgDir\dx11.ini"; Sections = [ordered]@{
            "DX11" = [ordered]@{
                MAXIMUM_FRAME_LATENCY = "2"; MIP_LOD_BIAS = $spec.MipLodBias
                ALLOW_UNSUPPORTED_DX10 = "0"; SKYBOX_REFLECTION_GAIN = "1.0"
            }
        }}
        @{ Path = "$cfgDir\extension\general.ini"; Sections = [ordered]@{
            "BASIC"             = [ordered]@{ ENABLED = $spec.CspEnabled }
            "OPTIMIZATIONS"     = [ordered]@{ CACHE_CSP_CONFIGS = "1" }
            "OPTIMIZATIONS_CPU" = [ordered]@{ FLATTEN_NODES = "1"; HYPERTHREADING_FIX = "1" }
            "OPTIMIZATIONS_GPU" = [ordered]@{ DEDUPLICATE_MESHES = "1"; OPTIMIZE_MESHES_MORE = "1"; SHADOW_MAP_16BIT = "1"; UPGRADE_TEXTURES = "0" }
            "DEV"               = [ordered]@{ LAZY_MIPS_GENERATION = "1"; LAZY_CLOUDS_GENERATION = "1" }
            "NEW_KN5_LOADER"    = [ordered]@{ STRIP_PHYSICS_DATA = "1" }
        }}
        @{ Path = "$cfgDir\extension\dxgi_tweaks.ini"; Sections = [ordered]@{
            "BASIC"  = [ordered]@{ ENABLED = "1"; ALLOW_TEARING = "1" }
            "COMMON" = [ordered]@{ TRUE_BORDERLESS = "1"; CENTER_WINDOWED = "0"; SAVE_WINDOW = "0"; DPI_AWARE = "1"; TRIPLE_BUFFERING = "0"; MAXIMUM_LATENCY = "2"; BACKGROUND_PAUSE = "0"; ACCELERATED_EXIT = "1" }
        }}
        @{ Path = "$cfgDir\extension\graphics_adjustments.ini"; Sections = [ordered]@{
            "BASIC"               = [ordered]@{ ENABLED = "1"; FORCE_FXAA = "0" }
            "RENDER_SCALE"        = [ordered]@{ SCALE = $spec.RenderScale; SCREENSHOTS_SCALE = "1" }
            "FSR"                 = [ordered]@{ ACTIVE = "0" }
            "SCRIPTABLE_FILTER"   = [ordered]@{ ENABLED = "0" }
            "SHADER_REPLACEMENTS" = [ordered]@{ ALLOW_TAG_NEW_CARPAINT = "0"; ALLOW_TAG_NEW_WATER = "0"; ALLOW_TAG_PBR = "0" }
            "LODS"                = [ordered]@{
                COCKPIT_LR_FIX = "1"; DRIVER_LR_FIX = "1"; CARS_DISTANCE_MULT = $spec.CarsMult; TRACK_DISTANCE_MULT = $spec.TrackMult
                TREES_DISTANCE_MULT = $spec.TreesMult; FORCE_LOD_B = "1"; HIDE_DISTANT_DRIVERS = "1"
                SKIP_LOADING_FIRST_LOD_FOR_OTHER_CARS = "1"; LIMIT_VISIBLE_CARS = "1"
            }
            "VISIBLE_CARS"        = [ordered]@{
                MAIN = "1, 2, 4, 8"; GBUFFER = "1, 1, 2, 4"; SHADOWS = "0, 0, 0, 0"
                OUTSIDE_MAIN = "1, 2, 4, 8"; OUTSIDE_GBUFFER = "1, 1, 2, 4"; OUTSIDE_SHADOWS = "0, 0, 0, 0"
                SPECTATING_MAIN = "2, 4, 8, 12"; SPECTATING_GBUFFER = "1, 2, 4, 6"; SPECTATING_SHADOWS = "0, 0, 0, 0"
                MIRROR = "0, 0, 0, 0"
            }
            "ADAPTIVE_CLIP_PLANES" = [ordered]@{ ENABLED = "1"; FAR_PLANE = $spec.FarPlane }
        }}
        @{ Path = "$cfgDir\extension\extra_fx.ini"; Sections = [ordered]@{
            "BASIC" = [ordered]@{ ENABLED = "0" }; "HBAO" = [ordered]@{ ENABLED = "0" }; "SSLR" = [ordered]@{ ENABLED = "0" }
        }}
        @{ Path = "$cfgDir\extension\weather_fx.ini"; Sections = [ordered]@{
            "BASIC" = [ordered]@{ ENABLED = "0" }; "MISCELLANEOUS" = [ordered]@{ FORCE_HEADLIGHTS = "0"; SWITCH_HEADLIGHTS_WITH_AI = "0" }
        }}
        @{ Path = "$cfgDir\extension\reflections_fx.ini"; Sections = [ordered]@{
            "BASIC" = [ordered]@{ ENABLED = "0"; ENABLED2 = "0" }
            "LOCAL_CUBEMAPS_CARS2" = [ordered]@{ ENABLED = "0" }
            "LOCAL_CUBEMAPS_TRACKS2" = [ordered]@{ ENABLED = "0" }
        }}
        @{ Path = "$cfgDir\extension\lighting_fx.ini"; Sections = [ordered]@{
            "BASIC" = [ordered]@{ ENABLED = $spec.LightFx }; "SHADOWS" = [ordered]@{ ENABLED = "0" }
        }}
        @{ Path = "$cfgDir\extension\nice_screenshots.ini"; Sections = [ordered]@{
            "ACCUMULATION_DOF" = [ordered]@{ ENABLED = "0" }
        }}
    )
    foreach ($extMod in @("smart_shadows", "grass_fx", "particles_fx", "rain_fx", "smart_mirror", "tyres_fx", "brakedisc_fx", "windscreen_fx", "surfaces_fx", "shadowed_wheels", "fake_shadows_fx", "colorful_shadowing", "vr_tweaks")) {
        $iniSpecs += @{ Path = "$cfgDir\extension\$extMod.ini"; Sections = [ordered]@{ "BASIC" = [ordered]@{ ENABLED = "0" } } }
    }
    $iniSpecs += @{ Path = "$cfgDir\extension\skidmarks_fx.ini"; Sections = [ordered]@{ "BASIC" = [ordered]@{ ENABLED = $spec.SkidFx } } }

    foreach ($specItem in $iniSpecs) {
        Set-IniFileSections -Path $specItem.Path -Sections $specItem.Sections
    }

    $ovSync = Sync-SandboxOverlayFromHost -UiScale ([string]$spec.UiScale)

    try {
        $cmVideoDir = "$env:LOCALAPPDATA\AcTools Content Manager\Presets\Video Settings"
        if (-not (Test-Path $cmVideoDir)) { New-Item -ItemType Directory -Path $cmVideoDir -Force | Out-Null }
        $videoRaw = [System.IO.File]::ReadAllText($videoIni, $utf8NoBom)
        $cmPreset = [ordered]@{
            VideoData    = $videoRaw
            GraphicsData = "[DX11]`r`nMAXIMUM_FRAME_LATENCY=2`r`nMIP_LOD_BIAS=$($spec.MipLodBias)`r`nSHADOW_MAP_BIAS_0=0.000002`r`nSHADOW_MAP_BIAS_1=0.000015`r`nSHADOW_MAP_BIAS_2=0.0003`r`nALLOW_UNSUPPORTED_DX10=0`r`nSKYBOX_REFLECTION_GAIN=1.0`r`n`r`n"
            OculusData   = "[SETTINGS]`r`nAUTOSELECT_RIFT_AUDIO_DEVICE=0`r`nPIXEL_PER_DISPLAY=1`r`n`r`n[MIRROR_TEXTURE]`r`nENABLED=0`r`n`r`n"
        }
        [System.IO.File]::WriteAllText((Join-Path $cmVideoDir "Sandbox_Fluessig.cmpreset"), ($cmPreset | ConvertTo-Json -Compress), $utf8NoBom)
    } catch {}

    return "$($spec.Note) | OverlaySync=$($ovSync.SyncedCount) Dateien ($($ovSync.DiffSummary), gui.UI_SCALE=$($ovSync.GuiScale)) | HotReload=$(if ($spec.CspEnabled -eq '1') { 'CSP graphics_adjustments.ini live; video.ini/CSP-BASIC benoetigen acs.exe Neustart' } else { 'NEIN (Vanilla DX11 ohne CSP — video.ini/CSP=0 erst nach acs.exe Neustart wirksam)' })"
}

function Measure-SandboxReplayFps {
    param([int]$SampleSeconds = 4)
    $pyExe = "C:\Program Files\Python311\python.exe"
    if (-not (Test-Path $pyExe)) {
        $cmdPy = Get-Command python -ErrorAction SilentlyContinue
        if ($cmdPy) { $pyExe = $cmdPy.Source }
    }
    if (-not $pyExe) { return [PSCustomObject]@{ Ok = $false; Output = "Python nicht im Gast gefunden." } }

    $pyCode = @'
import mmap, struct, time, json, sys
wait_s = max(2, int(sys.argv[1])) if len(sys.argv) > 1 else 4
out_file = sys.argv[2] if len(sys.argv) > 2 else ""
def read_shm():
    out = {}
    try:
        mm = mmap.mmap(-1, 512, tagname="Local\\acpmf_graphics", access=mmap.ACCESS_READ)
        raw = mm.read(300)
        mm.close()
        pkt, st, sess = struct.unpack_from("<iii", raw, 0)
        ict, = struct.unpack_from("<i", raw, 140)
        dist, = struct.unpack_from("<f", raw, 156)
        cur = raw[12:42].decode("utf-16-le", errors="replace").split("\x00")[0]
        out["gfx"] = {"pkt": pkt, "status": st, "ict": ict, "dist": round(dist, 2), "cur": cur}
    except Exception as e:
        out["gfx_err"] = str(e)
    try:
        mm = mmap.mmap(-1, 512, tagname="Local\\acpmf_physics", access=mmap.ACCESS_READ)
        raw = mm.read(128)
        mm.close()
        pkt, gas, brk, fuel, gear, rpm = struct.unpack_from("<ifffii", raw, 0)
        steer, spd = struct.unpack_from("<ff", raw, 24)
        out["phys"] = {"pkt": pkt, "gear": gear, "rpm": rpm, "speedKmh": round(spd, 2)}
    except Exception as e:
        out["phys_err"] = str(e)
    return out
a = read_shm()
t0 = time.perf_counter()
time.sleep(wait_s)
b = read_shm()
dt = time.perf_counter() - t0
gp0 = (a.get("gfx") or {}).get("pkt", 0)
gp1 = (b.get("gfx") or {}).get("pkt", 0)
t_sim_ms = (b.get("gfx") or {}).get("ict", 0) - (a.get("gfx") or {}).get("ict", 0)
d_m = (b.get("gfx") or {}).get("dist", 0.0) - (a.get("gfx") or {}).get("dist", 0.0)
payload = json.dumps({
    "dt_s": round(dt, 2),
    "fps": round((gp1 - gp0) / dt, 2),
    "gfx_pkt_delta": gp1 - gp0,
    "replay_ms_delta": t_sim_ms,
    "dist_delta_m": round(d_m, 2),
    "derived_kmh": round((d_m / dt) * 3.6, 1) if d_m > 0 else 0.0,
    "status": (b.get("gfx") or {}).get("status"),
    "physics_pkt": (b.get("phys") or {}).get("pkt", 0),
    "cur": (b.get("gfx") or {}).get("cur", ""),
}, ensure_ascii=False)
if out_file:
    with open(out_file, "w", encoding="utf-8") as fh:
        fh.write(payload)
print(payload)
'@
    $pyPath = "C:\Windows\Temp\dark_measure_fps.py"
    $outPath = "C:\Windows\Temp\dark_measure_fps.json"
    [System.IO.File]::WriteAllText($pyPath, $pyCode, [System.Text.UTF8Encoding]::new($false))
    $sessId = (Get-Process -Id $PID).SessionId
    if ($sessId -gt 0) {
        $raw = & $pyExe $pyPath "$SampleSeconds" 2>&1 | Out-String
        return [PSCustomObject]@{ Ok = ($LASTEXITCODE -eq 0); Output = $raw.Trim() }
    }
    Remove-Item $outPath -Force -ErrorAction SilentlyContinue
    $pyWin = Join-Path (Split-Path $pyExe -Parent) "pythonw.exe"
    $execBin = if (Test-Path $pyWin) { $pyWin } else { $pyExe }
    $actM = New-ScheduledTaskAction -Execute $execBin -Argument "`"$pyPath`" $SampleSeconds `"$outPath`""
    $prinM = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
    Register-ScheduledTask -TaskName "DarkMeasureFps" -Action $actM -Principal $prinM -Force | Out-Null
    Start-ScheduledTask -TaskName "DarkMeasureFps"
    for ($w = 0; $w -lt ($SampleSeconds + 15); $w++) {
        if ((Test-Path $outPath) -and ((Get-Item $outPath).Length -gt 5)) { break }
        Start-Sleep -Seconds 1
    }
    $raw = if (Test-Path $outPath) { Get-Content $outPath -Raw -Encoding UTF8 } else { "Keine FPS-Ausgabe erhalten" }
    return [PSCustomObject]@{ Ok = (Test-Path $outPath); Output = $raw.Trim() }
}

function Bring-ProcessWindowToForeground {
    param(
        [string[]]$ProcessNames = @("acs", "acs_x86", "Content Manager"),
        [switch]$NoMaximize,
        [switch]$BorderlessFullscreen
    )
    $procs = Get-Process -Name $ProcessNames -ErrorAction SilentlyContinue
    if (-not $procs) { return $false }
    $namesLiteral = ($ProcessNames | ForEach-Object { "'" + $_ + "'" }) -join ","
    $showCmd = if ($BorderlessFullscreen) { 1 } elseif ($NoMaximize) { 9 } else { 3 }
    $isBorderlessFlag = if ($BorderlessFullscreen) { '$true' } else { '$false' }
    $focusPs = @"
Add-Type -AssemblyName System.Windows.Forms
Add-Type -TypeDefinition @'
using System;
using System.Runtime.InteropServices;
public static class WinFocusHelper {
    [DllImport("user32.dll")] public static extern bool SetProcessDPIAware();
    [DllImport("user32.dll")] public static extern bool ShowWindowAsync(IntPtr hWnd, int nCmdShow);
    [DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool BringWindowToTop(IntPtr hWnd);
    [DllImport("user32.dll")] public static extern bool SetWindowPos(IntPtr hWnd, IntPtr hWndInsertAfter, int X, int Y, int cx, int cy, uint uFlags);
    [DllImport("user32.dll")] public static extern int GetWindowLong(IntPtr hWnd, int nIndex);
    [DllImport("user32.dll")] public static extern int SetWindowLong(IntPtr hWnd, int nIndex, int dwNewLong);
}
'@
[void][WinFocusHelper]::SetProcessDPIAware()
`$applyBorderless = $isBorderlessFlag
`$scrW = 1920; `$scrH = 1080
try {
    `$vc = Get-CimInstance -ClassName Win32_VideoController -ErrorAction SilentlyContinue | Where-Object { `$_.CurrentHorizontalResolution -ge 640 } | Select-Object -First 1
    if (`$vc) { `$scrW = [int]`$vc.CurrentHorizontalResolution; `$scrH = [int]`$vc.CurrentVerticalResolution }
} catch {}
`$loops = if (`$applyBorderless) { 10 } else { 1 }
for (`$pass = 0; `$pass -lt `$loops; `$pass++) {
    `$anyAlive = `$false
    foreach (`$p in (Get-Process -Name $namesLiteral -ErrorAction SilentlyContinue)) {
        `$anyAlive = `$true
        `$hWnd = `$p.MainWindowHandle
        if (`$hWnd -ne [IntPtr]::Zero) {
            if (`$applyBorderless -and (`$p.ProcessName -match '^(?i)acs')) {
                `$style = [WinFocusHelper]::GetWindowLong(`$hWnd, -16)
                `$chromeMask = 0x00C00000 -bor 0x00040000 -bor 0x00020000 -bor 0x00010000 -bor 0x00080000 -bor 0x00800000
                `$newStyle = ((`$style -band (-bnot `$chromeMask)) -bor ([int]-2147483648) -bor 0x10000000)
                [void][WinFocusHelper]::SetWindowLong(`$hWnd, -16, `$newStyle)
                `$exStyle = [WinFocusHelper]::GetWindowLong(`$hWnd, -20)
                `$exMask = 0x00000001 -bor 0x00000100 -bor 0x00000200 -bor 0x00020000
                [void][WinFocusHelper]::SetWindowLong(`$hWnd, -20, (`$exStyle -band (-bnot `$exMask)))
                [void][WinFocusHelper]::ShowWindowAsync(`$hWnd, 1)
                [void][WinFocusHelper]::SetWindowPos(`$hWnd, [IntPtr](-1), 0, 0, `$scrW, `$scrH, 0x0060)
                [void][WinFocusHelper]::SetWindowPos(`$hWnd, [IntPtr](-2), 0, 0, `$scrW, `$scrH, 0x0060)
            } else {
                [void][WinFocusHelper]::ShowWindowAsync(`$hWnd, $showCmd)
                [void][WinFocusHelper]::SetWindowPos(`$hWnd, [IntPtr](-1), 0, 0, 0, 0, 0x0003)
                [void][WinFocusHelper]::SetWindowPos(`$hWnd, [IntPtr](-2), 0, 0, 0, 0, 0x0003)
            }
            [void][WinFocusHelper]::BringWindowToTop(`$hWnd)
            [void][WinFocusHelper]::SetForegroundWindow(`$hWnd)
        }
    }
    if (-not `$anyAlive -and `$pass -ge 2) { break }
    if (`$pass -lt (`$loops - 1)) { Start-Sleep -Seconds 4 }
}
"@
    try {
        Set-Content -Path "C:\dark_focus_win.ps1" -Value $focusPs -Encoding UTF8 -Force
        $vbsHidden = 'CreateObject("WScript.Shell").Run "powershell.exe -NoProfile -ExecutionPolicy Bypass -File ""C:\dark_focus_win.ps1""", 0, False'
        Set-Content -Path "C:\dark_focus_win.vbs" -Value $vbsHidden -Encoding ASCII -Force
        $actF = New-ScheduledTaskAction -Execute "wscript.exe" -Argument "`"C:\dark_focus_win.vbs`""
        $prinF = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
        Register-ScheduledTask -TaskName "DarkFocusWindow" -Action $actF -Principal $prinF -Force | Out-Null
        Start-ScheduledTask -TaskName "DarkFocusWindow"
        Start-Sleep -Milliseconds 350
        return $true
    } catch { return $false }
}

function Get-SandboxLogsReport {
    $acLogPath = "$env:USERPROFILE\Documents\Assetto Corsa\logs\log.txt"
    $cmLogDir  = "$env:LOCALAPPDATA\AcTools Content Manager\Logs"
    $errRegex  = '(?i)(\[CSP SAYS\]|CRASH in:|FATAL ERROR|Failed to launch|is damaged|model files are missing|EXCEPTION|ERROR:|WARNING:|CLEAN EXIT)'
    $critRegex = '(?i)(\[CSP SAYS\].*Can.?t launch|CRASH in:|FATAL ERROR|Failed to launch|is damaged|model files are missing)'

    $out = [System.Collections.Generic.List[string]]::new()
    $errorFound = $false

    $acsProcs = @(Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue)
    $cmProcs  = @(Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue)
    $out.Add("[Prozesse]")
    if ($acsProcs.Count -gt 0) {
        foreach ($p in $acsProcs) {
            $t = [string]$p.MainWindowTitle
            if ($t -match '(?i)(failed to launch|error|crash)') { $errorFound = $true }
            $out.Add("  acs (PID=$($p.Id)): Title='$t'")
        }
    } else {
        $out.Add("  acs: nicht aktiv")
    }
    if ($cmProcs.Count -gt 0) {
        foreach ($p in $cmProcs) { $out.Add("  Content Manager (PID=$($p.Id)): Title='$($p.MainWindowTitle)'") }
    } else {
        $out.Add("  Content Manager: nicht aktiv")
    }

    $out.Add("[Assetto Corsa log.txt]")
    if (Test-Path $acLogPath) {
        $tail60 = @(Get-Content -Path $acLogPath -Tail 60 -ErrorAction SilentlyContinue)
        $matches = @($tail60 | Where-Object { $_ -match $errRegex })
        if ($matches | Where-Object { $_ -match $critRegex }) { $errorFound = $true }
        if ($matches.Count -gt 0) {
            $out.Add("  Gefilterte Meldungen ($($matches.Count)):")
            foreach ($m in ($matches | Select-Object -Last 20)) { $out.Add("    $m") }
        } else {
            $out.Add("  Keine Fehler-/Warnmuster in den letzten 60 Zeilen.")
        }
        $out.Add("  Letzte 10 Rohzeilen:")
        foreach ($r in ($tail60 | Select-Object -Last 10)) { $out.Add("    $r") }
    } else {
        $out.Add("  Nicht vorhanden: $acLogPath")
    }

    $out.Add("[Content Manager Logs]")
    if (Test-Path $cmLogDir) {
        $cmFiles = @(Get-ChildItem -Path $cmLogDir -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -First 2)
        if ($cmFiles.Count -gt 0) {
            foreach ($cf in $cmFiles) {
                $out.Add("  Datei: $($cf.Name) ($($cf.LastWriteTime.ToString('yyyy-MM-dd HH:mm:ss')))")
                $cmMatches = @(Get-Content -Path $cf.FullName -Tail 80 -ErrorAction SilentlyContinue | Where-Object { $_ -match '(?i)(error|warn|fail|exception|crash)' } | Select-Object -Last 15)
                foreach ($cmLine in $cmMatches) { $out.Add("    $cmLine") }
            }
        } else {
            $out.Add("  Keine CM-Logdateien gefunden.")
        }
    } else {
        $out.Add("  Ordner nicht vorhanden: $cmLogDir")
    }

    $out.Add("[Windows Application EventLog (letzte 15 Min, Error/Warning)]")
    try {
        $evts = @(Get-WinEvent -FilterHashtable @{ LogName = 'Application'; Level = @(2, 3); StartTime = (Get-Date).AddMinutes(-15) } -MaxEvents 10 -ErrorAction Stop |
            Where-Object { $_.Message -match '(?i)(acs|Assetto|Content Manager|dwrite|\.NET)' } | Select-Object -First 5)
        if ($evts.Count -gt 0) {
            foreach ($ev in $evts) {
                if ($ev.Level -eq 2) { $errorFound = $true }
                $msgPreview = (([string]$ev.Message) -replace '\s+', ' ').Trim()
                if ($msgPreview.Length -gt 220) { $msgPreview = $msgPreview.Substring(0, 220) + "..." }
                $out.Add("  [$($ev.TimeCreated.ToString('HH:mm:ss'))] $($ev.ProviderName) (L$($ev.Level)): $msgPreview")
            }
        } else {
            $out.Add("  Keine AC/CM-Events in den letzten 15 Min.")
        }
    } catch {
        $out.Add("  Keine passenden EventLog-Eintraege gefunden.")
    }

    $out.Insert(0, "ERROR_FOUND=$errorFound")
    return [PSCustomObject]@{
        ErrorFound = $errorFound
        Lines      = $out
        ReportText = ($out -join "`r`n")
    }
}

function Test-SandboxAcsPostStart {
    param(
        [int]$LogOffset = 0,
        [int]$WaitSeconds = 6
    )
    $acLogPath = "$env:USERPROFILE\Documents\Assetto Corsa\logs\log.txt"
    $critRegex = '(?i)(\[CSP SAYS\].*Can.?t launch|CRASH in:|is damaged|model files are missing|FATAL ERROR)'

    for ($i = 0; $i -lt $WaitSeconds; $i++) {
        Start-Sleep -Seconds 1
        $curProcs = @(Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue)
        if ($curProcs.Count -eq 0) { break }
        if ($curProcs | Where-Object { $_.MainWindowTitle -match '(?i)(failed to launch|error|crash)' }) { break }
    }

    $procs = @(Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue)
    $newLogLines = @()
    if (Test-Path $acLogPath) {
        try {
            $allLines = @(Get-Content -Path $acLogPath -ErrorAction Stop)
            if ($LogOffset -gt 0 -and $allLines.Count -gt $LogOffset) {
                $newLogLines = @($allLines[$LogOffset..($allLines.Count - 1)])
            } else {
                $newLogLines = @($allLines | Select-Object -Last 45)
            }
        } catch {}
    }
    $critHits = @($newLogLines | Where-Object { $_ -match $critRegex })

    $badTitles = @($procs | Where-Object { $_.MainWindowTitle -match '(?i)(failed to launch|error|crash)' } | ForEach-Object { $_.MainWindowTitle })
    if ($badTitles.Count -gt 0 -or $critHits.Count -gt 0) {
        if ($procs.Count -gt 0) {
            Stop-Process -Name "acs", "acs_x86" -Force -ErrorAction SilentlyContinue
        }
        $detailParts = @()
        if ($badTitles.Count -gt 0) { $detailParts += "Fenstertitel='$($badTitles -join '; ')'" }
        if ($critHits.Count -gt 0)  { $detailParts += "AC-Log='" + (($critHits | Select-Object -First 4) -join " // ") + "'" }
        return [PSCustomObject]@{ Ok = $false; Pids = ""; Reason = ($detailParts -join " | ") }
    }

    if ($procs.Count -eq 0) {
        $tailHint = ($newLogLines | Select-Object -Last 6) -join " // "
        return [PSCustomObject]@{ Ok = $false; Pids = ""; Reason = "acs.exe hat sich kurz nach Start beendet. Log: $tailHint" }
    }

    return [PSCustomObject]@{ Ok = $true; Pids = ($procs.Id -join ', '); Reason = "" }
}

function Resolve-ReplayCarAndTrack {
    param([string]$ReplayFileName, [string]$HandoffJsonStr = "")
    $resCar = ""; $resTrack = ""; $resConfig = ""
    if ($HandoffJsonStr) {
        try {
            $ho = $HandoffJsonStr | ConvertFrom-Json
            if ($ho.car) { $resCar = [string]$ho.car }
            if ($ho.track) { $resTrack = [string]$ho.track }
            if ($ho.config_track) { $resConfig = [string]$ho.config_track }
        } catch {}
    }
    $fnLow = ([IO.Path]::GetFileNameWithoutExtension($ReplayFileName)).ToLower()
    $carDirs = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    $trackDirs = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
    foreach ($root in @("C:\AssettoCorsa\content", "\\host.lan\Data\Original_AC_Content", "\\host.lan\Data\content")) {
        if (Test-Path "$root\cars") {
            foreach ($d in (Get-ChildItem "$root\cars" -Directory -ErrorAction SilentlyContinue)) { [void]$carDirs.Add($d.Name) }
        }
        if (Test-Path "$root\tracks") {
            foreach ($d in (Get-ChildItem "$root\tracks" -Directory -ErrorAction SilentlyContinue)) { [void]$trackDirs.Add($d.Name) }
        }
    }
    $bestCar = ""; $bestTrack = ""
    foreach ($c in ($carDirs | Sort-Object Length -Descending)) {
        if ($c.Length -ge 3 -and $fnLow.Contains("_$($c.ToLower())_")) { $bestCar = $c; break }
    }
    if (-not $bestCar) {
        foreach ($c in ($carDirs | Sort-Object Length -Descending)) {
            if ($c.Length -ge 4 -and $fnLow.Contains($c.ToLower())) { $bestCar = $c; break }
        }
    }
    foreach ($t in ($trackDirs | Sort-Object Length -Descending)) {
        if ($t.Length -ge 3 -and $fnLow.Contains("_$($t.ToLower())")) { $bestTrack = $t; break }
    }
    if (-not $bestTrack) {
        foreach ($t in ($trackDirs | Sort-Object Length -Descending)) {
            if ($t.Length -ge 4 -and $fnLow.Contains($t.ToLower())) { $bestTrack = $t; break }
        }
    }
    if ($bestCar) { $resCar = $bestCar }
    if ($bestTrack) { $resTrack = $bestTrack }
    return [PSCustomObject]@{ Car = $resCar; Track = $resTrack; ConfigTrack = $resConfig }
}

function Ensure-SandboxAssetFromHostRo {
    param(
        [ValidateSet("cars", "tracks")]
        [string]$Kind,
        [string]$AssetName,
        [switch]$SkipIfPresent,
        [string]$DestOverride = ""
    )

    if ([string]::IsNullOrWhiteSpace($AssetName)) { return $false }
    $cleanName = ($AssetName.Trim() -replace "^(?i)(cars|tracks)[\\/]", "").Trim("\", "/")
    if ([string]::IsNullOrWhiteSpace($cleanName) -or $cleanName -eq "-" -or $cleanName -match "\.\.|[\\/]") {
        return $false
    }

    $effectiveDest = if (-not [string]::IsNullOrWhiteSpace($DestOverride)) {
        $DestOverride.TrimEnd('\', '/')
    } elseif (-not [string]::IsNullOrWhiteSpace($DestRootOverride)) {
        $DestRootOverride.TrimEnd('\', '/')
    } else {
        "C:\AssettoCorsa"
    }
    $useDestOverride = -not [string]::IsNullOrWhiteSpace($DestOverride) -or -not [string]::IsNullOrWhiteSpace($DestRootOverride)
    $localRoot = Join-Path $effectiveDest "content\$Kind"
    $dstPath   = Join-Path $localRoot $cleanName
    $existing  = Get-Item -Path $dstPath -Force -ErrorAction SilentlyContinue
    if ($existing -and ($existing.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
        Write-DarkLog "[Asset-Sync] Entferne alten Symlink/Junction vor Installation: $dstPath" "INFO"
        cmd /c "rmdir `"$dstPath`"" 2>$null | Out-Null
        if (Test-Path $dstPath) { Remove-Item -Path $dstPath -Force -ErrorAction SilentlyContinue }
        $existing = $null
    }

    if ($ForceReinstall -and (Test-Path $dstPath)) {
        $resolvedDst = [System.IO.Path]::GetFullPath($dstPath)
        if ($resolvedDst -notmatch '(?i)(^\\\\host\.lan|Original_AC_|steamapps\\common\\assettocorsa|ac-sandbox\\shared)') {
            Write-DarkLog "[Asset-Sync] ForceReinstall: bereinige $resolvedDst vor Sync..." "INFO"
            Remove-Item -LiteralPath $resolvedDst -Recurse -Force -ErrorAction SilentlyContinue
            $existing = $null
        }
    }

    $needsRepair = $false
    if ($SkipIfPresent -and -not $ForceReinstall -and (Test-Path $dstPath)) {
        $hasModelKn5 = $false
        if ($Kind -eq "cars") {
            $hasModelKn5 = @(Get-ChildItem -Path $dstPath -Filter "*.kn5" -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "collider.kn5" -and $_.Length -gt 1024 } | Select-Object -First 1).Count -gt 0
        } else {
            $hasModelKn5 = @(Get-ChildItem -Path $dstPath -Recurse -Filter "*.kn5" -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 1024 } | Select-Object -First 1).Count -gt 0
        }
        if ($hasModelKn5) {
            Write-DarkLog "[Asset-Sync] $Kind/$cleanName bereits vollstaendig in Sandbox vorhanden (Skip)." "INFO"
            return $true
        }
        Write-DarkLog "[Asset-Sync] $Kind/$cleanName in Sandbox beschaedigt/unvollstaendig (Modell-.kn5 fehlt) -> erzwinge Reparatur-Sync vom Host!" "WARN"
        $needsRepair = $true
    }

    $candidates = [System.Collections.Generic.List[string]]::new()
    $candidates.Add("\\host.lan\Data\Original_AC_Content\$Kind\$cleanName")
    $candidates.Add("\\host.lan\Data\content\$Kind\$cleanName")
    if ($useDestOverride) {
        $candidates.Add("C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\$Kind\$cleanName")
        $candidates.Add("C:\ac-sandbox\shared\content\$Kind\$cleanName")
    }
    $srcPath = $null
    foreach ($cand in $candidates) {
        if (Test-Path $cand) { $srcPath = $cand; break }
    }
    if (-not $srcPath) {
        Write-DarkLog "[Asset-Sync] Quelle fuer $Kind/$cleanName weder unter Original_AC_Content noch shared\content gefunden." "WARN"
        return $false
    }

    if (-not (Test-Path $dstPath)) { New-Item -ItemType Directory -Path $dstPath -Force | Out-Null }
    Write-DarkLog "[Asset-Sync] Installiere $Kind/$cleanName direkt aus '$srcPath' nach '$dstPath'..." "INFO"
    $rcFlags = if ($ForceReinstall -or $needsRepair) { @("/E", "/IS", "/IT", "/MT:8", "/R:2", "/W:1", "/NP", "/NFL", "/NDL", "/NJH", "/NJS") } else { @("/E", "/XO", "/MT:8", "/R:2", "/W:1", "/NP", "/NFL", "/NDL", "/NJH", "/NJS") }
    & robocopy.exe $srcPath $dstPath @rcFlags | Out-Null
    if ($LASTEXITCODE -ge 8) {
        Write-DarkLog "[Asset-Sync] Robocopy-Fehler ($LASTEXITCODE) bei $Kind/$cleanName." "ERROR"
        return $false
    }
    $postKn5Ok = $false
    if ($Kind -eq "cars") {
        $postKn5Ok = @(Get-ChildItem -Path $dstPath -Filter "*.kn5" -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -ne "collider.kn5" -and $_.Length -gt 1024 } | Select-Object -First 1).Count -gt 0
    } else {
        $postKn5Ok = @(Get-ChildItem -Path $dstPath -Recurse -Filter "*.kn5" -File -ErrorAction SilentlyContinue | Where-Object { $_.Length -gt 1024 } | Select-Object -First 1).Count -gt 0
    }
    if (-not $postKn5Ok) {
        Write-DarkLog "[Asset-Sync] Verifikation fehlgeschlagen: keine gueltige Modell-.kn5 in '$dstPath' nach Sync!" "ERROR"
        return $false
    }
    Write-DarkLog "[Asset-Sync] $Kind/$cleanName erfolgreich in Sandbox installiert (.kn5 verifiziert, fuer CM & acs.exe verfuegbar)." "SUCCESS"
    return $true
}

function Ensure-SandboxCmReady {
    param([string]$AcRoot = "C:\AssettoCorsa")
    try {
        if (Test-Path $AcRoot) {
            $appIdFile = Join-Path $AcRoot "steam_appid.txt"
            $curId = if (Test-Path $appIdFile) { (Get-Content $appIdFile -Raw -ErrorAction SilentlyContinue).Trim() } else { "" }
            if ($curId -ne "244210") {
                Set-Content -Path $appIdFile -Value "244210" -Encoding ASCII -Force
                Write-DarkLog "[CM-Ready] steam_appid.txt (244210) in $AcRoot sichergestellt." "INFO"
            }
        }
        $cmAppDir = "$env:LOCALAPPDATA\AcTools Content Manager\Presets"
        foreach ($sub in @("Video Settings", "Custom Shaders Patch Presets")) {
            $d = Join-Path $cmAppDir $sub
            if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
        }
    } catch {
        Write-DarkLog "[CM-Ready] Hinweis bei CM-Vorbereitung: $($_.Exception.Message)" "WARN"
    }
}

function Copy-StageContentFolder {
    param(
        [string]$SrcDir,
        [string]$DstDir,
        [string]$Label,
        [switch]$CleanTarget
    )
    if ([string]::IsNullOrWhiteSpace($SrcDir) -or [string]::IsNullOrWhiteSpace($DstDir)) { return $false }
    if ($CleanTarget -and (Test-Path $DstDir)) {
        $resolvedDst = [System.IO.Path]::GetFullPath($DstDir)
        if ($resolvedDst -match '(?i)(^\\\\host\.lan|Original_AC_|steamapps\\common\\assettocorsa|ac-sandbox\\shared|^[A-Z]:\\?$)') {
            Write-DarkLog "[BLOCK] CleanTarget verweigert fuer geschuetzten Pfad: $resolvedDst" "ERROR"
            return $false
        }
        Write-DarkLog "[Mod-Install] ForceReinstall: bereinige Zielordner $resolvedDst vor Neuinstallation..." "INFO"
        Remove-Item -LiteralPath $resolvedDst -Recurse -Force -ErrorAction SilentlyContinue
    }
    if (-not (Test-Path $DstDir)) { New-Item -ItemType Directory -Path $DstDir -Force | Out-Null }
    $rcFlags = if ($CleanTarget) { @("/E", "/IS", "/IT", "/MT:8", "/R:2", "/W:1", "/NP", "/NFL", "/NDL", "/NJH", "/NJS") } else { @("/E", "/XO", "/MT:8", "/R:2", "/W:1", "/NP", "/NFL", "/NDL", "/NJH", "/NJS") }
    & robocopy.exe $SrcDir $DstDir @rcFlags | Out-Null
    if ($LASTEXITCODE -ge 8) {
        Write-DarkLog "[Mod-Install] Robocopy-Fehler ($LASTEXITCODE) bei '$Label': $SrcDir -> $DstDir" "ERROR"
        return $false
    }
    return $true
}

function Install-SandboxModContent {
    param(
        [string]$TargetArg = "",
        [string]$PromptArg = "",
        [string]$DestOverride = "",
        [switch]$ForceClean
    )

    $useCleanTarget = [bool]$ForceClean -or [bool]$ForceReinstall -or ($PromptArg -match "(?i)\b(reinstall|neuinstall|neu\s*install|sauber\s*install|defekt)\b")
    $useDestOverride = -not [string]::IsNullOrWhiteSpace($DestOverride)
    $acRoot = if ($useDestOverride) { $DestOverride.TrimEnd('\', '/') } else { "C:\AssettoCorsa" }
    $useCmQueue = $false
    $cleanTarget = if ($TargetArg) { $TargetArg.Trim() } else { "" }
    if ($cleanTarget -match "^(?i)cmqueue:(.*)$") {
        $useCmQueue = $true
        $cleanTarget = $Matches[1].Trim()
    }

    $queries = [System.Collections.Generic.List[string]]::new()
    if ($cleanTarget) {
        foreach ($part in ($cleanTarget -split "[,;]" | ForEach-Object { $_.Trim().Trim('"', "'") } | Where-Object { $_ })) {
            $queries.Add($part)
        }
    } elseif ($PromptArg) {
        $stopwords = @("install","installiere","installier","import","importiere","lade","kopiere","kopier","bereitstell","ueber","über","content","manager","contentmanager","cm","sandbox","container","gast","assetto","corsa","auto","autos","car","cars","fahrzeug","fahrzeuge","strecke","strecken","track","tracks","mod","mods","archiv","archive","downloads","download","ordner","datei","bitte","mal","aus","mit","von","vom","in","im","ins","der","die","das","den","dem","ein","eine","einen","und","oder","dann","starte","oeffne","öffne","pruefe","prüfe","fuer","für","dark","reinstall","neuinstall")
        $rawTokens = [regex]::Matches($PromptArg, "[A-Za-z0-9_.*\-/\\]{3,}") | ForEach-Object { $_.Value.Trim('"', "'", ".", ",", ";") }
        foreach ($tok in $rawTokens) {
            $low = $tok.ToLower()
            if ($stopwords -contains $low) { continue }
            $queries.Add($tok)
        }
    }

    if ($queries.Count -eq 0) {
        return [PSCustomObject]@{
            Ok = $false; InstalledCars = @(); InstalledTracks = @(); Sources = @(); Archives = @()
            Message = "Kein Fahrzeug-, Strecken- oder Archiv-Name fuer InstallModContent angegeben."
        }
    }

    $blockedPattern = "(?i)(fanatec|driver|treiber|bios|firmware|vcredist|nvidia|installer|\.exe$)"
    foreach ($q in $queries) {
        if ($q -match $blockedPattern) {
            $msg = "[BLOCK] Nicht-AC-Treiber/Software '$q' wird nicht als AC-Content installiert."
            Write-DarkLog $msg "ERROR"
            return [PSCustomObject]@{
                Ok = $false; InstalledCars = @(); InstalledTracks = @(); Sources = @(); Archives = @(); Message = $msg
            }
        }
    }

    $contentRoots = [System.Collections.Generic.List[string]]::new()
    foreach ($cr in @("\\host.lan\Data\Original_AC_Content", "\\host.lan\Data\content")) {
        if (Test-Path $cr) { $contentRoots.Add($cr) }
    }
    if ($useDestOverride) {
        foreach ($hr in @("C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\content", "C:\ac-sandbox\shared\content")) {
            if (Test-Path $hr) { $contentRoots.Add($hr) }
        }
    }

    $archiveRoots = [System.Collections.Generic.List[string]]::new()
    foreach ($ar in @("\\host.lan\Data\Original_AC_Downloads", "\\host.lan\Data\Original_AC_Downloads_Archiv")) {
        if (Test-Path $ar) { $archiveRoots.Add($ar) }
    }
    if ($useDestOverride) {
        foreach ($hr in @("C:\Users\Mike\Downloads", "D:\Archiv_SimRacer\Downloads")) {
            if (Test-Path $hr) { $archiveRoots.Add($hr) }
        }
    }

    $installedCars = [System.Collections.Generic.List[string]]::new()
    $installedTracks = [System.Collections.Generic.List[string]]::new()
    $sourcesUsed = [System.Collections.Generic.List[string]]::new()
    $archivesProcessed = [System.Collections.Generic.List[string]]::new()

    $preferArchive = ($PromptArg -match "(?i)\b(downloads?|archiv|zip|7z|rar)\b") -or ($cleanTarget -match "(?i)\.(zip|7z|rar)$")

    $remainingQueries = [System.Collections.Generic.List[string]]::new()
    foreach ($q in $queries) {
        $forceArchiveQ = ($q -match "(?i)\.(zip|7z|rar)$")
        $matchedFolder = $false
        if (-not $forceArchiveQ -and -not $useCmQueue) {
            $reqKind = ""
            $qName = $q
            if ($q -match "^(?i)(cars|tracks)[\\/](.+)$") {
                $reqKind = $Matches[1].ToLower()
                $qName = $Matches[2].Trim()
            }
            $hasWildcard = ($qName -match "[\*\?]")
            $kindsToSearch = if ($reqKind) { @($reqKind) } else { @("cars", "tracks") }
            foreach ($k in $kindsToSearch) {
                $foundDirs = [System.Collections.Generic.List[System.IO.DirectoryInfo]]::new()
                $seenDirNames = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)
                foreach ($cr in $contentRoots) {
                    $kDir = Join-Path $cr $k
                    if (-not (Test-Path $kDir)) { continue }
                    if (-not $hasWildcard) {
                        $exact = Join-Path $kDir $qName
                        if (Test-Path $exact -PathType Container) {
                            $exItem = Get-Item $exact
                            if ($seenDirNames.Add($exItem.Name)) { $foundDirs.Add($exItem) }
                            break
                        }
                    }
                    $likePat = if ($hasWildcard) { $qName } else { "*$qName*" }
                    $subHits = @(Get-ChildItem -Path $kDir -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $likePat })
                    if ($hasWildcard -and $subHits.Count -gt 0) {
                        foreach ($sh in ($subHits | Sort-Object Name | Select-Object -First 15)) {
                            if ($seenDirNames.Add($sh.Name)) { $foundDirs.Add($sh) }
                        }
                    } elseif ($subHits.Count -eq 1) {
                        if ($seenDirNames.Add($subHits[0].Name)) { $foundDirs.Add($subHits[0]) }
                        break
                    } elseif ($subHits.Count -gt 1 -and -not $preferArchive) {
                        $bestHit = ($subHits | Sort-Object { $_.Name.Length } | Select-Object -First 1)
                        if ($bestHit -and $seenDirNames.Add($bestHit.Name)) { $foundDirs.Add($bestHit) }
                        break
                    }
                }
                foreach ($fDir in $foundDirs) {
                    $dst = Join-Path "$acRoot\content\$k" $fDir.Name
                    if (Copy-StageContentFolder -SrcDir $fDir.FullName -DstDir $dst -Label "$k/$($fDir.Name)" -CleanTarget:$useCleanTarget) {
                        if ($k -eq "cars") { [void]$installedCars.Add($fDir.Name) } else { [void]$installedTracks.Add($fDir.Name) }
                        [void]$sourcesUsed.Add($fDir.FullName)
                        $matchedFolder = $true
                    }
                }
                if ($matchedFolder -and -not $hasWildcard) { break }
            }
        }
        if (-not $matchedFolder) { $remainingQueries.Add($q) }
    }

    # Tier 2: Mod-Archive (.zip, .7z, .rar) in Original_AC_Downloads* pruefen und sicher entpacken
    if ($remainingQueries.Count -gt 0) {
        $sevenZip = if (Test-Path "C:\Program Files\7-Zip\7z.exe") { "C:\Program Files\7-Zip\7z.exe" } else { $null }
        $tarExe = if (Test-Path "C:\Windows\System32\tar.exe") { "C:\Windows\System32\tar.exe" } else { $null }

        $matchedArchives = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
        $seenArchPaths = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

        foreach ($q in $remainingQueries) {
            $qNorm = ($q -replace "[\s_]+", "*")
            foreach ($ar in $archiveRoots) {
                $hits = @(Get-ChildItem -Path $ar -File -ErrorAction SilentlyContinue | Where-Object {
                    $_.Extension -match "(?i)^\.(zip|7z|rar)$" -and ($_.Name -like "*$q*" -or $_.Name -like "*$qNorm*")
                } | Sort-Object { $_.Name.Length }, LastWriteTime -Descending)
                if ($hits.Count -gt 0) {
                    foreach ($h in $hits | Select-Object -First 2) {
                        if ($seenArchPaths.Add($h.FullName)) { $matchedArchives.Add($h) }
                    }
                    break
                }
            }
        }

        foreach ($arch in $matchedArchives) {
            if ($arch.Name -match $blockedPattern) {
                Write-DarkLog "[BLOCK] Archiv '$($arch.Name)' blockiert (Treiber/System-Archiv)." "ERROR"
                continue
            }

            Write-DarkLog "[Mod-Install] Pruefe Archivinhalt: $($arch.FullName)..." "INFO"
            $entryList = @()
            if ($sevenZip) {
                $entryList = @(& $sevenZip l -ba $arch.FullName 2>&1 | ForEach-Object { [string]$_ })
            } elseif ($tarExe) {
                $entryList = @(& $tarExe -tf $arch.FullName 2>&1 | ForEach-Object { [string]$_ })
                if ($LASTEXITCODE -ne 0 -and $arch.Extension -ieq ".zip") {
                    try {
                        Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
                        $za = [System.IO.Compression.ZipFile]::OpenRead($arch.FullName)
                        $entryList = @($za.Entries | ForEach-Object { $_.FullName })
                        $za.Dispose()
                    } catch {}
                }
            } elseif ($arch.Extension -ieq ".zip") {
                try {
                    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
                    $za = [System.IO.Compression.ZipFile]::OpenRead($arch.FullName)
                    $entryList = @($za.Entries | ForEach-Object { $_.FullName })
                    $za.Dispose()
                } catch {}
            }

            $entryBlob = ($entryList -join "`n")
            if ($entryBlob -notmatch "(?i)(content[\\/](cars|tracks)[\\/]|ui_(car|track)\.json|data\.acd|\.kn5\b)") {
                Write-DarkLog "[BLOCK] Archiv '$($arch.Name)' enthaelt keine erkennbaren Assetto-Corsa-Daten (cars/tracks/.kn5/ui_car.json)." "WARN"
                continue
            }

            if ($useCmQueue -and -not $useDestOverride -and (Test-Path "C:\AssettoCorsa\Content Manager.exe")) {
                Ensure-SandboxCmReady -AcRoot $acRoot
                $cmExe = "C:\AssettoCorsa\Content Manager.exe"
                $actQ = New-ScheduledTaskAction -Execute $cmExe -Argument "`"$($arch.FullName)`"" -WorkingDirectory $acRoot
                $prinQ = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
                Register-ScheduledTask -TaskName "RunCM_InstallQueue" -Action $actQ -Principal $prinQ -Force | Out-Null
                Start-ScheduledTask -TaskName "RunCM_InstallQueue"
                Start-Sleep -Seconds 2
                Write-DarkLog "[Mod-Install] Archiv '$($arch.Name)' zusaetzlich an Content Manager GUI uebergeben." "INFO"
            }

            $stageDir = Join-Path $env:TEMP ("dark_mod_" + [guid]::NewGuid().ToString("N").Substring(0, 8))
            try {
                New-Item -ItemType Directory -Path $stageDir -Force | Out-Null
                $extractOk = $false
                if ($sevenZip) {
                    & $sevenZip x -y "-o$stageDir" $arch.FullName | Out-Null
                    if ($LASTEXITCODE -eq 0) { $extractOk = $true }
                }
                if (-not $extractOk -and $tarExe) {
                    & $tarExe -xf $arch.FullName -C $stageDir 2>&1 | Out-Null
                    if ($LASTEXITCODE -eq 0) { $extractOk = $true }
                }
                if (-not $extractOk -and $arch.Extension -ieq ".zip") {
                    Add-Type -AssemblyName System.IO.Compression.FileSystem -ErrorAction Stop
                    [System.IO.Compression.ZipFile]::ExtractToDirectory($arch.FullName, $stageDir)
                    $extractOk = $true
                }
                if (-not $extractOk) {
                    Write-DarkLog "[Mod-Install] Entpacken von '$($arch.Name)' fehlgeschlagen." "ERROR"
                    continue
                }

                $foundInside = $false
                # Case A: Struktur enthaelt explizit content\cars oder content\tracks (auf Root oder 1 Ordner darunter)
                $contentBaseCandidates = @($stageDir) + @(Get-ChildItem -Path $stageDir -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty FullName)
                foreach ($cb in $contentBaseCandidates) {
                    $cPath = Join-Path $cb "content"
                    if (Test-Path $cPath -PathType Container) {
                        foreach ($kind in @("cars", "tracks")) {
                            $kSrc = Join-Path $cPath $kind
                            if (Test-Path $kSrc -PathType Container) {
                                foreach ($itemDir in (Get-ChildItem -Path $kSrc -Directory -ErrorAction SilentlyContinue)) {
                                    $dst = Join-Path "$acRoot\content\$kind" $itemDir.Name
                                    if (Copy-StageContentFolder -SrcDir $itemDir.FullName -DstDir $dst -Label "$kind/$($itemDir.Name)" -CleanTarget:$useCleanTarget) {
                                        if ($kind -eq "cars") { [void]$installedCars.Add($itemDir.Name) } else { [void]$installedTracks.Add($itemDir.Name) }
                                        $foundInside = $true
                                    }
                                }
                            }
                        }
                        foreach ($extraKind in @("driver", "fonts", "gui", "sfx", "texture", "weather")) {
                            $eSrc = Join-Path $cPath $extraKind
                            if (Test-Path $eSrc -PathType Container) {
                                [void](Copy-StageContentFolder -SrcDir $eSrc -DstDir (Join-Path "$acRoot\content" $extraKind) -Label $extraKind)
                            }
                        }
                    }
                    $extSrc = Join-Path $cb "extension"
                    if (Test-Path $extSrc -PathType Container) {
                        [void](Copy-StageContentFolder -SrcDir $extSrc -DstDir (Join-Path $acRoot "extension") -Label "extension")
                    }
                }

                # Case B/C: Direktes Auto- oder Strecken-Verzeichnis (Tiefe 1-2) ohne uebergeordnetes content\
                if (-not $foundInside) {
                    $candDirs = @(Get-ChildItem -Path $stageDir -Directory -ErrorAction SilentlyContinue)
                    $depth2Dirs = @()
                    foreach ($d1 in $candDirs) {
                        $depth2Dirs += $d1
                        $depth2Dirs += @(Get-ChildItem -Path $d1.FullName -Directory -ErrorAction SilentlyContinue)
                    }
                    foreach ($d in $depth2Dirs) {
                        if ($d.Name -match "^(?i)(content|extension|apps|system)$") { continue }
                        $isCar = (Test-Path (Join-Path $d.FullName "ui\ui_car.json")) -or (Test-Path (Join-Path $d.FullName "data.acd")) -or (Test-Path (Join-Path $d.FullName "data\car.ini"))
                        $hasTrackUi = (Test-Path (Join-Path $d.FullName "ui\ui_track.json")) -or (@(Get-ChildItem -Path (Join-Path $d.FullName "ui") -Filter "ui_track.json" -Recurse -ErrorAction SilentlyContinue).Count -gt 0)
                        $hasKn5 = (@(Get-ChildItem -Path $d.FullName -Filter "*.kn5" -File -ErrorAction SilentlyContinue).Count -gt 0)
                        if ($isCar) {
                            $dst = Join-Path "$acRoot\content\cars" $d.Name
                            if (Copy-StageContentFolder -SrcDir $d.FullName -DstDir $dst -Label "cars/$($d.Name)" -CleanTarget:$useCleanTarget) {
                                [void]$installedCars.Add($d.Name)
                                $foundInside = $true
                            }
                        } elseif ($hasTrackUi -or ($hasKn5 -and (Test-Path (Join-Path $d.FullName "models.ini")) -or $hasKn5 -and -not (Test-Path (Join-Path $d.FullName "collider.kn5")))) {
                            $dst = Join-Path "$acRoot\content\tracks" $d.Name
                            if (Copy-StageContentFolder -SrcDir $d.FullName -DstDir $dst -Label "tracks/$($d.Name)" -CleanTarget:$useCleanTarget) {
                                [void]$installedTracks.Add($d.Name)
                                $foundInside = $true
                            }
                        }
                    }
                }

                if ($foundInside) {
                    [void]$sourcesUsed.Add($arch.FullName)
                    [void]$archivesProcessed.Add($arch.Name)
                    Write-DarkLog "[Mod-Install] Archiv '$($arch.Name)' erfolgreich nach $acRoot\content installiert." "SUCCESS"
                }
            } finally {
                if (Test-Path $stageDir) { Remove-Item -Path $stageDir -Recurse -Force -ErrorAction SilentlyContinue }
            }
        }
    }

    $uniqCars = @($installedCars | Select-Object -Unique)
    $uniqTracks = @($installedTracks | Select-Object -Unique)
    $cmActive = $false

    if (($uniqCars.Count + $uniqTracks.Count) -gt 0 -and -not $useDestOverride) {
        Ensure-SandboxCmReady -AcRoot $acRoot
        $cmPath = Join-Path $acRoot "Content Manager.exe"
        $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
        if (-not $cmProc -and (Test-Path $cmPath)) {
            $actCm = New-ScheduledTaskAction -Execute $cmPath -WorkingDirectory $acRoot
            $prinCm = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
            Register-ScheduledTask -TaskName "RunCM_GUI" -Action $actCm -Principal $prinCm -Force | Out-Null
            Start-ScheduledTask -TaskName "RunCM_GUI"
            Start-Sleep -Seconds 2
            $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
        }
        if ($cmProc) {
            $cmActive = $true
            [void](Bring-ProcessWindowToForeground -ProcessNames @("Content Manager"))
        }
    }

    $ok = ($uniqCars.Count + $uniqTracks.Count) -gt 0
    $summaryMsg = if ($ok) {
        "Content installiert nach '$acRoot': Autos=$($uniqCars -join ', ') | Strecken=$($uniqTracks -join ', ') | Quellen=$($sourcesUsed -join '; ') | CM_Aktiv=$cmActive"
    } else {
        "Kein passendes AC-Asset oder Mod-Archiv gefunden/installiert fuer: $($queries -join ', ')"
    }
    return [PSCustomObject]@{
        Ok              = $ok
        InstalledCars   = $uniqCars
        InstalledTracks = $uniqTracks
        Sources         = @($sourcesUsed | Select-Object -Unique)
        Archives        = @($archivesProcessed | Select-Object -Unique)
        CmActive        = $cmActive
        Message         = $summaryMsg
    }
}

function Resolve-DarkSessionDecision {
    param(
        [string]$PromptText = "",
        [string]$ExplicitTarget = ""
    )

    $t = if ($ExplicitTarget) { $ExplicitTarget.Trim() } else { "" }
    $p = if ($PromptText) { $PromptText.Trim() } else { "" }

    # 1. Expliziter Datei- oder Modus-Target hat Vorrang (ausser "auto" oder Agent-Name "dark")
    if ($t -and $t -notmatch "^(?i)(auto|dark)$") {
        if ($t -match "(?i)\.acreplay$" -or $t -match "(?i)replay" -or $t -match "(?i)(nordschleife|bayer|silverstone|rb21)") {
            $rFile = if ($t -match "(?i)\.acreplay$") { $t } else { "" }
            return [PSCustomObject]@{
                Mode       = "replay"
                ReplayFile = $rFile
                Reason     = "Explizites Target '$t' fordert Replay-Session."
            }
        }
        if ($t -match "^(?i)(practice|drive|stint|race|test)$") {
            return [PSCustomObject]@{
                Mode       = "practice"
                ReplayFile = ""
                Reason     = "Explizites Target '$t' fordert Fahr-Session (Practice)."
            }
        }
    }

    # 2. Aufgaben-/Prompt-basierte Entscheidung durch @dark
    if ($p -match "([^\s""']+\.acreplay)") {
        return [PSCustomObject]@{
            Mode       = "replay"
            ReplayFile = $Matches[1]
            Reason     = "Konkrete .acreplay-Datei '$($Matches[1])' in Aufgabe erkannt."
        }
    }

    if ($p -match "(?i)\b(replays?|wiedergabe\w*|playback|video|mp4|schnitt|render|highlight|szene|kamera|camera|analyse.*runde|lap.*review|clip)\b") {
        return [PSCustomObject]@{
            Mode       = "replay"
            ReplayFile = ""
            Reason     = "Aufgabe erfordert Replay-Analyse / Medienwiedergabe."
        }
    }

    if ($p -match "(?i)\b(practice|training|fahren|fahrt|stint|setup.?test|testfahrt|hotlap|trackday|rennstart|start\s*race|launch|session|sim.?start|losfahren)\b") {
        return [PSCustomObject]@{
            Mode       = "practice"
            ReplayFile = ""
            Reason     = "Aufgabe erfordert aktive Fahr-/Setup-Test-Session (Practice)."
        }
    }

    # 3. Fallback bei LaunchSession ohne Replay-Hinweis -> Practice (aktives Fahren)
    return [PSCustomObject]@{
        Mode       = "practice"
        ReplayFile = ""
        Reason     = "Standard-Entscheidung ohne Replay-Bezug: Practice-Session (aktives Fahren)."
    }
}

Write-DarkLog "Action '$Action' gestartet..."

switch ($Action) {
    "Status" {
        $cDrive = Get-PSDrive -Name C -ErrorAction SilentlyContinue
        $mem = Get-CimInstance Win32_OperatingSystem -ErrorAction SilentlyContinue
        $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
        $acsProc = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue

        $dwriteDll = "C:\AssettoCorsa\dwrite.dll"
        $cspPresent = Test-Path $dwriteDll
        $cspVer = if ($cspPresent) { (Get-Item $dwriteDll).VersionInfo.ProductVersion } else { "" }
        $extGeneral = "$env:USERPROFILE\Documents\Assetto Corsa\cfg\extension\general.ini"
        $cspEnabled = $cspPresent
        if (Test-Path $extGeneral) {
            $extTxt = Get-Content $extGeneral -Raw -ErrorAction SilentlyContinue
            if ($extTxt -match "(?m)^ENABLED=0") { $cspEnabled = $false }
        }

        $raceIni = "$env:USERPROFILE\Documents\Assetto Corsa\cfg\race.ini"
        $curCar = ""
        $curTrack = ""
        $curConfig = ""
        if (Test-Path $raceIni) {
            foreach ($line in (Get-Content $raceIni -ErrorAction SilentlyContinue)) {
                if (-not $curCar -and $line -match "^\s*MODEL=([^-\s].*)") { $curCar = $Matches[1].Trim() }
                if (-not $curTrack -and $line -match "^\s*TRACK=(.*)") { $curTrack = $Matches[1].Trim() }
                if (-not $curConfig -and $line -match "^\s*CONFIG_TRACK=(.*)") { $curConfig = $Matches[1].Trim() }
            }
        }

        $darkLlmCfg = Get-DarkLlmSwitchConfig
        $darkPolGpuAllowed = $darkLlmCfg.gpu_background_allowed
        $darkCyborgAllowed = $darkLlmCfg.sarah_cyborg_gpu_allowed
        $candUrls = [System.Collections.Generic.List[string]]::new()
        if ($darkCyborgAllowed) {
            $candUrls.Add("http://192.168.178.172:11434")
            $candUrls.Add("http://192.168.178.145:11434")
        }
        if ($darkPolGpuAllowed) {
            $candUrls.Add("http://192.168.178.68:11434")
        }
        $ollamaHostUrl = if ($candUrls.Count -gt 0) { $candUrls[0] } else { "http://192.168.178.172:11434" }
        $ollamaReachable = $false
        $ollamaModels = @()
        foreach ($candUrl in $candUrls) {
            try {
                $oResp = Invoke-RestMethod -Uri "$candUrl/api/tags" -TimeoutSec 2 -ErrorAction Stop
                if ($oResp) {
                    $ollamaReachable = $true
                    $ollamaHostUrl = $candUrl
                    if ($oResp.models) { $ollamaModels = @($oResp.models | ForEach-Object { [string]$_.name }) }
                    break
                }
            } catch {}
        }

        $primingProfile = "\\host.lan\Data\memories\sandbox\priming_profile.md"
        $optCoreFile = "\\host.lan\Data\memories\shared\rig_dark_optimization_core.json"
        $optCoreHash = ""
        if (Test-Path $optCoreFile) {
            try { $optCoreHash = (Get-FileHash -Path $optCoreFile -Algorithm SHA256).Hash } catch {}
        }

        $guestCarsCount = @(Get-ChildItem "C:\AssettoCorsa\content\cars" -Directory -ErrorAction SilentlyContinue).Count
        $guestTracksCount = @(Get-ChildItem "C:\AssettoCorsa\content\tracks" -Directory -ErrorAction SilentlyContinue).Count
        $guestSetupsCount = @(Get-ChildItem "$env:USERPROFILE\Documents\Assetto Corsa\setups" -Filter "*.ini" -Recurse -File -ErrorAction SilentlyContinue).Count

        $status = [ordered]@{
            timestamp         = $Timestamp
            agent             = $AgentName
            role              = "In-Container Specialist (Guest Execution)"
            hostname          = $env:COMPUTERNAME
            user              = $env:USERNAME
            os                = [System.Environment]::OSVersion.VersionString
            disk_c_free_gb    = [math]::Round($cDrive.Free / 1GB, 2)
            disk_c_total_gb   = [math]::Round(($cDrive.Used + $cDrive.Free) / 1GB, 2)
            free_ram_mb       = if ($mem) { [math]::Round($mem.FreePhysicalMemory / 1024, 0) } else { 0 }
            cm_running        = ($null -ne $cmProc)
            acs_running       = ($null -ne $acsProc)
            csp_dll_present   = $cspPresent
            csp_version       = $cspVer
            csp_enabled       = $cspEnabled
            current_car       = $curCar
            current_track     = $curTrack
            current_config    = $curConfig
            guest_cars_count  = $guestCarsCount
            guest_tracks_count = $guestTracksCount
            guest_setups_count = $guestSetupsCount
            ollama_offline_ready         = $ollamaReachable
            ollama_endpoint              = $ollamaHostUrl
            ollama_models                = $ollamaModels
            llm_backend                  = $darkLlmCfg.mode
            llm_gemini_model             = $darkLlmCfg.gemini_model
            priming                      = [ordered]@{
                profile_present     = (Test-Path $primingProfile)
                profile_path        = $primingProfile
                core_parity_present = (Test-Path $optCoreFile)
                core_parity_sha256  = $optCoreHash
            }
            host_lan_data_ok             = (Test-Path "\\host.lan\Data")
            d_steamlibrary_available     = (Test-Path "\\host.lan\Data\D_SteamLibrary")
            d_backups_available          = (Test-Path "\\host.lan\Data\D_Backups")
            ac_installed_path            = "C:\AssettoCorsa"
            ac_documents_path            = "$env:USERPROFILE\Documents\Assetto Corsa"
            original_content_source_path = "\\host.lan\Data\Original_AC_Content"
            original_content_read_only   = $true
            original_content_available   = (Test-Path "\\host.lan\Data\Original_AC_Content")
            original_cars_path           = "\\host.lan\Data\Original_AC_Content\cars"
            original_tracks_path         = "\\host.lan\Data\Original_AC_Content\tracks"
            original_settings_path       = "\\host.lan\Data\Original_AC_Settings"
            original_settings_read_only = $true
            original_replays_path        = "\\host.lan\Data\Original_AC_Replays"
            original_replays_temp_path   = "\\host.lan\Data\Original_AC_Replays\temp"
            original_replays_archiv_path = "\\host.lan\Data\Original_AC_Replays_Archiv"
            original_replays_read_only   = $true
            original_screenshots_path    = "\\host.lan\Data\Original_AC_Screens"
            original_screenshots_read_only = $true
            original_cm_install_archives = "\\host.lan\Data\Original_AC_Downloads"
            original_cm_install_archives_archiv = "\\host.lan\Data\Original_AC_Downloads_Archiv"
            original_media_workflow     = "Simulation: auto-install missing car/track directly from Original_AC_Content (:ro) or via InstallModContent/CM from Original_AC_Downloads*; media analysis reads Original_AC_Replays (inkl. temp\) and Original_AC_Screens."
        }

        $outFile = "\\host.lan\Data\agents\dark\dark-status.json"
        $status | ConvertTo-Json -Depth 4 | Set-Content -Path $outFile -Encoding UTF8
        Write-DarkLog "Statusbericht gespeichert unter $outFile" "SUCCESS"
        $status | Format-List
    }

    "RunScript" {
        if (-not $Command) {
            Write-DarkLog "Kein Befehl übergeben!" "ERROR"
            exit 1
        }
        $blockedPattern = '(?i)(\.agent\.md|AGENTS\.md|approval_policy\.json|pitwall_control_policy\.json|wheel_write_release\.json|settings\.json|mcp\.json|code-workspace|Format-Volume|Stop-Computer|Restart-Computer|Remove-Item\s+.*\\\\host\.lan\\Data\\Original_|Native_AC_cfg|Original_AC_Settings|controls\.ini|ff_post_process\.ini|ffb_tweaks\.ini|assetto_corsa\.ini|fanatec|fanalab|\.lut|rig_wheel_safety_guard)'
        if ($Command -match $blockedPattern) {
            Write-DarkLog "[SECURITY WHITELIST BLOCK] Befehl verletzt Change-Freeze oder Read-Only-Schutz: $Command" "ERROR"
            exit 2
        }
        Write-DarkLog "Führe geprüften Befehl im Gast aus: $Command"
        try {
            $result = Invoke-Expression $Command 2>&1
            Write-Host $result
            Write-DarkLog "Befehl erfolgreich beendet." "SUCCESS"
        } catch {
            Write-DarkLog "Fehler bei Befehlsausführung: $_" "ERROR"
            exit 2
        }
    }

    "ValidateSetups" {
        $setupRoot = "$env:USERPROFILE\Documents\Assetto Corsa\setups"
        if (-not (Test-Path $setupRoot)) {
            Write-DarkLog "Setups-Ordner nicht gefunden: $setupRoot" "WARN"
            exit 1
        }
        $iniFiles = Get-ChildItem -Path $setupRoot -Filter "*.ini" -Recurse -File
        Write-DarkLog "Prüfe $($iniFiles.Count) Setup-.ini-Dateien..."
        $invalidCount = 0
        foreach ($file in $iniFiles) {
            $lines = Get-Content $file.FullName -ErrorAction SilentlyContinue
            $hasSection = $false
            foreach ($line in $lines) {
                if ($line -match "^\s*\[.+\]\s*$") { $hasSection = $true; break }
            }
            if (-not $hasSection) {
                Write-DarkLog "Ungültige Setup-Datei (keine [SEKTION] gefunden): $($file.FullName)" "WARN"
                $invalidCount++
            }
        }
        if ($invalidCount -eq 0) {
            Write-DarkLog "Alle $($iniFiles.Count) Setup-Dateien syntaktisch valide!" "SUCCESS"
        } else {
            Write-DarkLog "$invalidCount ungültige Setup-Dateien gefunden." "ERROR"
            exit 1
        }
    }

    "TestApp" {
        $appsRoot = "C:\AssettoCorsa\apps\python"
        if (-not (Test-Path $appsRoot)) {
            Write-DarkLog "Apps-Ordner nicht gefunden: $appsRoot" "WARN"
            exit 1
        }
        $apps = if ($Target) {
            @(Get-Item (Join-Path $appsRoot $Target) -ErrorAction SilentlyContinue)
        } else {
            @(Get-ChildItem -Path $appsRoot -Directory -ErrorAction SilentlyContinue)
        }
        if (-not $apps -or $apps.Count -eq 0) {
            Write-DarkLog "Keine passende Python-App gefunden (Target: '$Target')." "ERROR"
            exit 1
        }
        $pyExe = Get-Command python.exe -ErrorAction SilentlyContinue
        $appErrors = 0
        foreach ($app in $apps) {
            $pyFiles = @(Get-ChildItem -Path $app.FullName -Filter "*.py" -File -ErrorAction SilentlyContinue)
            if ($pyFiles.Count -eq 0) {
                Write-DarkLog "App '$($app.Name)' enthält keine Python-Skripte." "WARN"
                $appErrors++
                continue
            }
            Write-DarkLog "App '$($app.Name)' enthält $($pyFiles.Count) Python-Skripte."
            if ($pyExe) {
                foreach ($pf in $pyFiles) {
                    & $pyExe.Source -m py_compile $pf.FullName 2>&1 | Out-Null
                    if ($LASTEXITCODE -ne 0) {
                        Write-DarkLog "Syntaxfehler in '$($pf.FullName)'." "ERROR"
                        $appErrors++
                    }
                }
            }
        }
        if ($appErrors -gt 0) { exit 1 }
    }

    "LaunchCM" {
        Ensure-SandboxCmReady -AcRoot "C:\AssettoCorsa"
        $cmPath = "C:\AssettoCorsa\Content Manager.exe"
        if (Test-Path $cmPath) {
            $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
            if (-not $cmProc) {
                $act = New-ScheduledTaskAction -Execute $cmPath -WorkingDirectory "C:\AssettoCorsa"
                $prin = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
                Register-ScheduledTask -TaskName "RunCM_GUI" -Action $act -Principal $prin -Force | Out-Null
                Start-ScheduledTask -TaskName "RunCM_GUI"
                Start-Sleep -Seconds 2
                $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
            }
            if ($cmProc) {
                [void](Bring-ProcessWindowToForeground -ProcessNames @("Content Manager"))
                Write-DarkLog "Content Manager im Gast (Session 1 / Display :8006) aktiv (PID: $($cmProc.Id -join ', '))." "SUCCESS"
            } else {
                Start-Process -FilePath $cmPath -WorkingDirectory "C:\AssettoCorsa" -ErrorAction SilentlyContinue
                Start-Sleep -Seconds 2
                $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
                if ($cmProc) {
                    [void](Bring-ProcessWindowToForeground -ProcessNames @("Content Manager"))
                    Write-DarkLog "Content Manager Start ausgefuehrt (PID: $($cmProc.Id -join ', '))." "SUCCESS"
                } else {
                    Write-DarkLog "Content Manager Prozess konnte nicht gestartet werden!" "ERROR"
                    exit 1
                }
            }
        } else {
            Write-DarkLog "Content Manager nicht gefunden unter $cmPath" "ERROR"
            exit 1
        }
    }

    "StopCM" {
        for ($cmTry = 0; $cmTry -lt 6; $cmTry++) {
            $cmProcs = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
            if (-not $cmProcs) { break }
            if ($cmTry -eq 0) {
                try { $cmProcs | ForEach-Object { [void]$_.CloseMainWindow() } } catch {}
            } else {
                Stop-Process -Name "Content Manager" -Force -ErrorAction SilentlyContinue
            }
            Start-Sleep -Milliseconds 500
        }
        $cmLeft = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
        if ($cmLeft) {
            Write-DarkLog "Content Manager läuft noch (PID: $($cmLeft.Id -join ', '))." "ERROR"
            exit 1
        }
        Write-DarkLog "Content Manager im Gast beendet." "SUCCESS"
    }

    "CleanTemp" {
        Write-DarkLog "Bereinige temporäre Dateien im Gast..."
        Remove-Item "$env:TEMP\*" -Recurse -Force -ErrorAction SilentlyContinue
        Write-DarkLog "Gast-Temp-Dateien bereinigt." "SUCCESS"
    }

    "ListPresets" {
        $presetDir = "\\host.lan\Data\presets_managed"
        if (-not (Test-Path $presetDir)) {
            Write-DarkLog "Presets-Ordner nicht gefunden: $presetDir" "WARN"
            exit 1
        }
        $profiles = Get-ChildItem -Path $presetDir -Directory
        Write-DarkLog "Verfügbare Managed Presets ($($profiles.Count)): $($profiles.Name -join ', ')" "SUCCESS"
        $profiles | Select-Object Name, FullName | Format-Table
    }

    "MeasureFps" {
        $sampSec = 4
        if ($Target -match "^\d+$") { $sampSec = [Math]::Max(2, [Math]::Min(15, [int]$Target)) }
        $mRes = Measure-SandboxReplayFps -SampleSeconds $sampSec
        Write-DarkLog "MeasureFps ($sampSec s): $($mRes.Output)" $(if ($mRes.Ok) { "SUCCESS" } else { "WARN" })
        Write-Host "[Dark Agent @ Sandbox In-Container]`nLive-Telemetrie / FPS-Messung ($sampSec s): $($mRes.Output)"
        if (-not $mRes.Ok) { exit 1 }
    }

    "SyncOverlays" {
        $uiSc = if ($Target -match "^[0-9]+([.,][0-9]+)?$") { $Target.Replace(",", ".") } else { "1" }
        $ovRes = Sync-SandboxOverlayFromHost -UiScale $uiSc
        $msg = "Host-Overlay-Abgleich abgeschlossen | HostVerfuegbar=$($ovRes.HostAvailable) | Dateien=$($ovRes.SyncedCount) | Diffs=$($ovRes.DiffSummary) | gui.UI_SCALE=$($ovRes.GuiScale)"
        Write-DarkLog $msg "SUCCESS"
        Write-Host "[Dark Agent @ Sandbox In-Container]`n$msg"
    }

    "ApplyPreset" {
        if (-not $Target) {
            Write-DarkLog "Kein Profil übergeben! Erlaubt: 'step0'..'step3', 'sandbox_stream', 'desktop_4k' oder 'vr_focusvision'" "ERROR"
            exit 1
        }
        $tNorm = $Target.Trim().ToLowerInvariant()
        if ($tNorm -match "^(sandbox_stream|sandbox_ultra_low|sandbox_step\d|step\s*[0-3]|stufe\s*[0-3]|low|medium|high|balanced)$") {
            $tierKey = Resolve-SandboxGraphicsTier -Hint $Target
            $gfxSummary = Optimize-SandboxVideoAndCsp -Tier $tierKey
            $acsRunning = [bool](Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue)
            $restartNote = if ($acsRunning) { " | Hinweis: video.ini/CSP-BASIC greifen erst nach acs.exe-Neustart (LaunchSession)." } else { "" }
            Write-DarkLog "Preset '$Target' ($tierKey) im Gast angewendet: $gfxSummary$restartNote" "SUCCESS"
            Write-Host "[Dark Agent @ Sandbox In-Container]`nPreset '$Target' ($tierKey) aktiv: $gfxSummary$restartNote"
            break
        }
        $presetPath = "\\host.lan\Data\presets_managed\$Target"
        if (-not (Test-Path $presetPath)) {
            Write-DarkLog "Profil '$Target' existiert nicht unter $presetPath!" "ERROR"
            exit 1
        }
        Write-DarkLog "Wende Profil '$Target' im Gast an..."
        $cmAppDir = "$env:LOCALAPPDATA\AcTools Content Manager"
        $docAC = "$env:USERPROFILE\Documents\Assetto Corsa\cfg"
        
        # Video cmpreset nach CM Presets kopieren
        $targetVideoDir = "$cmAppDir\Presets\Video Settings"
        if (-not (Test-Path $targetVideoDir)) { New-Item -ItemType Directory -Path $targetVideoDir -Force | Out-Null }
        if (Test-Path "$presetPath\Video.cmpreset") {
            Copy-Item "$presetPath\Video.cmpreset" "$targetVideoDir\ActiveProfile_$Target.cmpreset" -Force
            Write-DarkLog "Video.cmpreset nach '$targetVideoDir\ActiveProfile_$Target.cmpreset' kopiert." "SUCCESS"
        }

        # CSP Shader Preset nach CM kopieren
        $targetCspDir = "$cmAppDir\Presets\Custom Shaders Patch Presets"
        if (-not (Test-Path $targetCspDir)) { New-Item -ItemType Directory -Path $targetCspDir -Force | Out-Null }
        if (Test-Path "$presetPath\CSP_CustomShadersPatch.ini") {
            Copy-Item "$presetPath\CSP_CustomShadersPatch.ini" "$targetCspDir\ActiveProfile_$Target.ini" -Force
            Write-DarkLog "CSP-Shader-Preset nach '$targetCspDir\ActiveProfile_$Target.ini' kopiert." "SUCCESS"
        }

        # Falls video.ini direkt in AC Cfg geschrieben werden soll
        $videoIni = "$docAC\video.ini"
        if ($Target -eq "vr_focusvision") {
            Set-IniSectionKey -Path $videoIni -Section "CAMERA" -Key "MODE" -Value "OPENVR"
            Write-DarkLog "video.ini auf CAMERA/MODE=OPENVR (VR-Headset) angepasst." "SUCCESS"
        } elseif ($Target -eq "desktop_4k") {
            Set-IniSectionKey -Path $videoIni -Section "CAMERA" -Key "MODE" -Value "DEFAULT"
            Write-DarkLog "video.ini auf CAMERA/MODE=DEFAULT (Desktop/Monitor) angepasst." "SUCCESS"
        }
        Write-DarkLog "Profil '$Target' erfolgreich angewendet!" "SUCCESS"
    }

    "SetSession" {
        $raceIni = "$env:USERPROFILE\Documents\Assetto Corsa\cfg\race.ini"
        if (-not (Test-Path $raceIni)) {
            Write-DarkLog "race.ini nicht gefunden unter $raceIni" "ERROR"
            exit 1
        }
        $carVal = ""
        $trackVal = ""
        $cfgVal = ""
        foreach ($part in ($Target -split ";")) {
            if ($part -match "^car=(.*)$") { $carVal = $Matches[1].Trim() }
            elseif ($part -match "^track=(.*)$") { $trackVal = $Matches[1].Trim() }
            elseif ($part -match "^config=(.*)$") { $cfgVal = $Matches[1].Trim() }
        }
        $lines = Get-Content $raceIni
        $carReplaced = $false
        $updated = $lines | ForEach-Object {
            if ($carVal -and -not $carReplaced -and $_ -match "^\s*MODEL=[^-\s]") {
                $carReplaced = $true
                "MODEL=$carVal"
            } elseif ($trackVal -and $_ -match "^\s*TRACK=") {
                "TRACK=$trackVal"
            } elseif (($cfgVal -ne "" -or $trackVal -ne "") -and $_ -match "^\s*CONFIG_TRACK=") {
                "CONFIG_TRACK=$cfgVal"
            } else {
                $_
            }
        }
        $updated | Set-Content -Path $raceIni -Encoding ASCII
        Write-DarkLog "Sandbox race.ini aktualisiert -> Car: '$carVal' | Track: '$trackVal' | Config: '$cfgVal'" "SUCCESS"
        if ($carVal)   { [void](Ensure-SandboxAssetFromHostRo -Kind "cars"   -AssetName $carVal   -SkipIfPresent) }
        if ($trackVal) { [void](Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName $trackVal -SkipIfPresent) }
    }

    "LaunchSession" {
        $acsPath = if (Test-Path "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\acs.exe") {
            "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\acs.exe"
        } else {
            "C:\AssettoCorsa\acs.exe"
        }
        if (-not (Test-Path $acsPath)) {
            Write-DarkLog "acs.exe nicht gefunden unter $acsPath" "ERROR"
            exit 1
        }
        $acsWorkDir = Split-Path $acsPath -Parent
        $cfgDir = "$env:USERPROFILE\Documents\Assetto Corsa\cfg"
        $videoIni = "$cfgDir\video.ini"
        $raceIni = "$cfgDir\race.ini"

        # Vorherige laufende acs.exe sauber beenden, damit neue race.ini / Replay / Grafik-Settings sofort greifen
        $oldAcs = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue
        if ($oldAcs) {
            Write-DarkLog "Beende vorherige acs.exe Session (PID: $($oldAcs.Id -join ', ')) vor Neustart..." "INFO"
            Stop-Process -Name "acs", "acs_x86" -Force -ErrorAction SilentlyContinue
            Start-Sleep -Milliseconds 700
        }

        # Aufgaben-getriebene Entscheidung durch @dark: Practice vs. Replay
        $decision = Resolve-DarkSessionDecision -PromptText $Prompt -ExplicitTarget $Target
        Write-DarkLog "[DECISION] Modus='$($decision.Mode)' | Grund: $($decision.Reason)" "SUCCESS"

        $handoffObj = $null
        if ($HandoffJson) {
            try { $handoffObj = $HandoffJson | ConvertFrom-Json } catch {}
        }

        # 0a. Steam Client sicherstellen (wichtig fuer SteamStarter & Steam-AppID)
        $steamExe = "C:\Program Files (x86)\Steam\steam.exe"
        if (-not (Get-Process -Name "steam" -ErrorAction SilentlyContinue) -and (Test-Path $steamExe)) {
            Write-DarkLog "Steam Client ist nicht aktiv - starte Steam im Hintergrund..."
            $actSteam = New-ScheduledTaskAction -Execute $steamExe -Argument "-nochatui -nofriendsui -silent" -WorkingDirectory "C:\Program Files (x86)\Steam"
            $prinSteam = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
            Register-ScheduledTask -TaskName "Sandbox_Steam" -Action $actSteam -Principal $prinSteam -Force | Out-Null
            Start-ScheduledTask -TaskName "Sandbox_Steam"
            Start-Sleep -Seconds 3
        }

        # 0b. Content Manager (CM) aus Steam-Root vorbereiten & sicherstellen (noetig fuer AppIdStarter, CSP-Caches & Replay-Start)
        Ensure-SandboxCmReady -AcRoot $acsWorkDir
        $sandboxTier = Resolve-SandboxGraphicsTier -Hint "$Target $Prompt"
        $tierSpecs = Get-SandboxGraphicsTierSpecs
        $specSel = $tierSpecs[$sandboxTier]
        $cmExePath = if (Test-Path (Join-Path $acsWorkDir "Content Manager.exe")) { Join-Path $acsWorkDir "Content Manager.exe" } else { "C:\AssettoCorsa\Content Manager.exe" }
        $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
        if ($decision.Mode -ne "replay" -and -not $cmProc -and (Test-Path $cmExePath)) {
            Write-DarkLog "Starte Content Manager aus '$acsWorkDir' in Session 1..."
            $actCm = New-ScheduledTaskAction -Execute $cmExePath -WorkingDirectory $acsWorkDir
            $prinCm = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
            Register-ScheduledTask -TaskName "RunCM_GUI" -Action $actCm -Principal $prinCm -Force | Out-Null
            Start-ScheduledTask -TaskName "RunCM_GUI"
            Start-Sleep -Seconds 3
        } elseif ($cmProc) {
            Write-DarkLog "Content Manager ist aktiv (PID: $($cmProc.Id -join ', '))." "SUCCESS"
        }

        # 1. Custom Shaders Patch (CSP) Validierung
        $dwriteDll = Join-Path $acsWorkDir "dwrite.dll"
        if (Test-Path $dwriteDll) {
            $cspVer = (Get-Item $dwriteDll).VersionInfo.ProductVersion
            Write-DarkLog "CSP dwrite.dll aktiv (Version $cspVer) | Grafikstufe '$sandboxTier' (CSP=$($specSel.CspEnabled))." "SUCCESS"
        } else {
            Write-DarkLog "Warnung: dwrite.dll (CSP Hook) nicht gefunden!" "WARN"
        }

        # 2. Setup-Bereitstellung (Sarah_Opt_Stint.ini) dynamisch aus race.ini ableiten (nur bei Practice)
        if ($decision.Mode -eq "practice") {
            $setupCar = if ($handoffObj -and $handoffObj.car) { [string]$handoffObj.car } else { "rss_formula_hybrid_x_2026" }
            $setupTrack = if ($handoffObj -and $handoffObj.track) { [string]$handoffObj.track } else { "acu_cota_2021" }
            if (Test-Path $raceIni) {
                $raceLines = Get-Content $raceIni -ErrorAction SilentlyContinue
                foreach ($rl in $raceLines) {
                    if ($rl -match "^\s*MODEL=([^\r\n]+)" -and $Matches[1].Trim() -ne "-") {
                        if (-not ($handoffObj -and $handoffObj.car)) { $setupCar = $Matches[1].Trim() }
                        break
                    }
                }
                foreach ($rl in $raceLines) {
                    if ($rl -match "^\s*TRACK=([^\r\n]+)") {
                        if (-not ($handoffObj -and $handoffObj.track)) { $setupTrack = $Matches[1].Trim() }
                        break
                    }
                }
            }
            $setupSrc = "\\host.lan\Data\telemetry\Sarah_Opt_Stint.ini"
            $setupDstDir = "$env:USERPROFILE\Documents\Assetto Corsa\setups\$setupCar\$setupTrack"
            if (Test-Path $setupSrc) {
                if (-not (Test-Path $setupDstDir)) { New-Item -ItemType Directory -Path $setupDstDir -Force | Out-Null }
                Copy-Item -Path $setupSrc -Destination "$setupDstDir\Sarah_Opt_Stint.ini" -Force
                if ($setupCar -eq "rss_formula_hybrid_x_2026") {
                    Copy-Item -Path $setupSrc -Destination "$setupDstDir\default.ini" -Force
                }
                Write-DarkLog "Sarah Coaching Setup (Sarah_Opt_Stint.ini) fuer $setupCar @ $setupTrack aktiviert." "SUCCESS"
            }
        }

        # 3. video.ini, dx11.ini & CSP fuer angeforderte Sandbox-Stufe optimieren (Standard: step0 Ultra-Fluessig)
        $gfxSummary = Optimize-SandboxVideoAndCsp -Tier $sandboxTier
        if (Test-Path $videoIni) {
            $vRawGuard = Get-Content -Path $videoIni -Raw -ErrorAction SilentlyContinue
            if ($vRawGuard -match "(?im)^\s*MODE\s*=\s*OPENVR\b|^\s*WIDTH\s*=\s*3840\b") {
                Write-DarkLog "video.ini VR-4K-Guard aktiv: Host-VR-Werte erkannt -> erzwinge step0 Sandbox-Profil!" "WARN"
                $gfxSummary = Optimize-SandboxVideoAndCsp -Tier "step0"
            }
        }
        Write-DarkLog "Sandbox Video/CSP ($sandboxTier) optimiert: $gfxSummary" "SUCCESS"

        # 4. race.ini anpassen (Replay/Handoff zuerst aufloesen -> Assets syncen -> [RACE] & [REPLAY] konsistent schreiben)
        if (Test-Path $raceIni) {
            if ($decision.Mode -eq "practice") {
                if ($handoffObj -and $handoffObj.car) {
                    [void](Ensure-SandboxAssetFromHostRo -Kind "cars" -AssetName ([string]$handoffObj.car) -SkipIfPresent)
                    Set-IniSectionKey -Path $raceIni -Section "RACE" -Key "MODEL" -Value ([string]$handoffObj.car)
                }
                if ($handoffObj -and $handoffObj.track) {
                    [void](Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName ([string]$handoffObj.track) -SkipIfPresent)
                    Set-IniSectionKey -Path $raceIni -Section "RACE" -Key "TRACK" -Value ([string]$handoffObj.track)
                }
                if ($handoffObj -and $null -ne $handoffObj.config_track) {
                    Set-IniSectionKey -Path $raceIni -Section "RACE" -Key "CONFIG_TRACK" -Value ([string]$handoffObj.config_track)
                }
                $rCur = Get-Content $raceIni -Raw
                if ($rCur -match "(?m)^\s*MODEL=([^-\s\r\n][^\r\n]*)") {
                    [void](Ensure-SandboxAssetFromHostRo -Kind "cars" -AssetName $Matches[1].Trim() -SkipIfPresent)
                }
                if ($rCur -match "(?m)^\s*TRACK=([^\r\n]+)") {
                    [void](Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName $Matches[1].Trim() -SkipIfPresent)
                }
                Set-IniSectionKey -Path $raceIni -Section "REPLAY" -Key "ACTIVE" -Value "0"
                Write-DarkLog "race.ini auf Practice-Session (aktives Fahren, REPLAY ACTIVE=0) gesetzt." "SUCCESS"
            } else {
                $localReplayDir = "$env:USERPROFILE\Documents\Assetto Corsa\replay"
                if (-not (Test-Path $localReplayDir)) { New-Item -ItemType Directory -Path $localReplayDir -Force | Out-Null }
                $replaySearchDirs = @(
                    "\\host.lan\Data\replays",
                    $localReplayDir,
                    "\\host.lan\Data\Original_AC_Replays",
                    "\\host.lan\Data\Original_AC_Replays\temp"
                ) | Where-Object { Test-Path $_ }
                $selectedReplay = $null
                $reqReplayName = if ($decision.ReplayFile) { [IO.Path]::GetFileName($decision.ReplayFile) } elseif ($handoffObj -and $handoffObj.replay_file) { [IO.Path]::GetFileName([string]$handoffObj.replay_file) } else { "" }
                if ($reqReplayName) {
                    foreach ($rd in $replaySearchDirs) {
                        $cand = Join-Path $rd $reqReplayName
                        if (Test-Path $cand) { $selectedReplay = Get-Item $cand; break }
                    }
                }
                if (-not $selectedReplay -and $Prompt) {
                    $allReplays = @($replaySearchDirs | ForEach-Object { Get-ChildItem -Path $_ -Filter "*.acreplay" -File -ErrorAction SilentlyContinue } | Sort-Object LastWriteTime -Descending)
                    $hintTokens = @([regex]::Matches($Prompt.ToLower(), "[a-z0-9_]{3,}") | ForEach-Object { $_.Value } | Where-Object { $_ -notin @("replay","replays","sandbox","container","dark","start","starte","bitte","vom","mit","der","die","das","und","assetto","corsa","noch","auch","dann","oder","eine","einen") })
                    $bestScore = 0
                    foreach ($rep in $allReplays) {
                        $rn = $rep.Name.ToLower()
                        $sc = 0
                        foreach ($ht in $hintTokens) { if ($rn.Contains($ht)) { $sc++ } }
                        if ($sc -gt $bestScore) { $bestScore = $sc; $selectedReplay = $rep }
                    }
                }
                if (-not $selectedReplay) {
                    $selectedReplay = $replaySearchDirs |
                        ForEach-Object { Get-ChildItem -Path $_ -Filter "*.acreplay" -File -ErrorAction SilentlyContinue } |
                        Sort-Object LastWriteTime -Descending |
                        Select-Object -First 1
                }
                if ($selectedReplay) {
                    $localReplayTarget = Join-Path $localReplayDir $selectedReplay.Name
                    if ($selectedReplay.FullName -ne $localReplayTarget) {
                        Copy-Item -Path $selectedReplay.FullName -Destination $localReplayTarget -Force
                        Write-DarkLog "Replay lokal in Sandbox bereitgestellt: $localReplayTarget" "INFO"
                    }
                    $resolvedPair = Resolve-ReplayCarAndTrack -ReplayFileName $selectedReplay.Name -HandoffJsonStr $HandoffJson
                    if ($resolvedPair.Car) {
                        [void](Ensure-SandboxAssetFromHostRo -Kind "cars" -AssetName $resolvedPair.Car -SkipIfPresent)
                        Set-IniSectionKey -Path $raceIni -Section "RACE" -Key "MODEL" -Value $resolvedPair.Car
                    }
                    if ($resolvedPair.Track) {
                        [void](Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName $resolvedPair.Track -SkipIfPresent)
                        Set-IniSectionKey -Path $raceIni -Section "RACE" -Key "TRACK" -Value $resolvedPair.Track
                    }
                    if ($null -ne $resolvedPair.ConfigTrack -and $resolvedPair.ConfigTrack -ne "") {
                        Set-IniSectionKey -Path $raceIni -Section "RACE" -Key "CONFIG_TRACK" -Value $resolvedPair.ConfigTrack
                    }
                    Set-IniSectionKey -Path $raceIni -Section "REPLAY" -Key "ACTIVE" -Value "1"
                    Set-IniSectionKey -Path $raceIni -Section "REPLAY" -Key "FILENAME" -Value $selectedReplay.Name
                    Set-IniSectionKey -Path $raceIni -Section "REPLAY" -Key "NAME" -Value $selectedReplay.Name
                    Write-DarkLog "race.ini auf Replay gesetzt: $($selectedReplay.Name) | Car=$($resolvedPair.Car) Track=$($resolvedPair.Track)" "SUCCESS"
                } else {
                    Write-DarkLog "Keine .acreplay-Datei fuer Replay-Wiedergabe gefunden." "ERROR"
                    exit 1
                }
            }
        }

        # 5. Interaktiven Start im Display (Session 1): Bei Replays bevorzugt ueber Content Manager (AppIdStarter + CSP-Prelaunch), sonst direkter acs.exe-Fallback
        $acLogPath = "$env:USERPROFILE\Documents\Assetto Corsa\logs\log.txt"
        $logLineOffset = 0
        if (Test-Path $acLogPath) {
            try { $logLineOffset = @(Get-Content -Path $acLogPath -ErrorAction SilentlyContinue).Count } catch {}
        }

        $launchedViaCm = $false
        $prin = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
        if ($decision.Mode -eq "replay" -and $selectedReplay -and (Test-Path $cmExePath)) {
            $localReplayArg = Join-Path $localReplayDir $selectedReplay.Name
            Write-DarkLog "Starte Replay ueber Content Manager ($cmExePath '$($selectedReplay.Name)', Stufe: $sandboxTier) in Session 1..." "INFO"
            $actCmRep = New-ScheduledTaskAction -Execute $cmExePath -Argument "`"$localReplayArg`"" -WorkingDirectory $acsWorkDir
            Register-ScheduledTask -TaskName "RunCM_Replay" -Action $actCmRep -Principal $prin -Force | Out-Null
            Start-ScheduledTask -TaskName "RunCM_Replay"
            for ($w = 0; $w -lt 25; $w++) {
                $pSpawn = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue
                if ($pSpawn) { $launchedViaCm = $true; break }
                Start-Sleep -Seconds 1
            }
            if ($launchedViaCm) {
                for ($wf = 0; $wf -lt 15; $wf++) {
                    $pGui = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }
                    if ($pGui) { break }
                    Start-Sleep -Seconds 1
                }
            }
        }
        if (-not $launchedViaCm) {
            Write-DarkLog "Starte acs.exe ($acsPath, Modus: $($decision.Mode), Stufe: $sandboxTier) im interaktiven Display-Desktop (Port 8006)..."
            $act = New-ScheduledTaskAction -Execute $acsPath -WorkingDirectory $acsWorkDir
            Register-ScheduledTask -TaskName "RunACS_GUI" -Action $act -Principal $prin -Force | Out-Null
            Start-ScheduledTask -TaskName "RunACS_GUI"
            for ($w = 0; $w -lt 15; $w++) {
                $pGui = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero }
                if ($pGui) { break }
                Start-Sleep -Seconds 1
            }
        }

        $proc = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue
        if ($proc) {
            [void](Bring-ProcessWindowToForeground -ProcessNames @("acs", "acs_x86") -BorderlessFullscreen)
            $postChk = Test-SandboxAcsPostStart -LogOffset $logLineOffset -WaitSeconds 6
            if (-not $postChk.Ok) {
                Write-DarkLog "Assetto Corsa Post-Start-Pruefung fehlgeschlagen: $($postChk.Reason)" "ERROR"
                Write-Host "[Dark Agent @ Sandbox] FEHLER nach Start ($($decision.Mode)): $($postChk.Reason)"
                exit 1
            }
            [void](Bring-ProcessWindowToForeground -ProcessNames @("acs", "acs_x86") -BorderlessFullscreen)
            Write-DarkLog "Assetto Corsa ($($decision.Mode), $sandboxTier) laeuft verifiziert (PID: $($postChk.Pids))!" "SUCCESS"
            Write-Host "[Dark Agent @ Sandbox] Session verifiziert gestartet | Modus: $($decision.Mode) | Stufe: $sandboxTier | Grund: $($decision.Reason) | PID: $($postChk.Pids)"
        } else {
            Start-Process -FilePath $acsPath -WorkingDirectory $acsWorkDir -ErrorAction SilentlyContinue
            Start-Sleep -Seconds 2
            $proc = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue
            if ($proc) {
                [void](Bring-ProcessWindowToForeground -ProcessNames @("acs", "acs_x86") -BorderlessFullscreen)
                $postChk = Test-SandboxAcsPostStart -LogOffset $logLineOffset -WaitSeconds 6
                if (-not $postChk.Ok) {
                    Write-DarkLog "Assetto Corsa Post-Start-Pruefung (Fallback) fehlgeschlagen: $($postChk.Reason)" "ERROR"
                    Write-Host "[Dark Agent @ Sandbox] FEHLER nach Start ($($decision.Mode)): $($postChk.Reason)"
                    exit 1
                }
                [void](Bring-ProcessWindowToForeground -ProcessNames @("acs", "acs_x86") -BorderlessFullscreen)
                Write-DarkLog "Direkter Prozess-Start von acs.exe ($($decision.Mode), $sandboxTier) verifiziert (PID: $($postChk.Pids))." "SUCCESS"
                Write-Host "[Dark Agent @ Sandbox] Session verifiziert gestartet | Modus: $($decision.Mode) | Stufe: $sandboxTier | Grund: $($decision.Reason) | PID: $($postChk.Pids)"
            } else {
                $acErrDetail = ""
                if (Test-Path $acLogPath) {
                    try {
                        $tailLines = Get-Content -Path $acLogPath -Tail 12 -ErrorAction Stop | Where-Object { $_.Trim() -ne "" }
                        $errLines = @($tailLines | Where-Object { $_ -match "(?i)(error|crash|fail|exception|missing|cannot)" })
                        $pick = if ($errLines.Count -gt 0) { $errLines | Select-Object -Last 5 } else { $tailLines | Select-Object -Last 5 }
                        if ($pick) { $acErrDetail = " | AC-Log: " + ($pick -join " // ") }
                    } catch {}
                }
                Write-DarkLog "acs.exe Prozess konnte nicht gestartet werden!$acErrDetail" "ERROR"
                Write-Host "[Dark Agent @ Sandbox] FEHLER: acs.exe Prozess konnte nicht gestartet werden!$acErrDetail"
                exit 1
            }
        }
    }

    "StopSession" {
        Write-DarkLog "Beende laufende Assetto Corsa Session..."
        Stop-Process -Name "acs", "acs_x86" -Force -ErrorAction SilentlyContinue
        Write-DarkLog "Assetto Corsa Session beendet." "SUCCESS"
    }

    "InstallModContent" {
        $modRes = Install-SandboxModContent -TargetArg $Target -PromptArg $Prompt -DestOverride $DestRootOverride
        Write-Host "[Dark Agent @ Sandbox In-Container]"
        Write-Host $modRes.Message
        if ($modRes.Ok) {
            Write-DarkLog $modRes.Message "SUCCESS"
        } else {
            Write-DarkLog $modRes.Message "ERROR"
            exit 1
        }
    }

    "ListContent" {
        $flt = if ($Target) { $Target.Trim() } else { "" }
        $gCars = @(Get-ChildItem "C:\AssettoCorsa\content\cars" -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name | Where-Object { -not $flt -or $_ -like "*$flt*" } | Sort-Object)
        $gTracks = @(Get-ChildItem "C:\AssettoCorsa\content\tracks" -Directory -ErrorAction SilentlyContinue | Select-Object -ExpandProperty Name | Where-Object { -not $flt -or $_ -like "*$flt*" } | Sort-Object)
        $gReplays = @(Get-ChildItem "$env:USERPROFILE\Documents\Assetto Corsa\replay" -Filter "*.acreplay" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending | Select-Object -ExpandProperty Name | Where-Object { -not $flt -or $_ -like "*$flt*" })
        $roArch = @()
        foreach ($ad in @("\\host.lan\Data\Original_AC_Downloads", "\\host.lan\Data\Original_AC_Downloads_Archiv")) {
            if (Test-Path $ad) {
                $roArch += @(Get-ChildItem -Path $ad -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match "(?i)^\.(zip|7z|rar)$" -and (-not $flt -or $_.Name -like "*$flt*") } | Select-Object -ExpandProperty Name)
            }
        }
        $lines = @(
            "[Dark Agent @ Sandbox In-Container] Content-Uebersicht (Filter='$flt'):"
            "Gast Autos ($($gCars.Count)): $(($gCars | Select-Object -First 25) -join ', ')"
            "Gast Strecken ($($gTracks.Count)): $(($gTracks | Select-Object -First 25) -join ', ')"
            "Gast Replays ($($gReplays.Count)): $(($gReplays | Select-Object -First 15) -join ', ')"
            "Verfuegbare Download-Archive ($($roArch.Count)): $(($roArch | Select-Object -First 20) -join ', ')"
        )
        Write-Host ($lines -join "`r`n")
        Write-DarkLog "ListContent abgeschlossen (Cars=$($gCars.Count), Tracks=$($gTracks.Count), Archives=$($roArch.Count))." "SUCCESS"
    }

    "DiagnoseAndHandoff" {
        Write-DarkLog "Starte umfassende Diagnose der fehlgeschlagenen Assetto Corsa / CM Session..." "WARN"

        $issues = [System.Collections.Generic.List[PSCustomObject]]::new()
        $acRoot = "C:\AssettoCorsa"
        $cmAppdata = "$env:LOCALAPPDATA\AcTools Content Manager"
        $acDocs = "$env:USERPROFILE\Documents\Assetto Corsa"

        # 1. Content Manager Logs auswerten
        $cmLogFile = Join-Path $cmAppdata "log.txt"
        $cmProgressLog = Join-Path $cmAppdata "Progress.log"
        $starterIssue = $false
        if (Test-Path $cmProgressLog) {
            $progContent = Get-Content $cmProgressLog -Tail 100 -ErrorAction SilentlyContinue | Out-String
            if ($progContent -match "SteamStarter won't work") {
                $starterIssue = $true
            }
        }

        if ($starterIssue) {
            $issues.Add([PSCustomObject]@{
                Id          = "ISSUE_01_CM_STARTER"
                Severity    = "HIGH"
                Component   = "Content Manager Starter"
                Summary     = "SteamStarter schlaegt fehl (Wrong location)"
                Description = "Content Manager nutzt den 'SteamStarter'. Da Assetto Corsa in der Sandbox unter C:\AssettoCorsa installiert ist (nicht im standardmaessigen Steam-Bibliotheksbaum), kann SteamStarter das Hauptverzeichnis nicht verifizieren."
                Remediation = "Starter-Modus in Content Manager auf 'AppID' / 'Official' setzen oder acs.exe direkt mit 'steam_appid.txt' (AppID 244210) ansteuern."
            })
            Write-DarkLog "[DIAGNOSE] Issue erkannt: Content Manager SteamStarter Fehlkonfiguration." "ERROR"
        }

        # 2. Assetto Corsa Core Content prüfen
        $requiredContentFolders = @("sfx", "fonts", "gui", "weather", "driver", "texture")
        $missingFolders = @()
        foreach ($f in $requiredContentFolders) {
            $fPath = Join-Path $acRoot "content\$f"
            if (-not (Test-Path $fPath) -or ((Get-ChildItem -Path $fPath -ErrorAction SilentlyContinue | Measure-Object).Count -eq 0)) {
                $missingFolders += $f
            }
        }

        if ($missingFolders -contains "sfx") {
            $issues.Add([PSCustomObject]@{
                Id          = "ISSUE_02_SFX_SOUND_BANKS_MISSING"
                Severity    = "CRITICAL"
                Component   = "FMOD Audio Engine"
                Summary     = "content\sfx Ordner mit Sound-Banks fehlt komplett"
                Description = "Assetto Corsa's Audiomodul (fmod64.dll) erfordert zwingend 'content\sfx\common.bank', 'common.strings.bank' und 'GUIDs.txt'. Ohne diese Basissound-Dateien stuerzt acs.exe unmittelbar beim Initialisieren ab."
                Remediation = "Ordner 'content\sfx' vom SimRacer Host (Steam) in die Sandbox uebertragen."
            })
            Write-DarkLog "[DIAGNOSE] Issue erkannt: content\sfx fehlt zwingend fuer acs.exe Start!" "ERROR"
        }

        $otherMissing = $missingFolders | Where-Object { $_ -ne "sfx" }
        if ($otherMissing.Count -gt 0) {
            $issues.Add([PSCustomObject]@{
                Id          = "ISSUE_03_CORE_CONTENT_MISSING"
                Severity    = "HIGH"
                Component   = "Assetto Corsa Game Assets"
                Summary     = "Grundlegende Assets fehlen: $($otherMissing -join ', ')"
                Description = "In C:\AssettoCorsa\content fehlen Basiselemente (fonts fuer Dashboards/HUD, gui fuer UI-Texturen, weather fuer Wetterprofile, driver fuer 3D-Fahrermodelle). Der Simulator bricht beim Laden der Session ab."
                Remediation = "Light Agent muss diese Core-Ordner vom Host nach \\host.lan\Data\content bereitstellen."
            })
            Write-DarkLog "[DIAGNOSE] Issue erkannt: Core-Ordner ($($otherMissing -join ', ')) fehlen in content\" "ERROR"
        }

        # 3. Grafikadapter / Virtuelles Display prüfen (1024x768 FULLSCREEN=1 ist QEMU-Standard aus Optimize-SandboxVideoAndCsp)
        $videoIni = Join-Path $acDocs "cfg\video.ini"
        if (-not (Test-Path $videoIni)) {
            $issues.Add([PSCustomObject]@{
                Id          = "ISSUE_04_VIDEO_INI_MISSING"
                Severity    = "LOW"
                Component   = "DirectX 11 / Video Config"
                Summary     = "video.ini noch nicht initialisiert"
                Description = "cfg\video.ini fehlt im Dokumenten-Ordner."
                Remediation = "Optimize-SandboxVideoAndCsp bzw. ApplyPreset sandbox_stream ausfuehren."
            })
        }

        # 4. Diagnose-Report speichern
        $diagReport = [ordered]@{
            timestamp         = (Get-Date -Format "o")
            agent             = "Dark Agent"
            target_agent      = "Light Agent"
            status            = if ($issues.Count -gt 0) { "ISSUES_FOUND" } else { "OK" }
            total_issues      = $issues.Count
            issues            = $issues
            missing_folders   = $missingFolders
            host_source_path  = "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\"
            sandbox_dest_path = "C:\AssettoCorsa\content\"
        }

        $diagJsonPath = "\\host.lan\Data\agents\dark\issues_start_failure.json"
        $diagReport | ConvertTo-Json -Depth 5 | Set-Content -Path $diagJsonPath -Encoding UTF8
        Write-DarkLog "Diagnosebericht gespeichert: $diagJsonPath" "SUCCESS"

        # 5. Handshake-Auftrag an Light Agent nur uebergeben, wenn tatsaechlich Core-Ordner fehlen
        $handoffTaskId = $null
        if ($missingFolders.Count -gt 0) {
            $lightInbox = "\\host.lan\Data\agents\light\inbox"
            if (-not (Test-Path $lightInbox)) { New-Item -ItemType Directory -Path $lightInbox -Force | Out-Null }

            $handoffTaskId = "task_handoff_core_data_" + (Get-Date -Format "yyyyMMdd_HHmmss")
            $handoffData = [ordered]@{
                task_id          = $handoffTaskId
                sender           = "Dark Agent (Windows 11 Guest)"
                target           = "Light Agent (SimRacer Host)"
                action           = "ProvideAcCoreData"
                reason           = "AC Session Start fehlgeschlagen wegen fehlender Core-Assets & SFX"
                required_folders = $missingFolders
                host_ac_root     = "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa"
                staging_target   = "C:\ac-sandbox\shared\content"
                priority         = "CRITICAL"
                timestamp        = (Get-Date -Format "o")
            }

            $handoffFile = Join-Path $lightInbox "$handoffTaskId.json"
            $handoffData | ConvertTo-Json -Depth 5 | Set-Content -Path $handoffFile -Encoding UTF8
            Write-DarkLog ">>> HANDOFF ERFOLGREICH: Auftrag $handoffTaskId an Light Agent Inbox uebergeben!" "SUCCESS"
        } else {
            Write-DarkLog "Diagnose abgeschlossen ohne fehlende Core-Ordner ($($issues.Count) Issues); kein @light Core-Handoff erforderlich." "INFO"
        }

        # 6. Übersicht im Terminal ausgeben
        Write-Host "`n========================= [ DIAGNOSE ERGEBNIS ] =========================" -ForegroundColor Red
        foreach ($iss in $issues) {
            Write-Host "[$($iss.Severity)] $($iss.Summary)" -ForegroundColor Yellow
            Write-Host "  Ursache: $($iss.Description)" -ForegroundColor Gray
            Write-Host "  Loesung: $($iss.Remediation)" -ForegroundColor Cyan
        }
        Write-Host "==========================================================================" -ForegroundColor Red
        if ($handoffTaskId) {
            Write-Host "Handshake-Auftrag an Light Agent hinterlegt: $handoffTaskId`n" -ForegroundColor Green
        } else {
            Write-Host "Kein Core-Handoff an Light Agent noetig (Core-Ordner vollstaendig).`n" -ForegroundColor Green
        }
    }

    "SyncCoreAssets" {
        Write-DarkLog "Synchronisiere vom Host bereitgestellte Core-Assets (SFX, Fonts, Weather, GUI)..." "INFO"
        $useDestOverride = -not [string]::IsNullOrWhiteSpace($DestRootOverride)
        $targetAcRoot = if ($useDestOverride) { $DestRootOverride.TrimEnd('\', '/') } else { "C:\AssettoCorsa" }
        $localContent = Join-Path $targetAcRoot "content"

        $sharedCandidates = @("\\host.lan\Data\content")
        if ($useDestOverride) { $sharedCandidates += "C:\ac-sandbox\shared\content" }
        $sharedContent = $sharedCandidates | Where-Object { Test-Path $_ } | Select-Object -First 1

        if (-not $sharedContent) {
            Write-DarkLog "Kein Shared Content Ordner unter $($sharedCandidates -join ' oder ') gefunden!" "ERROR"
            exit 1
        }

        # 1. Core-Assets (SFX, Fonts, Weather, GUI) synchronisieren
        function Copy-AssetRobocopy {
            param([string]$Src, [string]$Dst, [string]$Label)
            $existing = Get-Item -Path $Dst -Force -ErrorAction SilentlyContinue
            if ($existing -and ($existing.Attributes -band [System.IO.FileAttributes]::ReparsePoint)) {
                Write-DarkLog "Entferne alten Symlink/Junction vor echtem Kopieren: $Dst" "INFO"
                cmd /c "rmdir `"$Dst`"" 2>$null | Out-Null
                if (Test-Path $Dst) { Remove-Item -Path $Dst -Force -ErrorAction SilentlyContinue }
            }
            if (-not (Test-Path $Dst)) {
                New-Item -ItemType Directory -Path $Dst -Force | Out-Null
            }
            & robocopy.exe $Src $Dst /E /MT:8 /R:2 /W:1 /NP /NFL /NDL /NJH /NJS | Out-Null
            $rc = $LASTEXITCODE
            if ($rc -ge 8) {
                Write-DarkLog "Robocopy-Fehler ($rc) bei '$Label': $Src -> $Dst" "ERROR"
                return $false
            }
            return $true
        }

        $syncErrors = 0
        $syncedCars = [System.Collections.Generic.List[string]]::new()
        $syncedTracks = [System.Collections.Generic.List[string]]::new()

        $isExplicitFullForce = ($Target -match "(?i)^force$")
        $forceReinstallItem  = $isExplicitFullForce -or [bool]$ForceReinstall
        $forceCoreSync       = $isExplicitFullForce -or ([string]::IsNullOrWhiteSpace($Target) -and [bool]$ForceReinstall)
        $folders = Get-ChildItem -Path $sharedContent -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -notin @("cars", "tracks") }
        foreach ($f in $folders) {
            $dest = Join-Path $localContent $f.Name
            $existingCore = Get-Item -Path $dest -Force -ErrorAction SilentlyContinue
            $isRealNonEmpty = $existingCore -and -not ($existingCore.Attributes -band [System.IO.FileAttributes]::ReparsePoint) -and (Get-ChildItem -Path $dest -ErrorAction SilentlyContinue | Select-Object -First 1)
            if (-not $forceCoreSync -and $isRealNonEmpty) {
                Write-DarkLog "Core-Assets '$($f.Name)' bereits lokal vorhanden (SkipIfPresent)." "INFO"
                continue
            }
            Write-DarkLog "Kopiere Core-Assets fuer '$($f.Name)'..." "INFO"
            if (Copy-AssetRobocopy -Src $f.FullName -Dst $dest -Label $f.Name) {
                Write-DarkLog "Core-Assets fuer '$($f.Name)' synchronisiert." "SUCCESS"
            } else { $syncErrors++ }
        }

        # 2. Explizit freigegebene / angeforderte Autos & Strecken direkt aus Original_AC_Content (:ro) oder shared\content uebernehmen
        $coreAssetFolders = @("sfx", "fonts", "gui", "weather", "driver", "texture")
        $filterList = @()
        if ($Target -and -not $isExplicitFullForce) {
            $filterList = @(
                $Target -split "[,;]" |
                ForEach-Object { $_.Trim().Trim('"', "'").Replace('\', '/').Trim('/') } |
                Where-Object {
                    $_ -and
                    ($coreAssetFolders -notcontains $_.ToLowerInvariant()) -and
                    ($_.ToLowerInvariant() -notin @("auto", "all", "core", "force"))
                }
            )
        }
        if ($filterList.Count -eq 0 -and $HandoffJson) {
            try {
                $hoSync = $HandoffJson | ConvertFrom-Json
                if ($hoSync.car) { $filterList += "cars/$($hoSync.car)" }
                if ($hoSync.track) { $filterList += "tracks/$($hoSync.track)" }
            } catch {}
        }

        if ($filterList.Count -gt 0) {
            foreach ($item in $filterList) {
                $handled = $false
                if ($item -match "^(?i)cars[\\/](.+)$") {
                    $cName = $Matches[1].Trim()
                    $handled = $true
                    if (Ensure-SandboxAssetFromHostRo -Kind "cars" -AssetName $cName -SkipIfPresent:(-not $forceReinstallItem) -DestOverride $DestRootOverride) {
                        $syncedCars.Add($cName)
                    } else { $syncErrors++ }
                } elseif ($item -match "^(?i)tracks[\\/](.+)$") {
                    $tName = $Matches[1].Trim()
                    $handled = $true
                    if (Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName $tName -SkipIfPresent:(-not $forceReinstallItem) -DestOverride $DestRootOverride) {
                        $syncedTracks.Add($tName)
                    } else { $syncErrors++ }
                } else {
                    $carExists = (Test-Path "\\host.lan\Data\Original_AC_Content\cars\$item") -or (Test-Path "$sharedContent\cars\$item") -or ($useDestOverride -and (Test-Path "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\cars\$item"))
                    if ($carExists) {
                        $handled = $true
                        if (Ensure-SandboxAssetFromHostRo -Kind "cars" -AssetName $item -SkipIfPresent:(-not $forceReinstallItem) -DestOverride $DestRootOverride) {
                            $syncedCars.Add($item)
                        } else { $syncErrors++ }
                    }
                    $trackExists = (Test-Path "\\host.lan\Data\Original_AC_Content\tracks\$item") -or (Test-Path "$sharedContent\tracks\$item") -or ($useDestOverride -and (Test-Path "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\tracks\$item"))
                    if ($trackExists) {
                        $handled = $true
                        if (Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName $item -SkipIfPresent:(-not $forceReinstallItem) -DestOverride $DestRootOverride) {
                            $syncedTracks.Add($item)
                        } else { $syncErrors++ }
                    }
                    if (-not $handled) {
                        Write-DarkLog "[Asset-Sync] Angefordertes Asset '$item' auf Host (:ro) und shared\content nicht gefunden." "WARN"
                        $syncErrors++
                    }
                }
            }
        } else {
            $approvedCarsDir = Join-Path $sharedContent "cars"
            if (Test-Path $approvedCarsDir) {
                foreach ($ac in (Get-ChildItem -Path $approvedCarsDir -Directory -ErrorAction SilentlyContinue)) {
                    if (Ensure-SandboxAssetFromHostRo -Kind "cars" -AssetName $ac.Name -SkipIfPresent:(-not $forceReinstallItem) -DestOverride $DestRootOverride) {
                        $syncedCars.Add($ac.Name)
                    } else { $syncErrors++ }
                }
            }

            $approvedTracksDir = Join-Path $sharedContent "tracks"
            if (Test-Path $approvedTracksDir) {
                foreach ($at in (Get-ChildItem -Path $approvedTracksDir -Directory -ErrorAction SilentlyContinue)) {
                    if (Ensure-SandboxAssetFromHostRo -Kind "tracks" -AssetName $at.Name -SkipIfPresent:(-not $forceReinstallItem) -DestOverride $DestRootOverride) {
                        $syncedTracks.Add($at.Name)
                    } else { $syncErrors++ }
                }
            }
        }

        Write-Host "[Dark Agent @ Sandbox In-Container]"
        Write-Host "Sync abgeschlossen: $($syncedCars.Count) Auto(s), $($syncedTracks.Count) Strecke(n) nach $localContent uebertragen (Fehler: $syncErrors)."
        if ($syncedCars.Count -gt 0) { Write-Host ("Autos: " + ($syncedCars -join ", ")) }
        if ($syncedTracks.Count -gt 0) { Write-Host ("Strecken: " + ($syncedTracks -join ", ")) }
        Write-DarkLog "Sync aller Core-Assets und freigegebenen Fahrzeuge/Strecken abgeschlossen! Autos=$($syncedCars.Count), Strecken=$($syncedTracks.Count), Fehler=$syncErrors" $(if ($syncErrors -eq 0) { "SUCCESS" } else { "WARN" })
        if ($syncErrors -gt 0) { exit 1 }
    }

    "OpenExplorer" {
        $folderToOpen = "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa"
        if ($Target -eq "ac" -or $Target -eq "C:\AssettoCorsa") {
            $folderToOpen = "C:\AssettoCorsa"
        } elseif ($Target -and (Test-Path $Target)) {
            $folderToOpen = $Target
        }

        Write-DarkLog "Oeffne Windows Explorer fuer '$folderToOpen' in Session 1..." "INFO"
        
        # Batch-Datei erstellen, um Anfuehrungszeichen-Konflikte in schtasks zu vermeiden
        $batContent = "@echo off`r`nstart `"`" explorer.exe `"$folderToOpen`"`r`nexit`r`n"
        Set-Content -Path "C:\open_folder.bat" -Value $batContent -Encoding ASCII
        
        schtasks /create /tn "OpenExplorerGUI" /tr "C:\open_folder.bat" /sc once /st "00:00" /ru "docker" /it /f 2>$null | Out-Null
        schtasks /run /tn "OpenExplorerGUI" 2>$null | Out-Null
        Start-Sleep -Seconds 1
        
        Write-DarkLog "Windows Explorer fuer '$folderToOpen' erfolgreich im interaktiven Desktop geoffnet!" "SUCCESS"
    }

    "SetTimezone" {
        Write-DarkLog "Synchronisiere Zeitzone und Systemzeit im Gast..." "INFO"
        $tzId = if ($Target) { $Target } else { "W. Europe Standard Time" }
        $clkRes = Sync-SandboxClockWithHost -TzId $tzId
        Write-DarkLog $clkRes.Message $(if ($clkRes.Ok) { "SUCCESS" } else { "WARN" })
        $curDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        $curTz = (Get-TimeZone).DisplayName
        Write-Host "[Dark Agent @ Sandbox In-Container]`nZeitzone: $curTz`nAktuelle Gast-Uhrzeit: $curDate`n$($clkRes.Message)"
    }

    "ReadLogs" {
        Write-DarkLog "Lese Assetto Corsa-, Content-Manager-Logs und EventLog aus..." "INFO"
        $logRep = Get-SandboxLogsReport
        Write-Host "[Dark Agent @ Sandbox In-Container]"
        Write-Host $logRep.ReportText
        Write-DarkLog "ReadLogs abgeschlossen (ERROR_FOUND=$($logRep.ErrorFound))." $(if ($logRep.ErrorFound) { "WARN" } else { "SUCCESS" })
    }

    "ProcessPrompt" {
        $textToProcess = if ($Prompt) { $Prompt } elseif ($Command) { $Command } else { "" }
        Write-DarkLog "Verarbeite Prompt als Textdaten im Gast..." "INFO"

        $handoffObj = $null
        if ($HandoffJson) {
            try { $handoffObj = $HandoffJson | ConvertFrom-Json } catch {}
        }

        # Automatische Intent-Erkennung fuer Gast-Aktionen
        if ($textToProcess -match "(?i)(uhrzeit|time|timezone|zeitzone|vienna|winterzeit|sommerzeit)") {
            Write-DarkLog "Intent 'Uhrzeit/Zeitzone' im Prompt erkannt. Fuehre Zeitsynchronisation aus..." "INFO"
            $clkRes = Sync-SandboxClockWithHost -TzId "W. Europe Standard Time"
            $curDate = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
            $curTz = (Get-TimeZone).DisplayName
            $responseLines = @(
                "[Dark Agent @ Sandbox In-Container]"
                "Aktion ausgefuehrt: Zeitzone und Systemzeit korrigiert."
                "Zeitzone: $curTz"
                "Aktuelle Gast-Uhrzeit: $curDate (Wien / CET Winterzeit UTC+1)"
                "Sync-Detail: $($clkRes.Message)"
            )
            $resultText = $responseLines -join "`r`n"
            Write-Host $resultText
            Write-DarkLog "Uhrzeit-Korrektur abgeschlossen: $curDate ($curTz)" "SUCCESS"
            return
        }

        $hasCmKeyword = $textToProcess -match "(?i)\b(cm|content\s*manager)\b"
        $hasMeasureFpsIntent = ($textToProcess -match "(?i)\b(fps|bildrate|frame.?rate|telemetrie|telemetry|mess|pruef|prüf|live.?uebernahm|hot.?reload)\b") -and ($textToProcess -match "(?i)\b(fps|bildrate|frame.?rate|telemetrie|telemetry)\b") -and ($textToProcess -notmatch "(?i)\b(senk|reduzier|optimier|step\s*[0-3]|stufe\s*[0-3]|setz|stell)\b")
        $hasOverlaySyncIntent = $textToProcess -match "(?i)\b(overlay\w*|hud|acos\.ini|gui\.ini|schriftgroess\w*|schriftgrößen?|skalierung\w*|pause.?menu|abgleich\w*)\b"
        $hasGraphicsIntent = $textToProcess -match "(?i)(grafik|grafisch|video\.ini|fullscreen|vollbild|aufloesung|resolution|einstellung|settings|maximier|vordergrund|foreground|fps|shader|fxaa|schatten|spiegel|cubemap|step\s*[0-3]|stufe\s*[0-3]|fluessig|flüssig|schriftgr|skalier|overlay)"
        $hasListIntent = $textToProcess -match "(?i)\b(listcontent|liste\s+.*(autos|cars|strecken|tracks|mods|downloads|replays)|welche\s+.*(autos|cars|strecken|tracks|mods|downloads|replays))\b"
        $hasLogIntent = $textToProcess -match "(?i)\b(readlogs|logs?\s*(pruef|prüf|les|ausles|check|zeig|analys)|warnmeld|fehlermeld|crash.?log)\b"
        $hasModArchHint = $textToProcess -match "(?i)(\.(zip|7z|rar)\b|aus\s+(den\s+)?downloads|archiv|mod[- ]?archiv|ueber\s+(den\s+)?(cm|content\s*manager).*install|install.*\b(car|auto|fahrzeug|track|strecke|mod)\b)"
        $hasInstallIntent = (-not $hasOverlaySyncIntent) -and ($textToProcess -match "(?i)\b(install|sync|kopier|bereitstell|import|lade.*fahrzeug|lade.*strecke)\w*\b")
        $hasSessionIntent = $textToProcess -match "(?i)\b(replays?|wiedergabe\w*|playback|practice|training|stint|testfahrt|hotlap|trackday|rennstart|start\s*race|launch|sessions?|sim.?start|losfahren|\.acreplay)\b"

        if ($hasOverlaySyncIntent -and -not $hasSessionIntent -and -not $hasGraphicsIntent) {
            Write-DarkLog "Intent 'SyncOverlays' im Prompt erkannt." "INFO"
            $ovOut = Invoke-RunnerSubAction -SubAction "SyncOverlays" -SubTarget $Target
            if ($ovOut.Output) { Write-Host $ovOut.Output.TrimEnd() }
            if ($ovOut.ExitCode -ne 0) { exit $ovOut.ExitCode }
            return
        }

        if ($hasMeasureFpsIntent -and -not $hasInstallIntent -and -not $hasSessionIntent) {
            Write-DarkLog "Intent 'MeasureFps' im Prompt erkannt." "INFO"
            $fpsRes = Invoke-RunnerSubAction -SubAction "MeasureFps" -SubTarget $Target
            if ($fpsRes.Output) { Write-Host $fpsRes.Output.TrimEnd() }
            if ($fpsRes.ExitCode -ne 0) { exit $fpsRes.ExitCode }
            return
        }

        if ($hasLogIntent -and -not $hasInstallIntent -and -not $hasSessionIntent) {
            Write-DarkLog "Intent 'ReadLogs' im Prompt erkannt." "INFO"
            $logRes = Invoke-RunnerSubAction -SubAction "ReadLogs" -SubTarget $Target -SubDestRootOverride $DestRootOverride
            if ($logRes.Output) { Write-Host $logRes.Output.TrimEnd() }
            if ($logRes.ExitCode -ne 0) { exit $logRes.ExitCode }
            return
        }

        if ($hasListIntent -and -not $hasInstallIntent -and -not $hasSessionIntent) {
            Write-DarkLog "Intent 'ListContent' im Prompt erkannt." "INFO"
            $listRes = Invoke-RunnerSubAction -SubAction "ListContent" -SubTarget $Target -SubDestRootOverride $DestRootOverride
            if ($listRes.Output) { Write-Host $listRes.Output.TrimEnd() }
            if ($listRes.ExitCode -ne 0) { exit $listRes.ExitCode }
            return
        }

        if ($hasCmKeyword -and $textToProcess -match "(?i)\b(stop|kill|schliess|beend)" -and -not $hasInstallIntent -and -not $hasSessionIntent -and -not $hasGraphicsIntent) {
            Write-DarkLog "Intent 'StopCM' im Prompt erkannt." "INFO"
            Stop-Process -Name "Content Manager" -Force -ErrorAction SilentlyContinue
            Write-DarkLog "Content Manager im Gast beendet." "SUCCESS"
            Write-Host "[Dark Agent @ Sandbox In-Container]`nContent Manager im Gast beendet."
            return
        }

        $didModInstall = $false
        $wantReinstall = [bool]$ForceReinstall -or ($textToProcess -match "(?i)\b(reinstall|neuinstall|neu\s*install|sauber\s*install|loesch|lösch|entfern|defekt)\b")
        if ($hasInstallIntent) {
            $useTargetedModInstall = $hasModArchHint -or (($textToProcess -match "(?i)\b(install|import)\w*\b") -and ($textToProcess -notmatch "(?i)\b(core|sfx|sync\s*all|alle)\b"))
            if ($useTargetedModInstall) {
                $modTargetArg = $Target
                if ([string]::IsNullOrWhiteSpace($modTargetArg) -and $handoffObj) {
                    $hoCands = [System.Collections.Generic.List[string]]::new()
                    if ($handoffObj.matched_cars)     { foreach ($mc in @($handoffObj.matched_cars)) { if ($mc) { $hoCands.Add("cars/$mc") } } }
                    if ($handoffObj.matched_tracks)   { foreach ($mt in @($handoffObj.matched_tracks)) { if ($mt) { $hoCands.Add("tracks/$mt") } } }
                    if ($handoffObj.matched_archives) { foreach ($ma in @($handoffObj.matched_archives)) { if ($ma) { $hoCands.Add([string]$ma) } } }
                    if ($hoCands.Count -eq 0) {
                        if ($handoffObj.car)   { $hoCands.Add("cars/$($handoffObj.car)") }
                        if ($handoffObj.track) { $hoCands.Add("tracks/$($handoffObj.track)") }
                    }
                    if ($hoCands.Count -gt 0) {
                        $modTargetArg = ($hoCands | Select-Object -Unique) -join ","
                    }
                }
                Write-DarkLog "Intent 'InstallModContent' im Prompt erkannt (Target='$modTargetArg', ForceClean=$wantReinstall). Pruefe :ro-Content und Download-Archive..." "INFO"
                $modRes = Install-SandboxModContent -TargetArg $modTargetArg -PromptArg $textToProcess -DestOverride $DestRootOverride -ForceClean:$wantReinstall
                Write-Host $modRes.Message
                if (-not $modRes.Ok) {
                    Write-DarkLog "InstallModContent im Prompt fehlgeschlagen." "ERROR"
                    exit 1
                }
                Write-DarkLog "InstallModContent abgeschlossen: $($modRes.Message)" "SUCCESS"
                $didModInstall = $true
            } else {
                $selTargets = [System.Collections.Generic.List[string]]::new()
                if ($handoffObj) {
                    if ($handoffObj.car)   { $selTargets.Add("cars/$($handoffObj.car)") }
                    if ($handoffObj.track) { $selTargets.Add("tracks/$($handoffObj.track)") }
                    if ($handoffObj.matched_cars)   { foreach ($mc in @($handoffObj.matched_cars)) { if ($mc) { $selTargets.Add("cars/$mc") } } }
                    if ($handoffObj.matched_tracks) { foreach ($mt in @($handoffObj.matched_tracks)) { if ($mt) { $selTargets.Add("tracks/$mt") } } }
                }
                $syncArgTarget = if ($selTargets.Count -gt 0) { (($selTargets | Select-Object -Unique) -join ",") } else { "" }
                Write-DarkLog "Intent 'Install/Sync Assets' im Prompt erkannt (Target='$syncArgTarget'). Synchronisiere aus Host :ro..." "INFO"
                $syncRes = Invoke-RunnerSubAction -SubAction "SyncCoreAssets" -SubTarget $syncArgTarget -SubHandoffBase64 $EffectiveHandoffBase64 -SubDestRootOverride $DestRootOverride -SubForceReinstall:$wantReinstall
                if ($syncRes.Output) { Write-Host $syncRes.Output.TrimEnd() }
                if ($syncRes.ExitCode -ne 0) {
                    Write-DarkLog "Asset-Sync im Prompt fehlgeschlagen (Exit=$($syncRes.ExitCode))." "ERROR"
                    exit $syncRes.ExitCode
                }
            }
        }

        if ($hasGraphicsIntent) {
            $reqTier = Resolve-SandboxGraphicsTier -Hint "$Target $textToProcess"
            Write-DarkLog "Intent 'Grafik/Stufe ($reqTier)' im Prompt erkannt. Optimiere video.ini, dx11.ini & CSP..." "INFO"
            $gfxSummary = Optimize-SandboxVideoAndCsp -Tier $reqTier
            Write-DarkLog "Grafik-Optimierung ($reqTier) angewendet: $gfxSummary" "SUCCESS"
            $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
            if ($hasCmKeyword -and -not $cmProc) {
                Ensure-SandboxCmReady -AcRoot "C:\AssettoCorsa"
                $cmPath = "C:\AssettoCorsa\Content Manager.exe"
                if (Test-Path $cmPath) {
                    $act = New-ScheduledTaskAction -Execute $cmPath -WorkingDirectory "C:\AssettoCorsa"
                    $prin = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
                    Register-ScheduledTask -TaskName "RunCM_GUI" -Action $act -Principal $prin -Force | Out-Null
                    Start-ScheduledTask -TaskName "RunCM_GUI"
                    Start-Sleep -Seconds 2
                }
            }
            $focused = Bring-ProcessWindowToForeground -ProcessNames @("acs", "acs_x86") -BorderlessFullscreen
            if (-not $hasSessionIntent) {
                $acsLive = [bool](Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue)
                $liveNote = if ($acsLive) { "`nHinweis zu laufender Session: video.ini / CSP-BASIC greifen erst nach acs.exe-Neustart; bei aktivem CSP laden graphics_adjustments.ini-Aenderungen (RenderScale/LODs) live nach." } else { "" }
                Write-Host "[Dark Agent @ Sandbox In-Container]`nGrafikstufe '$reqTier' angewendet: $gfxSummary`nFenster-Fokus (Borderless-Fullscreen): $focused$liveNote"
                return
            }
        }

        if ($hasCmKeyword -and -not ($didModInstall -and $hasSessionIntent)) {
            if ($didModInstall) {
                # Install-SandboxModContent hat CM bereits vorbereitet/gestartet
                return
            }
            Ensure-SandboxCmReady -AcRoot "C:\AssettoCorsa"
            Write-DarkLog "Intent 'LaunchCM' im Prompt erkannt." "INFO"
            $cmPath = "C:\AssettoCorsa\Content Manager.exe"
            if (Test-Path $cmPath) {
                $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
                if (-not $cmProc) {
                    $act = New-ScheduledTaskAction -Execute $cmPath -WorkingDirectory "C:\AssettoCorsa"
                    $prin = New-ScheduledTaskPrincipal -UserId $env:USERNAME -LogonType Interactive -RunLevel Highest
                    Register-ScheduledTask -TaskName "RunCM_GUI" -Action $act -Principal $prin -Force | Out-Null
                    Start-ScheduledTask -TaskName "RunCM_GUI"
                    Start-Sleep -Seconds 2
                    $cmProc = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
                }
                if ($cmProc) {
                    [void](Bring-ProcessWindowToForeground -ProcessNames @("Content Manager"))
                    Write-DarkLog "Content Manager im Gast (Session 1 / Display :8006) aktiv (PID: $($cmProc.Id -join ', '))." "SUCCESS"
                    Write-Host "[Dark Agent @ Sandbox In-Container]`nContent Manager im Gast aktiv (PID: $($cmProc.Id -join ', '))."
                } else {
                    Start-Process -FilePath $cmPath -WorkingDirectory "C:\AssettoCorsa" -ErrorAction SilentlyContinue
                    Write-DarkLog "Content Manager Start ausgefuehrt." "INFO"
                    Write-Host "[Dark Agent @ Sandbox In-Container]`nContent Manager Startkommando abgesetzt."
                }
            } else {
                Write-DarkLog "Content Manager nicht gefunden unter $cmPath" "ERROR"
                Write-Host "[Dark Agent @ Sandbox In-Container]`nFEHLER: Content Manager nicht gefunden unter $cmPath"
                exit 1
            }
            if (-not $hasSessionIntent) { return }
        } elseif ($hasInstallIntent -and -not $hasSessionIntent) {
            if (-not $didModInstall) {
                Write-Host "[Dark Agent @ Sandbox In-Container]`nAssets aus Host :ro in Sandbox installiert/synchronisiert."
            }
            return
        }

        if ($textToProcess -match "(?i)\b(stop|kill|beend).*\b(sessions?|ac|acs|replays?)\b" -or $textToProcess -match "^(?i)(stop|beende)\s*$") {
            Write-DarkLog "Intent 'StopSession' im Prompt erkannt." "INFO"
            Stop-Process -Name "acs", "acs_x86" -Force -ErrorAction SilentlyContinue
            Write-DarkLog "Assetto Corsa Session beendet." "SUCCESS"
            Write-Host "[Dark Agent @ Sandbox In-Container]`nAssetto Corsa Session beendet."
            return
        }

        if ($hasSessionIntent) {
            $decision = Resolve-DarkSessionDecision -PromptText $textToProcess -ExplicitTarget $Target
            Write-DarkLog "[DECISION] @dark waehlt Modus '$($decision.Mode)' | Grund: $($decision.Reason)" "SUCCESS"
            $reinvokeTarget = if ($decision.Mode -eq "replay" -and $decision.ReplayFile) { $decision.ReplayFile } else { $decision.Mode }
            $sessRes = Invoke-RunnerSubAction -SubAction "LaunchSession" -SubTarget $reinvokeTarget -SubPrompt $textToProcess -SubHandoffBase64 $EffectiveHandoffBase64 -SubDestRootOverride $DestRootOverride
            if ($sessRes.Output) { Write-Host $sessRes.Output.TrimEnd() }
            exit $sessRes.ExitCode
        }

        if ($textToProcess -match "^(?i)status") {
            Write-DarkLog "Intent 'Status' im Prompt erkannt." "INFO"
            $acs = Get-Process -Name "acs", "acs_x86" -ErrorAction SilentlyContinue
            $cm = Get-Process -Name "Content Manager" -ErrorAction SilentlyContinue
            $roMountsOk = (Test-Path "\\host.lan\Data\Original_AC_Content") -and (Test-Path "\\host.lan\Data\Original_AC_Downloads")
            $statLines = @(
                "[Dark Agent @ Sandbox In-Container] Status-Bericht:"
                "Sim-Prozess: $(if ($acs) { 'Aktiv (PID ' + ($acs.Id -join ',') + ')' } else { 'Inaktiv' })"
                "Content Manager: $(if ($cm) { 'Aktiv (PID ' + ($cm.Id -join ',') + ')' } else { 'Inaktiv' })"
                "Read-Only Host-Mounts (Original_AC_*): $(if ($roMountsOk) { 'ONLINE (CM-Direktinstallation bereit)' } else { 'PRUEFEN' })"
                "Gast-Uhrzeit: $(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') ($((Get-TimeZone).DisplayName))"
            )
            Write-Host ($statLines -join "`r`n")
            return
        }

        # Lokale/Cloud KI-Auswertung nur fuer reine Analyse-Prompts ueber Schaltweiche (`ollama` | `auto` | `gemini`), ansonsten ehrliche Gap-Meldung
        $isReadOnlyAnalysis = $textToProcess -match "(?i)\b(analy|erklaer|erklär|warum|auswert|empfehl|bericht|diagnos)\w*\b"
        if ($isReadOnlyAnalysis) {
            $llmCfg = Get-DarkLlmSwitchConfig
            $sysPrompt = "Du bist Dark Agent (@dark), der isolierte In-Container-Testspezialist in der Windows-11-Sandbox (C:\AssettoCorsa) unter Fuehrung von @light. Du hast rein lesenden Zugriff (READ-ONLY) auf \\host.lan\Data\Original_AC_*. Antworte kurz, praezise auf Deutsch und erfinde niemals nicht gemessene Werte."

            if ($llmCfg.mode -eq "gemini") {
                try {
                    Write-DarkLog "Schaltweiche 'gemini' -> nutze StrikerPi Gemini-Bridge ($($llmCfg.gemini_model))..." "INFO"
                    $gResp = Invoke-DarkGeminiViaPitwall -Model $llmCfg.gemini_model -SystemInstruction $sysPrompt -UserInput $textToProcess
                    if ($gResp -and $gResp.text) {
                        $ans = ([string]$gResp.text).Trim()
                        Write-Host "[Dark Agent @ Sandbox // Google Gemini ($($llmCfg.gemini_model))]`r`n$ans"
                        Write-DarkLog "Gemini Analyse ($($llmCfg.gemini_model)) abgeschlossen." "SUCCESS"
                        return
                    }
                } catch {
                    Write-DarkLog "Gemini-Bridge Fehler: $($_.Exception.Message)" "WARN"
                }
            }

            if ($llmCfg.mode -in @("ollama", "auto")) {
                $darkPolGpuAllowed = $llmCfg.gpu_background_allowed
                $darkCyborgAllowed = $llmCfg.sarah_cyborg_gpu_allowed
                $darkProf = $null
                $darkProfFile = "\\host.lan\Data\scripts\ollama_gpu_profiles.json"
                if (Test-Path $darkProfFile) {
                    try { $darkProf = Get-Content -Path $darkProfFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch {}
                }
                $candList = [System.Collections.Generic.List[object]]::new()
                if ($darkCyborgAllowed) {
                    $candList.Add(@{ url = "http://192.168.178.172:11434"; node = "cyborg" })
                    $candList.Add(@{ url = "http://192.168.178.145:11434"; node = "cyborg" })
                }
                if ($darkPolGpuAllowed) {
                    $candList.Add(@{ url = "http://192.168.178.68:11434"; node = "simracer" })
                }
                foreach ($cand in $candList) {
                    $candOllama = $cand.url
                    $candNode = $cand.node
                    try {
                        $tags = Invoke-RestMethod -Uri "$candOllama/api/tags" -TimeoutSec 2 -ErrorAction Stop
                        if ($tags -and $tags.models) {
                            $avail = @($tags.models | ForEach-Object { [string]$_.name })
                            if ($candNode -eq "cyborg") {
                                $chosenModel = if ($avail -contains "qwen3.5:4b") { "qwen3.5:4b" } elseif ($avail -contains "gemma4:e4b") { "gemma4:e4b" } else { $avail[0] }
                                $chosenCtx = 16384
                            } else {
                                $chosenModel = if ($textToProcess -match "(?i)(ini|code|python|script|lua|csp|cfg|error|fehler)" -and ($avail -contains "qwen2.5-coder:14b")) {
                                    "qwen2.5-coder:14b"
                                } elseif ($avail -contains "qwen3.5:9b") {
                                    "qwen3.5:9b"
                                } elseif ($avail -contains "gemma4:12b") {
                                    "gemma4:12b"
                                } else {
                                    $avail[0]
                                }
                                $chosenCtx = 65536
                            }
                            if ($darkProf -and $darkProf.nodes -and $darkProf.nodes.$candNode -and $darkProf.nodes.$candNode.models -and $darkProf.nodes.$candNode.models.$chosenModel) {
                                $recCtx = $darkProf.nodes.$candNode.models.$chosenModel.recommended_num_ctx
                                if ($recCtx) { $chosenCtx = [int]$recCtx }
                            }
                            Write-DarkLog "Nutze LAN-Ollama ($candNode @ $candOllama -> $chosenModel, num_ctx=$chosenCtx) fuer Offline-Analyse im Gast..." "INFO"
                            $reqBody = (@{
                                model   = $chosenModel
                                prompt  = "$sysPrompt`n`nAufgabe: $textToProcess"
                                stream  = $false
                                think   = $false
                                options = @{ temperature = 0.1; num_ctx = [Math]::Min($chosenCtx, 16384); num_predict = 1024 }
                            } | ConvertTo-Json -Depth 4 -Compress)
                            $llmResp = Invoke-RestMethod -Uri "$candOllama/api/generate" -Method Post -ContentType "application/json; charset=utf-8" -Body ([System.Text.Encoding]::UTF8.GetBytes($reqBody)) -TimeoutSec 120 -ErrorAction Stop
                            if ($llmResp -and $llmResp.response) {
                                $ans = ([string]$llmResp.response).Trim()
                                Write-Host "[Dark Agent @ Sandbox // Offline-Ollama ($candNode/$chosenModel)]`r`n$ans"
                                Write-DarkLog "Offline-Ollama Analyse ($candNode/$chosenModel) abgeschlossen." "SUCCESS"
                                return
                            }
                        }
                    } catch {
                        Write-DarkLog "LAN-Ollama Fehler ($candNode/$candOllama): $($_.Exception.Message)" "WARN"
                    }
                }
                if ($llmCfg.mode -eq "auto") {
                    try {
                        Write-DarkLog "Hybrid-Fallback: LAN-Ollama nicht verfuegbar -> StrikerPi Gemini-Bridge ($($llmCfg.gemini_model))..." "INFO"
                        $gResp = Invoke-DarkGeminiViaPitwall -Model $llmCfg.gemini_model -SystemInstruction $sysPrompt -UserInput $textToProcess
                        if ($gResp -and $gResp.text) {
                            $ans = ([string]$gResp.text).Trim()
                            Write-Host "[Dark Agent @ Sandbox // Hybrid-Fallback Google Gemini ($($llmCfg.gemini_model))]`r`n$ans"
                            Write-DarkLog "Hybrid-Fallback Gemini Analyse ($($llmCfg.gemini_model)) abgeschlossen." "SUCCESS"
                            return
                        }
                    } catch {
                        Write-DarkLog "Hybrid-Fallback Gemini-Bridge Fehler: $($_.Exception.Message)" "WARN"
                    }
                }
            }
        }

        $gapPayload = @{
            error_code = "TOOL_MISSING"
            missing_tools = @("dark_custom_handler")
            missing_competencies = @("Kein passender Sandbox-Handler in dark/runner.ps1")
            proposal = @{
                tool_name = "dark_new_sandbox_action"
                target_agent = "dark"
                description = "Neuer Sandbox-Handler fuer: $textToProcess"
                parameters = @("target", "dry_run")
                risk_class = "mutating"
                priming_addition = "Erweitere memories/sandbox/toolbox.json und dark/runner.ps1"
                verification_check = "@light prueft Exit-Code und dark-status.json"
            }
        } | ConvertTo-Json -Depth 5 -Compress

        $responseLines = @(
            "[Dark Agent @ Sandbox In-Container]"
            "[MISSING CAPABILITY] Kein ausfuehrbares Werkzeug fuer diesen Auftrag in der Sandbox."
            "Prompt: $textToProcess"
            "Unterstuetzte Befehle: 'Status', 'ListContent', 'ReadLogs', 'ValidateSetups', 'ApplyPreset', 'LaunchCM', 'StopCM', 'InstallModContent', 'SyncCoreAssets', 'SetSession', 'LaunchSession', 'StopSession', 'SetTimezone'"
            "CAPABILITY_GAP_JSON:$gapPayload"
        )
        $resultText = $responseLines -join "`r`n"
        Write-Host $resultText
        Write-DarkLog "Auftrag ohne passendes Sandbox-Tool an @light zurueckgemeldet: $textToProcess" "WARN"
        exit 2
    }
}

