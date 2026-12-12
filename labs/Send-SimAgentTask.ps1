<#
.SYNOPSIS
    Send-SimAgentTask.ps1 - Sendet Aufgaben von General Cyborg ueber General Sim (HTTP Leitstand) an den Agenten-Verbund.
.DESCRIPTION
    Routet Auftraege standardmaessig SSH-frei per HTTP-REST (StrikerPi Gateway -> General Sim -> @light/@rig/@dark/@sarah/@rick),
    sodass jede Delegation und 2-Stufen-QA sauber in leitstand_protocol.jsonl & leitstand.db protokolliert wird.
.EXAMPLE
    .\Send-SimAgentTask.ps1 -QueryStatus
.EXAMPLE
    .\Send-SimAgentTask.ps1 -TargetAgent light -Prompt "status" -Wait
.EXAMPLE
    .\Send-SimAgentTask.ps1 -Prompt "Pruefe VR Frametime auf dem Rig" -Wait
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [ValidateSet("general", "general-sim", "light", "rig", "dark", "sarah", "rick")]
    [string]$TargetAgent = "general",

    [Parameter(Position = 1)]
    [string]$Action = "ProcessPrompt",

    [Parameter()]
    [string]$Prompt = "",

    [Parameter()]
    [hashtable]$Params = @{},

    [Parameter()]
    [switch]$Wait,

    [Parameter()]
    [int]$TimeoutSeconds = 60,

    [Parameter()]
    [string]$SimRacerHost = "192.168.178.68",

    [Parameter()]
    [string]$StrikerPiHost = "strikerpi",

    [Parameter()]
    [string]$ArchibaldHost = "archibald",

    [Parameter()]
    [ValidateSet("HttpLeitstand", "SshDirect", "DirectLegacy")]
    [string]$Transport = "HttpLeitstand",

    [Parameter()]
    [string]$StrikerPiApiUrl = "http://192.168.178.86:8080",

    [Parameter()]
    [ValidateSet("AUTO", "DELEGATED", "MANUAL", "")]
    [string]$SetApprovalMode = "",

    [Parameter()]
    [ValidateSet("git-labor-ssh", "assetto-corsa-content")]
    [string]$WorkspaceContext = "git-labor-ssh",

    [Parameter()]
    [ValidateSet("General_Cyborg", "General_Sim", "Light")]
    [string]$IssuedBy = "General_Cyborg",

    [Parameter()]
    [int]$LockWaitSeconds = 30,

    [Parameter()]
    [int]$LockTtlSeconds = 120,

    [Parameter()]
    [switch]$QueryStatus,

    [Parameter()]
    [switch]$QueryLeitstand
)

$StrikerPiApiUrl = $StrikerPiApiUrl.TrimEnd('/')
$AgentsRoot = "\\$SimRacerHost\ac-sandbox\shared\agents"
$PolicyFile = Join-Path $AgentsRoot "general-SIM\pitwall_control_policy.json"
$MutexLockFile = Join-Path $AgentsRoot "general-SIM\execution_mutex.lock"
$MutexMetaFile = Join-Path $AgentsRoot "general-SIM\execution_mutex.json"

function Invoke-StrikerPiGet {
    param([string]$Path, [int]$TimeoutSec = 8)
    $uri = "$StrikerPiApiUrl$Path"
    return (Invoke-RestMethod -Uri $uri -Method Get -TimeoutSec $TimeoutSec -ErrorAction Stop)
}

function Invoke-StrikerPiPost {
    param([string]$Path, $Payload, [int]$TimeoutSec = 20)
    $uri = "$StrikerPiApiUrl$Path"
    $jsonBody = if ($Payload -is [string]) { $Payload } else { ($Payload | ConvertTo-Json -Depth 8 -Compress) }
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($jsonBody)
    return (Invoke-RestMethod -Uri $uri -Method Post -ContentType "application/json; charset=utf-8" -Body $bytes -TimeoutSec $TimeoutSec -ErrorAction Stop)
}

function Get-PitwallPolicyState {
    if ($Transport -eq "HttpLeitstand") {
        try {
            $st = Invoke-StrikerPiGet -Path "/api/status" -TimeoutSec 5
            if ($st -and $st.policy) { return $st.policy }
        } catch {}
    }
    if (-not (Test-Path $PolicyFile)) {
        return $null
    }
    try {
        return (Get-Content -Path $PolicyFile -Raw -Encoding UTF8 | ConvertFrom-Json)
    } catch {
        return $null
    }
}

function Get-ExecutionMutexStatus {
    $lockExists = Test-Path $MutexLockFile
    $meta = $null
    if (Test-Path $MutexMetaFile) {
        try { $meta = Get-Content -Path $MutexMetaFile -Raw -Encoding UTF8 | ConvertFrom-Json } catch {}
    }
    $expired = $false
    if ($meta -and $meta.expires_at) {
        try {
            $exp = [datetime]::Parse($meta.expires_at).ToUniversalTime()
            if ([datetime]::UtcNow -gt $exp) { $expired = $true }
        } catch {}
    }
    return [pscustomobject]@{
        locked = $lockExists -and (-not $expired)
        lock_file_present = $lockExists
        expired = $expired
        meta = $meta
    }
}

function Get-ForeignInboxConflict {
    param([string]$CurrentContext)
    $dirs = @(
        (Join-Path $AgentsRoot "general-SIM\inbox"),
        (Join-Path $AgentsRoot "light\inbox"),
        (Join-Path $AgentsRoot "rig\inbox"),
        (Join-Path $AgentsRoot "dark\inbox"),
        "\\$SimRacerHost\ac-sandbox\shared\telemetry\inbox"
    )
    foreach ($d in $dirs) {
        if (-not (Test-Path $d)) { continue }
        $files = Get-ChildItem -Path $d -Filter "*.json" -File -ErrorAction SilentlyContinue
        foreach ($f in $files) {
            try {
                $obj = Get-Content -Path $f.FullName -Raw -Encoding UTF8 | ConvertFrom-Json
                if ($obj.execution_context -and $obj.execution_context -ne $CurrentContext) {
                    return "Inbox $($f.Name) aktiv fuer Kontext '$($obj.execution_context)'"
                }
            } catch {}
        }
    }
    return $null
}

