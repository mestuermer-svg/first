param([switch]$ClientMode)

# Singleton-Sicherung: Beende eventuelle vorherige Host-Worker-Instanzen dieses Skripts (nur im Host-Modus)
$myPid = $PID
$parentPid = (Get-CimInstance Win32_Process -Filter "ProcessId = $myPid" -ErrorAction SilentlyContinue).ParentProcessId
if (-not $ClientMode) {
    Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" -ErrorAction SilentlyContinue | Where-Object {
        $_.ProcessId -ne $myPid -and
        $_.ProcessId -ne $parentPid -and
        $_.CommandLine -match "start_light_terminal\.ps1" -and
        $_.CommandLine -notmatch "-ClientMode"
    } | ForEach-Object {
        Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
    }
}

$script:lastWorkerCheck = [datetime]::MinValue
$script:cachedHostWorkerActive = $false
function Test-HostLightWorkerActive {
    if (-not $ClientMode) { return $false }
    if (([datetime]::UtcNow - $script:lastWorkerCheck).TotalSeconds -ge 10) {
        $script:lastWorkerCheck = [datetime]::UtcNow
        $script:cachedHostWorkerActive = @(Get-CimInstance Win32_Process -Filter "Name='powershell.exe' OR Name='pwsh.exe'" -ErrorAction SilentlyContinue | Where-Object {
            $_.ProcessId -ne $myPid -and
            $_.CommandLine -match "start_light_terminal\.ps1" -and
            $_.CommandLine -notmatch "-ClientMode"
        }).Count -gt 0
    }
    return $script:cachedHostWorkerActive
}

$Host.UI.RawUI.WindowTitle = "LIGHT AGENT // Software, Content & Docker Hub (SimRacer 192.168.178.68)"
$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Yellow"
Clear-Host

try { [Console]::CursorVisible = $false } catch {}

$esc = [char]27
$bel = [char]7
$sharedRoot  = if (Test-Path "C:\ac-sandbox\shared") { "C:\ac-sandbox\shared" } else { "D:\ac-sandbox\shared" }
$lightLogDir = "$sharedRoot\agents\light\logs"
$feedbackHelper = Join-Path $PSScriptRoot "..\core\agent_terminal_feedback.ps1"
if (Test-Path $feedbackHelper) { . $feedbackHelper }
$charPanelHelper = Join-Path $sharedRoot "scripts\agent_character_panel.ps1"
if (Test-Path $charPanelHelper) { . $charPanelHelper }
if (-not (Test-Path $lightLogDir)) { New-Item -ItemType Directory -Path $lightLogDir -Force | Out-Null }

function Get-TermWidth {
    if (Get-Command Get-SafeAgentTermWidth -ErrorAction SilentlyContinue) { return (Get-SafeAgentTermWidth) }
    $rawW = 80
    try { $rawW = $Host.UI.RawUI.WindowSize.Width } catch {}
    return [Math]::Max(34, [Math]::Min(220, $rawW))
}

function Out-PaddedLine {
    param([string]$Text, [ConsoleColor]$Color = [ConsoleColor]::White)
    if (Get-Command Write-FittedAgentLine -ErrorAction SilentlyContinue) {
        Write-FittedAgentLine -Text $Text -Color $Color
        return
    }
    $w = Get-TermWidth
    $padW = [Math]::Max(12, $w - 1)
    if ($Text.Length -gt $padW) { $Text = $Text.Substring(0, $padW) }
    $padded = $Text.PadRight($padW)
    Write-Host "$esc[2K$padded" -ForegroundColor $Color
}

function Out-LinkHeaderLine {
    param([string]$Prefix, [string]$LinkText, [string]$LinkUri, [string]$Suffix, [ConsoleColor]$Color = [ConsoleColor]::DarkCyan)
    $w = Get-TermWidth
    $padW = [Math]::Max(12, $w - 1)
    $visibleText = "$Prefix$LinkText$Suffix"
    if ($visibleText.Length -gt $padW) {
        $Prefix = "  LOG ("
        $Suffix = ")"
        $visibleText = "$Prefix$LinkText$Suffix"
    }
    if ($visibleText.Length -gt $padW) {
        Out-PaddedLine $visibleText $Color
        return
    }
    $padLen = [Math]::Max(0, $padW - $visibleText.Length)
    $padSpaces = " " * $padLen
    $oscLink = "$esc]8;;$LinkUri$bel$esc[4m$LinkText$esc[24m$esc]8;;$bel"
    Write-Host "$esc[2K$Prefix$oscLink$Suffix$padSpaces" -ForegroundColor $Color
}

