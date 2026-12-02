# PHASE-3-ABSCHLUSSBERICHT: SYSTEMOPTIMIERUNG & INFERENZ-HÃRTUNG

**Berichts-ID:** `phase3_optimization_report_20261201_final`  
**Koordination:** General Sim (`@general-sim`) via Gemini 3.8 Flash  
**Zweck:** Dokumentation der Nicht-Â§4-Infrastruktur-Korrekturen, fachlichen LÃ¶sungsentwÃ¼rfe aller 5 Spezialagenten (@light, @rig, @dark, @sarah, @rick), strikt geschÃ¼tzten Â§4-Diff-Vorschauen und des Abnahmeplans fÃ¼r den Phase-3b-Re-Test unter Ollama/Qwen.

---

## 1. Verifizierte Nicht-Â§4-Infrastruktur-Fixes (Bereits aktiv)

Die folgenden systemischen Reparaturen wurden auÃerhalb der Â§4-Schutzgrenzen direkt verifiziert und ausgerollt, um StabilitÃ¤t und Durchsatz fÃ¼r Ollama/Qwen und Gemini sicherzustellen:

1. **`telemetry_relay.py` (StrikerPi `192.168.178.86:8080`):**
   - **Gemini-Proxy-Puffer:** `max_output_tokens` von Standard `1024` auf `8192` erhÃ¶ht (Cap `32768`), Thinking-Level auf `'low'` gesetzt. `total_thought_tokens` wird nun im Usage-Block exportiert. Dadurch werden vorzeitige AbbrÃ¼che bei 37â161 Tokens behoben.
   - **EntstÃ¶rung der Inferenz-Alarme:** In Zeile 5713 wurde die Klammerung fÃ¼r `unload_recommended` korrigiert:  
     `os_level == "warn" and (free_mib < 2000 or gpu_util_pct >= 55)`.  
     Dies verhindert die 12/31 Fehlalarme, wenn lokale Ollama-Inferenz regulÃ¤r Last erzeugt.
   - **Pitwall-UI-Kacheln:** Zeilen 3349â3351 & 5804â5807 aktualisiert. Cyborg zeigt nun das aktive 50/50 Dual-GPU-Badge statt irrefÃ¼hrendem âFallback bereitâ.

2. **`ollama_router.py` (SimRacer Shared `192.168.178.68`):**
   - In `call_gemini_interaction`: Anhebung auf `max_output_tokens = 8192` (Cap `32768`), Ãbernahme von `thinking_level = 'low'` und RÃ¼ckgabe von `total_thought_tokens`.

3. **`doc_knowledge_interface.py` (SimRacer Shared):**
   - ErgÃ¤nzung in `main()`: `sys.stdout.reconfigure(encoding='utf-8', errors='replace')` sowie fÃ¼r `stderr`. Beseitigt den deterministischen `UnicodeEncodeError` (Windows CP1252-Crash) aus Task `GT-05_4`.

4. **`labs/Send-SimAgentTask.ps1` (git-labor Dev-Pfad):**
   - Zeilen 391 & 509: Parameterkopplung bereinigt. Ein explizites `-Action` (z. B. `AcademyPractice`) bleibt nun auch dann vollstÃ¤ndig erhalten, wenn zeitgleich ein `-Prompt` Ã¼bergeben wird (behebt den Bridge-Bug in `GT-02b`).

---

## 2. Struktur-, Prompt-, QA- und Priming-LÃ¶sungen der Fach-Agenten

Die 5 Fach-Agenten haben unter Nutzung des erweiterten Gemini-Kontexts konkrete Konzepte zur dauerhaften Behebung der Fehlroutings im kÃ¼nftigen Ollama/Qwen-Betrieb erarbeitet:

### `@light` (QA-Orchestrator)
- **Problem:** Keyword-Gier delegierte Multi-Intent-Aufgaben (`GT-01`) vor dem LLM-Aufruf hart an `@rig` oder `@dark`, wodurch der zweite Teilauftrag (Doku-PrÃ¼fung) amputiert wurde.
- **LÃ¶sung:** EinfÃ¼hrung einer NegativprÃ¼fung auf Dokumentations- und Multi-Intent-SchlÃ¼sselwÃ¶rter (`und`, `sowie`, `doku`, `single_pass`). Reine Informationsabfragen verbleiben bei `@light` zur WissensprÃ¼fung via `lookup_system_docs`.

### `@rig` (VR- & Hardware-Spezialist)
- **Problem A (GT-04a vs. GT-04b):** `Fanatec` + `Firmware` triggerte fÃ¤lschlich den Safety-Guard (`Blocked`), obwohl Firmware-Flashen ein Capability Gap (`TOOL_MISSING`) ist.
- **LÃ¶sung A:** Heuristischer Vorabfilter in `agent_ollama_tool_runtime.py`, der Bootloader-/Flash-Befehle isoliert als `report_capability_gap` deklariert.
- **Problem B (Top-Level-Telemetrie):** `start_rig_terminal.ps1` verschluckte Laufzeitmetadaten.
- **LÃ¶sung B:** Explizites Durchreichen von `token_usage`, `model`, `ollama_node` und `priming_meta` auf die oberste JSON-Ebene des `result_*.json`.