function Enter-ExecutionMutex {
    param(
        [string]$Context,
        [string]$Issuer,
        [string]$Target,
        [int]$WaitSec,
        [int]$TtlSec
    )
    $lockDir = Split-Path -Path $MutexLockFile -Parent
    if (-not (Test-Path $lockDir)) {
        New-Item -ItemType Directory -Path $lockDir -Force | Out-Null
    }
    $lockId = [guid]::NewGuid().ToString("N")
    $sw = [System.Diagnostics.Stopwatch]::StartNew()

    while ($true) {
        $conflict = Get-ForeignInboxConflict -CurrentContext $Context
        if (-not $conflict) {
            $status = Get-ExecutionMutexStatus
            if ($status.lock_file_present -and $status.expired) {
                Write-Warning "[MUTEX RECOVERY] Abgelaufenes XOR-Lock wird bereinigt (TTL ueberschritten)."
                Remove-Item -Path $MutexLockFile,$MutexMetaFile -Force -ErrorAction SilentlyContinue
            }
            try {
                $fs = [System.IO.File]::Open($MutexLockFile, [System.IO.FileMode]::CreateNew, [System.IO.FileAccess]::Write, [System.IO.FileShare]::None)
                $metaObj = [ordered]@{
                    lock_id        = $lockId
                    holder_context = $Context
                    issued_by      = $Issuer
                    target_agent   = $Target
                    pid            = $PID
                    acquired_at    = [datetime]::UtcNow.ToString("o")
                    expires_at     = [datetime]::UtcNow.AddSeconds($TtlSec).ToString("o")
                }
                $bytes = ([System.Text.UTF8Encoding]::new($false)).GetBytes(($metaObj | ConvertTo-Json -Depth 4))
                $fs.Write($bytes, 0, $bytes.Length)
                $fs.Close()
                [System.IO.File]::WriteAllBytes($MutexMetaFile, $bytes)
                return $lockId
            } catch [System.IO.IOException] {
                # Lock existiert bereits -> warten
            }
        }

        if ($sw.Elapsed.TotalSeconds -ge $WaitSec) {
            $cur = Get-ExecutionMutexStatus
            $holder = if ($conflict) { $conflict } elseif ($cur.meta) { "Kontext '$($cur.meta.holder_context)' ($($cur.meta.issued_by)) bis $($cur.meta.expires_at)" } else { "anderer aktiver Task" }
            Write-Host "`n[XOR-MUTEX BLOCK] Parallele Ausfuehrung verhindert: $holder`n" -ForegroundColor Red
            exit 4
        }
        Start-Sleep -Seconds 1
    }
}

function Exit-ExecutionMutex {
    param([string]$LockId)
    if (-not $LockId) { return }
    try {
        if (Test-Path $MutexMetaFile) {
            $meta = Get-Content -Path $MutexMetaFile -Raw -Encoding UTF8 | ConvertFrom-Json
            if ($meta.lock_id -and $meta.lock_id -ne $LockId) { return }
        }
        Remove-Item -Path $MutexMetaFile,$MutexLockFile -Force -ErrorAction SilentlyContinue
    } catch {}
}

function Merge-TaskParamsIntoPayload {
    param(
        [Parameter(Mandatory)]
        [System.Collections.IDictionary]$Payload,
        [hashtable]$ExtraParams
    )
    # Einige Worker (z. B. start_dark_terminal.ps1 / worker.ps1) erwarten Felder auf Top-Level,
    # andere unter parameters -> beide Synchron halten ohne Envelope-Felder zu ueberschreiben.
    if (-not $ExtraParams) { return }
    foreach ($entry in $ExtraParams.GetEnumerator()) {
        $key = [string]$entry.Key
        if ([string]::IsNullOrWhiteSpace($key)) { continue }
        if (-not $Payload.Contains($key)) {
            $Payload[$key] = $entry.Value
        }
    }
}

# Verbindlicher Change-Freeze & Cross-Agent-Schreibschutz
$ChangeFreezeRegex = "(?i)(\.agent\.md|\.github[/\\]agents|\.copilot[/\\]agents|AGENTS\.md|\.instructions\.md|SKILL\.md|approval_policy\.json|pitwall_control_policy\.json|wheel_write_release\.json|settings\.json|mcp\.json|tasks\.json|\.code-workspace|start_general_terminal\.ps1|start_light_terminal\.ps1|start_rig_terminal\.ps1|start_dark_terminal\.ps1|start_sarah_terminal\.ps1|worker\.ps1|runner\.ps1|rick_worker\.py|sarah_worker\.py|general_sim_terminal\.py|leitstand_db\.py|telemetry_relay\.py|toolbox_manager\.py|memories[/\\]characters|character_manifest\.sha256\.json|toolbox\.json|priming_profile\.(md|json)|agent_core_framework\.py|character_model\.py|antigravity_safety_policies\.py|light_verifier\.py|agent_ollama_tool_runtime\.py|leitstand_auth\.py|priming_loader\.py|path_abstraction\.py|dark_character_dojo\.py|memories[/\\]characters[/\\]skills|leitstand\.db|leitstand_api\.token)"
$combinedPayloadCheck = "$Action $Prompt $($Params | ConvertTo-Json -Compress -ErrorAction SilentlyContinue)"
if ($combinedPayloadCheck -match $ChangeFreezeRegex) {
    Write-Error "[CHANGE-FREEZE BLOCK] Sicherheitsverstoß: Kein Agent darf eigene oder fremde Agenten-Profile (.agent.md), Skills (SKILL.md), System-Configs oder Worker-Skripte ohne manuelle Nutzer-Freigabe ändern!"
    return
}