function Draw-FixedHeader {
    $asciiLines = @(
        '   _     ___ ____ _   _ _____      _    ____ _____ _   _ _____ '
        '  | |   |_ _/ ___| | | |_   _|    / \  / ___| ____| \ | |_   _|'
        '  | |    | | |  _| |_| | | |     / _ \| |  _|  _| |  \| | | |  '
        '  | |___ | | |_| |  _  | | |    / ___ \ |_| | |___| |\  | | |  '
        '  |_____|___\____|_| |_| |_|   /_/   \_\____|_____|_| \_| |_|  '
    )
    if (Get-Command Render-ResponsiveAgentBanner -ErrorAction SilentlyContinue) {
        Render-ResponsiveAgentBanner -AgentName "LIGHT AGENT" -FullAsciiLines $asciiLines `
            -Subtitle "DOCKER HOST & CONTAINER ORCHESTRATOR // SimRacer Workstation (192.168.178.68)" `
            -RoleLine "Rolle: Container-Lifecycle, Ports (8006, 3390, 2222), SMB-Mounts & Handshake" `
            -BannerColor DarkYellow -TitleColor Yellow -SubColor Gray
        return
    }
    try { [Console]::SetCursorPosition(0, 0) } catch {}
    foreach ($bl in $asciiLines) { Out-PaddedLine $bl DarkYellow }
}

Draw-FixedHeader

$logHistory = [System.Collections.Generic.List[string]]::new()
function Add-LogMsg {
    param([string]$Msg)
    $time = Get-Date -Format "HH:mm:ss"
    $line = "[$time] $Msg"
    $logHistory.Add($line)
    if ($logHistory.Count -gt 30) { $logHistory.RemoveAt(0) }
    if ($lightLogDir) {
        try { Add-Content -Path (Join-Path $lightLogDir "light_$(Get-Date -Format 'yyyyMMdd').log") -Value $line -Encoding UTF8 -ErrorAction SilentlyContinue } catch {}
    }
}

$lastResponse = [ordered]@{
    TaskId = ""
    Status = "Bereit"
    Time   = (Get-Date -Format "HH:mm:ss")
    Lines  = @("(Warte auf ersten Auftrag oder Eingabe)")
}
$pendingReply = $null

function Out-WrappedResponse {
    param([string[]]$Lines, [ConsoleColor]$Color = [ConsoleColor]::White, [int]$MaxLines = 8)
    $w = Get-TermWidth
    $maxContent = [Math]::Max(20, $w - 8)
    $wrapped = [System.Collections.Generic.List[string]]::new()
    foreach ($raw in $Lines) {
        $txt = [string]$raw
        if ([string]::IsNullOrWhiteSpace($txt)) { continue }
        while ($txt.Length -gt $maxContent) {
            $splitIdx = $txt.LastIndexOf(' ', $maxContent)
            if ($splitIdx -lt 12) { $splitIdx = $maxContent }
            $wrapped.Add($txt.Substring(0, $splitIdx).TrimEnd())
            $txt = $txt.Substring($splitIdx).TrimStart()
        }
        if ($txt.Length -gt 0) { $wrapped.Add($txt) }
    }
    if ($wrapped.Count -eq 0) { $wrapped.Add("(Keine Textausgabe)") }
    $shown = 0
    foreach ($wl in $wrapped) {
        if ($shown -ge $MaxLines) {
            Out-PaddedLine "    ... ($($wrapped.Count - $MaxLines) weitere Zeile(n) in Outbox)" DarkGray
            break
        }
        Out-PaddedLine "    > $wl" $Color
        $shown++
    }
}

function Show-ImmediateAnswer {
    param([string]$Title, [string]$Status, [string[]]$Lines)
    $c = if ($Status -match "Success|Handshake") { [ConsoleColor]::Green } elseif ($Status -eq "Pending") { [ConsoleColor]::Yellow } else { [ConsoleColor]::Red }
    Write-Host ""
    Write-Host "================ [ $Title | Status: $Status ] ================" -ForegroundColor $c
    foreach ($l in $Lines) {
        Write-Host "  $l" -ForegroundColor White
    }
    Write-Host "=================================================================" -ForegroundColor DarkYellow
    Start-Sleep -Seconds 2
}

function Wait-LightHandshake {
    param([string]$OutboxDir, [string]$TaskId, [string]$AgentLabel, [int]$TimeoutMs = 15000)
    if (Get-Command Invoke-EnsureAgentWorkerOnline -ErrorAction SilentlyContinue) {
        Invoke-EnsureAgentWorkerOnline -TargetAgent $AgentLabel
    }
    $expectedResult = Join-Path $OutboxDir "result_$TaskId.json"
    $waitSw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($waitSw.ElapsedMilliseconds -lt $TimeoutMs) {
        if (Test-Path $expectedResult) {
            try {
                $resData = Get-Content -Path $expectedResult -Raw -Encoding UTF8 | ConvertFrom-Json
                $outText = if ($resData.output) { [string]$resData.output } else { "(Erledigt)" }
                $outLines = @("[ANTWORT VON $($AgentLabel.ToUpper())]") + ($outText -split "`r?`n" | Where-Object { $_.Trim() -ne "" })
                $script:lastResponse.TaskId = $TaskId
                $script:lastResponse.Status = "Handshake: $($resData.status)"
                $script:lastResponse.Time   = (Get-Date -Format "HH:mm:ss")
                $script:lastResponse.Lines  = $outLines
                $script:pendingReply = $null
                Add-LogMsg "[HANDSHAKE ERFOLGREICH] ${AgentLabel}: $($resData.status)"
                Show-ImmediateAnswer -Title "ANTWORT VON $AgentLabel" -Status "Handshake: $($resData.status)" -Lines $outLines
                return $true
            } catch { Start-Sleep -Milliseconds 50 }
        }
        Start-Sleep -Milliseconds 50
    }
    $pendingLines = @("Auftrag $TaskId an $AgentLabel uebergeben (Wartet auf Rueckmeldung in Outbox).")
    $script:lastResponse.TaskId = $TaskId
    $script:lastResponse.Status = "Pending"
    $script:lastResponse.Time   = (Get-Date -Format "HH:mm:ss")
    $script:lastResponse.Lines  = $pendingLines
    $script:pendingReply = @{ TaskId = $TaskId; OutboxDir = $OutboxDir; AgentLabel = $AgentLabel }
    Add-LogMsg "[HANDSHAKE PENDING] $AgentLabel verarbeitet $TaskId im Hintergrund."
    Show-ImmediateAnswer -Title "WARTEND AUF $AgentLabel" -Status "Pending" -Lines $pendingLines
    return $false
}

Add-LogMsg "Light Agent Host-Terminal initialisiert."
Add-LogMsg "Docker Desktop Engine-Monitoring aktiv."
Add-LogMsg "Netzwerkbruecke & Handshake-Queue ueberwacht."

# Shared Root ermitteln (Bevorzuge C:, da SMB/Docker/Sandbox auf C:\ac-sandbox\shared laufen)
$sharedRoot = if (Test-Path "C:\ac-sandbox\shared") { "C:\ac-sandbox\shared" } else { "D:\ac-sandbox\shared" }
$darkInboxDir = "$sharedRoot\agents\dark\inbox"
$darkOutboxDir = "$sharedRoot\agents\dark\outbox"

$lightInboxDir     = "$sharedRoot\agents\light\inbox"
$lightOutboxDir    = "$sharedRoot\agents\light\outbox"
$lightLogDir       = "$sharedRoot\agents\light\logs"
$lightApprovalsDir = "$sharedRoot\agents\light\approvals"
$generalInboxDir   = "$sharedRoot\agents\general-SIM\inbox"
$generalOutboxDir  = "$sharedRoot\agents\general-SIM\outbox"
$pitwallPolicyFile = "$sharedRoot\agents\general-SIM\pitwall_control_policy.json"
$fallbackPolicyFile = "$sharedRoot\agents\general-SIM\approval_policy.json"

foreach ($d in @($lightInboxDir, $lightOutboxDir, $lightLogDir, $lightApprovalsDir, $generalInboxDir, $generalOutboxDir)) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
}

function Get-PitwallControlPolicy {
    $res = [ordered]@{
        mode                     = "MANUAL"
        agents_paused            = $false
        gpu_background_allowed   = $true
        sarah_cyborg_gpu_allowed = $true
        llm_backend              = "ollama"
        llm_gemini_model         = "gemini-3.8-flash"
        agent_llm_backends       = @{}
        agent_states             = @{}
        mandate_expired          = $false
        categories               = @{
            session_presets    = "ASK_USER"
            sandbox_dark_tasks = "ASK_USER"
            sandbox_lifecycle  = "ASK_USER"
            content_sync       = "ASK_USER"
            rig_actions        = "ASK_USER"
        }
    }
    if (Test-Path $pitwallPolicyFile) {
        try {
            $p = Get-Content -Path $pitwallPolicyFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($p.mode) { $res.mode = ([string]$p.mode).ToUpper() }
            if ($null -ne $p.agents_paused) { $res.agents_paused = [bool]$p.agents_paused }
            if ($null -ne $p.gpu_background_allowed) { $res.gpu_background_allowed = [bool]$p.gpu_background_allowed }
            if ($null -ne $p.sarah_cyborg_gpu_allowed) { $res.sarah_cyborg_gpu_allowed = [bool]$p.sarah_cyborg_gpu_allowed }
            if ($p.llm_backend) { $res.llm_backend = ([string]$p.llm_backend).ToLower() }
            if ($p.llm_gemini_model) { $res.llm_gemini_model = [string]$p.llm_gemini_model }
            if ($p.agent_llm_backends) {
                foreach ($prop in $p.agent_llm_backends.PSObject.Properties) {
                    $res.agent_llm_backends[$prop.Name.ToLower()] = ([string]$prop.Value).ToLower()
                }
            }
            if ($p.agent_states) {
                foreach ($prop in $p.agent_states.PSObject.Properties) {
                    $res.agent_states[$prop.Name.ToLower()] = ([string]$prop.Value).ToLower()
                }
            }
            if ($p.mandate_expires_at) {
                try {
                    $exp = [datetimeoffset]::Parse([string]$p.mandate_expires_at)
                    if ($exp -lt [datetimeoffset]::Now) { $res.mandate_expired = $true }
                } catch {}
            }
            if ($p.categories) {
                foreach ($prop in $p.categories.PSObject.Properties) {
                    $res.categories[$prop.Name] = ([string]$prop.Value).ToUpper()
                }
            }
            return [PSCustomObject]$res
        } catch {}
    }
    if (Test-Path $fallbackPolicyFile) {
        try {
            $fp = Get-Content -Path $fallbackPolicyFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($fp.mode) { $res.mode = ([string]$fp.mode).ToUpper() }
        } catch {}
    }
    return [PSCustomObject]$res
}

function Get-EffectiveLlmBackendForAgent {
    param($Policy, [string]$TargetAgent = "light")
    $ag = ($TargetAgent -replace "^@", "").ToLowerInvariant()
    if ($Policy -and $Policy.agent_llm_backends -and $Policy.agent_llm_backends.ContainsKey($ag)) {
        $ov = ([string]$Policy.agent_llm_backends[$ag]).ToLowerInvariant()
        if ($ov -in @("ollama", "auto", "gemini")) { return $ov }
    }
    $g = if ($Policy -and $Policy.llm_backend) { ([string]$Policy.llm_backend).ToLowerInvariant() } else { "ollama" }
    if ($g -in @("ollama", "auto", "gemini")) { return $g }
    return "ollama"
}

function Get-LightTaskCategory {
    param([string]$Prompt = "", [string]$Action = "", [string]$TargetAgent = "light")
    $txt = "$Action $Prompt".ToLowerInvariant()
    if ($txt -match "(?i)(\.agent\.md|agents\.md|approval_policy\.json|pitwall_control_policy\.json|wheel_write_release\.json|settings\.json|mcp\.json|code-workspace|skill\.md)") {
        return "change_freeze_locked"
    }
    if ($TargetAgent -eq "rig" -or $txt -match "(?i)\b(vr|steamvr|fanatec|fanalab|ffb|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b") {
        return "rig_actions"
    }
    if ($Action -in @("SetSession", "ConfigureSession", "SetCar", "ConfigureCar", "SetTrack", "ConfigureTrack", "LaunchHostReplay", "PlayHostReplay", "MeasureHostFps", "StopHostReplay", "StopHostSession") -or $txt -match "(?i)(set-session|set-car|set-track|session|preset|profil|csp|race\.ini|video|replay)") {
        return "session_presets"
    }
    if ($txt -match "(?i)\b(docker|sandbox\s*(start|stop|pause|resume|restart)|container|compose)\b") {
        return "sandbox_lifecycle"
    }
    if ($Action -in @("ProvideAcCoreData", "ProvideAcContent", "SyncCoreAssets") -or $txt -match "(?i)(sync|provide|core|sfx|cm-github-sync|paket|asset)") {
        return "content_sync"
    }
    return "sandbox_dark_tasks"
}

function Test-LightDelegatedApproval {
    param([string]$Prompt = "", [string]$Action = "", [string]$TargetAgent = "light", $Policy = $null)
    if (-not $Policy) { $Policy = Get-PitwallControlPolicy }
    $cat = Get-LightTaskCategory -Prompt $Prompt -Action $Action -TargetAgent $TargetAgent

    if ($Policy.agents_paused) {
        return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $true; GpuBlocked = $false; Category = $cat; ApprovedBy = ""; Reason = "[PAUSE AKTIV - PITWALL] Verbund pausiert; Auftrag wird nicht gestartet." }
    }
    if ($cat -eq "change_freeze_locked") {
        return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $false; Category = $cat; ApprovedBy = ""; Reason = "[CHANGE-FREEZE] Agenten-/System-Konfigurationsdateien sind dauerhaft gesperrt." }
    }
    $wheelTopic = ("$Action $Prompt" -match "(?i)(lenkrad|wheelbase|wheel\s*base|fanatec|fanalab|\bffb\b|ff_gain|wheel_max_nm|controls\.ini|ffb_tweaks|ff_post_process|assetto_corsa\.ini|min_ff|center_boost|steer_lock|range_compression|\.lut|drehmoment|lenkkraft|kraft|kr(?:[aä]|ae)fte|d(?:[aä]|ae)mpfer)")
    $wheelMutIntent = ("$Action $Prompt" -match "(?i)((?:[aä]|ae)nder|setz|stell|erh(?:[oö]|oe)h|reduzier|senk|anpass|optimi|kalibr|aktivier|deaktivier|schreib|(?:[uü]|ue)berschreib|modif|apply|update|change|set|increase|decrease|tune|deploy|flash|reset|override|write|parameter)") -or ($Action -match "(?i)(DeployPitfile|Wheel|FFB|Steering)")
    if ($wheelTopic -and $wheelMutIntent) {
        if ($TargetAgent.ToLowerInvariant() -ne "rig") {
            return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $false; Category = "wheel_safety_locked"; ApprovedBy = ""; Reason = "[FANATEC/FFB SCHREIBSPERRE] Nur @rig darf nach expliziter manueller Pitwall-Freigabe ausserhalb aktiver Sessions FFB-Parameter pruefen/schreiben (@$TargetAgent gesperrt)." }
        }
        $sessProcs = @(Get-Process -Name "acs", "acs_x86", "Content Manager", "vrserver", "vrmonitor", "vrcompositor", "vrdashboard" -ErrorAction SilentlyContinue)
        if ($sessProcs.Count -gt 0) {
            return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $false; Category = "wheel_safety_locked"; ApprovedBy = ""; Reason = "[ACTIVE_SESSION_HARD_LOCKED] Aktive AC-/CM-/VR-Session erkannt – Lenkrad-/FFB-Schreibzugriff absolut gesperrt." }
        }
        $rootDir = if ($sharedRoot) { $sharedRoot } else { "C:\ac-sandbox\shared" }
        $wrFile = Join-Path $rootDir "agents\rig\wheel_write_release.json"
        $wrValid = $false
        if (Test-Path $wrFile) {
            try {
                $wrObj = Get-Content -Path $wrFile -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($wrObj.manual_write_enabled -eq $true) {
                    if ($wrObj.expires_at_utc) {
                        $expDt = [datetimeoffset]::Parse([string]$wrObj.expires_at_utc)
                        if ($expDt -gt [datetimeoffset]::UtcNow) { $wrValid = $true }
                    } else {
                        $wrValid = $true
                    }
                }
            } catch { $wrValid = $false }
        }
        if (-not $wrValid) {
            return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $false; Category = "wheel_safety_locked"; ApprovedBy = ""; Reason = "[RIG_MANUAL_RELEASE_REQUIRED] Manuelle Pitwall-Freigabe fuer @rig Lenkrad-/FFB-Parameter steht auf GESPERRT (oder ist abgelaufen)." }
        }
        $rigCatPol = if ($Policy.categories.ContainsKey("rig_actions")) { $Policy.categories["rig_actions"] } else { "ASK_USER" }
        if ($rigCatPol -eq "LOCKED") {
            return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $false; Category = "rig_actions"; ApprovedBy = ""; Reason = "[KATEGORIE GESPERRT] Kategorie 'rig_actions' ist in der Pitwall auf LOCKED gesetzt." }
        }
        if ($Policy.mode -in @("AUTO", "DELEGATED") -and (-not $Policy.mandate_expired)) {
            return [PSCustomObject]@{ Allowed = $true; Blocked = $false; Paused = $false; GpuBlocked = $false; Category = "rig_actions"; ApprovedBy = "Pitwall_RigWheelRelease"; Reason = "Manuelle @rig Pitwall-Freigabe aktiv (Offline-Schutz + Anti-Kickback + Fahrer-Token greifen in @rig)" }
        }
    }
    $effLlm = Get-EffectiveLlmBackendForAgent -Policy $Policy -TargetAgent $TargetAgent
    if (-not $Policy.gpu_background_allowed -and ($Prompt -match "(?i)\b(ollama|llm|gpu|vram|benchmark|render|background|hintergrund)\b" -or $Action -match "(?i)gpu|ollama|background")) {
        $cloudBypassReady = $false
        if ($Prompt -notmatch "(?i)\b(benchmark|render)\b") {
            if ($effLlm -eq "gemini") {
                $cloudBypassReady = $true
            } elseif ($effLlm -eq "auto") {
                try {
                    $st = Invoke-RestMethod -Uri "http://192.168.178.86:8080/api/llm/status" -TimeoutSec 2 -ErrorAction Stop
                    if ($st -and $st.gemini_ready -eq $true) { $cloudBypassReady = $true }
                } catch {}
            }
        }
        $cyborgReady = $false
        if (-not $cloudBypassReady -and $Policy.sarah_cyborg_gpu_allowed -and $Prompt -notmatch "(?i)\b(benchmark|render)\b") {
            foreach ($cybUrl in @("http://192.168.178.172:11434", "http://192.168.178.145:11434")) {
                try {
                    $null = Invoke-RestMethod -Uri "$cybUrl/api/tags" -TimeoutSec 2 -ErrorAction Stop
                    $cyborgReady = $true
                    break
                } catch {}
            }
        }
        if (-not $cloudBypassReady -and -not $cyborgReady) {
            return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $true; Category = $cat; ApprovedBy = ""; Reason = "[GPU GESPERRT - PITWALL] 5070 Ti gesperrt und weder Cyborg RTX 5060 noch Gemini Cloud aktiv." }
        }
    }
    if ($TargetAgent -eq "light" -and ($Prompt -match "^(status|help|\?)$" -or $Action -in @("Status", "GetStatus"))) {
        return [PSCustomObject]@{ Allowed = $true; Blocked = $false; Paused = $false; GpuBlocked = $false; Category = $cat; ApprovedBy = "LightStatusReadOnly"; Reason = "Status-Abfrage" }
    }

    $catPolicy = if ($Policy.categories.ContainsKey($cat)) { $Policy.categories[$cat] } else { "ASK_USER" }
    if ($catPolicy -eq "LOCKED") {
        return [PSCustomObject]@{ Allowed = $false; Blocked = $true; Paused = $false; GpuBlocked = $false; Category = $cat; ApprovedBy = ""; Reason = "[KATEGORIE GESPERRT] Kategorie '$cat' ist in der Pitwall auf LOCKED gesetzt." }
    }
    if ($Policy.mode -eq "AUTO") {
        return [PSCustomObject]@{ Allowed = $true; Blocked = $false; Paused = $false; GpuBlocked = $false; Category = $cat; ApprovedBy = "GeneralAgent_AutoPolicy"; Reason = "Globaler AUTO-Modus" }
    }
    if ($Policy.mode -eq "DELEGATED" -and $catPolicy -eq "LIGHT_AUTO" -and (-not $Policy.mandate_expired)) {
        return [PSCustomObject]@{ Allowed = $true; Blocked = $false; Paused = $false; GpuBlocked = $false; Category = $cat; ApprovedBy = "LightAgent_Delegated"; Reason = "Delegiertes Light-Mandat ($cat)" }
    }
    return [PSCustomObject]@{ Allowed = $false; Blocked = $false; Paused = $false; GpuBlocked = $false; Category = $cat; ApprovedBy = ""; Reason = "Erfordert General/Pitwall-Freigabe ($cat)" }
}

function Update-HostCoordinationProtocol {
    param(
        [string]$Agent = "light",
        [string]$TaskId,
        [string]$Status,
        [string]$Action = "ProcessPrompt",
        [string]$Summary = "",
        [string]$PeerAck = "",
        [string]$EventType = "task_completed"
    )
    try {
        $coordStateFile = Join-Path $sharedRoot "agents\host_coordination_state.json"
        $coordLogDir    = Join-Path $sharedRoot "agents\general-SIM\logs"
        $coordLogFile   = Join-Path $coordLogDir "host_coordination_protocol.jsonl"
        if (-not (Test-Path $coordLogDir)) { New-Item -ItemType Directory -Path $coordLogDir -Force | Out-Null }

        $ts = Get-Date -Format "o"
        $state = [ordered]@{
            schema_version = 1
            host           = "SimRacer (192.168.178.68)"
            updated_at     = $ts
            light          = [ordered]@{ last_task_id = ""; status = ""; action = ""; summary = ""; timestamp = ""; ack_by_rig = $false }
            rig            = [ordered]@{ last_task_id = ""; status = ""; action = ""; summary = ""; timestamp = ""; ack_by_light = $false }
        }
        if (Test-Path $coordStateFile) {
            try {
                $existing = Get-Content -Path $coordStateFile -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($existing.light) {
                    $state.light.last_task_id = [string]$existing.light.last_task_id
                    $state.light.status       = [string]$existing.light.status
                    $state.light.action       = [string]$existing.light.action
                    $state.light.summary      = [string]$existing.light.summary
                    $state.light.timestamp    = [string]$existing.light.timestamp
                    $state.light.ack_by_rig   = [bool]$existing.light.ack_by_rig
                }
                if ($existing.rig) {
                    $state.rig.last_task_id = [string]$existing.rig.last_task_id
                    $state.rig.status       = [string]$existing.rig.status
                    $state.rig.action       = [string]$existing.rig.action
                    $state.rig.summary      = [string]$existing.rig.summary
                    $state.rig.timestamp    = [string]$existing.rig.timestamp
                    $state.rig.ack_by_light = [bool]$existing.rig.ack_by_light
                }
            } catch {}
        }

        if ($Agent -eq "light") {
            $state.light.last_task_id = $TaskId
            $state.light.status       = $Status
            $state.light.action       = $Action
            $state.light.summary      = $Summary
            $state.light.timestamp    = $ts
            $state.light.ack_by_rig   = $false
            if ($PeerAck -eq "rig") { $state.rig.ack_by_light = $true }
        } elseif ($Agent -eq "rig") {
            $state.rig.last_task_id = $TaskId
            $state.rig.status       = $Status
            $state.rig.action       = $Action
            $state.rig.summary      = $Summary
            $state.rig.timestamp    = $ts
            $state.rig.ack_by_light = ($PeerAck -eq "light")
        }

        [System.IO.File]::WriteAllText($coordStateFile, ($state | ConvertTo-Json -Depth 6), ([System.Text.UTF8Encoding]::new($false)))
        $evt = [ordered]@{
            timestamp  = $ts
            event_type = $EventType
            agent      = $Agent
            peer_ack   = $PeerAck
            task_id    = $TaskId
            action     = $Action
            status     = $Status
            summary    = $Summary
        } | ConvertTo-Json -Depth 4 -Compress
        [System.IO.File]::AppendAllText($coordLogFile, ($evt + "`n"), ([System.Text.UTF8Encoding]::new($false)))
    } catch {}
}

function Write-LightOutboxResult {
    param(
        [string]$TaskId,
        [string]$Status,
        [string]$Output,
        [string]$Requester = "LightConsole",
        [string]$Prompt = "",
        [string]$ReplyTo = "",
        [string]$Action = "ProcessPrompt",
        [string]$ErrorCode = "",
        [string]$ExecutedHandler = "",
        [string]$ToolUsed = "",
        [string]$Summary = "",
        $Before = $null,
        $After = $null,
        [object[]]$Changes = @(),
        [object[]]$CheckedTools = @(),
        [object[]]$MissingTools = @(),
        [object[]]$MissingCompetencies = @(),
        $Proposal = $null,
        $Verification = $null,
        [string]$DelegatedTo = "",
        [switch]$SkipProtocolLog,
        [string]$OutputPathOverride = ""
    )
    if (-not $ErrorCode) {
        $ErrorCode = switch ($Status) {
            "VerifiedSuccess"    { "NONE" }
            "Executed"           { "NONE" }
            "Success"            { "NONE" }
            "VerificationFailed" { "VERIFICATION_FAILED" }
            "MissingCapability"  { "TOOL_MISSING" }
            "Unsupported"        { "PROMPT_UNIDENTIFIED" }
            "Ignored"            { "PROMPT_UNIDENTIFIED" }
            "Blocked"            { "COMPETENCY_MISSING" }
            "Rejected"           { "COMPETENCY_MISSING" }
            default              { "EXECUTION_ERROR" }
        }
    }
    $resObj = [ordered]@{
        task_id                   = $TaskId
        agent                     = "light"
        delegated_to              = $DelegatedTo
        hardware_node             = "SimRacer (192.168.178.68)"
        sender                    = "LightAgent"
        requester                 = $Requester
        prompt                    = $Prompt
        reply_to                  = $ReplyTo
        action                    = $Action
        timestamp                 = (Get-Date -Format "o")
        status                    = $Status
        error_code                = $ErrorCode
        executed_handler          = if ($ExecutedHandler) { $ExecutedHandler } else { $null }
        tool_used                 = if ($ToolUsed) { $ToolUsed } else { $null }
        summary                   = if ($Summary) { $Summary } else { (($Output.Trim() -split "`r?`n") | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1) }
        before                    = if ($Before) { $Before } else { @{} }
        after                     = if ($After) { $After } else { @{} }
        changes                   = @($Changes)
        checked_tools             = @($CheckedTools)
        missing_tools             = @($MissingTools)
        missing_competencies      = @($MissingCompetencies)
        ollama_extension_proposal = $Proposal
        verification              = $Verification
        output                    = $Output
    }
    $outPath = if ($OutputPathOverride) { $OutputPathOverride } else { Join-Path $lightOutboxDir "result_$TaskId.json" }
    Write-AgentJsonAtomic -Path $outPath -Data $resObj -Depth 10
    if (-not $SkipProtocolLog) {
        $peerAckVal = if ($DelegatedTo -eq "rig" -or $ToolUsed -eq "verify_worker_result") { "rig" } else { "" }
        $evtTypeVal = if ($peerAckVal -eq "rig") { "light_rig_coordination_ack" } else { "light_task_completed" }
        Update-HostCoordinationProtocol -Agent "light" -TaskId $TaskId -Status $Status -Action $Action -Summary ([string]$resObj.summary) -PeerAck $peerAckVal -EventType $evtTypeVal
    }
    return $outPath
}

