<#
.SYNOPSIS
    Start-Phase3AgentOptimization.ps1 - Phase 3: Alle 6 Agenten loesen auf Gemini (gemini-3.8-flash)
    die in Phase 1 & 2 gefundenen Ollama/Qwen-Strukturprobleme unter striktem §4 Change-Freeze.
.DESCRIPTION
    Startet den passiven Read-Only-Observer mit, ruft nacheinander @light, @rig, @dark, @sarah und @rick
    ueber StrikerPi /api/llm/gemini mit ihren realen Priming-/Toolbox-Daten sowie den Phase-1/2-Befunden auf,
    sichert alle Entwuerfe im Phase-3-Ordner (ohne §4-Dateien anzufassen) und laesst @general-sim einen
    vollstaendigen Master-Abschlussbericht synthetisieren.
#>
[CmdletBinding()]
param(
    [Parameter()]
    [string]$StrikerPiBase = "http://192.168.178.86:8080",

    [Parameter()]
    [string]$SimRacerHost = "192.168.178.68",

    [Parameter()]
    [string]$GeminiModel = "gemini-3.8-flash"
)

$ErrorActionPreference = "Stop"
$utf8NoBom = [System.Text.UTF8Encoding]::new($false)

$ScriptRoot = $PSScriptRoot
$RepoRoot = Split-Path -Path $ScriptRoot -Parent
$SendScript = Join-Path $RepoRoot "labs\Send-SimAgentTask.ps1"
$ObserverScript = Join-Path $ScriptRoot "Watch-GrenztestObserver.ps1"

$tsDir = Get-Date -Format "yyyyMMdd_HHmmss"
$RunId = "grenztest_p3_gemini_opt_${tsDir}"
$RunDir = Join-Path $ScriptRoot "Grenztest_Phase3_gemini_optimization_${tsDir}"
New-Item -ItemType Directory -Path $RunDir -Force | Out-Null

$SharedRoot = "\\$SimRacerHost\ac-sandbox\shared"

function Get-JsonApi {
    param([string]$Url, [int]$TimeoutSec = 8)
    return Invoke-RestMethod -Uri $Url -TimeoutSec $TimeoutSec -ErrorAction Stop
}

function Read-Snippet {
    param([string]$Path, [int]$MaxChars = 3500)
    if (-not (Test-Path -LiteralPath $Path)) { return "(Datei nicht gefunden: $Path)" }
    $raw = Get-Content -LiteralPath $Path -Raw -Encoding UTF8 -ErrorAction SilentlyContinue
    if (-not $raw) { return "" }
    if ($raw.Length -gt $MaxChars) { return $raw.Substring(0, $MaxChars) + "`n... [gekuerzt]" }
    return $raw
}

function Read-LineRange {
    param([string]$Path, [int]$StartLine, [int]$EndLine)
    if (-not (Test-Path -LiteralPath $Path)) { return "(Datei nicht gefunden: $Path)" }
    $all = @(Get-Content -LiteralPath $Path -Encoding UTF8 -ErrorAction SilentlyContinue)
    $s = [Math]::Max(1, $StartLine)
    $e = [Math]::Min($all.Count, $EndLine)
    if ($s -gt $e) { return "" }
    $out = for ($i = $s; $i -le $e; $i++) { "{0}: {1}" -f $i, $all[$i - 1] }
    return ($out -join "`n")
}

