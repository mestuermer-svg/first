<#
.SYNOPSIS
    Watch-GrenztestObserver.ps1 - Passiver Read-Only-Beobachter fuer den Agenten-Grenztest.
.DESCRIPTION
    Pollt im festen Intervall (Standard 5 s) StrikerPi-Endpunkte, GPU-Status, Balance-Datei,
    agent_comm_history.jsonl und SMB-Queues strikt lesend. Greift niemals in laufende
    Agenten-Queues oder Prozesse ein. Beendet sich sauber bei Vorliegen von STOP_OBSERVER.
#>
[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$RunDir,

    [Parameter()]
    [int]$IntervalSeconds = 5,

    [Parameter()]
    [int]$MaxDurationSeconds = 1500,

    [Parameter()]
    [string]$StrikerPiBase = "http://192.168.178.86:8080",

    [Parameter()]
    [string]$SimRacerHost = "192.168.178.68"
)

$ErrorActionPreference = "Continue"
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

if (-not (Test-Path -LiteralPath $RunDir)) {
    New-Item -ItemType Directory -Path $RunDir -Force | Out-Null
}

$stopFile = Join-Path $RunDir "STOP_OBSERVER"
$jsonlPath = Join-Path $RunDir "cyborg_observer.jsonl"
$metaPath = Join-Path $RunDir "observer_meta.json"
$sharedRoot = "\\$SimRacerHost\ac-sandbox\shared"
$balanceFile = Join-Path $sharedRoot "agents\general-SIM\logs\ollama_balance_state.json"
$commHistFile = Join-Path $sharedRoot "agents\general-SIM\logs\agent_comm_history.jsonl"
$mutexLockFile = Join-Path $sharedRoot "agents\general-SIM\execution_mutex.lock"

$inboxDirs = [ordered]@{
    "general" = Join-Path $sharedRoot "agents\general-SIM\inbox"
    "light"   = Join-Path $sharedRoot "agents\light\inbox"
    "rig"     = Join-Path $sharedRoot "agents\rig\inbox"
    "dark"    = Join-Path $sharedRoot "agents\dark\inbox"
    "sarah"   = Join-Path $sharedRoot "telemetry\inbox"
}

function Invoke-GetJsonSafe {
    param([string]$Url, [int]$TimeoutSec = 4)
    try {
        return Invoke-RestMethod -Uri $Url -TimeoutSec $TimeoutSec -ErrorAction Stop
    } catch {
        return $null
    }
}

function Get-LocalGpuSmi {
    try {
        $raw = & nvidia-smi --query-gpu=temperature.gpu,utilization.gpu,memory.used,memory.free --format=csv,noheader,nounits 2>$null
        if ($LASTEXITCODE -eq 0 -and $raw) {
            $first = ($raw -split "`r?`n" | Where-Object { $_.Trim() -ne "" } | Select-Object -First 1)
            $parts = $first -split ","
            if ($parts.Count -ge 4) {
                return [ordered]@{
                    temp_c         = [int]($parts[0].Trim())
                    gpu_util_pct   = [int]($parts[1].Trim())
                    vram_used_mib  = [int]($parts[2].Trim())
                    vram_free_mib  = [int]($parts[3].Trim())
                }
            }
        }
    } catch {}
    return $null
}

$startedAt = Get-Date
$ticks = 0