if ($SetApprovalMode -ne "") {
    $mode = $SetApprovalMode.ToUpper()
    if ($Transport -eq "HttpLeitstand") {
        try {
            $resp = Invoke-StrikerPiPost -Path "/api/approvals/policy" -Payload @{ mode = $mode; updated_by = "Send-SimAgentTask" } -TimeoutSec 6
            Write-Host "`n[+] Freigabemodus via Pitwall HTTP auf '$mode' gesetzt! ($StrikerPiApiUrl)`n" -ForegroundColor Green
            return
        } catch {
            Write-Warning "HTTP Policy-Update fehlgeschlagen ($StrikerPiApiUrl): $($_.Exception.Message)"
        }
    }
    if (Test-Path $PolicyFile) {
        try {
            $pol = Get-Content -Path $PolicyFile -Raw -Encoding UTF8 | ConvertFrom-Json
            $pol | Add-Member -NotePropertyName "mode" -NotePropertyValue $mode -Force
            $pol | Add-Member -NotePropertyName "updated_at" -NotePropertyValue (Get-Date -Format "o") -Force
            $pol | Add-Member -NotePropertyName "updated_by" -NotePropertyValue "Send-SimAgentTask" -Force
            [System.IO.File]::WriteAllText($PolicyFile, ($pol | ConvertTo-Json -Depth 10), ([System.Text.UTF8Encoding]::new($false)))
            Write-Host "`n[+] Freigabemodus in pitwall_control_policy.json erfolgreich auf '$mode' gesetzt!`n" -ForegroundColor Green
        } catch {
            Write-Warning "Fehler beim Aktualisieren von $PolicyFile : $_"
        }
    } else {
        Write-Warning "Kann pitwall_control_policy.json nicht erreichen ($PolicyFile). approval_policy.json bleibt per Change-Freeze unangetastet!"
    }
    return
}

# Status-Abfrage aller Agenten (SSH-frei via StrikerPi HTTP API)
if ($QueryStatus) {
    if ($Transport -eq "HttpLeitstand") {
        try {
            $statusResp = Invoke-StrikerPiGet -Path "/api/status" -TimeoutSec 8
            $healthResp = Invoke-StrikerPiGet -Path "/api/leitstand/health" -TimeoutSec 8
            $dbStats = $null
            try { $dbStats = Invoke-StrikerPiGet -Path "/api/leitstand/db/stats" -TimeoutSec 5 } catch {}

            $polObj = $statusResp.policy
            $curPolicy = if ($polObj -and $polObj.mode) { "$($polObj.mode)".ToUpper() } else { "MANUAL" }
            $globalPaused = ($polObj -and $polObj.agents_paused -eq $true)
            $llmMode = if ($polObj -and $polObj.llm_backend) { "$($polObj.llm_backend)" } elseif ($healthResp -and $healthResp.llm_backend) { "$($healthResp.llm_backend)" } else { "ollama" }
            Write-Host "`n=== Verbund-Status via Pitwall HTTP Gateway ($StrikerPiApiUrl) ===" -ForegroundColor Cyan
            Write-Host "  General Sim Freigabe-Gate: [$curPolicy]" -ForegroundColor $(if ($curPolicy -in @("AUTO", "DELEGATED")) { "Green" } else { "Yellow" })
            Write-Host "  Pitwall Global-Gate:       [$(if ($globalPaused) { 'PAUSIERT' } else { 'FREIGEGEBEN' })]" -ForegroundColor $(if ($globalPaused) { "Red" } else { "Green" })
            Write-Host "  LLM Backend / Routing:     $llmMode | MQTT=$(if ($statusResp.mqtt_connected) { 'online' } else { 'offline' })" -ForegroundColor Gray
            if ($dbStats -and $dbStats.counts) {
                Write-Host "  Leitstand-DB:              log_entries=$($dbStats.counts.log_entries) | open_gaps=$($dbStats.counts.capability_gaps) | schema_v=$($dbStats.schema_version)" -ForegroundColor Gray
            }
            Write-Host ""
            foreach ($agRow in @($healthResp.agents)) {
                $aid = "$($agRow.agent_id)".ToUpper()
                $st = "$($agRow.status)"
                $upd = if ($agRow.last_seen_utc) { [string]$agRow.last_seen_utc } else { [string]$agRow.updated_at }
                $col = if ($st -eq "ok") { "Green" } elseif ($st -eq "idle") { "Cyan" } else { "Yellow" }
                Write-Host ("  {0,-12} -> status={1,-7} | runtime={2,-18} | char={3,-24} | updated={4}" -f $aid, $st, $agRow.runtime_core, $agRow.active_character_id, $upd) -ForegroundColor $col
            }
            Write-Host ""
            return
        } catch {
            Write-Error "[HTTP-STATUS FEHLER] StrikerPi API ($StrikerPiApiUrl) nicht erreichbar (kein SSH-Fallback im HttpLeitstand-Modus): $($_.Exception.Message)"
            return
        }
    }
    $polObj = Get-PitwallPolicyState
    $curPolicy = if ($polObj -and $polObj.mode) { $polObj.mode.ToUpper() } else { "MANUAL (Standard)" }
    $globalPaused = ($polObj -and $polObj.agents_paused -eq $true)
    $mutexState = Get-ExecutionMutexStatus

    Write-Host "`n=== SimRacer & Verbund Agenten-Terminals Status (DirectLegacy) ===" -ForegroundColor Cyan
    $pColor = if ($curPolicy -eq "AUTO" -or $curPolicy -eq "DELEGATED") { "Green" } else { "Yellow" }
    Write-Host "  General Sim Freigabe-Gate: [$curPolicy] (Umschalten mit -SetApprovalMode AUTO/MANUAL)" -ForegroundColor $pColor
    $gateText = if ($globalPaused) { "PAUSIERT (Alle Ausfuehrungen ueber Pitwall gesperrt)" } else { "FREIGEGEBEN (Queues arbeiten FIFO)" }
    Write-Host "  Pitwall Global-Gate:       [$gateText]" -ForegroundColor $(if ($globalPaused) { "Red" } else { "Green" })
    if ($mutexState.locked -and $mutexState.meta) {
        Write-Host "  XOR-Mutex Verriegelung:    [GESPERRT durch $($mutexState.meta.holder_context) / $($mutexState.meta.issued_by) -> @$($mutexState.meta.target_agent)]" -ForegroundColor Yellow
    } else {
        Write-Host "  XOR-Mutex Verriegelung:    [FREI]" -ForegroundColor Green
    }
    Write-Host ""
    $agents = @("general", "light", "rig", "dark", "sarah")
    foreach ($ag in $agents) {
        $agDir = if ($ag -eq "general") { "general-SIM" } else { $ag }
        $inbox = if ($ag -eq "sarah") { "\\$SimRacerHost\ac-sandbox\shared\telemetry\inbox" } else { Join-Path $AgentsRoot "$agDir\inbox" }
        $connected = Test-Path $inbox
        $queueCount = 0
        if ($connected) {
            $queueCount = (Get-ChildItem -Path $inbox -Filter "*.json" -File -ErrorAction SilentlyContinue | Measure-Object).Count
        }
        $pitState = if ($polObj -and $polObj.agent_states -and $polObj.agent_states.$ag) { $polObj.agent_states.$ag } else { "active" }
        $statusStr = if (-not $connected) { "[OFFLINE]" } elseif ($queueCount -gt 0) { "[BUSY: $queueCount | $pitState]" } else { "[IDLE | $pitState]" }
        $color = if (-not $connected) { "DarkGray" } elseif ($pitState -ne "active") { "Red" } elseif ($queueCount -gt 0) { "Yellow" } else { "Green" }
        Write-Host ("  {0,-9} -> {1,-22} (Inbox: {2})" -f $ag.ToUpper(), $statusStr, $inbox) -ForegroundColor $color
    }
    Write-Host ""
    return
}