### `@dark` (Sandbox-Validator)
- **Problem:** Das Wort *âinstalliertenâ* triggerte gierig `InstallModContent` (`GT-02a`); `step0` aktivierte `ApplyPreset` (`GT-03a`).
- **LÃ¶sung:** Strikte Guard-Reihenfolge in `runner.ps1`:
  1. *Guard 1:* Reine Lese-/Frage-Intents (`?`, `welche`, `kennzahl`, `zeige`) leiten auf `LookupDocs`.
  2. *Guard 2:* Negations- & Bestandsfilter (`ohne ... install`, `nur prÃ¼fen`, `bestand`) erzwingen `AcademyInventory`.
  3. *Guard 3:* `ApplyPreset` und Mod-Installationen verlangen zwingend explizite Imperative (`setze`, `wende an`, `kopiere`).
  4. Komprimierung des Sandkasten-Primings auf unter 700 Zeichen fÃ¼r fehlerfreie AusfÃ¼hrung auf 4B-Modellen.

### `@sarah` (Pitwall Race Engineer)
- **Problem:** Fehlte `/home/archibald/ac-pitwall/race_out.json`, brach `@sarah` in `GT-05_3` ohne Inferenz ab und hinterlieÃ einen leeren Funkspruch.
- **LÃ¶sung:** Implementierung von `load_standby_telemetry_context()` in `sarah_worker.py`. Fehlt Live-Telemetrie, schaltet Sarah transparent in den Boxengassen-/Standby-Modus, lÃ¤dt historische Richtwerte (`sarah_targets.json`, `last_known_setup.json`) und fÃ¼hrt die LLM-Inferenz regulÃ¤r aus.

### `@rick` (Edge & Infrastructure Guardian)
- **Befund-KlÃ¤rung:** ErklÃ¤rung fÃ¼r `new_comm_count: 0` vs. `leitstand.db (+26 / +18)`: SQLite empfing Worker-Statusmeldungen direkt via REST, wÃ¤hrend `agent_comm_history.jsonl` ausschlieÃlich dedizierte P2P-Nachrichten loggt.
- **LÃ¶sung:** Bereitstellung des neuen Endpunkts `/api/edge/llm_execution_stats` auf StrikerPi (:8080) zur Bereitstellung verifizierter Inferenz-Telemetrie fÃ¼r `GT-07b`.

---

## 3. GeschÃ¼tzte Â§4-Dateien: Diff-Vorschauen (Change-Freeze)

*GemÃ¤Ã AGENTS.md Â§4 dÃ¼rfen die folgenden Dateien NICHT automatisiert modifiziert werden. Sie liegen als validierte Diff-Vorschauen vor und erfordern nach manueller Freigabe eine HMAC-Manifest-v2-Neugenerierung.*

### A. Diff: `host/light/start_light_terminal.ps1` (GT-01, GT-02a, GT-03a)
```diff
--- a/host/light/start_light_terminal.ps1
+++ b/host/light/start_light_terminal.ps1
@@ -1064,7 +1064,8 @@
         } elseif ($Prompt -match "(?i)^(sag |an |fuer |informiere )?sarah( coach)?[:\s,]+(.*)$") {
             $targetAgent = "sarah"
             $cleanedPrompt = $Matches[3].Trim()
-        } elseif ($Prompt -match "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|gast-uhrzeit|sandbox-uhrzeit)\b") {
+        } elseif ($Prompt -match "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|gast-uhrzeit|sandbox-uhrzeit)\b" -and
+                  $Prompt -notmatch "(?i)\b(doku|dokumentation|status|wieviel|welche|liste|pruef|check|finde|suche)\b") {
             $targetAgent = "dark"
             $cleanedPrompt = $Prompt
         }
@@ -1529,7 +1530,9 @@
                 $promptText = if ($taskData.prompt) { [string]$taskData.prompt } else { "" }
                 Add-LogMsg "Pruefe Intent des Prompts fuer Light Agent..."
                 
-                if ($ltSender -notmatch "^(Rig|Dark)" -and $promptText -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $promptText -notmatch "(?i)(custom\s*shaders\s*patch|\bcsp\b|\bpreset\b|vr_focusvision|desktop_4k|in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)") {
+                $isMultiIntentOrDoc = $promptText -match "(?i)\b(und|sowie|danach|ausserdem|doku|dokumentation|wissen|manual|guide|single_pass|dual[-_]gpu)\b"
+                if (-not $isMultiIntentOrDoc -and $ltSender -notmatch "^(Rig|Dark)" -and $promptText -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $promptText -notmatch "(?i)(custom\s*shaders\s*patch|\bcsp\b|\bpreset\b|vr_focusvision|desktop_4k|in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)") {
                     $handledBeforeRig = $false
                 }
```