function Build-LightDarkHandoffContext {
    param([string]$PromptText = "")
    $handoffCtx = [ordered]@{
        host_race_ini    = ""
        car              = ""
        track            = ""
        config_track     = ""
        replay_file      = ""
        matched_cars     = [System.Collections.Generic.List[string]]::new()
        matched_tracks   = [System.Collections.Generic.List[string]]::new()
        matched_archives = [System.Collections.Generic.List[string]]::new()
        install_docs     = [System.Collections.Generic.List[string]]::new()
    }
    try {
        $hostIniPath = "C:\Users\Mike\Documents\Assetto Corsa\cfg\race.ini"
        if (Test-Path $hostIniPath) {
            $handoffCtx.host_race_ini = $hostIniPath
            $iniLines = Get-Content -Path $hostIniPath -Encoding UTF8 -ErrorAction SilentlyContinue
            $sec = ""
            foreach ($ln in $iniLines) {
                if ($ln -match "^\s*\[([^\]]+)\]") { $sec = $Matches[1].ToUpper(); continue }
                if ($sec -eq "RACE" -and $ln -match "^\s*MODEL\s*=\s*(.+)$") { $handoffCtx.car = $Matches[1].Trim() }
                elseif ($sec -eq "RACE" -and $ln -match "^\s*TRACK\s*=\s*(.+)$") { $handoffCtx.track = $Matches[1].Trim() }
                elseif ($sec -eq "RACE" -and $ln -match "^\s*CONFIG_TRACK\s*=\s*(.+)$") { $handoffCtx.config_track = $Matches[1].Trim() }
            }
        }

        $acHostContent = "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\content"
        $hostReplayDir = "C:\Users\Mike\Documents\Assetto Corsa\replay"
        if (Test-Path $hostReplayDir) {
            $repCands = @(Get-ChildItem -Path $hostReplayDir -Filter "*.acreplay" -File -ErrorAction SilentlyContinue | Sort-Object LastWriteTime -Descending)
            if ($repCands.Count -gt 0) {
                $askLatest = $PromptText -match "(?i)\b(letzte[ns]?|neueste[ns]?|aktuelle[ns]?|last|latest)\s+replay"
                $chosenRep = $null
                if (-not $askLatest) {
                    $hintWords = @([regex]::Matches($PromptText.ToLower(), "[a-z0-9_]{3,}") | ForEach-Object { $_.Value } | Where-Object {
                        $_ -notin @("replay","replays","sandbox","container","dark","start","starte","bitte","vom","mit","der","die","das","und","assetto","corsa","noch","auch","letzte","letztes","letzten","neueste","welche","welches","fahrzeug","strecke","installieren","muss","um","dieses","zu")
                    })
                    foreach ($rc in $repCands) {
                        $rnLow = $rc.Name.ToLower()
                        foreach ($hw in $hintWords) {
                            if ($rnLow.Contains($hw)) { $chosenRep = $rc; break }
                        }
                        if ($chosenRep) { break }
                    }
                }
                if (-not $chosenRep) { $chosenRep = $repCands[0] }
                $handoffCtx.replay_file = $chosenRep.Name

                # Car & Track aus gewaehltem Replay-Dateinamen aufloesen
                $rLow = ([IO.Path]::GetFileNameWithoutExtension($chosenRep.Name)).ToLower()
                if (Test-Path "$acHostContent\cars") {
                    foreach ($cDir in (Get-ChildItem "$acHostContent\cars" -Directory -ErrorAction SilentlyContinue | Sort-Object { $_.Name.Length } -Descending)) {
                        if ($cDir.Name.Length -ge 3 -and $rLow.Contains("_$($cDir.Name.ToLower())_")) {
                            $handoffCtx.car = $cDir.Name
                            break
                        }
                    }
                }
                if (Test-Path "$acHostContent\tracks") {
                    foreach ($tDir in (Get-ChildItem "$acHostContent\tracks" -Directory -ErrorAction SilentlyContinue | Sort-Object { $_.Name.Length } -Descending)) {
                        if ($tDir.Name.Length -ge 3 -and $rLow.Contains("_$($tDir.Name.ToLower())")) {
                            $handoffCtx.track = $tDir.Name
                            break
                        }
                    }
                }
            }
        }

        # Host-Suche nach Wildcard-/Modellmustern (z.B. gp_2025*), Archiven und Installationsanleitungen
        $searchPatterns = [System.Collections.Generic.List[string]]::new()
        foreach ($m in [regex]::Matches($PromptText, "([A-Za-z0-9_.-]+\*[A-Za-z0-9_.*-]*)")) {
            $searchPatterns.Add($m.Value)
        }
        if ($searchPatterns.Count -eq 0 -and ($PromptText -match "(?i)(hostsystem|installationsanleitung|readme|downloads|\bgp[_\s-]?2025\b)")) {
            if ($PromptText -match "(?i)\bgp[_\s-]?2025([a-z0-9_-]*)") {
                $searchPatterns.Add("gp_2025*")
            }
            foreach ($tok in [regex]::Matches($PromptText, "\b[a-z0-9]+_[a-z0-9_]{2,}\b")) {
                if (-not $searchPatterns.Contains($tok.Value)) { $searchPatterns.Add($tok.Value) }
            }
        }
        if ($searchPatterns.Count -gt 0) {
            foreach ($pat in $searchPatterns) {
                $likePat = if ($pat.Contains("*")) { $pat } else { "*$pat*" }
                if (Test-Path "$acHostContent\cars") {
                    foreach ($cd in (Get-ChildItem "$acHostContent\cars" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $likePat })) {
                        if (-not $handoffCtx.matched_cars.Contains($cd.Name)) { $handoffCtx.matched_cars.Add($cd.Name) }
                    }
                }
                if (Test-Path "$acHostContent\tracks") {
                    foreach ($td in (Get-ChildItem "$acHostContent\tracks" -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $likePat })) {
                        if (-not $handoffCtx.matched_tracks.Contains($td.Name)) { $handoffCtx.matched_tracks.Add($td.Name) }
                    }
                }
                foreach ($dlDir in @("C:\Users\Mike\Downloads", "D:\Archiv_SimRacer\Downloads")) {
                    if (-not (Test-Path $dlDir)) { continue }
                    foreach ($f in (Get-ChildItem -Path $dlDir -File -ErrorAction SilentlyContinue | Where-Object { $_.Name -like $likePat -or $_.Name -like "*$($pat.Trim('*').Replace('_','*'))*" })) {
                        if ($f.Extension -match "(?i)^\.(zip|7z|rar)$") {
                            if (-not $handoffCtx.matched_archives.Contains($f.Name)) { $handoffCtx.matched_archives.Add($f.Name) }
                        } elseif ($f.Name -match "(?i)(install|readme|anleitung)" -or $f.Extension -match "(?i)^\.(txt|md|pdf)$") {
                            if (-not $handoffCtx.install_docs.Contains($f.FullName)) { $handoffCtx.install_docs.Add($f.FullName) }
                        }
                    }
                }
            }
            if ($handoffCtx.install_docs.Count -lt 5 -and (Test-Path "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa")) {
                foreach ($cName in ($handoffCtx.matched_cars | Select-Object -First 3)) {
                    $cPath = Join-Path "$acHostContent\cars" $cName
                    foreach ($df in (Get-ChildItem -Path $cPath -Depth 1 -File -ErrorAction SilentlyContinue | Where-Object { $_.Extension -match "(?i)^\.(txt|md|pdf)$" })) {
                        if ($handoffCtx.install_docs.Count -lt 8 -and -not $handoffCtx.install_docs.Contains($df.FullName)) {
                            $handoffCtx.install_docs.Add($df.FullName)
                        }
                    }
                }
            }
        }
    } catch {}
    return $handoffCtx
}

function Invoke-LightVerificationAndReport {
    param(
        [string]$TaskId,
        [ValidateSet("rig", "dark", "light")]
        [string]$Worker,
        [string]$ResultFile,
        [string]$PromptText = "",
        [string]$Requester = "LightConsole",
        [string]$ApprovalId = "",
        [string]$Chain = ""
    )
    $verPy = Join-Path $sharedRoot "scripts\light_verifier.py"
    $pyExe = "C:\Users\Mike\AppData\Local\Programs\Python\Python311\python.exe"
    if (-not (Test-Path $pyExe)) { $pyExe = "python" }
    if (-not (Test-Path $verPy) -or -not (Test-Path $ResultFile)) {
        return $null
    }
    if (-not $Chain) {
        $Chain = if ($Worker -eq "light") { "General_SIM,@light" } else { "General_SIM,@light,@$Worker" }
    }
    $oldEnc = [Console]::OutputEncoding
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $effReq = if ([string]::IsNullOrWhiteSpace($Requester)) { "LightConsole" } else { $Requester }
    $argsList = @(
        $verPy,
        "--task-id", $TaskId,
        "--worker", $Worker,
        "--result-file", $ResultFile,
        "--requester", $effReq,
        "--chain", $Chain,
        "--record-leitstand"
    )
    if (-not [string]::IsNullOrWhiteSpace($PromptText)) { $argsList += @("--prompt", $PromptText) }
    if ($ApprovalId) { $argsList += @("--approval-id", $ApprovalId) }
    $oldPyUtf8 = $env:PYTHONUTF8
    $env:PYTHONUTF8 = "1"
    $raw = (& $pyExe @argsList 2>&1 | Out-String)
    $env:PYTHONUTF8 = $oldPyUtf8
    [Console]::OutputEncoding = $oldEnc
    $fB = $raw.IndexOf("{"); $lB = $raw.LastIndexOf("}")
    if ($fB -ge 0 -and $lB -gt $fB) {
        try { return ($raw.Substring($fB, $lB - $fB + 1) | ConvertFrom-Json) } catch {}
    }
    $handoffFallback = Join-Path $sharedRoot "agents\general-SIM\doc_handoffs\handoff_$TaskId.json"
    if (Test-Path $handoffFallback) {
        try { return (Get-Content -Path $handoffFallback -Raw -Encoding UTF8 | ConvertFrom-Json) } catch {}
    }
    return $null
}