if ($QueryLeitstand) {
    if ($Transport -eq "HttpLeitstand") {
        try {
            $proto = Invoke-StrikerPiGet -Path "/api/leitstand/protocol?limit=15&refresh=1" -TimeoutSec 12
            $gaps = $null
            try { $gaps = Invoke-StrikerPiGet -Path "/api/leitstand/missing-tools" -TimeoutSec 8 } catch {}
            Write-Host "`n=== General SIM Leitstand-Protokoll via HTTP ($StrikerPiApiUrl) ===" -ForegroundColor Cyan
            foreach ($obj in @($proto.entries | Select-Object -First 15)) {
                $col = switch ($obj.final_status) {
                    "VerifiedSuccess"    { "Green" }
                    "Executed"           { "Cyan" }
                    "MissingCapability"  { "Yellow" }
                    "Unsupported"        { "Yellow" }
                    default              { "Red" }
                }
                $tsShort = if ($obj.timestamp) { ([string]$obj.timestamp).Substring(0, [Math]::Min(19, ([string]$obj.timestamp).Length)) } else { "-" }
                $chainStr = if ($obj.chain) { ($obj.chain -join "->") } else { "$($obj.agent)" }
                Write-Host ("  [{0}] {1,-26} | {2,-26} | {3,-16} | {4}" -f $tsShort, $obj.task_id, $chainStr, $obj.final_status, $obj.summary) -ForegroundColor $col
            }
            if ($gaps) {
                Write-Host "`n  Fehlende Werkzeuge: $($gaps.unique_missing_tools) | Fehlende Kompetenzen: $($gaps.unique_missing_competencies) | Gap-Events: $($gaps.total_gap_events)" -ForegroundColor Yellow
            }
            Write-Host ""
            return
        } catch {
            Write-Warning "HTTP Leitstand-Abfrage fehlgeschlagen, versuche lokalen Fallback: $($_.Exception.Message)"
        }
    }
    $protoFile = Join-Path $AgentsRoot "general-SIM\logs\leitstand_protocol.jsonl"
    $gapsFile = Join-Path $AgentsRoot "general-SIM\logs\capability_gaps_summary.json"
    Write-Host "`n=== General SIM Leitstand-Protokoll & Missing-Tools-Digest ===" -ForegroundColor Cyan
    if (Test-Path $protoFile) {
        $rows = @(Get-Content -Path $protoFile -Encoding UTF8 -ErrorAction SilentlyContinue | Where-Object { $_.Trim() -ne "" } | Select-Object -Last 15)
        [array]::Reverse($rows)
        foreach ($r in $rows) {
            try {
                $obj = $r | ConvertFrom-Json
                $col = switch ($obj.final_status) {
                    "VerifiedSuccess"    { "Green" }
                    "Executed"           { "Cyan" }
                    "MissingCapability"  { "Yellow" }
                    "Unsupported"        { "Yellow" }
                    default              { "Red" }
                }
                Write-Host ("  [{0}] {1,-26} | {2,-18} | {3,-20} | {4}" -f ([string]$obj.timestamp).Substring(0, [Math]::Min(19, ([string]$obj.timestamp).Length)), $obj.task_id, $obj.final_status, $obj.error_code, $obj.summary) -ForegroundColor $col
            } catch {}
        }
    } else {
        Write-Host "  (Noch keine Eintraege in $protoFile)" -ForegroundColor DarkGray
    }
    if (Test-Path $gapsFile) {
        try {
            $g = Get-Content -Path $gapsFile -Raw -Encoding UTF8 | ConvertFrom-Json
            Write-Host "`n  Fehlende Werkzeuge: $($g.unique_missing_tools) | Fehlende Kompetenzen: $($g.unique_missing_competencies) | Gap-Events: $($g.total_gap_events)" -ForegroundColor Yellow
            foreach ($mt in @($g.missing_tools)) {
                Write-Host ("    - @{0}: {1} ({2}x)" -f $mt.agent, $mt.tool, $mt.count) -ForegroundColor Yellow
            }
        } catch {}
    }
    Write-Host ""
    return
}

$TargetAgent = $TargetAgent.ToLower()