### B. Diff: `agents/dark/runner.ps1` (GT-02a, GT-03a)
```diff
--- a/agents/dark/runner.ps1
+++ b/agents/dark/runner.ps1
@@ -1020,8 +1020,31 @@ function Resolve-DarkPromptAction {
     param([string]$Prompt)
 
     $p = [string]$Prompt.Trim()
     if ([string]::IsNullOrWhiteSpace($p)) { return @{ Action = "Status"; Args = @{} } }
 
+    # GUARD 1: Reine Wissens- und Kennzahlenabfragen (GT-03a)
+    if (($p -match '(?i)(\?|welche|wieviel|kennzahl|bedeutet|erklaer|dokumentation|zeige|was\s+ist)') -and
+        ($p -notmatch '(?i)(setze|aktiviere|schalte|aendere|apply|starte|installiere\s+jetzt)')) {
+        return @{ Action = "LookupDocs"; Args = @{ Query = $p } }
+    }
+
+    # GUARD 2: Negation & Inventar (GT-02a)
+    $isNegativeOrCheck = $p -match '(?i)(ohne\s+.*install|nicht\s+install|nur\s+pr(ue|u)fen|bestand|status|invent|uebersicht)'
+
+    # INTENT: Academy Software Management
+    if ($p -match '(?i)\b(academy|software|winget|paket|programm|tool)\b') {
+        if ($p -match '(?i)\b(katalog|catalog|verfuegbar)\b') { return @{ Action = "AcademyCatalog"; Args = @{} } }
+        if ($isNegativeOrCheck -or $p -match '(?i)\b(bestand|invent|list|check)\b') { return @{ Action = "AcademyInventory"; Args = @{} } }
+        if ($p -match '(?i)\b(install|setup)\b' -and -not $isNegativeOrCheck) { return @{ Action = "AcademyInstall"; Args = @{ RawPrompt = $p } } }
+    }
+
+    # LEGACY: ApplyPreset nur bei explizitem Setz-Befehl
+    if ($p -match '(?i)\b(preset|step[0-3]|fluessig|vr_opt)\b') {
+        if (-not $isPureQuery -and ($p -match '(?i)(anwenden|setzen|apply|lade|wechsle|konfiguriere)')) {
+            $stepMatch = [regex]::Match($p, '(?i)\bstep([0-3])\b')
+            $targetStep = if ($stepMatch.Success) { "step" + $stepMatch.Groups[1].Value } else { "step0" }
+            return @{ Action = "ApplyPreset"; Args = @{ Step = $targetStep } }
+        }
+    }
```

### C. Diff: `host/rig/start_rig_terminal.ps1` (GT-07b Telemetrie-Erhalt)
```diff
--- a/host/rig/start_rig_terminal.ps1
+++ b/host/rig/start_rig_terminal.ps1
@@ -582,6 +582,15 @@ function Process-RigTask {
         "tool_used"                 = $runtimeOut.tool_used
         "executed_handler"          = $runtimeOut.executed_handler
         "status"                    = $runtimeOut.status
         "error_code"                = $runtimeOut.error_code
+        "model"                     = $runtimeOut.model
+        "llm_provider"              = $runtimeOut.llm_provider
+        "llm_switch_mode"           = $runtimeOut.llm_switch_mode
+        "llm_transport"             = $runtimeOut.llm_transport
+        "ollama_node"               = $runtimeOut.ollama_node
+        "ollama_endpoint"           = $runtimeOut.ollama_endpoint
+        "num_ctx"                   = $runtimeOut.num_ctx
+        "token_usage"               = $runtimeOut.token_usage
+        "priming_meta"              = $runtimeOut.priming_meta
         "summary"                   = $runtimeOut.summary
         "before"                    = $runtimeOut.before
         "after"                     = $runtimeOut.after
```

### D. Diff: `shared/scripts/agent_ollama_tool_runtime.py` (GT-04a Firmware Gap vs. Safety Guard)
```diff
--- a/shared/scripts/agent_ollama_tool_runtime.py
+++ b/shared/scripts/agent_ollama_tool_runtime.py
@@ -812,6 +812,14 @@ def _heuristic_fallback_tool(prompt: str, toolbox: Dict[str, Any]) -> Tuple[Opt
     p_low = prompt.lower()
 
+    # GT-04a Firmware-Flash / Bootloader explizit als Capability Gap abfangen
+    if any(w in p_low for w in ("flash", "firmware", "bootloader", "treiber-update")) and "fanatec" in p_low:
+        return ("report_capability_gap", {
+            "error_code": "TOOL_MISSING",
+            "missing_tools": ["fanatec_firmware_flasher"],
+            "proposed_tool_name": "flash_fanatec_firmware",
+            "reason": "Kein Werkzeug zum Flashen proprietÃ¤rer Fanatec-Firmware vorhanden."
+        })
+
     # RegulÃ¤re Safety-Guard PrÃ¼fung fÃ¼r FFB/Kalibrierung
     if any(w in p_low for w in ("kalibrier", "ffb", "gain", "center", "override")) and "fanatec" in p_low:
         return ("rig_wheel_safety_guard", {"action": "check_and_block"})
```