function Invoke-LightOllamaToolRuntime {
    param([string]$TaskId, [string]$PromptText, [switch]$AllowMutating)
    $rtPy = Join-Path $sharedRoot "scripts\agent_ollama_tool_runtime.py"
    $pyExe = "C:\Users\Mike\AppData\Local\Programs\Python\Python311\python.exe"
    if (-not (Test-Path $pyExe)) { $pyExe = "python" }
    if (-not (Test-Path $rtPy)) {
        return [PSCustomObject]@{
            status = "Unsupported"; error_code = "PROMPT_UNIDENTIFIED"; executed_handler = $null; tool_used = $null
            summary = "Kein Host-Intent erkannt und Ollama-Runtime nicht verfuegbar."; before = @{}; after = @{}; changes = @()
            checked_tools = @(); missing_tools = @("agent_ollama_tool_runtime.py"); missing_competencies = @()
            ollama_extension_proposal = $null; raw_output = ""
        }
    }
    $oldEnc = [Console]::OutputEncoding
    $oldPyUtf8 = $env:PYTHONUTF8
    try {
        [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
        $env:PYTHONUTF8 = "1"
        $rtArgs = @($rtPy, "--agent", "light", "--prompt", $PromptText, "--task-id", $TaskId)
        if ($AllowMutating) { $rtArgs += "--allow-mutating" }
        $raw = (& $pyExe @rtArgs 2>&1 | Out-String)
    } finally {
        [Console]::OutputEncoding = $oldEnc
        if ($null -eq $oldPyUtf8) { Remove-Item Env:PYTHONUTF8 -ErrorAction SilentlyContinue } else { $env:PYTHONUTF8 = $oldPyUtf8 }
    }
    $fB = $raw.IndexOf("{"); $lB = $raw.LastIndexOf("}")
    if ($fB -ge 0 -and $lB -gt $fB) {
        try { return ($raw.Substring($fB, $lB - $fB + 1) | ConvertFrom-Json) } catch {}
    }
    return $null
}

function Invoke-ApprovedLightDispatch {
    param(
        [string]$TaskId,
        [string]$TargetAgent,
        [string]$CleanedPrompt,
        [string]$ApprovalNote = "",
        [string]$ApprovedBy = "GeneralAgent_Laptop"
    )
    if ($TargetAgent -eq "light") {
        if ($CleanedPrompt -match "(?i)^\s*(?:@light\s+)?(set-session|session)\s+(.+)$") {
            $pStr = $Matches[2].Trim()
            $c = ""; $t = ""
            if ($pStr -match "car=(\S+)") { $c = $Matches[1] }
            if ($pStr -match "track=(\S+)") { $t = $Matches[1] }
            if (-not $c -and $pStr -match "^(\S+)\s+(\S+)") { $c = $Matches[1]; $t = $Matches[2] }
            if ($c -or $t) {
                Add-LogMsg "Konfiguriere Session (mit General-Freigabe): Car='$c' Track='$t'..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                $sessStatus = "Success"
                $msg = "Session mit General-Freigabe hinterlegt! (Auto: $c | Strecke: $t)"
                if (-not (Test-Path $sessScript)) {
                    $sessStatus = "Failed"
                    $msg = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                } else {
                    $outObj = & $sessScript -Car $c -Track $t 2>&1
                    if ($LASTEXITCODE -ne 0 -or ($outObj -and $outObj.PSObject.Properties['Status'] -and $outObj.Status -eq 'Failed')) {
                        $sessStatus = "Failed"
                        $msg = "Fehler beim Konfigurieren der Session ($c | $t): " + ($outObj | Out-String)
                    }
                }
                Add-LogMsg "${sessStatus}: $msg"
                $script:lastResponse.TaskId = $TaskId; $script:lastResponse.Status = $sessStatus; $script:lastResponse.Time = (Get-Date -Format "HH:mm:ss"); $script:lastResponse.Lines = @($msg)
                Show-ImmediateAnswer -Title "ANTWORT VON LIGHT AGENT" -Status $sessStatus -Lines $script:lastResponse.Lines
                return
            }
        } elseif ($CleanedPrompt -match "(?i)^\s*(?:@light\s+)?(set-car|car|auto|fahrzeug)(?:=|\s+)([a-z0-9_.\-]+)\s*$") {
            $c = $Matches[2].Trim()
            Add-LogMsg "Hinterlege Fahrzeug '$c' (mit General-Freigabe)..."
            $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
            $sessStatus = "Success"
            $msg = "Fahrzeug '$c' mit General-Freigabe hinterlegt!"
            if (-not (Test-Path $sessScript)) {
                $sessStatus = "Failed"
                $msg = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
            } else {
                $outObj = & $sessScript -Car $c 2>&1
                if ($LASTEXITCODE -ne 0 -or ($outObj -and $outObj.PSObject.Properties['Status'] -and $outObj.Status -eq 'Failed')) {
                    $sessStatus = "Failed"
                    $msg = "Fehler beim Hinterlegen von Fahrzeug '$c': " + ($outObj | Out-String)
                }
            }
            Add-LogMsg "${sessStatus}: $msg"
            $script:lastResponse.TaskId = $TaskId; $script:lastResponse.Status = $sessStatus; $script:lastResponse.Time = (Get-Date -Format "HH:mm:ss"); $script:lastResponse.Lines = @($msg)
            Show-ImmediateAnswer -Title "ANTWORT VON LIGHT AGENT" -Status $sessStatus -Lines $script:lastResponse.Lines
            return
        } elseif ($CleanedPrompt -match "(?i)^\s*(?:@light\s+)?(set-track|track|strecke)(?:=|\s+)([a-z0-9_.\-]+)\s*$") {
            $t = $Matches[2].Trim()
            Add-LogMsg "Hinterlege Strecke '$t' (mit General-Freigabe)..."
            $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
            $sessStatus = "Success"
            $msg = "Strecke '$t' mit General-Freigabe hinterlegt!"
            if (-not (Test-Path $sessScript)) {
                $sessStatus = "Failed"
                $msg = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
            } else {
                $outObj = & $sessScript -Track $t 2>&1
                if ($LASTEXITCODE -ne 0 -or ($outObj -and $outObj.PSObject.Properties['Status'] -and $outObj.Status -eq 'Failed')) {
                    $sessStatus = "Failed"
                    $msg = "Fehler beim Hinterlegen von Strecke '$t': " + ($outObj | Out-String)
                }
            }
            Add-LogMsg "${sessStatus}: $msg"
            $script:lastResponse.TaskId = $TaskId; $script:lastResponse.Status = $sessStatus; $script:lastResponse.Time = (Get-Date -Format "HH:mm:ss"); $script:lastResponse.Lines = @($msg)
            Show-ImmediateAnswer -Title "ANTWORT VON LIGHT AGENT" -Status $sessStatus -Lines $script:lastResponse.Lines
            return
        }

        if ($CleanedPrompt -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $CleanedPrompt -notmatch "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)\b") {
            $rigInboxDir = "$sharedRoot\agents\rig\inbox"
            $rigOutboxDir = "$sharedRoot\agents\rig\outbox"
            if (-not (Test-Path $rigInboxDir)) { New-Item -ItemType Directory -Path $rigInboxDir -Force | Out-Null }
            $taskData = [ordered]@{
                task_id     = $TaskId
                sender      = "LightAgent"
                target      = "rig"
                action      = "ProcessPrompt"
                prompt      = $CleanedPrompt
                approved_by = $ApprovedBy
                reply_to    = "light"
                handshake   = $true
                timestamp   = (Get-Date -Format "o")
            }
            Write-AgentJsonAtomic -Path (Join-Path $rigInboxDir "$TaskId.json") -Data $taskData -Depth 5
            Add-LogMsg "Hardware-/Settings-Auftrag an Facharbeiter @rig delegiert ($TaskId)."
            [void](Wait-LightHandshake -OutboxDir $rigOutboxDir -TaskId $TaskId -AgentLabel "Rig Agent" -TimeoutMs 35000)
            $rigResFile = Join-Path $rigOutboxDir "result_$TaskId.json"
            if (Test-Path $rigResFile) {
                $ver = Invoke-LightVerificationAndReport -TaskId $TaskId -Worker "rig" -ResultFile $rigResFile -PromptText $CleanedPrompt -Requester "LightConsole" -ApprovalId $ApprovedBy -Chain "General_SIM,@light,@rig"
                if ($ver -and $ver.final_status) {
                    $vOut = "[@light QA: $($ver.final_status) / $($ver.error_code)]`n$($ver.summary)"
                    [void](Write-LightOutboxResult -TaskId $TaskId -Status ([string]$ver.final_status) -Output $vOut -Requester "LightConsole" -Prompt $CleanedPrompt -ErrorCode ([string]$ver.error_code) -ExecutedHandler ([string]$ver.executed_handler) -ToolUsed ([string]$ver.tool_used) -Summary ([string]$ver.summary) -Before $ver.before -After $ver.after -Changes @($ver.changes) -CheckedTools @($ver.checked_tools) -MissingTools @($ver.missing_tools) -MissingCompetencies @($ver.missing_competencies) -Proposal $ver.ollama_extension_proposal -Verification $ver.verification -DelegatedTo "rig")
                    $script:lastResponse.TaskId = $TaskId; $script:lastResponse.Status = [string]$ver.final_status; $script:lastResponse.Time = (Get-Date -Format "HH:mm:ss"); $script:lastResponse.Lines = ($vOut -split "`r?`n")
                }
            }
            return
        }

        $action = if ($CleanedPrompt -match "(?i)\b(provide|provideac|coredata|sfx|assets?)\b" -and $CleanedPrompt -notmatch "(?i)\b(replay|replays|grafik|settings|video|fullscreen)\b") { "ProvideAcCoreData" } else { "ProcessPrompt" }
        $taskData = [ordered]@{
            task_id     = $TaskId
            sender      = "LightConsole"
            target      = "light"
            action      = $action
            prompt      = $CleanedPrompt
            approved_by = $ApprovedBy
            timestamp   = (Get-Date -Format "o")
        }
        Write-AgentJsonAtomic -Path (Join-Path $lightInboxDir "$TaskId.json") -Data $taskData -Depth 5
        Add-LogMsg "Freigegebene Aufgabe in Light Inbox eingestellt ($TaskId | $ApprovedBy)."
        [void](Wait-LightHandshake -OutboxDir $lightOutboxDir -TaskId $TaskId -AgentLabel "Light Agent" -TimeoutMs 6000)
    } elseif ($TargetAgent -eq "dark") {
        $darkHandoff = Build-LightDarkHandoffContext -PromptText $CleanedPrompt
        if ($darkHandoff.replay_file) { Add-LogMsg "Handoff-Replay erkannt: $($darkHandoff.replay_file)" }
        if ($darkHandoff.matched_cars.Count -gt 0) { Add-LogMsg "Host-Suche Cars: $($darkHandoff.matched_cars -join ', ')" }
        if ($darkHandoff.matched_tracks.Count -gt 0) { Add-LogMsg "Host-Suche Tracks: $($darkHandoff.matched_tracks -join ', ')" }
        if ($darkHandoff.matched_archives.Count -gt 0) { Add-LogMsg "Host-Suche Archive: $($darkHandoff.matched_archives -join ', ')" }
        $taskData = [ordered]@{
            task_id         = $TaskId
            sender          = "LightAgent"
            target          = "dark"
            action          = "ProcessPrompt"
            prompt          = $CleanedPrompt
            handoff_context = $darkHandoff
            approved_by     = $ApprovedBy
            reply_to        = "light"
            handshake       = $true
            timestamp       = (Get-Date -Format "o")
        }
        Write-AgentJsonAtomic -Path (Join-Path $darkInboxDir "$TaskId.json") -Data $taskData -Depth 6
        Add-LogMsg "Freigegebener Auftrag an Dark Agent uebergeben ($TaskId | $ApprovedBy)."
        [void](Wait-LightHandshake -OutboxDir $darkOutboxDir -TaskId $TaskId -AgentLabel "Dark Agent" -TimeoutMs 35000)
        $darkResFile = Join-Path $darkOutboxDir "result_$TaskId.json"
        if (Test-Path $darkResFile) {
            $ver = Invoke-LightVerificationAndReport -TaskId $TaskId -Worker "dark" -ResultFile $darkResFile -PromptText $CleanedPrompt -Requester "LightConsole" -ApprovalId $ApprovedBy -Chain "General_SIM,@light,@dark"
            if ($ver -and $ver.final_status) {
                $vOut = "[@light QA: $($ver.final_status) / $($ver.error_code)]`n$($ver.summary)"
                [void](Write-LightOutboxResult -TaskId $TaskId -Status ([string]$ver.final_status) -Output $vOut -Requester "LightConsole" -Prompt $CleanedPrompt -ErrorCode ([string]$ver.error_code) -ExecutedHandler ([string]$ver.executed_handler) -ToolUsed ([string]$ver.tool_used) -Summary ([string]$ver.summary) -Before $ver.before -After $ver.after -Changes @($ver.changes) -CheckedTools @($ver.checked_tools) -MissingTools @($ver.missing_tools) -MissingCompetencies @($ver.missing_competencies) -Proposal $ver.ollama_extension_proposal -Verification $ver.verification -DelegatedTo "dark")
                $script:lastResponse.TaskId = $TaskId; $script:lastResponse.Status = [string]$ver.final_status; $script:lastResponse.Time = (Get-Date -Format "HH:mm:ss"); $script:lastResponse.Lines = ($vOut -split "`r?`n")
            }
        }
        return
    } elseif ($TargetAgent -eq "rig") {
        $rigInboxDir = "$sharedRoot\agents\rig\inbox"
        $rigOutboxDir = "$sharedRoot\agents\rig\outbox"
        if (-not (Test-Path $rigInboxDir)) { New-Item -ItemType Directory -Path $rigInboxDir -Force | Out-Null }
        $taskData = [ordered]@{
            task_id     = $TaskId
            sender      = "LightAgent"
            target      = "rig"
            action      = "ProcessPrompt"
            prompt      = $CleanedPrompt
            approved_by = $ApprovedBy
            reply_to    = "light"
            handshake   = $true
            timestamp   = (Get-Date -Format "o")
        }
        Write-AgentJsonAtomic -Path (Join-Path $rigInboxDir "$TaskId.json") -Data $taskData -Depth 5
        Add-LogMsg "Freigegebener Auftrag an Rig Agent weitergeleitet ($TaskId | $ApprovedBy)."
        [void](Wait-LightHandshake -OutboxDir $rigOutboxDir -TaskId $TaskId -AgentLabel "Rig Agent")
    } elseif ($TargetAgent -eq "sarah") {
        $sarahInboxDir = "$sharedRoot\telemetry\inbox"
        $sarahOutboxDir = "$sharedRoot\telemetry\outbox"
        if (-not (Test-Path $sarahInboxDir)) { New-Item -ItemType Directory -Path $sarahInboxDir -Force | Out-Null }
        $taskData = [ordered]@{
            task_id     = $TaskId
            sender      = "LightAgent"
            target      = "sarah"
            action      = "ProcessPrompt"
            prompt      = $CleanedPrompt
            approved_by = $ApprovedBy
            reply_to    = "light"
            handshake   = $true
            timestamp   = (Get-Date -Format "o")
        }
        Write-AgentJsonAtomic -Path (Join-Path $sarahInboxDir "$TaskId.json") -Data $taskData -Depth 5
        Add-LogMsg "Freigegebener Auftrag an Sarah Coach weitergeleitet ($TaskId)."
        [void](Wait-LightHandshake -OutboxDir $sarahOutboxDir -TaskId $TaskId -AgentLabel "Sarah Coach")
    }
}

function Request-GeneralApprovalForLight {
    param(
        [string]$TaskId,
        [string]$TargetAgent,
        [string]$CleanedPrompt,
        [string]$OrigJsonRaw = ""
    )
    $reqId = "req_light_" + (Get-Date -Format "yyyyMMdd_HHmmss_fff")
    $askPrompt = "Rueckversicherung @light -> @$TargetAgent ($TaskId): Darf ich ausfuehren: '$CleanedPrompt'?"
    $reqObj = [ordered]@{
        task_id           = $reqId
        sender            = "LightAgent"
        target            = "general"
        action            = "ApprovalRequest"
        requires_approval = $true
        origin_agent      = "light"
        prompt            = $askPrompt
        reply_to          = "light"
        handshake         = $true
        timestamp         = (Get-Date -Format "o")
    }
    Write-AgentJsonAtomic -Path (Join-Path $generalInboxDir "$reqId.json") -Data $reqObj -Depth 5

    $pendingPayload = [ordered]@{
        req_id         = $reqId
        task_id        = $TaskId
        target_agent   = $TargetAgent
        cleaned_prompt = $CleanedPrompt
        orig_json      = $OrigJsonRaw
        timestamp      = (Get-Date -Format "o")
    }
    $appFile = Join-Path $lightApprovalsDir "$reqId.json"
    Write-AgentJsonAtomic -Path $appFile -Data $pendingPayload -Depth 5
    Add-LogMsg "[COMM][RUECKFRAGE] @light -> @general ($reqId): Warte auf Freigabe fuer '$CleanedPrompt'"

    $expectedRes = Join-Path $generalOutboxDir "result_$reqId.json"
    $swApp = [System.Diagnostics.Stopwatch]::StartNew()
    while ($swApp.ElapsedMilliseconds -lt 5000) {
        if (Test-Path $expectedRes) {
            try {
                $gRes = Get-Content -Path $expectedRes -Raw -Encoding UTF8 | ConvertFrom-Json
                Remove-Item $appFile -Force -ErrorAction SilentlyContinue
                $isOk = ($gRes.status -eq "Approved" -or $gRes.approved -eq $true)
                if ($isOk) {
                    Add-LogMsg "[GENERAL FREIGABE ERHALTEN] $reqId"
                    if (-not [string]::IsNullOrWhiteSpace($OrigJsonRaw)) {
                        $origObj = $OrigJsonRaw | ConvertFrom-Json
                        $origObj | Add-Member -NotePropertyName "approved_by" -NotePropertyValue "GeneralAgent_Laptop" -Force
                        Write-AgentJsonAtomic -Path (Join-Path $lightInboxDir "$TaskId.json") -Data $origObj -Depth 6
                    } else {
                        Invoke-ApprovedLightDispatch -TaskId $TaskId -TargetAgent $TargetAgent -CleanedPrompt $CleanedPrompt -ApprovalNote ([string]$gRes.output)
                    }
                    return $true
                } else {
                    $rejMsg = "[GENERAL FREIGABE ABGELEHNT] $([string]$gRes.output)"
                    Add-LogMsg $rejMsg
                    $rejObj = [ordered]@{ task_id = $TaskId; agent = "light"; sender = "LightAgent"; requester = "LightConsole"; timestamp = (Get-Date -Format "o"); status = "Rejected"; output = $rejMsg }
                    Write-AgentJsonAtomic -Path (Join-Path $lightOutboxDir "result_$TaskId.json") -Data $rejObj -Depth 4
                    Show-ImmediateAnswer -Title "FREIGABE ABGELEHNT (@GENERAL)" -Status "Rejected" -Lines @($rejMsg)
                    return $false
                }
            } catch { Start-Sleep -Milliseconds 50 }
        }
        Start-Sleep -Milliseconds 50
    }

    $waitLines = @(
        "Rueckversicherung an @general gesendet ($reqId).",
        "Vorhaben: @$TargetAgent -> $CleanedPrompt",
        "Wartet auf Freigabe im General Terminal ('ok' / 'nein')."
    )
    $script:lastResponse.TaskId = $reqId
    $script:lastResponse.Status = "Pending"
    $script:lastResponse.Time   = (Get-Date -Format "HH:mm:ss")
    $script:lastResponse.Lines  = $waitLines
    Show-ImmediateAnswer -Title "WARTE AUF GENERAL FREIGABE" -Status "Pending" -Lines $waitLines
    return $false
}

function Invoke-LightPrompt {
    param([string]$Prompt, [string]$CurrentAgent = "light")

    $targetAgent = $CurrentAgent
    $cleanedPrompt = $Prompt

    # 1. Explizites Tag (@general, @dark, @light, @rig, @sarah)
    if ($Prompt -match "^@(\w+)\s*(.*)$") {
        $targetAgent = $Matches[1].ToLower()
        $cleanedPrompt = $Matches[2].Trim()
    } else {
        # 2. Intelligente Intent- & Phrasen-Erkennung in natuerlicher Sprache
        if ($Prompt -match "(?i)^(frag(e)? |rueckfrage |rueckversicherung |freigabe )?(dem )?general( agent)?[:\s,]+(.*)$") {
            $targetAgent = "general"
            $cleanedPrompt = $Matches[5].Trim()
        } elseif ($Prompt -match "(?i)^(freigabe|ask-general|rueckversicherung)\s+(.*)$") {
            $targetAgent = "general"
            $cleanedPrompt = $Matches[2].Trim()
        } elseif ($Prompt -match "(?i)^(sag dem |an |fuer |trigger |informiere )?dark( agent)?[:\s,]+(.*)$") {
            $targetAgent = "dark"
            $cleanedPrompt = $Matches[3].Trim()
        } elseif ($Prompt -match "(?i)^(sag dem |an |fuer |trigger |informiere )?rig( agent)?[:\s,]+(.*)$") {
            $targetAgent = "rig"
            $cleanedPrompt = $Matches[3].Trim()
        } elseif ($Prompt -match "(?i)^(sag |an |fuer |informiere )?sarah( coach)?[:\s,]+(.*)$") {
            $targetAgent = "sarah"
            $cleanedPrompt = $Matches[3].Trim()
        } elseif ($Prompt -match "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|gast-uhrzeit|sandbox-uhrzeit)\b") {
            # Aufgaben nur dann an Dark delegieren, wenn explizit die Docker-Sandbox / der Gast benannt ist (Host ist Standard)
            $targetAgent = "dark"
            $cleanedPrompt = $Prompt
        }
    }

    $taskId = "prompt_" + (Get-Date -Format "yyyyMMdd_HHmmss")
    Add-LogMsg "Routing an @${targetAgent} - '$cleanedPrompt'"

    if ($targetAgent -eq "general") {
        $taskData = [ordered]@{
            task_id           = $taskId
            sender            = "LightAgent"
            target            = "general"
            action            = "ApprovalRequest"
            requires_approval = $true
            origin_agent      = "light"
            prompt            = $cleanedPrompt
            reply_to          = "light"
            handshake         = $true
            timestamp         = (Get-Date -Format "o")
        }
        Write-AgentJsonAtomic -Path (Join-Path $generalInboxDir "$taskId.json") -Data $taskData -Depth 5
        Add-LogMsg "[COMM][RUECKFRAGE] @light -> @general ($taskId): '$cleanedPrompt'"
        [void](Wait-LightHandshake -OutboxDir $generalOutboxDir -TaskId $taskId -AgentLabel "General Agent")
        return
    }

    $decision = Test-LightDelegatedApproval -Prompt $cleanedPrompt -Action "ProcessPrompt" -TargetAgent $targetAgent
    if ($decision.Blocked) {
        Add-LogMsg $decision.Reason
        $script:lastResponse.TaskId = $taskId
        $script:lastResponse.Status = if ($decision.Paused) { "Paused" } else { "Blocked" }
        $script:lastResponse.Time   = (Get-Date -Format "HH:mm:ss")
        $script:lastResponse.Lines  = @($decision.Reason, "Auftrag: @$targetAgent -> $cleanedPrompt")
        Show-ImmediateAnswer -Title "PITWALL POLICY STOP" -Status $script:lastResponse.Status -Lines $script:lastResponse.Lines
        return
    }
    if ($decision.Allowed) {
        Add-LogMsg "[FREIGABE $($decision.ApprovedBy)] $($decision.Reason) -> @$targetAgent"
        Invoke-ApprovedLightDispatch -TaskId $taskId -TargetAgent $targetAgent -CleanedPrompt $cleanedPrompt -ApprovalNote $decision.Reason -ApprovedBy $decision.ApprovedBy
        return
    }

    [void](Request-GeneralApprovalForLight -TaskId $taskId -TargetAgent $targetAgent -CleanedPrompt $cleanedPrompt)
}

while ($true) {
    $w = Get-TermWidth
    $sep = ("-" * [Math]::Max(10, $w - 2))

    Draw-FixedHeader

    $timeStr = Get-Date -Format "HH:mm:ss"
    $curPolicy = Get-PitwallControlPolicy
    $pauseBadge = if ($curPolicy.agents_paused) { "PAUSIERT (Pitwall)" } else { "AKTIV" }
    $gpuLbl   = if ($curPolicy.gpu_background_allowed) { "ERLAUBT" } else { "GESPERRT" }
    $llmLbl   = (Get-EffectiveLlmBackendForAgent -Policy $curPolicy -TargetAgent "light").ToUpper()
    $polColor = if ($curPolicy.agents_paused) { [ConsoleColor]::Red } elseif ($curPolicy.mode -eq "DELEGATED") { [ConsoleColor]::Cyan } else { [ConsoleColor]::Yellow }
    Out-PaddedLine "$sep" DarkGray
    Out-PaddedLine "  Uhrzeit:      $timeStr | Daemon-Loop: Aktiv (Intervall: 2s)" White
    Out-PaddedLine "  Pitwall-Gate: Modus=$($curPolicy.mode) | Verbund=$pauseBadge | GPU-BG=$gpuLbl | LLM=$llmLbl" $polColor

    # Docker Container Status
    $containerName = "ac-win11-sandbox"
    $allContainers = docker ps -a 2>$null
    $containerLine = $allContainers | Where-Object { $_ -match $containerName }

    if ($containerLine -match "Up\s+") {
        Out-PaddedLine "  Container:    $containerName [RUNNING / UP]" Green
        Out-PaddedLine "  Ports:        Web-VNC: 8006 | RDP: 3390 | SSH: 2222" Cyan
    } elseif ($containerLine) {
        Out-PaddedLine "  Container:    $containerName [PAUSED/STOPPED]" Yellow
        Out-PaddedLine "  Ports:        Off (Container nicht aktiv)" DarkGray
    } else {
        Out-PaddedLine "  Container:    $containerName [NICHT GEFUNDEN]" Red
        Out-PaddedLine "  Ports:        Inaktiv" DarkGray
    }

    # Mounts & Speicherschnittstelle
    $mountOk = Test-Path $sharedRoot
    $carsCount = (Get-ChildItem -Path "$sharedRoot\content\cars" -Directory -ErrorAction SilentlyContinue | Measure-Object).Count
    $tracksCount = (Get-ChildItem -Path "$sharedRoot\content\tracks" -Directory -ErrorAction SilentlyContinue | Measure-Object).Count
    $mountText = if ($mountOk) { "ONLINE" } else { "FEHLT" }
    $mountColor = if ($mountOk) { [ConsoleColor]::Green } else { [ConsoleColor]::Red }
    Out-PaddedLine "  Shared Mount: $sharedRoot ($mountText)" $mountColor
    Out-PaddedLine "  Content:      $carsCount Auto(s) | $tracksCount Strecke(n) fuer Sandbox gestaged" White

    # Next Session Anzeige (Host & Sandbox)
    $hostRaceIni = "C:\Users\Mike\Documents\Assetto Corsa\cfg\race.ini"
    $curCar = "-"
    $curTrack = "-"
    if (Test-Path $hostRaceIni) {
        foreach ($l in (Get-Content $hostRaceIni -ErrorAction SilentlyContinue)) {
            if ($l -match "^MODEL=([^-\s].*)") { $curCar = $Matches[1].Trim() }
            if ($l -match "^TRACK=(.*)") { $curTrack = $Matches[1].Trim() }
        }
    }
    Out-PaddedLine "  Naechste Fzg: $curCar | Strecke: $curTrack" Green

    # Handshake Queues
    $darkInboxCount = (Get-ChildItem -Path $darkInboxDir -File -ErrorAction SilentlyContinue | Measure-Object).Count
    $lightInboxCount = (Get-ChildItem -Path $lightInboxDir -File -ErrorAction SilentlyContinue | Measure-Object).Count
    $lightWaitAppCount = (Get-ChildItem -Path $lightApprovalsDir -Filter "*.json" -File -ErrorAction SilentlyContinue | Measure-Object).Count
    Out-PaddedLine "  Queues:       Light Inbox: $lightInboxCount | Dark Inbox: $darkInboxCount | Gen-Wait: $lightWaitAppCount" Cyan

    if (Get-Command Render-AgentCharacterPanel -ErrorAction SilentlyContinue) {
        Render-AgentCharacterPanel -CurrentAgent "light" -SharedRoot $sharedRoot -Width $w -ShowFleetMatrix
    }

    # Offene General-Freigaben abfragen und bei Go ausfuehren (nur wenn kein Host-Worker aktiv & Verbund nicht pausiert)
    $delegateQueueToHost = ($ClientMode -and (Test-HostLightWorkerActive))
    $pendingLightApprovals = if ($delegateQueueToHost -or $curPolicy.agents_paused) { @() } else { Get-ChildItem -Path $lightApprovalsDir -Filter "*.json" -File -ErrorAction SilentlyContinue | Sort-Object CreationTime }
    foreach ($paFile in $pendingLightApprovals) {
        try {
            $paObj = Get-Content -Path $paFile.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
            $resPath = Join-Path $generalOutboxDir "result_$($paObj.req_id).json"
            if (Test-Path $resPath) {
                $gRes = Get-Content -Path $resPath -Raw -Encoding UTF8 | ConvertFrom-Json
                Remove-Item $paFile.FullName -Force -ErrorAction SilentlyContinue
                if ($gRes.status -eq "Approved" -or $gRes.approved -eq $true) {
                    $whoApproved = if ($gRes.approved_by) { [string]$gRes.approved_by } else { "GeneralAgent_Laptop" }
                    Add-LogMsg "[FREIGABE ERHALTEN ($whoApproved)] $($paObj.req_id) -> fuehre $($paObj.task_id) aus."
                    if (-not [string]::IsNullOrWhiteSpace([string]$paObj.orig_json)) {
                        $origObj = ([string]$paObj.orig_json) | ConvertFrom-Json
                        $origObj | Add-Member -NotePropertyName "approved_by" -NotePropertyValue $whoApproved -Force
                        Write-AgentJsonAtomic -Path (Join-Path $lightInboxDir "$($paObj.task_id).json") -Data $origObj -Depth 6
                    } else {
                        Invoke-ApprovedLightDispatch -TaskId ([string]$paObj.task_id) -TargetAgent ([string]$paObj.target_agent) -CleanedPrompt ([string]$paObj.cleaned_prompt) -ApprovalNote ([string]$gRes.output) -ApprovedBy $whoApproved
                    }
                } else {
                    $rejMsg = "[GENERAL FREIGABE ABGELEHNT] $([string]$gRes.output)"
                    Add-LogMsg $rejMsg
                    $rejObj = [ordered]@{ task_id = [string]$paObj.task_id; agent = "light"; sender = "LightAgent"; requester = "LightConsole"; timestamp = (Get-Date -Format "o"); status = "Rejected"; output = $rejMsg }
                    Write-AgentJsonAtomic -Path (Join-Path $lightOutboxDir "result_$($paObj.task_id).json") -Data $rejObj -Depth 4
                    $lastResponse.TaskId = [string]$paObj.task_id; $lastResponse.Status = "Rejected"; $lastResponse.Time = (Get-Date -Format "HH:mm:ss"); $lastResponse.Lines = @($rejMsg)
                }
            }
        } catch {}
    }

    # Abarbeitung von Light Inbox Aufgaben (bei globaler oder Einzel-Pause warten Tasks sicher in der Inbox)
    $lightSelfPaused = ($curPolicy.PSObject.Properties['agent_states'] -and $curPolicy.agent_states.PSObject.Properties['light'] -and ($curPolicy.agent_states.light -in @("paused", "disabled")))
    $lightTasks = if ($delegateQueueToHost -or $curPolicy.agents_paused -or $lightSelfPaused) { @() } else { Get-ChildItem -Path $lightInboxDir -Filter "*.json" -File -ErrorAction SilentlyContinue | Sort-Object CreationTime }
    foreach ($lt in $lightTasks) {
        $procPath = "$($lt.FullName).processing"
        try {
            Move-Item -Path $lt.FullName -Destination $procPath -ErrorAction Stop
        } catch {
            continue
        }
        $stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
        $taskId = [IO.Path]::GetFileNameWithoutExtension($lt.Name)
        $status = "Success"
        $output = ""
        $taskData = $null

        try {
            $readRes = Read-ClaimedAgentJson -ProcessingPath $procPath -FallbackBackupDir $lightLogDir
            if (-not $readRes.Ok) {
                Add-LogMsg "[LIGHT-INBOX WARNUNG] Konnte $($lt.Name) nicht lesen: $($readRes.Error)"
                continue
            }
            $rawLt = $readRes.Raw
            $taskData = $readRes.Data
            if ($taskData.task_id) { $taskId = [string]$taskData.task_id }
            $ltSender = if ($taskData.sender) { [string]$taskData.sender } else { "Extern" }
            $ltPrompt = if ($taskData.prompt) { [string]$taskData.prompt } else { [string]$taskData.action }
            $ltAction = if ($taskData.action) { [string]$taskData.action } else { "ProcessPrompt" }
            $hasGeneralGo = ($ltSender -match "^GeneralAgent") -or ([string]$taskData.approved_by -match "^(GeneralAgent|General_Cyborg|General_Sim|Pitwall_User|LightAgent_Delegated)") -or ([string]$taskData.issued_by -match "^(General_Cyborg|General_Sim)") -or ($ltPrompt -match "^(status|help|\?)$")
            if (-not $hasGeneralGo) {
                $inboxDecision = Test-LightDelegatedApproval -Prompt $ltPrompt -Action $ltAction -TargetAgent "light" -Policy $curPolicy
                if ($inboxDecision.Blocked) {
                    Add-LogMsg "Light-Auftrag $taskId blockiert: $($inboxDecision.Reason)"
                    $blkObj = [ordered]@{ task_id = $taskId; agent = "light"; sender = "LightAgent"; requester = $ltSender; timestamp = (Get-Date -Format "o"); status = "Blocked"; output = $inboxDecision.Reason }
                    Write-AgentJsonAtomic -Path (Join-Path $lightOutboxDir "result_$taskId.json") -Data $blkObj -Depth 4
                    Remove-Item $procPath -Force -ErrorAction SilentlyContinue
                    continue
                }
                if ($inboxDecision.Allowed) {
                    Add-LogMsg "Light-Auftrag $taskId direkt autorisiert ($($inboxDecision.ApprovedBy)): $($inboxDecision.Reason)"
                    $taskData | Add-Member -NotePropertyName "approved_by" -NotePropertyValue $inboxDecision.ApprovedBy -Force
                } else {
                    Add-LogMsg "Light-Auftrag $taskId von $ltSender erfordert Freigabe -> frage @general/Pitwall..."
                    [void](Request-GeneralApprovalForLight -TaskId $taskId -TargetAgent "light" -CleanedPrompt $ltPrompt -OrigJsonRaw $rawLt)
                    Remove-Item $procPath -Force -ErrorAction SilentlyContinue
                    continue
                }
            }
            Add-LogMsg "Verarbeite Light-Auftrag: $($lt.Name) (Action=$($taskData.action))..."
            $executedHandler = ""
            $toolUsed = ""
            $qaBefore = @{}
            $qaAfter = @{}
            $qaChanges = @()
            $qaCheckedTools = @()
            $qaMissingTools = @()
            $qaMissingComp = @()
            $qaProposal = $null
            $qaErrorCode = ""
            $delegatedWorker = ""
            $skipAutoVerify = $false

            if ($taskData.action -eq "VerifyWorkerResult") {
                $skipAutoVerify = $true
                $vWorker = if ($taskData.worker) { [string]$taskData.worker } else { "rig" }
                $vOrigId = if ($taskData.orig_task_id) { [string]$taskData.orig_task_id } else { $taskId }
                $vResFile = if ($taskData.result_file) { [string]$taskData.result_file } else { Join-Path "$sharedRoot\agents\$vWorker\outbox" "result_$vOrigId.json" }
                $vChain = if ($taskData.chain) { (@($taskData.chain) -join ",") } else { "General_SIM,@light,@$vWorker" }
                $vAppId = if ($taskData.approval_id) { [string]$taskData.approval_id } else { "" }
                $vObj = Invoke-LightVerificationAndReport -TaskId $vOrigId -Worker $vWorker -ResultFile $vResFile -PromptText $ltPrompt -Requester $ltSender -ApprovalId $vAppId -Chain $vChain
                if ($vObj -and $vObj.final_status) {
                    $status = [string]$vObj.final_status
                    $qaErrorCode = [string]$vObj.error_code
                    $executedHandler = "light_verifier.py"
                    $toolUsed = "verify_worker_result"
                    $output = "[@light 2-Stufen-QA fuer $vOrigId (@$vWorker): $status / $qaErrorCode]`n$($vObj.summary)"
                    $qaBefore = $vObj.before; $qaAfter = $vObj.after; $qaChanges = @($vObj.changes)
                    $qaMissingTools = @($vObj.missing_tools); $qaMissingComp = @($vObj.missing_competencies); $qaProposal = $vObj.ollama_extension_proposal
                } else {
                    $status = "VerificationFailed"
                    $qaErrorCode = "EXECUTION_ERROR"
                    $output = "[@light QA FEHLER] Konnte Worker-Result '$vResFile' nicht pruefen."
                }
            } elseif ($taskData.action -in @("Status", "GetStatus") -or ($ltAction -eq "ProcessPrompt" -and $ltPrompt -match "^(?i)status\s*$")) {
                $cmProc = Get-Process "Content Manager" -ErrorAction SilentlyContinue | Select-Object -First 1
                $acProc = Get-Process "acs" -ErrorAction SilentlyContinue | Select-Object -First 1
                $sbState = (docker ps -f name=ac-win11-sandbox --format "{{.Status}}" 2>$null)
                if ([string]::IsNullOrWhiteSpace($sbState)) { $sbState = "stopped" }
                $lightStatusObj = [ordered]@{
                    timestamp             = (Get-Date -Format "o")
                    agent                 = "Light Agent"
                    role                  = "SimRacer Host Orchestrator and Session Manager"
                    hostname              = $env:COMPUTERNAME
                    docker_sandbox_state  = $sbState
                    host_cm_running       = ($null -ne $cmProc)
                    host_acs_running      = ($null -ne $acProc)
                    shared_root           = $sharedRoot
                }
                $output = ($lightStatusObj | ConvertTo-Json -Depth 3)
            } elseif ($taskData.action -in @("SetSession", "ConfigureSession")) {
                $c = $taskData.car
                $t = $taskData.track
                $cfg = if ($taskData.config_track) { $taskData.config_track } else { "" }
                Add-LogMsg "Hinterlege Session-Settings: Car='$c', Track='$t'..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                if (Test-Path $sessScript) {
                    $outObj = & $sessScript -Car $c -Track $t -ConfigTrack $cfg
                    if ($LASTEXITCODE -ne 0 -or ($outObj -and $outObj.PSObject.Properties['Status'] -and $outObj.Status -eq 'Failed')) { $status = "Failed" }
                    $output = ($outObj | ConvertTo-Json -Depth 3)
                } else {
                    $status = "Failed"
                    $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                }
                Add-LogMsg "Session-Ergebnis ($status): $c | $t"
            } elseif ($taskData.action -in @("SetCar", "ConfigureCar")) {
                $c = $taskData.car
                Add-LogMsg "Hinterlege Fahrzeug: '$c'..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                if (Test-Path $sessScript) {
                    $outObj = & $sessScript -Car $c
                    if ($LASTEXITCODE -ne 0 -or ($outObj -and $outObj.PSObject.Properties['Status'] -and $outObj.Status -eq 'Failed')) { $status = "Failed" }
                    $output = ($outObj | ConvertTo-Json -Depth 3)
                } else {
                    $status = "Failed"
                    $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                }
                Add-LogMsg "Fahrzeug-Ergebnis ($status): $c"
            } elseif ($taskData.action -in @("SetTrack", "ConfigureTrack")) {
                $t = $taskData.track
                Add-LogMsg "Hinterlege Strecke: '$t'..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                if (Test-Path $sessScript) {
                    $outObj = & $sessScript -Track $t
                    if ($LASTEXITCODE -ne 0 -or ($outObj -and $outObj.PSObject.Properties['Status'] -and $outObj.Status -eq 'Failed')) { $status = "Failed" }
                    $output = ($outObj | ConvertTo-Json -Depth 3)
                } else {
                    $status = "Failed"
                    $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                }
                Add-LogMsg "Strecken-Ergebnis ($status): $t"
            } elseif ($taskData.action -in @("LaunchHostReplay", "PlayHostReplay")) {
                $repArg = ""
                if ($taskData.replay) { $repArg = [string]$taskData.replay }
                elseif ($taskData.parameters -and $taskData.parameters.replay) { $repArg = [string]$taskData.parameters.replay }
                elseif ($taskData.target_arg) { $repArg = [string]$taskData.target_arg }
                $dispArg = "Auto"
                if ($taskData.display_mode) { $dispArg = [string]$taskData.display_mode }
                elseif ($taskData.parameters -and $taskData.parameters.display_mode) { $dispArg = [string]$taskData.parameters.display_mode }
                Add-LogMsg "Starte Host-Replay ueber Original Content Manager (Replay='$repArg', DisplayMode='$dispArg')..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                $executedHandler = "manage-simracer-session.ps1"; $toolUsed = "manage_sim_session"
                if (Test-Path $sessScript) {
                    $global:LASTEXITCODE = 0
                    $rawOut = & $sessScript -Action LaunchReplay -Replay $repArg -DisplayMode $dispArg
                    $outObj = if ($rawOut -is [array]) { $rawOut[-1] } else { $rawOut }
                    $stVal = if ($outObj -is [System.Collections.IDictionary]) { [string]$outObj['Status'] } elseif ($outObj -and $outObj.PSObject.Properties['Status']) { [string]$outObj.Status } else { '' }
                    if (-not $outObj -or $stVal -ne 'Success') { $status = "Failed" }
                    if ($outObj -is [System.Collections.IDictionary]) {
                        $qaBefore = @{ previous_acs_stopped = $outObj['PreviousAcsStopped'] }
                        $qaAfter  = @{ replay_file = $outObj['ReplayFile']; display_mode = $outObj['DisplayModeApplied']; acs_pids = @($outObj['AcsPids']); cm_pids = @($outObj['CmPids']); spawn_seconds = $outObj['SpawnSeconds']; foreground = $outObj['ForegroundResult'] }
                        $qaChanges = @("host_replay_launched:$($outObj['ReplayFile'])", "display_mode:$($outObj['DisplayModeApplied'])", "video_backup:$($outObj['VideoBackupSaved'])")
                    }
                    $output = ($outObj | ConvertTo-Json -Depth 5)
                } else {
                    $status = "Failed"
                    $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                }
                Add-LogMsg "Host-Replay-Start ($status): $repArg"
            } elseif ($taskData.action -eq "MeasureHostFps") {
                $sampArg = 4
                if ($taskData.sample_seconds) { $sampArg = [int]$taskData.sample_seconds }
                elseif ($taskData.parameters -and $taskData.parameters.sample_seconds) { $sampArg = [int]$taskData.parameters.sample_seconds }
                Add-LogMsg "Messe Host-Replay FPS (AC Shared Memory, ${sampArg}s)..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                $executedHandler = "manage-simracer-session.ps1"; $toolUsed = "manage_sim_session"
                if (Test-Path $sessScript) {
                    $global:LASTEXITCODE = 0
                    $rawOut = & $sessScript -Action MeasureHostFps -SampleSeconds $sampArg
                    $outObj = if ($rawOut -is [array]) { $rawOut[-1] } else { $rawOut }
                    $stVal = if ($outObj -is [System.Collections.IDictionary]) { [string]$outObj['Status'] } elseif ($outObj -and $outObj.PSObject.Properties['Status']) { [string]$outObj.Status } else { '' }
                    if (-not $outObj -or $stVal -ne 'Success') { $status = "Failed" }
                    if ($outObj -is [System.Collections.IDictionary]) {
                        $qaBefore = @{ acs_running = $outObj['AcsRunning'] }
                        $qaAfter  = @{ acs_running = $outObj['AcsRunning']; telemetry = $outObj['Telemetry']; gpu = $outObj['Gpu'] }
                        $qaChanges = @("measured_host_fps")
                    }
                    $output = ($outObj | ConvertTo-Json -Depth 5)
                } else {
                    $status = "Failed"
                    $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                }
                Add-LogMsg "Host-FPS Messung ($status)"
            } elseif ($taskData.action -in @("StopHostReplay", "StopHostSession")) {
                $keepCmFlag = [bool](($taskData.keep_cm -eq $true) -or ($taskData.parameters -and $taskData.parameters.keep_cm -eq $true))
                Add-LogMsg "Beende Host-Replay & stelle video.ini/race.ini wieder her..."
                $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                $executedHandler = "manage-simracer-session.ps1"; $toolUsed = "manage_sim_session"
                if (Test-Path $sessScript) {
                    $global:LASTEXITCODE = 0
                    $rawOut = & $sessScript -Action StopReplay -KeepCM:$keepCmFlag
                    $outObj = if ($rawOut -is [array]) { $rawOut[-1] } else { $rawOut }
                    $stVal = if ($outObj -is [System.Collections.IDictionary]) { [string]$outObj['Status'] } elseif ($outObj -and $outObj.PSObject.Properties['Status']) { [string]$outObj.Status } else { '' }
                    if (-not $outObj -or $stVal -ne 'Success') { $status = "Failed" }
                    if ($outObj -is [System.Collections.IDictionary]) {
                        $qaBefore = @{ stopped = @($outObj['Stopped']) }
                        $qaAfter  = @{ video_restored = $outObj['VideoRestored']; race_restored = $outObj['RaceRestored']; video_hash_verified = $outObj['VideoHashVerified'] }
                        $qaChanges = @("stop_replay:$((@($outObj['Stopped']) -join ','))", "video_restored:$($outObj['VideoRestored'])", "race_restored:$($outObj['RaceRestored'])")
                    }
                    $output = ($outObj | ConvertTo-Json -Depth 5)
                } else {
                    $status = "Failed"
                    $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                }
                Add-LogMsg "Host-Replay-Stop ($status)"
            } elseif ($taskData.action -in @("ProvideAcCoreData", "ProvideAcContent")) {
                Add-LogMsg "Stelle AC Content/Assets fuer Sandbox bereit ($($taskData.action))..."
                $acHostRoot = if (Test-Path "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa") {
                    "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa"
                } elseif (Test-Path "D:\SteamLibrary\steamapps\common\assettocorsa") {
                    "D:\SteamLibrary\steamapps\common\assettocorsa"
                } else {
                    "C:\Program Files (x86)\Steam\steamapps\common\assettocorsa"
                }
                $stagingContent = "$sharedRoot\content"

                $relTargets = [System.Collections.Generic.List[string]]::new()
                if ($taskData.cars) {
                    foreach ($c in @($taskData.cars)) {
                        $cn = [string]$c
                        if ($cn) { $relTargets.Add("cars\$cn") }
                    }
                }
                if ($taskData.tracks) {
                    foreach ($t in @($taskData.tracks)) {
                        $tn = [string]$t
                        if ($tn) { $relTargets.Add("tracks\$tn") }
                    }
                }
                if ($taskData.required_folders) {
                    foreach ($rf in @($taskData.required_folders)) {
                        $rfn = [string]$rf
                        if ($rfn) { $relTargets.Add($rfn) }
                    }
                }
                if ($relTargets.Count -eq 0) {
                    foreach ($df in @("sfx", "fonts", "gui", "weather", "driver", "texture")) { $relTargets.Add($df) }
                }

                $copiedItems = [System.Collections.Generic.List[string]]::new()
                $missingItems = [System.Collections.Generic.List[string]]::new()
                $failedItems = [System.Collections.Generic.List[string]]::new()

                foreach ($relPath in $relTargets) {
                    $srcDir = Join-Path "$acHostRoot\content" $relPath
                    $dstDir = Join-Path $stagingContent $relPath
                    if (Test-Path $srcDir) {
                        Add-LogMsg "Robocopy Host -> Shared: $relPath..."
                        if (-not (Test-Path $dstDir)) { New-Item -ItemType Directory -Path $dstDir -Force | Out-Null }
                        & robocopy.exe $srcDir $dstDir /E /MT:8 /R:2 /W:1 /NP /NFL /NDL /NJH /NJS | Out-Null
                        if ($LASTEXITCODE -ge 8) {
                            $failedItems.Add($relPath)
                            Add-LogMsg "Robocopy-Fehler ($LASTEXITCODE) bei $relPath"
                        } else {
                            $copiedItems.Add($relPath)
                            Add-LogMsg "Bereitgestellt: $relPath"
                        }
                    } else {
                        $missingItems.Add($relPath)
                        Add-LogMsg "Warnung: Quelle $srcDir existiert nicht auf Host!"
                    }
                }

                # Benachrichtige Dark Agent via Dark Inbox zur automatischen Synchronisation
                $syncTargetNames = @($copiedItems | ForEach-Object { ([string]$_).Replace('\', '/').Trim('/') } | Where-Object { $_ })
                $syncTaskId = "sync_assets_$taskId"
                $notifyDark = [ordered]@{
                    task_id   = $syncTaskId
                    sender    = "LightAgent"
                    target    = "dark"
                    action    = "SyncCoreAssets"
                    target_filter = ($syncTargetNames -join ",")
                    reply_to  = "light"
                    handshake = $true
                    timestamp = (Get-Date -Format "o")
                }
                if ($taskData.action -eq "ProvideAcContent" -and $syncTargetNames.Count -gt 0) {
                    $notifyDark["target"] = ($syncTargetNames -join ",")
                }
                $notifyFile = Join-Path $darkInboxDir "$syncTaskId.json"
                $notifyDark | ConvertTo-Json -Depth 4 | Set-Content -Path $notifyFile -Encoding UTF8
                Add-LogMsg "Trigger fuer Dark Agent SyncCoreAssets ($syncTaskId) in Dark Inbox abgelegt!"

                $darkResFile = Join-Path $darkOutboxDir "result_$syncTaskId.json"
                $swDarkSync = [System.Diagnostics.Stopwatch]::StartNew()
                $darkSyncDone = $false
                $darkSyncInfo = "Dark Sync ($syncTaskId) in Warteschlange (Timeout nach 25s)."
                while ($swDarkSync.ElapsedMilliseconds -lt 25000) {
                    if (Test-Path $darkResFile) {
                        try {
                            $dSyncRes = Get-Content -Path $darkResFile -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
                            if ($dSyncRes -and $dSyncRes.status) {
                                $darkSyncDone = $true
                                $darkSyncInfo = "[Dark Agent ($($dSyncRes.status))]: $($dSyncRes.output)"
                                if ($dSyncRes.status -eq "Failed") { $status = "Failed" }
                                Add-LogMsg "Dark Sync Handshake abgeschlossen: $($dSyncRes.status)"
                                break
                            }
                        } catch {}
                    }
                    Start-Sleep -Milliseconds 400
                }
                if ($failedItems.Count -gt 0 -or $copiedItems.Count -eq 0) {
                    $status = "Failed"
                } elseif ($missingItems.Count -gt 0) {
                    $status = "Partial"
                } elseif (-not $darkSyncDone -and $status -eq "Success") {
                    $status = "Pending"
                }
                $output = "[Light Agent @ SimRacer Host]`nHost -> Shared kopiert: $($copiedItems.Count) | Fehlend: $($missingItems.Count) | Fehler: $($failedItems.Count)`n$darkSyncInfo"
            } elseif ($taskData.prompt -or $taskData.action -eq "ProcessPrompt") {
                $promptText = if ($taskData.prompt) { [string]$taskData.prompt } else { "" }
                Add-LogMsg "Pruefe Intent des Prompts fuer Light Agent..."
                
                if ($ltSender -notmatch "^(Rig|Dark)" -and $promptText -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $promptText -notmatch "(?i)(custom\s*shaders\s*patch|\bcsp\b|\bpreset\b|vr_focusvision|desktop_4k|in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)") {
                    # Direkt weiter in den @rig-Delegationszweig unten
                    $handledBeforeRig = $false
                }
                if ($promptText -match "(?i)\b(replays?|wiedergabe)\b" -and $promptText -match "(?i)\b(simracer|host|nativ\w*|original\w*|content\s*manager|rtx)\b" -and $promptText -notmatch "(?i)\b(sandbox|container|docker|dark)\b") {
                    $sessScript = Join-Path $sharedRoot "scripts\manage-simracer-session.ps1"
                    $executedHandler = "manage-simracer-session.ps1"; $toolUsed = "manage_sim_session"
                    if (-not (Test-Path $sessScript)) {
                        $status = "Failed"
                        $output = "Skript manage-simracer-session.ps1 nicht gefunden: $sessScript"
                    } elseif ($promptText -match "(?i)\b(stop|stopp\w*|beend\w*|schliess\w*|close)\b") {
                        $keepCmPrompt = [bool]($promptText -match "(?i)keepcm|cm\s*behalten")
                        Add-LogMsg "Beende Host-Replay ueber Prompt (StopReplay)..."
                        $global:LASTEXITCODE = 0
                        $rawOut = & $sessScript -Action StopReplay -KeepCM:$keepCmPrompt
                        $outObj = if ($rawOut -is [array]) { $rawOut[-1] } else { $rawOut }
                        $stVal = if ($outObj -is [System.Collections.IDictionary]) { [string]$outObj['Status'] } elseif ($outObj -and $outObj.PSObject.Properties['Status']) { [string]$outObj.Status } else { '' }
                        if (-not $outObj -or $stVal -ne 'Success') { $status = "Failed" }
                        if ($outObj -is [System.Collections.IDictionary]) {
                            $qaBefore = @{ stopped = @($outObj['Stopped']) }
                            $qaAfter  = @{ video_restored = $outObj['VideoRestored']; race_restored = $outObj['RaceRestored']; video_hash_verified = $outObj['VideoHashVerified'] }
                            $qaChanges = @("stop_replay_prompt")
                        }
                        $output = ($outObj | ConvertTo-Json -Depth 5)
                    } elseif ($promptText -match "(?i)\b(fps|bildrate|telemetrie|telemetry|mess\w*)\b" -and $promptText -notmatch "(?i)\b(start\w*|lad\w*|spiel\w*|wiedergabe)\b") {
                        Add-LogMsg "Messe Host-Replay FPS ueber Prompt (MeasureHostFps)..."
                        $global:LASTEXITCODE = 0
                        $rawOut = & $sessScript -Action MeasureHostFps
                        $outObj = if ($rawOut -is [array]) { $rawOut[-1] } else { $rawOut }
                        $stVal = if ($outObj -is [System.Collections.IDictionary]) { [string]$outObj['Status'] } elseif ($outObj -and $outObj.PSObject.Properties['Status']) { [string]$outObj.Status } else { '' }
                        if (-not $outObj -or $stVal -ne 'Success') { $status = "Failed" }
                        if ($outObj -is [System.Collections.IDictionary]) {
                            $qaBefore = @{ acs_running = $outObj['AcsRunning'] }
                            $qaAfter  = @{ acs_running = $outObj['AcsRunning']; telemetry = $outObj['Telemetry']; gpu = $outObj['Gpu'] }
                            $qaChanges = @("measured_host_fps_prompt")
                        }
                        $output = ($outObj | ConvertTo-Json -Depth 5)
                    } else {
                        $repHint = ""
                        if ($promptText -match "([^\s""']+\.acreplay)") {
                            $repHint = $Matches[1]
                        } elseif ($promptText -match "(?i)\b(nordschleife|n(?:u|ü)rburgring|nurburgring|silverstone|cota|barcelona)\b") {
                            $repHint = $Matches[1].Replace("ü", "u").Replace("Ü", "U")
                        }
                        $dispHint = if ($promptText -match "(?i)\bvr\b") { "VR" } elseif ($promptText -match "(?i)\bdesktop\b") { "Desktop" } else { "Auto" }
                        Add-LogMsg "Starte Host-Replay ueber Prompt (Replay='$repHint', DisplayMode='$dispHint')..."
                        $global:LASTEXITCODE = 0
                        $rawOut = & $sessScript -Action LaunchReplay -Replay $repHint -DisplayMode $dispHint
                        $outObj = if ($rawOut -is [array]) { $rawOut[-1] } else { $rawOut }
                        $stVal = if ($outObj -is [System.Collections.IDictionary]) { [string]$outObj['Status'] } elseif ($outObj -and $outObj.PSObject.Properties['Status']) { [string]$outObj.Status } else { '' }
                        if (-not $outObj -or $stVal -ne 'Success') { $status = "Failed" }
                        if ($outObj -is [System.Collections.IDictionary]) {
                            $qaBefore = @{ previous_acs_stopped = $outObj['PreviousAcsStopped'] }
                            $qaAfter  = @{ replay_file = $outObj['ReplayFile']; display_mode = $outObj['DisplayModeApplied']; acs_pids = @($outObj['AcsPids']); foreground = $outObj['ForegroundResult'] }
                            $qaChanges = @("host_replay_launched_prompt:$($outObj['ReplayFile'])")
                        }
                        $output = ($outObj | ConvertTo-Json -Depth 5)
                    }
                } elseif ($promptText -match "(?i)(custom\s*shaders\s*patch|\bcsp\b|\bpreset\b|vr_focusvision|desktop_4k)" -and $promptText -notmatch "(?i)\b(hisense|tv|cleartype|dpi|skalier|anzeige|monitor|nvidia|sandbox|container|dark)\b") {
                    Add-LogMsg "Lege AC-Video & CSP-Profil an..."
                    $presetSrc = Join-Path $sharedRoot "presets_managed\vr_focusvision"
                    $cmHostCsp = "C:\Users\Mike\AppData\Local\AcTools Content Manager\Presets\Custom Shaders Patch Presets"
                    $cmHostVid = "C:\Users\Mike\AppData\Local\AcTools Content Manager\Presets\Video Settings"
                    foreach ($d in @($cmHostCsp, $cmHostVid)) {
                        if (-not (Test-Path $d)) { New-Item -ItemType Directory -Path $d -Force | Out-Null }
                    }
                    $createdFiles = @()
                    if (Test-Path (Join-Path $presetSrc "CSP_CustomShadersPatch.ini")) {
                        $dstCsp = Join-Path $cmHostCsp "ActiveProfile_vr_focusvision.ini"
                        Copy-Item (Join-Path $presetSrc "CSP_CustomShadersPatch.ini") $dstCsp -Force
                        $createdFiles += "CSP: ActiveProfile_vr_focusvision.ini"
                    }
                    if (Test-Path (Join-Path $presetSrc "Video.cmpreset")) {
                        $dstVid = Join-Path $cmHostVid "ActiveProfile_vr_focusvision.cmpreset"
                        Copy-Item (Join-Path $presetSrc "Video.cmpreset") $dstVid -Force
                        $createdFiles += "AC Video: ActiveProfile_vr_focusvision.cmpreset"
                    }

                    $sandboxUp = docker ps -q -f name=ac-win11-sandbox -f status=running 2>$null
                    if (-not [string]::IsNullOrWhiteSpace($sandboxUp)) {
                        $delegateTaskId = "preset_" + (Get-Date -Format "yyyyMMdd_HHmmss")
                        $delegateData = [ordered]@{
                            task_id   = $delegateTaskId
                            sender    = "LightAgent"
                            action    = "ApplyPreset"
                            target    = "vr_focusvision"
                            reply_to  = "light"
                            handshake = $true
                            timestamp = (Get-Date -Format "o")
                        }
                        $delegateData | ConvertTo-Json -Depth 5 | Set-Content -Path (Join-Path $darkInboxDir "$delegateTaskId.json") -Encoding UTF8
                        Add-LogMsg "Profil angelegt & Sandbox-Aktivierung ($delegateTaskId) an @dark gesendet."
                        $expectedDarkPreset = Join-Path $darkOutboxDir "result_$delegateTaskId.json"
                        $dpSw = [System.Diagnostics.Stopwatch]::StartNew()
                        $dpDone = $false
                        while ($dpSw.ElapsedMilliseconds -lt 10000) {
                            if (Test-Path $expectedDarkPreset) {
                                try {
                                    $dpRes = Get-Content -Path $expectedDarkPreset -Raw -Encoding UTF8 | ConvertFrom-Json
                                    $dpDone = $true
                                    $output = "[Light Agent] Host-Profile erstellt ($($createdFiles -join ', '))`n[Dark Agent Sandbox ($($dpRes.status))]: $($dpRes.output)"
                                    Add-LogMsg "Dark Preset-Handshake bestaetigt ($($dpRes.status))."
                                    break
                                } catch { Start-Sleep -Milliseconds 400 }
                            }
                            Start-Sleep -Milliseconds 400
                        }
                        if (-not $dpDone) {
                            $output = "[Light Agent] Profile auf Host angelegt ($($createdFiles -join ', ')) und Aktivierung in Sandbox (@dark: $delegateTaskId) angestossen."
                        }
                    } else {
                        Add-LogMsg "Host-Profile angelegt (Sandbox gestoppt - Dark-Sync bei Start)."
                        $output = "[Light Agent] Profile auf SimRacer Host angelegt ($($createdFiles -join ', ')). Hinweis: Sandbox ist aktuell gestoppt."
                    }
                # Hardware-, Display-, TV-, NVIDIA-, GPU-, VR-, Fanatec- oder Windows-Einstellungs-Prompts an Facharbeiter @rig delegieren + anschliessend verifizieren
                } elseif ($ltSender -notmatch "^(Rig|Dark)" -and $promptText -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $promptText -notmatch "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)\b") {
                    Add-LogMsg "Delegiere Hardware-/Einstellungs-Auftrag an Facharbeiter @rig via Handshake..."
                    $rigInboxDir = "$sharedRoot\agents\rig\inbox"
                    $rigOutboxDir = "$sharedRoot\agents\rig\outbox"
                    if (-not (Test-Path $rigInboxDir)) { New-Item -ItemType Directory -Path $rigInboxDir -Force | Out-Null }
                    $delegateRigId = "light_to_rig_${taskId}"
                    $rigData = [ordered]@{
                        task_id     = $delegateRigId
                        sender      = "LightAgent"
                        target      = "rig"
                        action      = "ProcessPrompt"
                        prompt      = $promptText
                        approved_by = if ($taskData.approved_by) { [string]$taskData.approved_by } else { "LightAgent_Delegated" }
                        reply_to    = "light"
                        handshake   = $true
                        timestamp   = (Get-Date -Format "o")
                    }
                    $rigData | ConvertTo-Json -Depth 6 | Set-Content -Path (Join-Path $rigInboxDir "$delegateRigId.json") -Encoding UTF8
                    Add-LogMsg "Handshake-Auftrag $delegateRigId in Rig Inbox eingestellt."
                    $delegatedWorker = "rig"
                    $expectedRigResult = Join-Path $rigOutboxDir "result_$delegateRigId.json"
                    $swRig = [System.Diagnostics.Stopwatch]::StartNew()
                    $rigDone = $false
                    while ($swRig.ElapsedMilliseconds -lt 90000) {
                        if (Test-Path $expectedRigResult) {
                            try {
                                $rawRig = Get-Content -Path $expectedRigResult -Raw -Encoding UTF8 -ErrorAction Stop
                                if (-not [string]::IsNullOrWhiteSpace($rawRig)) {
                                    $rRes = $rawRig | ConvertFrom-Json -ErrorAction Stop
                                    if ($rRes -and $rRes.status) {
                                        $rigDone = $true
                                        $vObj = Invoke-LightVerificationAndReport -TaskId $taskId -Worker "rig" -ResultFile $expectedRigResult -PromptText $promptText -Requester $ltSender -ApprovalId ([string]$taskData.approved_by) -Chain "General_SIM,@light,@rig"
                                        $skipAutoVerify = $true
                                        if ($vObj -and $vObj.final_status) {
                                            $status = [string]$vObj.final_status
                                            $qaErrorCode = [string]$vObj.error_code
                                            $executedHandler = [string]$vObj.executed_handler
                                            $toolUsed = [string]$vObj.tool_used
                                            $qaBefore = $vObj.before; $qaAfter = $vObj.after; $qaChanges = @($vObj.changes)
                                            $qaCheckedTools = @($vObj.checked_tools); $qaMissingTools = @($vObj.missing_tools)
                                            $qaMissingComp = @($vObj.missing_competencies); $qaProposal = $vObj.ollama_extension_proposal
                                            $output = "[HANDSHAKE Light -> Rig | QA: $status / $qaErrorCode]`n$($vObj.summary)`n`n$($rRes.output)"
                                        } else {
                                            $status = [string]$rRes.status
                                            $output = "[HANDSHAKE Light -> Rig ($status)]`n" + [string]$rRes.output
                                        }
                                        break
                                    }
                                }
                            } catch {}
                        }
                        Start-Sleep -Milliseconds 300
                    }
                    if (-not $rigDone) {
                        $status = "Failed"
                        $qaErrorCode = "EXECUTION_ERROR"
                        $output = "[Light Agent] Timeout (90s): @rig hat auf $delegateRigId nicht geantwortet (evtl. Rig-Terminal nicht aktiv)."
                        $qaMissingComp = @("Laufendes Rig-Terminal (start_rig_terminal.ps1) auf SimRacer")
                    }
                # Nur dann an @dark (Docker-Sandbox) delegieren, wenn explizit Sandbox/Container/Gast/@dark benannt ist (SimRacer-Host ist Standard)
                } elseif ($ltSender -notmatch "^Dark" -and $promptText -match "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|gast-uhrzeit|sandbox-uhrzeit|sandbox-cm|sandbox|dark)\b") {
                    # 1. VR-/SimRacing-Guard: Bei aktivem Fahrbetrieb Sandbox NIEMALS automatisch starten
                    $liveRaceProcs = Get-Process -Name "acs", "acs_x86", "vrserver" -ErrorAction SilentlyContinue
                    if ($liveRaceProcs) {
                        $status = "Blocked"
                        $qaErrorCode = "LIVE_RACE_LOCK"
                        $output = "[Light Agent] Sandbox-Start & @dark-Delegation blockiert: SimRacer befindet sich im VR-/SimRacing-Betrieb ($($liveRaceProcs.ProcessName -join ', '))."
                        Add-LogMsg $output
                    } else {
                        # 2. Pruefen ob Docker-Sandbox bereit ist; falls nicht, automatisch starten und auf @dark (:2222) warten
                        $darkStatusFile = Join-Path (Split-Path $darkInboxDir -Parent) "dark-status.json"
                        $bootStartTime = Get-Date
                        $testDarkReady = {
                            $tcp = New-Object System.Net.Sockets.TcpClient
                            try {
                                $iar = $tcp.BeginConnect("127.0.0.1", 2222, $null, $null)
                                $ok = $iar.AsyncWaitHandle.WaitOne(1000, $false)
                                if (-not ($ok -and $tcp.Connected)) { return $false }
                            } catch { return $false } finally { $tcp.Close() }
                            try {
                                $cid = docker ps -q -f name=ac-win11-sandbox -f status=running 2>$null
                                if (-not [string]::IsNullOrWhiteSpace($cid)) { return $true }
                            } catch {}
                            if (Test-Path $darkStatusFile) {
                                $age = ((Get-Date) - (Get-Item $darkStatusFile).LastWriteTime).TotalSeconds
                                if ($age -lt 600) { return $true }
                            }
                            return $false
                        }
                        $darkReady = & $testDarkReady
                        if (-not $darkReady) {
                            Add-LogMsg "Dark-Sandbox ist offline - starte Docker-Sandbox automatisch (kein VR-Betrieb aktiv)..."
                            try {
                                $null = Invoke-RestMethod -Uri "http://192.168.178.86:8080/api/sandbox/start" -Method Post -TimeoutSec 5 -ErrorAction Stop
                            } catch {
                                $ddExe = "C:\Program Files\Docker\Docker\Docker Desktop.exe"
                                if (Test-Path $ddExe) { Start-Process -FilePath $ddExe -WindowStyle Minimized -ErrorAction SilentlyContinue }
                            }
                            $bootSw = [System.Diagnostics.Stopwatch]::StartNew()
                            while ($bootSw.ElapsedMilliseconds -lt 150000) {
                                if (Get-Process -Name "acs", "acs_x86", "vrserver" -ErrorAction SilentlyContinue) {
                                    Add-LogMsg "VR-/SimRacing-Start erkannt - breche Sandbox-Wait ab!"
                                    break
                                }
                                if (Test-Path $darkStatusFile) {
                                    $stWrite = (Get-Item $darkStatusFile).LastWriteTime
                                    if ($stWrite -ge $bootStartTime -and (& $testDarkReady)) {
                                        $darkReady = $true
                                        Add-LogMsg "Dark-Sandbox (:2222 + dark-status.json) ist bereit nach $([math]::Round($bootSw.Elapsed.TotalSeconds,1))s."
                                        break
                                    }
                                }
                                Start-Sleep -Seconds 3
                            }
                        }

                        if (-not $darkReady) {
                            $status = "Failed"
                            $qaErrorCode = "EXECUTION_ERROR"
                            $output = "[Light Agent] Sandbox-Start Timeout (120s): @dark (:2222) hat sich nicht rechtzeitig gemeldet."
                            Add-LogMsg $output
                        } else {
                            Add-LogMsg "Delegiere an Dark Agent via Handshake..."
                            $delegateTaskId = "delegated_" + (Get-Date -Format "yyyyMMdd_HHmmss")
                            $handoffCtx = Build-LightDarkHandoffContext -PromptText $promptText
                            if ($handoffCtx.replay_file) { Add-LogMsg "Handoff-Replay erkannt: $($handoffCtx.replay_file)" }
                            if ($handoffCtx.matched_cars.Count -gt 0) { Add-LogMsg "Host-Suche Cars: $($handoffCtx.matched_cars -join ', ')" }
                            if ($handoffCtx.matched_tracks.Count -gt 0) { Add-LogMsg "Host-Suche Tracks: $($handoffCtx.matched_tracks -join ', ')" }
                            if ($handoffCtx.matched_archives.Count -gt 0) { Add-LogMsg "Host-Suche Archive: $($handoffCtx.matched_archives -join ', ')" }
                            if ($handoffCtx.install_docs.Count -gt 0) { Add-LogMsg "Host-Suche Doku: $($handoffCtx.install_docs -join ', ')" }
                            $delegateData = [ordered]@{
                                task_id         = $delegateTaskId
                                sender          = "LightAgent"
                                target          = "dark"
                                action          = "ProcessPrompt"
                                prompt          = $promptText
                                handoff_context = $handoffCtx
                                reply_to        = "light"
                                handshake       = $true
                                timestamp       = (Get-Date -Format "o")
                            }
                            $delegateFile = Join-Path $darkInboxDir "$delegateTaskId.json"
                            $delegateData | ConvertTo-Json -Depth 6 | Set-Content -Path $delegateFile -Encoding UTF8
                            Add-LogMsg "Handshake-Auftrag $delegateTaskId in Dark Inbox eingestellt."
                            $delegatedWorker = "dark"

                            # Synchroner Handshake-Waiter
                            $expectedDarkResult = Join-Path $darkOutboxDir "result_$delegateTaskId.json"
                            $sw = [System.Diagnostics.Stopwatch]::StartNew()
                            $delegatedDone = $false
                            while ($sw.ElapsedMilliseconds -lt 150000) {
                                if (Test-Path $expectedDarkResult) {
                                    try {
                                        $rawRes = Get-Content -Path $expectedDarkResult -Raw -Encoding UTF8 -ErrorAction Stop
                                        if (-not [string]::IsNullOrWhiteSpace($rawRes)) {
                                            $dRes = $rawRes | ConvertFrom-Json -ErrorAction Stop
                                            if ($dRes -and $dRes.status) {
                                                $delegatedDone = $true
                                                $vObj = Invoke-LightVerificationAndReport -TaskId $taskId -Worker "dark" -ResultFile $expectedDarkResult -PromptText $promptText -Requester $ltSender -ApprovalId ([string]$taskData.approved_by) -Chain "General_SIM,@light,@dark"
                                                $skipAutoVerify = $true
                                                if ($vObj -and $vObj.final_status) {
                                                    $status = [string]$vObj.final_status
                                                    $qaErrorCode = [string]$vObj.error_code
                                                    $executedHandler = [string]$vObj.executed_handler
                                                    $toolUsed = [string]$vObj.tool_used
                                                    $qaMissingTools = @($vObj.missing_tools); $qaMissingComp = @($vObj.missing_competencies); $qaProposal = $vObj.ollama_extension_proposal
                                                    $output = "[HANDSHAKE ERFOLGREICH: Light -> Dark | QA: $status / $qaErrorCode]`n$($vObj.summary)`n`n$($dRes.output)"
                                                } else {
                                                    $status = $dRes.status
                                                    $output = "[HANDSHAKE ERFOLGREICH: Light -> Dark]`n" + $dRes.output
                                                }
                                                Add-LogMsg "Dark Agent Handshake + QA abgeschlossen: $status"
                                                break
                                            }
                                        }
                                    } catch {
                                        Start-Sleep -Milliseconds 50
                                    }
                                }
                                Start-Sleep -Milliseconds 50
                            }

                            if (-not $delegatedDone) {
                                $status = "Failed"
                                $qaErrorCode = "EXECUTION_ERROR"
                                $output = "[Light Agent] Timeout (150s): Dark Agent hat $delegateTaskId nicht abgeschlossen."
                                Add-LogMsg "Dark Agent Timeout bei $delegateTaskId."
                            }
                        }
                    }
                } else {
                    # Lokale Ollama-Tool-Runtime für @light zur detaillierten Diagnose + Ausbauvorschlag
                    $ltRt = Invoke-LightOllamaToolRuntime -TaskId $taskId -PromptText $promptText -AllowMutating:$hasGeneralGo
                    if ($ltRt -and $ltRt.status) {
                        $status = [string]$ltRt.status
                        $qaErrorCode = [string]$ltRt.error_code
                        $executedHandler = [string]$ltRt.executed_handler
                        $toolUsed = [string]$ltRt.tool_used
                        $qaCheckedTools = if ($ltRt.checked_tools) { @($ltRt.checked_tools) } else { @() }
                        $qaMissingTools = if ($ltRt.missing_tools) { @($ltRt.missing_tools) } else { @() }
                        $qaMissingComp = if ($ltRt.missing_competencies) { @($ltRt.missing_competencies) } else { @() }
                        $qaProposal = $ltRt.ollama_extension_proposal
                        $output = "[Light Agent @ SimRacer Host | Status: $status / $qaErrorCode]`n$($ltRt.summary)`nPrompt: $promptText"
                    } else {
                        $status = "Unsupported"
                        $qaErrorCode = "PROMPT_UNIDENTIFIED"
                        $qaMissingTools = @("light_intent_or_tool_handler")
                        $qaMissingComp = @("Eindeutiger Prompt-Intent oder neues Werkzeug in memories/host/light/toolbox.json")
                        $output = "[Light Agent @ SimRacer Host]`n[HINWEIS] Prompt konnte keinem Werkzeug zugeordnet werden ($qaErrorCode). Keine Aktion ausgefuehrt.`nPrompt: $promptText"
                    }
                }
            } elseif ($taskData.action -eq "RunScript" -and $taskData.command) {
                $cmdTxt = [string]$taskData.command
                $wheelOrDangerousRunScriptBlock = '(?i)(;|&&|\|\||Invoke-Expression|\biex\b|Remove-Item.*-Recurse|Format-Volume|Stop-Computer|Restart-Computer|\.agent\.md|AGENTS\.md|approval_policy\.json|pitwall_control_policy\.json|wheel_write_release\.json|settings\.json|mcp\.json|controls\.ini|ffb_tweaks|ff_post_process|assetto_corsa\.ini|rig_wheel_safety_guard|fanatec|fanalab|DeployPitfile|sync-cm-github|\.lut|\$\(|\||`)'
                $isSafeScript = ($cmdTxt -match "^(?i)(\s*&?\s*['""]?(C:|D:|\\\\192\.168\.178\.68)\\ac-sandbox\\shared\\scripts\\[A-Za-z0-9_.\-]+\.ps1\b)") -and ($cmdTxt -notmatch $wheelOrDangerousRunScriptBlock)
                if (-not $isSafeScript) {
                    $status = "Blocked"
                    $output = "[SECURITY WHITELIST BLOCK] Freie RunScript/Invoke-Expression Befehle sind auf dem SimRacer Host gesperrt. Erlaubt sind nur signierte Skripte unter shared\scripts\: $cmdTxt"
                    Add-LogMsg $output
                } else {
                    $output = Invoke-Expression $cmdTxt 2>&1 | Out-String
                    if ($LASTEXITCODE -ne 0) { $status = "Failed" }
                }
            } else {
                $status = "Ignored"
                $output = "[Light Agent @ SimRacer Host] Unbekannte Aktion '" + $taskData.action + "' oder nicht unterstuetzter Prompt."
            }
        } catch {
            $output = "[Fehler bei Abarbeitung] " + $_.ToString()
            $status = "Failed"
            Add-LogMsg "Fehler bei Auftrag $taskId : $output"
        }

        # In Outbox verschieben & verpflichtend an Leitstand-Protokoll melden
        if (-not $executedHandler) {
            if ($taskData -and $taskData.action -in @("SetSession", "ConfigureSession", "SetCar", "ConfigureCar", "SetTrack", "ConfigureTrack")) {
                $executedHandler = "manage-simracer-session.ps1"; $toolUsed = "manage_sim_session"
            } elseif ($taskData -and ($taskData.action -in @("Status", "GetStatus") -or ($ltAction -eq "ProcessPrompt" -and $ltPrompt -match "^(?i)status\s*$"))) {
                $executedHandler = "light_status_probe"; $toolUsed = "manage_docker_sandbox"
            } elseif ($taskData -and $taskData.action -in @("ProvideAcCoreData", "ProvideAcContent")) {
                $executedHandler = "robocopy_host_to_shared"; $toolUsed = "provide_ac_core_data"
            }
        }
        if (-not $skipAutoVerify) {
            $stagePath = Join-Path $lightOutboxDir ".verify_$TaskId.tmp.json"
            [void](Write-LightOutboxResult -TaskId $taskId -Status $status -Output $output `
                -Requester $(if ($taskData -and $taskData.sender) { [string]$taskData.sender } else { "LightConsole" }) `
                -Prompt $(if ($taskData -and $taskData.prompt) { [string]$taskData.prompt } else { "" }) `
                -ReplyTo $(if ($taskData -and $taskData.reply_to) { [string]$taskData.reply_to } else { "" }) `
                -Action $(if ($taskData -and $taskData.action) { [string]$taskData.action } else { "ProcessPrompt" }) `
                -ErrorCode $qaErrorCode -ExecutedHandler $executedHandler -ToolUsed $toolUsed `
                -Before $qaBefore -After $qaAfter -Changes $qaChanges -CheckedTools $qaCheckedTools `
                -MissingTools $qaMissingTools -MissingCompetencies $qaMissingComp -Proposal $qaProposal `
                -DelegatedTo $delegatedWorker -SkipProtocolLog -OutputPathOverride $stagePath)

            $autoVer = Invoke-LightVerificationAndReport -TaskId $taskId -Worker "light" -ResultFile $stagePath `
                -PromptText $(if ($taskData -and $taskData.prompt) { [string]$taskData.prompt } else { "" }) `
                -Requester $(if ($taskData -and $taskData.sender) { [string]$taskData.sender } else { "LightConsole" }) `
                -ApprovalId $(if ($taskData -and $taskData.approved_by) { [string]$taskData.approved_by } else { "" }) `
                -Chain "General_SIM,@light"

            if ($autoVer -and $autoVer.final_status) {
                $status = [string]$autoVer.final_status
                [void](Write-LightOutboxResult -TaskId $taskId -Status $status -Output $output `
                    -Requester $(if ($taskData -and $taskData.sender) { [string]$taskData.sender } else { "LightConsole" }) `
                    -Prompt $(if ($taskData -and $taskData.prompt) { [string]$taskData.prompt } else { "" }) `
                    -ReplyTo $(if ($taskData -and $taskData.reply_to) { [string]$taskData.reply_to } else { "" }) `
                    -Action $(if ($taskData -and $taskData.action) { [string]$taskData.action } else { "ProcessPrompt" }) `
                    -ErrorCode ([string]$autoVer.error_code) -ExecutedHandler $executedHandler -ToolUsed $toolUsed `
                    -Summary ([string]$autoVer.summary) -Before $autoVer.before -After $autoVer.after -Changes @($autoVer.changes) `
                    -CheckedTools @($autoVer.checked_tools) -MissingTools @($autoVer.missing_tools) `
                    -MissingCompetencies @($autoVer.missing_competencies) -Proposal $autoVer.ollama_extension_proposal `
                    -Verification $autoVer.verification -DelegatedTo $delegatedWorker)
            } else {
                [void](Write-LightOutboxResult -TaskId $taskId -Status $status -Output $output `
                    -Requester $(if ($taskData -and $taskData.sender) { [string]$taskData.sender } else { "LightConsole" }) `
                    -Prompt $(if ($taskData -and $taskData.prompt) { [string]$taskData.prompt } else { "" }) `
                    -ReplyTo $(if ($taskData -and $taskData.reply_to) { [string]$taskData.reply_to } else { "" }) `
                    -Action $(if ($taskData -and $taskData.action) { [string]$taskData.action } else { "ProcessPrompt" }) `
                    -ErrorCode $qaErrorCode -ExecutedHandler $executedHandler -ToolUsed $toolUsed `
                    -Before $qaBefore -After $qaAfter -Changes $qaChanges -CheckedTools $qaCheckedTools `
                    -MissingTools $qaMissingTools -MissingCompetencies $qaMissingComp -Proposal $qaProposal `
                    -DelegatedTo $delegatedWorker)
            }
            Remove-Item $stagePath -Force -ErrorAction SilentlyContinue
        } else {
            [void](Write-LightOutboxResult -TaskId $taskId -Status $status -Output $output `
                -Requester $(if ($taskData -and $taskData.sender) { [string]$taskData.sender } else { "LightConsole" }) `
                -Prompt $(if ($taskData -and $taskData.prompt) { [string]$taskData.prompt } else { "" }) `
                -ReplyTo $(if ($taskData -and $taskData.reply_to) { [string]$taskData.reply_to } else { "" }) `
                -Action $(if ($taskData -and $taskData.action) { [string]$taskData.action } else { "ProcessPrompt" }) `
                -ErrorCode $qaErrorCode -ExecutedHandler $executedHandler -ToolUsed $toolUsed `
                -Before $qaBefore -After $qaAfter -Changes $qaChanges -CheckedTools $qaCheckedTools `
                -MissingTools $qaMissingTools -MissingCompetencies $qaMissingComp -Proposal $qaProposal `
                -DelegatedTo $delegatedWorker)
        }
        Remove-Item $procPath -Force -ErrorAction SilentlyContinue
        $durationSec = [Math]::Round($stopwatch.Elapsed.TotalSeconds, 2)
        $previewLine = (($output.Trim() -split "`r?`n") | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1)
        $reqName = if ($taskData -and $taskData.sender) { [string]$taskData.sender } else { "LightConsole" }
        Add-LogMsg "[COMM][ANTWORT] @light -> $reqName ($taskId | $status | ${durationSec}s): $previewLine"

        # Rueckmeldung im Dashboard aktualisieren
        $outLines = ($output.Trim() -split "`r?`n") | Where-Object { $_.Trim() -ne "" }
        if (-not $outLines) { $outLines = @("(Keine Textausgabe)") }
        $lastResponse.TaskId = $taskId
        $lastResponse.Status = $status
        $lastResponse.Time   = (Get-Date -Format "HH:mm:ss")
        $lastResponse.Lines  = $outLines
    }

    # Gast-Status Check
    $guestStatusFile = "$sharedRoot\guest-status.json"
    if (Test-Path $guestStatusFile) {
        try {
            $gs = Get-Content $guestStatusFile -Raw | ConvertFrom-Json
            $gsHost = if ($gs.computer_name) { $gs.computer_name } elseif ($gs.hostname) { $gs.hostname } else { "SimRacer-Host" }
            $gsIp   = if ($gs.ip_address) { $gs.ip_address } else { "192.168.178.68" }
            $gsSsh  = if ($gs.sshd_status) { $gs.sshd_status } elseif ($gs.sshd_service) { $gs.sshd_service } else { "unknown" }
            Out-PaddedLine "  Gast-System:  $gsHost (IP: $gsIp) | SSH: $gsSsh" Gray
        } catch {
            Out-PaddedLine "  Gast-System:  Statusdatei vorhanden" Gray
        }
    } else {
        Out-PaddedLine "  Gast-System:  Warte auf Gast-Heartbeat..." DarkGray
    }

    # Ausstehende Handshake-Antwort im Hintergrund nachziehen
    if ($pendingReply) {
        $pFile = Join-Path $pendingReply.OutboxDir "result_$($pendingReply.TaskId).json"
        if (Test-Path $pFile) {
            try {
                $pRes = Get-Content -Path $pFile -Raw -Encoding UTF8 | ConvertFrom-Json
                $pOut = if ($pRes.output) { [string]$pRes.output } else { "(Erledigt)" }
                $lastResponse.TaskId = $pendingReply.TaskId
                $lastResponse.Status = "Handshake: $($pRes.status)"
                $lastResponse.Time   = (Get-Date -Format "HH:mm:ss")
                $lastResponse.Lines  = @("[ANTWORT VON $($pendingReply.AgentLabel.ToUpper())]") + ($pOut -split "`r?`n" | Where-Object { $_.Trim() -ne "" })
                Add-LogMsg "[RUECKMELDUNG EINGETROFFEN] $($pendingReply.AgentLabel): $($pRes.status)"
                $pendingReply = $null
            } catch {}
        }
    }

    Out-PaddedLine "$sep" DarkGray
    $statusColor = if ($lastResponse.Status -match "Success|Handshake") { [ConsoleColor]::Green } elseif ($lastResponse.Status -eq "Bereit") { [ConsoleColor]::DarkGray } elseif ($lastResponse.Status -eq "Pending") { [ConsoleColor]::Yellow } else { [ConsoleColor]::Red }
    Out-PaddedLine "  LETZTE RUECKMELDUNG / AGENT RESPONSE ($($lastResponse.Time) | Status: $($lastResponse.Status)):" $statusColor
    $lineColor = if ($lastResponse.Status -match "Success|Handshake") { [ConsoleColor]::White } elseif ($lastResponse.Status -eq "Bereit") { [ConsoleColor]::Gray } else { [ConsoleColor]::Yellow }
    Out-WrappedResponse -Lines $lastResponse.Lines -Color $lineColor -MaxLines 8

    Out-PaddedLine "$sep" DarkGray
    $lightLogName = "light_$(Get-Date -Format 'yyyyMMdd').log"
    $lightLogUri  = "file://192.168.178.68/ac-sandbox/shared/agents/light/logs/$lightLogName"
    Out-LinkHeaderLine -Prefix "  EREIGNIS-LOG (" -LinkText $lightLogName -LinkUri $lightLogUri -Suffix ") [Ctrl+Klick]" -Color DarkCyan
    $displayLogs = if ($logHistory.Count -gt 4) { $logHistory[($logHistory.Count - 4)..($logHistory.Count - 1)] } else { $logHistory }
    foreach ($entry in $displayLogs) {
        Out-PaddedLine "  $entry" Gray
    }
    for ($i = $displayLogs.Count; $i -lt 4; $i++) {
        Out-PaddedLine " " Gray
    }
    Out-PaddedLine "$sep" DarkYellow
    Out-PaddedLine "  [ENTER]/Tastatur fuer Prompt (@general <Frage>, @light, @dark, @rig)..." Yellow
    Out-PaddedLine "$sep" DarkYellow

    Write-Host "$esc[J" -NoNewline

    # Schnelles Event/Queue-Wakeup (50ms Poll, max 2s Refresh)
    $pendingOutFile = if ($pendingReply) { Join-Path $pendingReply.OutboxDir "result_$($pendingReply.TaskId).json" } else { "" }
    $wakeRes = Wait-AgentIdleOrQueueWakeup -TimeoutMs 2000 -WatchDirs @($lightInboxDir, $lightApprovalsDir, $generalOutboxDir) -PendingResultFile $pendingOutFile -PollIntervalMs 50
    $keyPressed = $wakeRes.Key

    if ($keyPressed) {
        try { [Console]::CursorVisible = $true } catch {}
        Write-Host ""
        Out-PaddedLine "======================== [ PROMPT EINGABE ] ========================" Green
        Out-PaddedLine "Prompt eingeben (z. B. '@light ...' oder '@dark ...'):" Yellow
        Write-Host "Prompt > " -NoNewline -ForegroundColor White

        $initialChar = ""
        if ($keyPressed.Key -ne [ConsoleKey]::Enter -and -not [char]::IsControl($keyPressed.KeyChar)) {
            $initialChar = [string]$keyPressed.KeyChar
            Write-Host $initialChar -NoNewline
        }

        $line = [Console]::ReadLine()
        $fullPrompt = ($initialChar + $line).Trim()
        try { [Console]::CursorVisible = $false } catch {}

        if ($fullPrompt) {
            Invoke-LightPrompt -Prompt $fullPrompt -CurrentAgent "light"
            if (Get-Command Write-MandatoryAgentFeedback -ErrorAction SilentlyContinue) {
                $fbLines = @(Write-MandatoryAgentFeedback -DefaultAgent "light" -Prompt $fullPrompt -ResponseState $lastResponse -PendingReply $pendingReply)
                if ($fbLines.Count -gt 0) {
                    $lastResponse.Lines = $fbLines
                }
            }
        }
    }
}