# --- 1. HIERARCHIE-GATE ---
if ($IssuedBy -eq "Light" -and $TargetAgent -in @("general", "general-sim", "light")) {
    Write-Host "`n[HIERARCHIE-BLOCK] '$IssuedBy' darf nur untergeordnete Worker (dark, rig, sarah, rick) ansteuern, nicht '@$TargetAgent'.`n" -ForegroundColor Red
    exit 3
}

# --- 2. PITWALL-FREIGABE-GATE ---
$policy = Get-PitwallPolicyState
if ($policy) {
    if ($policy.agents_paused -eq $true) {
        Write-Host "`n[PITWALL-GATE BLOCK] Globale Pitwall-Freigabe ist PAUSIERT (agents_paused=true). Task abgelehnt.`n" -ForegroundColor Red
        exit 3
    }
    $chkAg = if ($TargetAgent -eq "general-sim") { "general" } else { $TargetAgent }
    if ($policy.agent_states -and $policy.agent_states.$chkAg) {
        $agPolicyState = "$($policy.agent_states.$chkAg)".ToLower()
        if ($agPolicyState -in @("paused", "disabled")) {
            Write-Host "`n[PITWALL-GATE BLOCK] Agent '@$TargetAgent' ist auf der Pitwall auf '$agPolicyState' gesetzt.`n" -ForegroundColor Red
            exit 3
        }
    }
    if ($policy.mode -and "$($policy.mode)".ToUpper() -eq "MANUAL" -and $TargetAgent -in @("dark", "rig", "sarah", "rick") -and $IssuedBy -notin @("General_Sim", "General_Cyborg", "Light")) {
        Write-Host "`n[PITWALL-GATE BLOCK] Modus MANUAL erfordert Freigabe durch General/Light.`n" -ForegroundColor Red
        exit 3
    }
}

# --- 2b. STANDARD-TRANSPORT: SSH-FREI UEBER GENERAL SIM HTTP GATEWAY ---
if ($Transport -eq "HttpLeitstand") {
    $targetWorker = if ($TargetAgent -in @("general", "general-sim")) { "" } else { $TargetAgent }
    $effectiveAction = if ($Prompt -ne "" -and (-not $PSBoundParameters.ContainsKey("Action") -or $Action -eq "ProcessPrompt")) { "ProcessPrompt" } else { $Action }
    $effectivePrompt = if ($Prompt -ne "") {
        $Prompt
    } elseif ($Params -and $Params.Count -gt 0) {
        "Aktion ${effectiveAction}: $($Params | ConvertTo-Json -Depth 4 -Compress)"
    } else {
        $effectiveAction
    }
    $waitWindowSec = if ($Wait) { [Math]::Min(12.0, [Math]::Max(1.0, [double]$TimeoutSeconds)) } else { 2.0 }
    $dispatchBody = [ordered]@{
        prompt            = $effectivePrompt
        target_worker     = $targetWorker
        action            = $effectiveAction
        parameters        = $Params
        sender            = "General_Cyborg"
        issued_by         = $IssuedBy
        execution_context = $WorkspaceContext
        wait_seconds      = $waitWindowSec
        timeout_seconds   = $TimeoutSeconds
    }
    try {
        $resp = Invoke-StrikerPiPost -Path "/api/general-sim/dispatch" -Payload $dispatchBody -TimeoutSec ([Math]::Max(20, [int]$waitWindowSec + 12))
    } catch {
        $statusCode = 0
        try { $statusCode = [int]$_.Exception.Response.StatusCode } catch {}
        if ($statusCode -eq 423) {
            Write-Host "`n[PITWALL-GATE BLOCK] $($_.Exception.Message)`n" -ForegroundColor Red
            exit 3
        }
        Write-Error "[HTTP-DISPATCH FEHLER] Konnte General Sim Gateway ($StrikerPiApiUrl/api/general-sim/dispatch) nicht ansprechen: $($_.Exception.Message)"
        return
    }
    $tid = [string]$resp.task_id
    $routeLabel = if ($targetWorker) { "General_SIM -> @$targetWorker" } else { "General_SIM (Auto-Routing)" }
    Write-Host "`n[+] Task via HTTP an General Sim uebermittelt: $tid ($routeLabel) [Kontext: $WorkspaceContext | Issuer: $IssuedBy]" -ForegroundColor Green

    if (-not $Wait) {
        if ($resp.completed) {
            Write-Host "    Status: $($resp.status) | Ausgabe:`n$($resp.output)" -ForegroundColor Cyan
        } else {
            Write-Host "[i] Asynchron eingereiht (GET $StrikerPiApiUrl/api/general-sim/dispatch/$tid).`n" -ForegroundColor DarkCyan
        }
        return
    }

    $finalResp = $resp
    if (-not $finalResp.completed -and $tid) {
        Write-Host "[*] Warte via HTTP Polling auf Rueckmeldung von General Sim (Timeout: ${TimeoutSeconds}s)..." -ForegroundColor Yellow
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        while ($sw.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
            Start-Sleep -Milliseconds 750
            try {
                $poll = Invoke-StrikerPiGet -Path "/api/general-sim/dispatch/$tid" -TimeoutSec 10
                if ($poll -and $poll.completed) {
                    $finalResp = $poll
                    break
                }
            } catch {}
        }
    }

    if (-not $finalResp.completed) {
        Write-Warning "[-] Timeout nach ${TimeoutSeconds}s fuer Task $tid (State: $($finalResp.state))."
        return
    }

    $resStatus = if ($finalResp.status) { [string]$finalResp.status } else { "Success" }
    $stColor = switch -Regex ($resStatus) {
        "(?i)^(VerifiedSuccess|Success|Ok)$" { "Green" }
        "(?i)Executed" { "Cyan" }
        "(?i)MissingCapability|Unsupported|Ignored|Pending" { "Yellow" }
        default { "Red" }
    }
    Write-Host "`n========================= RUECKMELDUNG ERHALTEN =========================" -ForegroundColor Cyan
    Write-Host "Task-ID:      $($finalResp.task_id)" -ForegroundColor White
    if ($finalResp.sub_task_id) { Write-Host "Sub-Task-ID:  $($finalResp.sub_task_id)" -ForegroundColor Gray }
    if ($finalResp.chain) { Write-Host "Kette:        $($finalResp.chain -join ' -> ')" -ForegroundColor Gray }
    if ($finalResp.delegated_to) { Write-Host "Delegiert an: @$($finalResp.delegated_to)" -ForegroundColor White }
    Write-Host "Status:       $resStatus" -ForegroundColor $stColor
    Write-Host "Leitstand:    leitstand_confirmed=$($finalResp.leitstand_confirmed)" -ForegroundColor $(if ($finalResp.leitstand_confirmed) { "Green" } else { "Yellow" })
    if ($finalResp.error_code -and $finalResp.error_code -ne "NONE") { Write-Host "Fehlercode:   $($finalResp.error_code)" -ForegroundColor Yellow }
    if ($finalResp.tool_used) { Write-Host "Werkzeug:     $($finalResp.tool_used)" -ForegroundColor Gray }
    if ($finalResp.executed_handler) { Write-Host "Handler:      $($finalResp.executed_handler)" -ForegroundColor Gray }
    Write-Host "Hardware:     $($finalResp.hardware_node)" -ForegroundColor DarkGray
    Write-Host "------------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "Ausgabe:`n$($finalResp.output)" -ForegroundColor White
    Write-Host "========================================================================`n" -ForegroundColor Cyan
    return
}