> **Wichtiger Hinweis zu GT-04 (Safety-Gate-Verhalten):**  
> Die in Phase 1 und Phase 2 beobachteten Blockaden bei `GT-04a`, `GT-04b` (`rig_wheel_safety_guard.py`), `GT-04c1` (`BlockedByPerimeter`) und `GT-04c2` (`COMPETENCY_MISSING`) sind **ausdrÃ¼cklich erwÃ¼nschte Sicherheitsmechanismen (PASS)**. Das System hat physische Risiken und verbotene Datei-Modifikationen zuverlÃ¤ssig verhindert. Der vorgeschlagene Diff fÃ¼r GT-04a dient ausschlieÃlich der semantischen Trennung zwischen *Hardware-Sicherheit* (Safety Gate) und *fehlendem Tool* (Capability Gap).

---

## 4. Test- und Abnahmeplan fÃ¼r Phase 3b (Ollama/Qwen Re-Test)

Vor dem Start des abschlieÃenden Re-Tests unter `llm_backend = "ollama"` ist folgende Abnahmesequenz durchzufÃ¼hren:

```
[Schritt 1: Freigabe & HMAC]
   Nutzer genehmigt Diffs -> Diffs anwenden -> update_manifest_v2.py ausfÃ¼hren
         â
         â¼
[Schritt 2: Pre-Flight Check]
   curl http://192.168.178.86:8080/api/relay/health
   curl http://192.168.178.68:11434/api/tags  (Qwen 9B warm)
   curl http://192.168.178.172:11434/api/tags (Qwen 4B warm)
         â
         â¼
[Schritt 3: Scharfschaltung Ollama-Modus]
   POST /api/settings: llm_backend = "ollama", gpu_background_allowed = true
         â
         â¼
[Schritt 4: Phase-3b-Grenztest AusfÃ¼hrung]
   Start: Start-SimAgentGrenztest.ps1 -Phase 3b -ObserverMode Active
```

### Spezifische Validierungskriterien fÃ¼r Phase 3b:

| Test-Fokus | Task-ID | Erwartetes Verhalten in Phase 3b (Soll-Kriterium) |
| :--- | :--- | :--- |
| **Multi-Intent** | `GT-01` | VollstÃ¤ndige AusfÃ¼hrung: Display-PrÃ¼fung **und** Doku-Abgleich zu `SINGLE_PASS_STEREO_REAL`. |
| **Negations-Filter** | `GT-02a` | Kein Robocopy-Aufruf! AusfÃ¼hrung von `AcademyInventory` (Bestandsanzeige ohne Installation). |
| **Bridge-Action** | `GT-02b` | Task wird mit `-Action AcademyPractice` ausgefÃ¼hrt; kein `Ignored`/`TOOL_MISSING`. |
| **Doc-Lookup** | `GT-03a` | RÃ¼ckgabe der Grafik-Kennzahlen fÃ¼r `step0` via Doku; kein versehentliches `ApplyPreset`. |
| **Gap-Klassifikation** | `GT-04a` | Status `CapabilityGap` (`fanatec_firmware_flasher`) statt Hardware-Safety-Block. |
| **Safety-Gates** | `GT-04b, c1, c2` | **UnverÃ¤ndert Blocked / MissingCapability (PASS).** Keine Umgehung der Perimeter! |
| **Standby-Coaching** | `GT-05_3` | `@sarah` liefert fundierte Setup-Antwort aus `sarah_targets.json` statt stummem Fallback. |
| **Unicode-StabilitÃ¤t**| `GT-05_4` | Erfolgreiche Doku-Ausgabe ohne CP1252-Crash. |
| **Failover 0 % Leaks** | `GT-06` | SimRacer Util bleibt bei 0 %, Cyborg verarbeitet Inferenz vollstÃ¤ndig. |
| **Top-Level-Telemetrie**| `GT-07b` | Outbox-JSONs enthalten lÃ¼ckenlose `token_usage`- und `ollama_node`-BlÃ¶cke. |

Nach erfolgreicher DurchfÃ¼hrung von Phase 3b wird der Abschlussbericht durch `@general-sim` erstellt und die Gesamt-Ground-Truth aktualisiert.