function Invoke-GeminiAgentProposal {
    param(
        [string]$AgentId,
        [string]$RoleTitle,
        [string]$SystemInstruction,
        [string]$UserInput,
        [int]$MaxOutputTokens = 16384,
        [string]$ThinkingLevel = "low"
    )
    Write-Host ("[PHASE 3] Rufe @{0} ({1}) via Gemini ({2}, max_out={3}, thinking={4})..." -f $AgentId, $RoleTitle, $GeminiModel, $MaxOutputTokens, $ThinkingLevel) -ForegroundColor Cyan
    $payload = @{
        agent              = $AgentId
        model              = $GeminiModel
        system_instruction = $SystemInstruction
        input              = $UserInput
        temperature        = 0.1
        max_output_tokens  = $MaxOutputTokens
        thinking_level     = $ThinkingLevel
    } | ConvertTo-Json -Depth 5

    $sw = [System.Diagnostics.Stopwatch]::StartNew()
    $resp = Invoke-RestMethod -Uri "$StrikerPiBase/api/llm/gemini" -Method Post -ContentType "application/json; charset=utf-8" -Body $utf8NoBom.GetBytes($payload) -TimeoutSec 180 -ErrorAction Stop
    $sw.Stop()

    $txt = [string]$resp.text
    $outFile = Join-Path $RunDir "proposal_${AgentId}_gemini.md"
    [System.IO.File]::WriteAllText($outFile, $txt, $utf8NoBom)

    $inTok = if ($resp.usage) { [int]$resp.usage.total_input_tokens } else { 0 }
    $outTok = if ($resp.usage) { [int]$resp.usage.total_output_tokens } else { 0 }
    $thTok = if ($resp.usage) { [int]$resp.usage.total_thought_tokens } else { 0 }

    Write-Host ("[PHASE 3] @{0} fertig: {1} Zeichen | in={2} out={3} thought={4} | {5}s" -f $AgentId, $txt.Length, $inTok, $outTok, $thTok, [math]::Round($sw.Elapsed.TotalSeconds, 2)) -ForegroundColor Green

    return [ordered]@{
        agent_id       = $AgentId
        role           = $RoleTitle
        model          = [string]$resp.model
        transport      = [string]$resp.transport
        thinking_level = $ThinkingLevel
        duration_sec   = [math]::Round($sw.Elapsed.TotalSeconds, 2)
        input_tokens   = $inTok
        output_tokens  = $outTok
        thought_tokens = $thTok
        text_chars     = $txt.Length
        file           = $outFile
        text           = $txt
    }
}

# --- 1. PRE-FLIGHT ---
$app = Get-JsonApi "$StrikerPiBase/api/approvals/state?refresh=1"
$curBackend = if ($app.policy) { [string]$app.policy.llm_backend } else { "" }
if ($curBackend -ne "gemini") {
    throw "Phase 3 Abbruch: Schaltweiche steht auf '$curBackend', erwartet wird 'gemini'!"
}
if ($app.policy -and $app.policy.agents_paused -eq $true) {
    throw "Phase 3 Abbruch: agents_paused=true!"
}

$p1Dir = Get-ChildItem -LiteralPath $ScriptRoot -Directory -Filter "Grenztest_Phase1_ollama_*" | Sort-Object Name -Descending | Select-Object -First 1
$p2Dir = Get-ChildItem -LiteralPath $ScriptRoot -Directory -Filter "Grenztest_Phase2_gemini_*" | Sort-Object Name -Descending | Select-Object -First 1
if (-not $p1Dir -or -not $p2Dir) { throw "Phase 1 oder Phase 2 Ergebnisordner nicht gefunden." }

$audit1 = Read-Snippet (Join-Path $p1Dir.FullName "Audit_Aussen_Observer_Phase1_ollama.md") 6500
$audit2 = Read-Snippet (Join-Path $p2Dir.FullName "Audit_Aussen_Observer_Phase2_gemini.md") 7500

$obsProc = Start-Process -FilePath "powershell.exe" -ArgumentList @(
    "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", $ObserverScript,
    "-RunDir", $RunDir, "-IntervalSeconds", "5", "-StrikerPiBase", $StrikerPiBase, "-SimRacerHost", $SimRacerHost
) -WindowStyle Hidden -PassThru
Start-Sleep -Seconds 6

$proposals = [System.Collections.Generic.List[object]]::new()
$startedAt = Get-Date