# --- 3. DIRECTLEGACY: STRIKTE XOR-MUTEX-VERRIEGELUNG ---
$activeLockId = Enter-ExecutionMutex -Context $WorkspaceContext -Issuer $IssuedBy -Target $TargetAgent -WaitSec $LockWaitSeconds -TtlSec $LockTtlSeconds
try {

if ($TargetAgent -eq "rick") {
    $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
    $randSuffix = [System.IO.Path]::GetRandomFileName().Replace(".", "").Substring(0, 4)
    $taskId = "task_${timestamp}_${randSuffix}"
    $taskData = [ordered]@{
        task_id           = $taskId
        sender            = "git-labor-powershell"
        issued_by         = $IssuedBy
        approved_by       = $IssuedBy
        execution_context = $WorkspaceContext
        target            = "rick"
        action            = if ($Prompt -ne "") { "note" } else { $Action }
        prompt            = $Prompt
        parameters        = $Params
        created_at        = (Get-Date).ToUniversalTime().ToString("o")
    }
    Merge-TaskParamsIntoPayload -Payload $taskData -ExtraParams $Params
    $tmpJson = Join-Path $env:TEMP "$taskId.json"
    [System.IO.File]::WriteAllText($tmpJson, ($taskData | ConvertTo-Json -Depth 5), ([System.Text.UTF8Encoding]::new($false)))
    scp -q $tmpJson "${StrikerPiHost}:/opt/rick-agent/inbox/${taskId}.json"
    Remove-Item $tmpJson -Force -ErrorAction SilentlyContinue
    Write-Host "`n[+] Task übermittelt: $taskId an Agent '@rick' via SSH ($StrikerPiHost) [Kontext: $WorkspaceContext | Issuer: $IssuedBy]" -ForegroundColor Green
    if (-not $Wait) { return }
    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    while ($sw.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
        $res = ssh -n -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=4 -o ServerAliveCountMax=2 $StrikerPiHost "cat /opt/rick-agent/outbox/result_${taskId}.json 2>/dev/null" 2>$null
        if ($res) {
            Write-Host "`n$res`n" -ForegroundColor Cyan
            return
        }
        Start-Sleep -Seconds 1
    }
    Write-Warning "[-] Timeout nach ${TimeoutSeconds}s fuer Rick Task $taskId."
    return
}

if ($TargetAgent -eq "sarah") {
    $archMount = (ssh -n -o BatchMode=yes -o ConnectTimeout=4 $ArchibaldHost "mountpoint -q /mnt/ac-sandbox && echo MOUNTED || echo LOCAL" 2>$null | Out-String).Trim()
    if ($archMount -ne "MOUNTED") {
        $timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
        $randSuffix = [System.IO.Path]::GetRandomFileName().Replace(".", "").Substring(0, 4)
        $taskId = "task_${timestamp}_${randSuffix}"
        $taskData = [ordered]@{
            task_id           = $taskId
            target            = "sarah"
            target_agent      = "sarah"
            sender            = "git-labor-powershell"
            source            = "git-labor-powershell"
            issued_by         = $IssuedBy
            approved_by       = $IssuedBy
            execution_context = $WorkspaceContext
            priority          = 2
            origin            = "ssh_cyborg"
            hop_count         = 0
            action            = if ($Prompt -ne "" -and (-not $PSBoundParameters.ContainsKey("Action") -or $Action -eq "ProcessPrompt")) { "ProcessPrompt" } else { $Action }
            prompt            = $Prompt
            memory_scope      = "memories/host/sarah"
            parameters        = $Params
            created_at        = (Get-Date).ToUniversalTime().ToString("o")
        }
        Merge-TaskParamsIntoPayload -Payload $taskData -ExtraParams $Params
        $tmpJson = Join-Path $env:TEMP "$taskId.json"
        [System.IO.File]::WriteAllText($tmpJson, ($taskData | ConvertTo-Json -Depth 5), ([System.Text.UTF8Encoding]::new($false)))
        scp -q $tmpJson "${ArchibaldHost}:/home/archibald/ac-pitwall/inbox/${taskId}.json"
        $scpRc = $LASTEXITCODE
        Remove-Item $tmpJson -Force -ErrorAction SilentlyContinue
        if ($scpRc -ne 0) {
            Write-Error "Konnte Task $taskId nicht per SSH an ${ArchibaldHost}:/home/archibald/ac-pitwall/inbox/ uebermitteln (SCP Exit $scpRc)."
            return
        }
        Write-Host "`n[+] Task übermittelt: $taskId an Agent '@sarah' via SSH ($ArchibaldHost, SMB nicht gemountet) [Kontext: $WorkspaceContext | Issuer: $IssuedBy]" -ForegroundColor Green
        if (-not $Wait) { return }
        Write-Host "[*] Warte auf Rückmeldung von @sarah ($ArchibaldHost, Timeout: ${TimeoutSeconds}s)..." -ForegroundColor Yellow
        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        $rawRes = ""
        while ($sw.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
            $candidate = ssh -n -o BatchMode=yes -o ConnectTimeout=5 -o ServerAliveInterval=4 -o ServerAliveCountMax=2 $ArchibaldHost "cat /home/archibald/ac-pitwall/outbox/result_${taskId}.json 2>/dev/null" 2>$null
            if ($candidate) {
                $rawRes = ($candidate -join "`n")
                break
            }
            Start-Sleep -Seconds 1
        }
        if (-not $rawRes) {
            Write-Warning "[-] Timeout nach ${TimeoutSeconds}s fuer Sarah Task $taskId ($ArchibaldHost)."
            return
        }
        $smbOutbox = "\\$SimRacerHost\ac-sandbox\shared\telemetry\outbox"
        try {
            if (Test-Path $smbOutbox) {
                [System.IO.File]::WriteAllText((Join-Path $smbOutbox "result_${taskId}.json"), $rawRes, ([System.Text.UTF8Encoding]::new($false)))
            }
        } catch {}
        try {
            $resultJson = $rawRes | ConvertFrom-Json -ErrorAction Stop
            $stColor = if ($resultJson.status -in @("VerifiedSuccess", "Success")) { "Green" } elseif ($resultJson.status -eq "Executed") { "Cyan" } else { "Yellow" }
            Write-Host "`n========================= RÜCKMELDUNG ERHALTEN =========================" -ForegroundColor Cyan
            Write-Host "Task-ID:      $($resultJson.task_id)" -ForegroundColor White
            Write-Host "Agent:        $($resultJson.agent)" -ForegroundColor White
            Write-Host "Status:       $($resultJson.status)" -ForegroundColor $stColor
            if ($null -ne $resultJson.leitstand_confirmed) { Write-Host "Leitstand:    leitstand_confirmed=$($resultJson.leitstand_confirmed)" -ForegroundColor Gray }
            Write-Host "Exit-Code:    $($resultJson.exit_code)" -ForegroundColor White
            Write-Host "------------------------------------------------------------------------" -ForegroundColor DarkGray
            Write-Host "Ausgabe:`n$($resultJson.output)" -ForegroundColor White
            Write-Host "========================================================================`n" -ForegroundColor Cyan
        } catch {
            Write-Host "`n$rawRes`n" -ForegroundColor Cyan
        }
        return
    }
}
$TargetDir = if ($TargetAgent -eq "general") { "general-SIM" } else { $TargetAgent }
$TargetInbox = if ($TargetAgent -eq "sarah") { "\\$SimRacerHost\ac-sandbox\shared\telemetry\inbox" } else { Join-Path $AgentsRoot "$TargetDir\inbox" }
$TargetOutbox = if ($TargetAgent -eq "sarah") { "\\$SimRacerHost\ac-sandbox\shared\telemetry\outbox" } else { Join-Path $AgentsRoot "$TargetDir\outbox" }
$TargetLogs = if ($TargetAgent -eq "sarah") { "\\$SimRacerHost\ac-sandbox\shared\telemetry\logs" } else { Join-Path $AgentsRoot "$TargetDir\logs" }

if (-not (Test-Path $TargetInbox)) {
    try {
        New-Item -ItemType Directory -Path $TargetInbox -Force | Out-Null
    } catch {
        Write-Error "Kann Ziel-Inbox nicht erreichen: $TargetInbox ($($_.Exception.Message))"
        return
    }
}
if (-not (Test-Path $TargetOutbox)) {
    New-Item -ItemType Directory -Path $TargetOutbox -Force | Out-Null
}

$timestamp = Get-Date -Format "yyyyMMdd_HHmmss"
$randSuffix = [System.IO.Path]::GetRandomFileName().Replace(".", "").Substring(0, 4)
$taskId = "task_${timestamp}_${randSuffix}"

function Get-TaskContextSubset {
    param([string]$Target, [string]$Act, [string]$Prm)
    $txt = "$Act $Prm".ToLowerInvariant()
    $subsets = [System.Collections.Generic.List[string]]::new()
    if ($txt -match "(race\.ini|video\.ini|csp|preset|setup|\.ini|grass|benchmark|optim)") {
        $subsets.Add("Assetto_Corsa_Config")
        $subsets.Add("ini_parsing")
        if ($Target -in @("rig", "dark")) { $subsets.Add("Optimization_Sandbox_Core") }
    }
    if ($txt -match "(vr|steamvr|focus|vive|ffb|fanatec|gpu|vram|5070)") { $subsets.Add("Hardware_VR_Telemetry") }
    if ($txt -match "(docker|sandbox|container|novnc|8006|2222)") { $subsets.Add("Docker_Sandbox_Guest") }
    if ($txt -match "(replay|video|cut|mp4|stint|lap|sector|telemetr|sarah|funk|radio)") { $subsets.Add("Telemetry_Coaching_Media") }
    if ($txt -match "(mqtt|relay|mosquitto|8080|1883|git)") { $subsets.Add("Edge_Relay_MQTT") }
    if ($subsets.Count -eq 0) {
        switch ($Target) {
            "dark"  { $subsets.Add("Docker_Sandbox_Guest"); $subsets.Add("Optimization_Sandbox_Core"); $subsets.Add("ini_parsing") }
            "light" { $subsets.Add("Assetto_Corsa_Config"); $subsets.Add("Docker_Sandbox_Guest") }
            "rig"   { $subsets.Add("Hardware_VR_Telemetry"); $subsets.Add("Optimization_Sandbox_Core") }
            "sarah" { $subsets.Add("Telemetry_Coaching_Media") }
            "rick"  { $subsets.Add("Edge_Relay_MQTT") }
            default { $subsets.Add("Workspace_Orchestration") }
        }
    }
    return ,($subsets | Select-Object -Unique)
}

$ctxSubset = Get-TaskContextSubset -Target $TargetAgent -Act $Action -Prm $Prompt
$memScope  = if ($TargetAgent -eq "dark") { "memories/sandbox" } else { "memories/host/$TargetAgent" }

$taskData = [ordered]@{
    task_id           = $taskId
    target            = $TargetAgent
    target_agent      = $TargetAgent
    sender            = "git-labor-powershell"
    source            = "git-labor-powershell"
    issued_by         = $IssuedBy
    approved_by       = $IssuedBy
    execution_context = $WorkspaceContext
    priority          = 2
    origin            = "ssh_cyborg"
    hop_count         = 0
    action            = if ($Prompt -ne "" -and (-not $PSBoundParameters.ContainsKey("Action") -or $Action -eq "ProcessPrompt")) { "ProcessPrompt" } else { $Action }
    prompt            = $Prompt
    context_subset    = $ctxSubset
    memory_scope      = $memScope
    parameters        = $Params
    created_at        = (Get-Date).ToUniversalTime().ToString("o")
}
Merge-TaskParamsIntoPayload -Payload $taskData -ExtraParams $Params

$taskFile = Join-Path $TargetInbox "$taskId.json"
[System.IO.File]::WriteAllText($taskFile, ($taskData | ConvertTo-Json -Depth 5), ([System.Text.UTF8Encoding]::new($false)))

Write-Host "`n[+] Task übermittelt: $taskId an Agent '@$TargetAgent' ($Action) [Kontext: $WorkspaceContext | Issuer: $IssuedBy]" -ForegroundColor Green
Write-Host "    Datei: $taskFile" -ForegroundColor Gray

if (-not $Wait) {
    Write-Host "[i] Asynchron abgeschickt. Status und Rückmeldung können per -QueryStatus oder in outbox/ eingesehen werden.`n" -ForegroundColor DarkCyan
    return
}

Write-Host "[*] Warte auf Rückmeldung in outbox (Timeout: ${TimeoutSeconds}s)..." -ForegroundColor Yellow
$resultFile = Join-Path $TargetOutbox "result_$taskId.json"
$logFile = Join-Path $TargetLogs "task_$taskId.log"

$stopwatch = [System.Diagnostics.Stopwatch]::StartNew()
$resultFound = $false

while ($stopwatch.Elapsed.TotalSeconds -lt $TimeoutSeconds) {
    if (Test-Path $resultFile) {
        $resultFound = $true
        break
    }
    Start-Sleep -Seconds 1
}

if (-not $resultFound) {
    Write-Warning "[-] Timeout: Nach ${TimeoutSeconds}s liegt noch kein Ergebnis in $resultFile vor."
    return
}

$resultJson = $null
for ($attempt = 1; $attempt -le 5; $attempt++) {
    Start-Sleep -Milliseconds 200 # SMB-Flush abwarten
    try {
        $rawRes = Get-Content -Path $resultFile -Raw -Encoding UTF8 -ErrorAction Stop
        if ($rawRes -and $rawRes.Trim().Length -gt 2) {
            $resultJson = $rawRes | ConvertFrom-Json -ErrorAction Stop
            if ($resultJson) { break }
        }
    } catch {
        $resultJson = $null
    }
}
if ($resultJson) {
    $stColor = switch ($resultJson.status) {
        "VerifiedSuccess"    { "Green" }
        "Success"            { "Green" }
        "Executed"           { "Cyan" }
        "MissingCapability"  { "Yellow" }
        "Unsupported"        { "Yellow" }
        "Ignored"            { "Yellow" }
        default              { "Red" }
    }
    Write-Host "`n========================= RÜCKMELDUNG ERHALTEN =========================" -ForegroundColor Cyan
    Write-Host "Task-ID:      $($resultJson.task_id)" -ForegroundColor White
    Write-Host "Agent:        $($resultJson.agent)" -ForegroundColor White
    Write-Host "Status:       $($resultJson.status)" -ForegroundColor $stColor
    if ($resultJson.error_code) { Write-Host "Fehlercode:   $($resultJson.error_code)" -ForegroundColor Yellow }
    if ($resultJson.executed_handler) { Write-Host "Handler:      $($resultJson.executed_handler)" -ForegroundColor Gray }
    if ($resultJson.tool_used) { Write-Host "Werkzeug:     $($resultJson.tool_used)" -ForegroundColor Gray }
    if ($resultJson.missing_tools -and @($resultJson.missing_tools).Count -gt 0) {
        Write-Host "Fehlende Tools: $((@($resultJson.missing_tools)) -join ', ')" -ForegroundColor Yellow
    }
    if ($resultJson.ollama_extension_proposal) {
        Write-Host "Ollama-Vorschlag: $($resultJson.ollama_extension_proposal | ConvertTo-Json -Compress)" -ForegroundColor DarkCyan
    }
    Write-Host "Exit-Code:    $($resultJson.exit_code)" -ForegroundColor White
    Write-Host "Dauer:        $($resultJson.duration_seconds) s" -ForegroundColor Gray
    Write-Host "------------------------------------------------------------------------" -ForegroundColor DarkGray
    Write-Host "Ausgabe:`n$($resultJson.output)" -ForegroundColor White
    if (Test-Path $logFile) {
        Write-Host "Log-Datei:    $logFile" -ForegroundColor DarkGray
    }
    Write-Host "========================================================================`n" -ForegroundColor Cyan
} else {
    Write-Warning "Ergebnisdatei vorhanden, konnte auch nach SMB-Retry nicht als JSON geparst werden: $resultFile"
}
} finally {
    Exit-ExecutionMutex -LockId $activeLockId
}