while ($true) {
    if (Test-Path -LiteralPath $stopFile) { break }
    $elapsed = ((Get-Date) - $startedAt).TotalSeconds
    if ($elapsed -ge $MaxDurationSeconds) { break }

    $ticks++
    $ts = (Get-Date).ToString("o")

    $gpus = Invoke-GetJsonSafe -Url "$StrikerPiBase/api/ollama/gpus?refresh=1" -TimeoutSec 6
    $status = Invoke-GetJsonSafe -Url "$StrikerPiBase/api/status" -TimeoutSec 4
    $approvals = Invoke-GetJsonSafe -Url "$StrikerPiBase/api/approvals/state" -TimeoutSec 4
    $dbStats = Invoke-GetJsonSafe -Url "$StrikerPiBase/api/leitstand/db/stats" -TimeoutSec 4
    $localSmi = Get-LocalGpuSmi

    $simNode = $null
    $cybNode = $null
    if ($gpus -and $gpus.nodes) {
        if ($gpus.nodes.simracer) {
            $sn = $gpus.nodes.simracer
            $vb = $sn.vram_breakdown
            $simNode = [ordered]@{
                online             = [bool]$sn.online
                running_models     = @($sn.running_models | ForEach-Object { $_.name })
                used_mib           = if ($vb) { $vb.used_mib } else { $null }
                free_mib           = if ($vb) { $vb.free_mib } else { $null }
                os_mib             = if ($vb) { $vb.os_mib } else { $null }
                ollama_mib         = if ($vb) { $vb.ollama_mib } else { $null }
                os_pct             = if ($vb) { $vb.os_pct } else { $null }
                gpu_util_pct       = if ($vb) { $vb.gpu_util_pct } else { $null }
                os_level           = if ($vb) { $vb.os_level } else { $null }
                unload_recommended = if ($vb) { $vb.unload_recommended } else { $null }
            }
        }
        if ($gpus.nodes.cyborg) {
            $cn = $gpus.nodes.cyborg
            $vb = $cn.vram_breakdown
            $cybNode = [ordered]@{
                online             = [bool]$cn.online
                running_models     = @($cn.running_models | ForEach-Object { $_.name })
                used_mib           = if ($vb) { $vb.used_mib } else { $null }
                free_mib           = if ($vb) { $vb.free_mib } else { $null }
                os_mib             = if ($vb) { $vb.os_mib } else { $null }
                ollama_mib         = if ($vb) { $vb.ollama_mib } else { $null }
                os_pct             = if ($vb) { $vb.os_pct } else { $null }
                gpu_util_pct       = if ($vb -and $null -ne $vb.gpu_util_pct) { $vb.gpu_util_pct } elseif ($localSmi) { $localSmi.gpu_util_pct } else { $null }
                temp_c             = if ($localSmi) { $localSmi.temp_c } else { $null }
                os_level           = if ($vb) { $vb.os_level } else { $null }
                unload_recommended = if ($vb) { $vb.unload_recommended } else { $null }
            }
        }
    }

    $balanceObj = $null
    if (Test-Path -LiteralPath $balanceFile) {
        try {
            $balanceObj = Get-Content -LiteralPath $balanceFile -Raw -Encoding UTF8 -ErrorAction Stop | ConvertFrom-Json
        } catch {}
    }

    $commLines = 0
    if (Test-Path -LiteralPath $commHistFile) {
        try {
            $commLines = @(Get-Content -LiteralPath $commHistFile -Encoding UTF8 -ErrorAction SilentlyContinue).Count
        } catch {}
    }

    $queueCounts = [ordered]@{}
    $staleProcessing = @()
    $nowDt = Get-Date
    foreach ($k in $inboxDirs.Keys) {
        $dir = $inboxDirs[$k]
        $jsonCnt = 0
        $procCnt = 0
        if (Test-Path -LiteralPath $dir) {
            $files = @(Get-ChildItem -LiteralPath $dir -File -ErrorAction SilentlyContinue)
            foreach ($f in $files) {
                if ($f.Name.EndsWith(".processing")) {
                    $procCnt++
                    if ((($nowDt - $f.LastWriteTime).TotalSeconds) -gt 180) {
                        $staleProcessing += "$k/$($f.Name)"
                    }
                } elseif ($f.Extension -eq ".json") {
                    $jsonCnt++
                }
            }
        }
        $queueCounts[$k] = [ordered]@{ queued = $jsonCnt; processing = $procCnt }
    }

    $liveActive = [bool]($status -and $status.live_session -and $status.live_session.active)
    $alerts = [System.Collections.Generic.List[string]]::new()
    if ($liveActive) { $alerts.Add("LIVE_SESSION_ACTIVE") }
    if ($localSmi -and $localSmi.temp_c -gt 88) { $alerts.Add("CYBORG_GPU_TEMP_HIGH:$($localSmi.temp_c)C") }
    if ($staleProcessing.Count -gt 0) { $alerts.Add("STALE_PROCESSING:" + ($staleProcessing -join ",")) }

    $row = [ordered]@{
        ts                 = $ts
        tick               = $ticks
        mode               = if ($status) { $status.mode } else { $null }
        live_active        = $liveActive
        agents_paused      = if ($approvals -and $approvals.policy) { $approvals.policy.agents_paused } else { $null }
        gpu_bg_allowed     = if ($approvals -and $approvals.policy) { $approvals.policy.gpu_background_allowed } else { $null }
        llm_backend        = if ($approvals -and $approvals.policy) { $approvals.policy.llm_backend } else { $null }
        db_log_entries     = if ($dbStats -and $dbStats.counts) { $dbStats.counts.log_entries } else { $null }
        db_capability_gaps = if ($dbStats -and $dbStats.counts) { $dbStats.counts.capability_gaps } else { $null }
        mutex_locked       = (Test-Path -LiteralPath $mutexLockFile)
        comm_history_lines = $commLines
        balance            = if ($balanceObj) { [ordered]@{ simracer = $balanceObj.simracer; cyborg = $balanceObj.cyborg; last_node = $balanceObj.last_node; last_agent = $balanceObj.last_agent } } else { $null }
        simracer_gpu       = $simNode
        cyborg_gpu         = $cybNode
        cyborg_local_smi   = $localSmi
        queues             = $queueCounts
        emergency_alerts   = @($alerts)
    }

    $jsonLine = ($row | ConvertTo-Json -Compress -Depth 6) + "`n"
    [System.IO.File]::AppendAllText($jsonlPath, $jsonLine, $utf8NoBom)

    if (Test-Path -LiteralPath $stopFile) { break }
    Start-Sleep -Seconds $IntervalSeconds
}

$meta = [ordered]@{
    observer_pid     = $PID
    run_dir          = $RunDir
    started_at       = $startedAt.ToString("o")
    ended_at         = (Get-Date).ToString("o")
    interval_sec     = $IntervalSeconds
    ticks            = $ticks
    stopped_by_file  = (Test-Path -LiteralPath $stopFile)
}
[System.IO.File]::WriteAllText($metaPath, ($meta | ConvertTo-Json -Depth 4), $utf8NoBom)