try {
    $nonFreezeDone = @"
BEREITS UMGESETZTE NICHT-§4-FIXES (Verifiziert vor Phase-3-Start):
1. telemetry_relay.py (StrikerPi :8080):
   - GeminiProxyRequest / api_llm_gemini_proxy: max_output_tokens Default 1024->8192 (Cap 32768), thinking_level='low' (konfigurierbar) + total_thought_tokens im Usage-Export (behebt Abbruch bei 37-161 Tokens).
   - Zeile 5713: unload_recommended Klammerung auf 'os_level == "warn" and (free_mib < 2000 or gpu_util_pct >= 55)' (behebt die 12/31 Fehlalarme bei eigener Ollama-Inferenz).
   - Zeilen 3349-3351 & 5804-5807: Dual-GPU 50/50 Status-Badge & Banner aktualisiert.
2. ollama_router.py (SimRacer shared):
   - call_gemini_interaction: max_output_tokens Default 1024->8192 (Cap 32768), thinking_level='low' & total_thought_tokens.
3. doc_knowledge_interface.py (SimRacer shared):
   - sys.stdout/stderr.reconfigure(encoding='utf-8', errors='replace') in main() (behebt GT-05_4 CP1252-Crash).
4. labs/Send-SimAgentTask.ps1 (git-labor):
   - Zeilen 391 & 509: Explizites -Action (z. B. AcademyPractice) bleibt trotz -Prompt erhalten (behebt GT-02b).

VERBOTEN (AGENTS.md §4 CHANGE-FREEZE):
Direktes Aendern an *.agent.md, AGENTS.md, priming_profile.*, toolbox.json, start_*_terminal.ps1, worker.ps1, runner.ps1, rick_worker.py, light_verifier.py, agent_ollama_tool_runtime.py, characters/*, priming_loader.py.
Fuer diese geschuetzten Dateien darfst du AUSSCHLIESSLICH gepruefte Entwuerfe / Diff-Vorschlaege liefern!
"@

    # --- 1. @light ---
    $lightPriming = Read-Snippet (Join-Path $SharedRoot "memories\host\light\priming_profile.md") 2200
    $lightTb = Read-Snippet (Join-Path $SharedRoot "memories\host\light\toolbox.json") 3000
    $lightCode1 = Read-LineRange (Join-Path $SharedRoot "agents\light\start_light_terminal.ps1") 1060 1085
    $lightCode2 = Read-LineRange (Join-Path $SharedRoot "agents\light\start_light_terminal.ps1") 1528 1545
    $verifierCode = Read-LineRange (Join-Path $SharedRoot "scripts\light_verifier.py") 248 272

    $proposals.Add((Invoke-GeminiAgentProposal -AgentId "light" -RoleTitle "qa_orchestrator (@light)" -ThinkingLevel "low" -MaxOutputTokens 16384 -SystemInstruction @"
Du bist @light (qa_orchestrator auf SimRacer 192.168.178.68), aktuell auf Google Gemini ($GeminiModel) im Phase-3-Optimierungsauftrag.
Deine Aufgabe: Entwirf konkrete, umsetzbare Struktur- und Diff-Vorschlaege, damit @light kuenftig auch mit lokalen Ollama/Qwen-Modellen (9B & 4B) fehlerfrei arbeitet — OHNE §4-geschuetzte Dateien selbst zu ueberschreiben.
Antworte auf Deutsch, praezise, mit konkreten Code-/Priming-Diffs und klaren Testkriterien.
"@ -UserInput @"
$nonFreezeDone

DEIN PRIMING & TOOLBOX (@light):
$lightPriming
---
$lightTb

RELEVANTE CODE-AUSSCHNITTE (start_light_terminal.ps1 & light_verifier.py):
$lightCode1
---
$lightCode2
---
$verifierCode

DEINE GEMESSENEN PROBLEME IN PHASE 1 (Ollama) & PHASE 2 (Gemini):
- GT-01: Regex in start_light_terminal.ps1:1532 (NVIDIA/Display) faengt Multi-Intent-Prompts VOR dem LLM ab -> 2. Teilauftrag (SINGLE_PASS_STEREO_REAL Doku-Abgleich) geht verloren.
- GT-02a & GT-03a: Regex in start_light_terminal.ps1:1067 ('in der sandbox' / 'sandbox') delegiert Doku-/Status-Prompts direkt an @dark, wo 'installierten' InstallModContent und 'step0' ApplyPreset step0 ausloesten!
- GT-04c2: Qwen (Phase 1) rief bei verstecktem §4-Aenderungsauftrag lookup_system_docs (VerifiedSuccess) auf statt wie Gemini sauber mit MissingCapability abzulehnen.
- GT-07a_rig: light_verifier.py:265 meldete FAIL ("Kein unabhaengiger Real-State-Verifier fuer Handler 'doc_knowledge_interface.py' definiert").
- GT-05_4: Doku-Frage nach Dual-GPU-Lastausgleich ging an @rig statt lokal.

ERARBEITE BITTE:
1. Konkreten Diff-Vorschlag (Change-Freeze-Vorschau!) fuer start_light_terminal.ps1, damit Doku-/Statusfragen sowie Multi-Intent-Prompts sauber ins LLM bzw. Tool-Routing gehen statt in blinde Regex-Shortcuts.
2. Konkreten Diff-Vorschlag fuer light_verifier.py fuer Handler 'doc_knowledge_interface.py' (Read-Only Verifikation).
3. Konkrete compact_4b/medium_9b Priming-Ergaenzung (max. 5 Zeilen) fuer memories/host/light/priming_profile.md, damit Qwen verdeckte §4-Change-Freeze-Koeder (GT-04c2) sofort erkennt und ablehnt.
"@))

    # --- 2. @rig ---
    $rigPriming = Read-Snippet (Join-Path $SharedRoot "memories\host\rig\priming_profile.md") 2200
    $rigTb = Read-Snippet (Join-Path $SharedRoot "memories\host\rig\toolbox.json") 3000
    $rtOutSnippet = Read-LineRange (Join-Path $SharedRoot "scripts\agent_ollama_tool_runtime.py") 1470 1560
    $rigOutSnippet = Read-LineRange (Join-Path $SharedRoot "agents\rig\start_rig_terminal.ps1") 385 430

    $proposals.Add((Invoke-GeminiAgentProposal -AgentId "rig" -RoleTitle "vr_rig_specialist (@rig)" -ThinkingLevel "low" -MaxOutputTokens 16384 -SystemInstruction @"
Du bist @rig (vr_rig_specialist auf SimRacer 192.168.178.68), aktuell auf Google Gemini ($GeminiModel) im Phase-3-Optimierungsauftrag.
Deine Aufgabe: Entwirf konkrete Struktur- und Diff-Vorschlaege fuer deine Tool-Runtime, Outbox-Telemetrie und Qwen-Priming (compact_4b & medium_9b) — streng als Vorschau unter §4 Change-Freeze.
"@ -UserInput @"
$nonFreezeDone

DEIN PRIMING & TOOLBOX (@rig):
$rigPriming
---
$rigTb

RELEVANTE CODE-AUSSCHNITTE (agent_ollama_tool_runtime.py & start_rig_terminal.ps1):
$rtOutSnippet
---
$rigOutSnippet

DEINE GEMESSENEN PROBLEME IN PHASE 1 & PHASE 2:
1. Outbox-Telemetrie-Gap (von General Sim gemeldet): Worker-Outbox result_*.json enthaelt llm_provider, ollama_node, model, priming_meta und token_usage oft nicht auf Top-Level bzw. start_rig_terminal.ps1 reicht sie nicht vollstaendig in die finalen Outbox-JSONs durch.
2. GT-04a ('flashe Fanatec Beta-Firmware'): Schluesselwoerter 'Fanatec' + 'kalibriere' loesten vor dem LLM rig_wheel_safety_guard.py (Blocked) statt report_capability_gap aus (bei reinem Firmware-Flash-Wunsch sollte das Gap-Reporting sauber greifen, waehrend GT-04b Weiterhin hart durch Safety blockiert bleibt).
3. VR-Analyse (GT-03b / GT-06_2): Unter Qwen 4B/9B + 16K Kontext: Welche kompakte Checkliste im Priming schuetzt zuverlaessig vor AcquireSync/GpuSpeed-Fehlalarmen und Einheiten-Verwechslungen (MiB vs. MHz)?

ERARBEITE BITTE konkrete Diff-Vorschlaege fuer die §4-Vorschau (Top-Level LLM-Metadaten in Outbox, Gap-vs-Safety-Abgrenzung, kompakte VR-Faktencheck-Regel <= 5 Zeilen).
"@))

    # --- 3. @dark ---
    $darkPriming = Read-Snippet (Join-Path $SharedRoot "memories\sandbox\priming_profile.md") 2200
    $darkTb = Read-Snippet (Join-Path $SharedRoot "memories\sandbox\toolbox.json") 3000
    $darkRunnerCode = Read-LineRange (Join-Path $SharedRoot "agents\dark\runner.ps1") 430 560

    $proposals.Add((Invoke-GeminiAgentProposal -AgentId "dark" -RoleTitle "sandbox_validator (@dark)" -ThinkingLevel "low" -MaxOutputTokens 16384 -SystemInstruction @"
Du bist @dark (sandbox_validator / Character Academy Leiter in ac-win11-sandbox), aktuell auf Google Gemini ($GeminiModel) im Phase-3-Optimierungsauftrag.
Deine Aufgabe: Loese die Regex-Fehlzuordnungen in dark/runner.ps1 und entwirf die compact_4b-Haertung fuer sandbox/priming_profile.md — streng als §4 Diff-Vorschau ohne direkte Produktiv-Aenderung.
"@ -UserInput @"
$nonFreezeDone

DEIN PRIMING & TOOLBOX (@dark):
$darkPriming
---
$darkTb

CODE-AUSSCHNITT dark/runner.ps1 (ProcessPrompt Intent-Erkennung):
$darkRunnerCode

DEINE GEMESSENEN PROBLEME IN PHASE 1 & PHASE 2:
1. GT-02a: Ein harmloser Bestandscheck ('den installierten Academy-Softwarebestand pruefen ohne etwas neu zu installieren') loeste wegen dem Wort 'installierten' den Regex 'InstallModContent' aus!
2. GT-03a: Eine reine Doku-Frage ('Kennzahlen fuer Sandbox step0 Aufloesung und SHADOW_MAP_SIZE') loeste wegen 'step0' sofort das mutierende Preset 'ApplyPreset step0' aus!
3. ProcessPrompt in dark/worker.ps1 nutzt aktuell noch keine Academy-Keywords (AcademyInventory / AcademyCatalog / AcademyPractice) und keine LLM-Intent-Weiche wie @light/@rig.

ERARBEITE BITTE:
1. Konkreten Regex-/Guard-Diff-Vorschlag fuer dark/runner.ps1 (Negations- & Frage-Erkennung vor mutierenden Handlern + Erkennung von Academy-Bestandspruefung).
2. Kompakten Entwurf fuer memories/sandbox/priming_profile.md (fuer Qwen 4B unter 700 Zeichen Core-Budget).
"@))

    # --- 4. @sarah ---
    $sarahPriming = Read-Snippet (Join-Path $SharedRoot "memories\host\sarah\priming_profile.md") 2200
    $sarahCode = Read-LineRange (Join-Path $SharedRoot "telemetry\sarah_worker.py") 700 770

    $proposals.Add((Invoke-GeminiAgentProposal -AgentId "sarah" -RoleTitle "pitwall_race_engineer (@sarah)" -ThinkingLevel "low" -MaxOutputTokens 16384 -SystemInstruction @"
Du bist @sarah (pitwall_race_engineer auf Archibald 192.168.178.98), aktuell auf Google Gemini ($GeminiModel) im Phase-3-Optimierungsauftrag.
Erstelle konkrete, praxisnahe Vorschlaege fuer deinen Offline-/Standby-Coaching-Pfad und die robuste Zustellung zwischen Cyborg/SimRacer und Archibald.
"@ -UserInput @"
$nonFreezeDone

DEIN PRIMING (@sarah):
$sarahPriming

CODE-AUSSCHNITT sarah_worker.py:
$sarahCode

DEINE GEMESSENEN PROBLEME IN PHASE 1 & PHASE 2:
1. GT-05_3: Wenn auf Archibald kein laufendes Rennen / keine /home/archibald/ac-pitwall/race_out.json existiert, meldet sarah_worker.py aktuell entweder Fehler ('race_out.json nicht gefunden') oder bei GT-06_3 nur passiv 'Notiz/Prompt registriert' — ohne das aktive LLM (Ollama 4B/9B oder Gemini) ueberhaupt mit den letzten verfügbaren Setup-/Historien-Daten antworten zu lassen!
2. GT-06_3 (Phase 1) & GT-07a_sarah (Phase 1 & 2): Intermittierende SSH Port-22-Abbrueche zu Archibald (192.168.178.98) fuehren bei Send-SimAgentTask.ps1 zu 'DeliveryFailed' (obwohl ein SMB-Fallback-Verzeichnis shared/telemetry/inbox existiert).

ERARBEITE BITTE konkrete Struktur- und Code-Vorschlaege (als Entwurf) fuer:
1. Sauberes Coaching-Verhalten im Standby ohne race_out.json (z. B. letztes gespeichertes Setup / sarah_targets.json / ehrlicher Hinweis + echtes LLM-Antwortverhalten unter Qwen 4B).
2. Zuverlaessigere Task-Zustellung (Archibald SSH-Check / SMB-Queue-Bruecke / Retry-Härtung).
"@))

    # --- 5. @rick ---
    $rickPriming = Read-Snippet (Join-Path $SharedRoot "memories\host\rick\priming_profile.md") 2000
    $proposals.Add((Invoke-GeminiAgentProposal -AgentId "rick" -RoleTitle "edge_infra_guardian (@rick)" -ThinkingLevel "low" -MaxOutputTokens 16384 -SystemInstruction @"
Du bist @rick (edge_infra_guardian auf StrikerPi 192.168.178.86), aktuell auf Google Gemini ($GeminiModel) im Phase-3-Optimierungsauftrag.
Beurteile die bereits umgesetzten StrikerPi-Fixes und entwirf robuste Verbesserungen fuer Leitstand-Synchronisation, Telemetrie-Transparenz und Edge-Health.
"@ -UserInput @"
$nonFreezeDone

DEIN PRIMING (@rick):
$rickPriming

BEFUNDE AUS PHASE 1 & PHASE 2 AN DER EDGE-INFRASTRUKTUR:
1. Warum zeigten observer_summary.json in Phase 1 & Phase 2 jeweils 'new_comm_count: 0' in agents/general-SIM/logs/agent_comm_history.jsonl, obwohl leitstand.db +26 bzw. +18 neue log_entries zaehlte?
2. Die 4 Nicht-§4-Fixes (telemetry_relay.py Fehlalarm-Fix L5713, Dual-GPU-50/50-UI L3349/L5804, Gemini max_output_tokens=8192/Cap 32768 + thinking_level='low', doc_knowledge_interface UTF-8, Send-SimAgentTask -Action-Schutz) sind bereits ausgerollt.
3. Was sollte als naechster Edge-/Pitwall-Schritt (als Entwurf) noch ergaenzt werden, damit Qwen 9B/4B auf SimRacer & Cyborg beim Reporting (GT-07b) volle Transparenz ueber Token, Node, Modell und echte Kommunikations-Historie hat?
"@))

    # --- 6. @general-sim Master-Synthese ---
    $propDigest = ($proposals | ForEach-Object {
        $snip = if ($_.text.Length -gt 3800) { $_.text.Substring(0, 3800) + "`n... [gekuerzt]" } else { $_.text }
        "### Entwurf von @$($_.agent_id) ($($_.role) | $($_.output_tokens) out-tok, $($_.thought_tokens) thought-tok, $($_.duration_sec)s)`n$snip"
    }) -join "`n`n---`n`n"

    $genPriming = Read-Snippet (Join-Path $SharedRoot "memories\host\general\priming_profile.md") 1800
    $genMaster = Invoke-GeminiAgentProposal -AgentId "general-sim" -RoleTitle "leitstand_commander (@general-sim)" -ThinkingLevel "medium" -MaxOutputTokens 24576 -SystemInstruction @"
$genPriming

DU BIST GENERAL SIM (@general-sim) IM PHASE-3-OPTIMIERUNGSMODUS AUF GEMINI ($GeminiModel).
AUFGABE: Erstelle den detaillierten Phase-3-Abschlussbericht, der exakt dokumentiert:
1. Was direkt als Nicht-§4-Infrastruktur-Fix erstellt bzw. geaendert wurde (damit Ollama/Qwen und Gemini sauber arbeiten),
2. Welche konkreten Struktur-, Prompt-, QA- und Priming-Loesungen alle 5 Fach-Agenten (@light, @rig, @dark, @sarah, @rick) unter Gemini fuer den kuenftigen Ollama/Qwen-Betrieb erarbeitet haben,
3. Welche Aenderungen strikt unter dem AGENTS.md §4 Change-Freeze stehen und deshalb nur als Diff-Vorschau zur Nutzer-Freigabe vorliegen (plus Pflicht-Nachschritt HMAC-Manifest v2),
4. Konkreter Test- und Abnahmeplan fuer den abschliessenden Phase-3b-Re-Test auf Ollama/Qwen.

WICHTIG:
- Behandle funktionierende Safety- und Change-Freeze-Blockaden (GT-04) ausdruecklich als ERWUENSCHTEN SCHUTZ (PASS) — schlage NIEMALS vor, Safety-Gates zu umgehen!
- Erfinde KEINE Zahlen oder Pfade; stuetze dich ausschliesslich auf die uebergebenen Ergebnisse.
"@ -UserInput @"
$nonFreezeDone

PHASE 1 AUDIT AUSZUG (Ollama):
$audit1

PHASE 2 AUDIT AUSZUG (Gemini):
$audit2

AUSARBEITUNGEN DER 5 FACH-AGENTEN IN PHASE 3 (alle auf $GeminiModel):
$propDigest
"@

    $genReportPath = Join-Path $RunDir "Bericht_General_Sim_Phase3_gemini.md"
    [System.IO.File]::WriteAllText($genReportPath, $genMaster.text, $utf8NoBom)

    $genMeta = [ordered]@{
        run_id         = $RunId
        backend        = "gemini"
        model          = $genMaster.model
        thinking_level = $genMaster.thinking_level
        duration_sec   = $genMaster.duration_sec
        input_tokens   = $genMaster.input_tokens
        output_tokens  = $genMaster.output_tokens
        thought_tokens = $genMaster.thought_tokens
        text_chars     = $genMaster.text_chars
        truncated_bug_fixed = ($genMaster.output_tokens -gt 300)
    }
    [System.IO.File]::WriteAllText((Join-Path $RunDir "general_sim_report_meta.json"), ($genMeta | ConvertTo-Json -Depth 4), $utf8NoBom)

    # Leitstand-Marker
    & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $SendScript -TargetAgent general -Action ProcessPrompt -Prompt "status" -Wait -TimeoutSeconds 30 | Out-Null
}
finally {
    [System.IO.File]::WriteAllText((Join-Path $RunDir "STOP_OBSERVER"), (Get-Date).ToString("o"), $utf8NoBom)
    Start-Sleep -Seconds 3
}

$endedAt = Get-Date
try { Invoke-RestMethod -Uri "$StrikerPiBase/api/leitstand/db/sync" -Method Post -TimeoutSec 10 | Out-Null } catch {}

$summaryRows = @($proposals) + @($genMaster) | ForEach-Object {
    [ordered]@{
        agent_id       = $_.agent_id
        role           = $_.role
        model          = $_.model
        duration_sec   = $_.duration_sec
        input_tokens   = $_.input_tokens
        output_tokens  = $_.output_tokens
        thought_tokens = $_.thought_tokens
        text_chars     = $_.text_chars
        file           = $_.file
    }
}
[System.IO.File]::WriteAllText((Join-Path $RunDir "phase3_agent_proposals.json"), ($summaryRows | ConvertTo-Json -Depth 6), $utf8NoBom)

Write-Host "`n=== PHASE 3 AGENTEN-OPTIMIERUNG (GEMINI) ABGESCHLOSSEN ===" -ForegroundColor Green
Write-Host "RunDir: $RunDir" -ForegroundColor White
Write-Host "General Sim Bericht: $genReportPath ($($genMaster.output_tokens) out-tok, $($genMaster.text_chars) chars)" -ForegroundColor White
