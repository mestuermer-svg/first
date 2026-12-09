> **Thema:** Troubleshooting &amp; Fix — `@sarah` stumm im VR-Boxenfunk (`gemini-4-argon` HTTP `404`/`502`), stille `sarah_chat.py`-Fehlerbehandlung &amp; Umstellung auf `gemini-3.8-flash` (Live) + `gemini-4-carbon` (Diagnose/Analyse-Switch) (`08.12.2026`)
> **Autor:** Michael Stürmer
> **Datum:** 08.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (09 Troubleshootings &amp; Fixes)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 09 Troubleshootings &amp; Fixes](./README.md) · **Systemstand:** [📋 08.12.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md)

**Module in `09_Troubleshootings_und_Fixes/`:**
- [01 • SimRacer BSOD `0x7E`, `FrameViewKM_x64.sys` &amp; 10s-`FvKMDSvc`-Ladeschleife](./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md)
- [02 • VR-Glitzern, 15-cm-Clipping &amp; `@light` Sandbox-Fehlrouting (`08.12.2026`)](./02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md)
- 👉 **[03 • `@sarah` stumm im VR-Funk (`gemini-4-argon` `404`/`502`) &amp; `3.8 Flash` / `4 Carbon` Switch (`08.12.2026`)](./03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)** *(aktuell)*

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md) · [🌐 08 Heimnetzwerk &amp; VPN](../08_Heimnetzwerk_VPN/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die zweistufige Ursache nachvollziehen, warum `@sarah` während der Content-Manager-VR-Session am `08.12.2026` trotz funktionierendem VIVE-Mikrofon (`STT`) komplett stumm blieb (`gemini-4-argon` HTTP `404` &rarr; StrikerPi HTTP `502` + fehlender `write_log()`- &amp; TTS-Fehleralert).
* Die Latenz-, Reasoning- und Tool-Calling-Eigenschaften von `gemini-3.8-flash` (Live-Boxenfunk), `gemini-4-carbon` (Diagnose &amp; Analyse), `gemini-4-hydrogen` und `gemini-4-neon` einordnen.
* Den systemweiten **Live (`3.8 Flash`) &harr; Diagnose/Analyse (`4 Carbon`) Switch** in StrikerPi `telemetry_relay.py`, Pitwall Web-UI (`:8080`), `ollama_router.py` und `@sarah` (`sarah_worker.py` / `sarah_engineer.py` / `sarah_chat.py`) bedienen und verifizieren.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Forensik: Warum `@sarah` in der VR-Session `17:37–17:49 CET` (`08.12.2026`) stumm blieb</summary>

* **Beobachtung im Cockpit:** Während der VR-Session im Assetto Corsa Content Manager (`17:37:19–17:49:10 CET`, `08.12.2026`) erkannte das VIVE-Headset-Mikrofon drei Sprachanfragen, doch über die VR-Funkbrücke (`:8092`) kam weder eine Antwort noch eine Fehlermeldung zurück.
* **Belege auf `Archibald` (`journalctl --user -u sarah-voice-daemon.service`) &amp; `StrikerPi` (`telemetry_relay.py`):**
  1. Seit `04:37:01 CET` (`03:37:01Z`) stand in `pitwall_control_policy.json` global `"llm_backend": "gemini"` und `"llm_gemini_model": "gemini-4-argon"`.
  2. Um `17:37:28 CET` schaltete `sarah_chat.py` (`--headless --backend auto`, PID `1077`) bei Start von AC/CM sauber auf `[Sarah Gate -> AKTIV | active_ac_cm_session]`.
  3. Alle drei VIVE-STT-Anfragen (`17:42:28`, `17:42:48`, `17:44:06 CET`) sandte `@sarah` an `POST http://192.168.178.86:8080/api/llm/gemini` und erhielt jeweils **`HTTP 502` (`265 B`)**:
     ```text
     [Sarah Fehler] Gemini Proxy HTTP 502: {"detail":"Gemini Interactions API HTTP 404: {\"error\":{\"message\":\"This model models/gemini-4-argon is no longer available to new users. Please update your code to use models/gemini-4-carbon for the latest features and improvements.\"
     ```
  4. **Stilles Verschlucken in `sarah_chat.py`:** Der `except`-Pfad in `run_turn()` druckte `[Sarah Fehler] ...` nur nach `stdout`/Journal, schrieb jedoch **weder** über `write_log()` in die Dateilogs noch gab er einen Sprachhinweis an die VR-Funkbrücke aus. Im VR-Headset blieb `@sarah` deshalb komplett stumm.
* *Nebenbefund in derselben Session:* In `sarah-voice-daemon` trat weiterhin die bekannte Meldung `SHA-256-Manipulation erkannt in Priming-Datei 'characters/skills/cm_track_architect.md'` bei fehlendem CIFS-Sync auf `Archibald` auf (vergleiche [Verbundtest-Bericht `S12`](../05_Agents/BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md)).

</details>

<details>
<summary>2. Live-Benchmark: Vergleich der funktionierenden Gemini-Alternativen (`v1beta/interactions`)</summary>

Direkte Sonden gegen die Google `v1beta/interactions`-API (`thinking_level="low"`) auf `StrikerPi` sowie Tool-Call-Proben aus dem [Verbundtest `08.12.2026`](../05_Agents/BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md) zeigten:

| Modell | Gemessene Latenz (`Interactions API`) | Thought-Tokens (`low`) | Tool-Calling | Empfohlene Rolle im Verbund |
| :--- | :---: | :---: | :---: | :--- |
| **`gemini-3.8-flash`** | **`2,53 s`** *(Proxy Chat `1,62 s`)* | `0` | **OK** | **Standard / Live-Boxenfunk:** Schnellste Reaktion für Cockpit-Rückfragen in VR |
| **`gemini-4-carbon`** | **`3,07 s`** *(Proxy Diagnose `2,94 s`)* | `0` | **OK** | **Diagnose- &amp; Analyse-Switch:** Höchstes Reasoning für Setup-, Stint-, VR- &amp; Log-Analysen |
| **`gemini-4-hydrogen`** | `4,74 s` | `128` | *(Auswahl)* | Optionale Alternative im Dropdown (`ALLOWED_GEMINI_MODELS`) |
| **`gemini-4-neon`** | `2,35 s` | `128` | **`CALLS: []`** *(fehlerhaft)* | **Nicht als Standard nutzen** (ruft in Tool-Tests keine Funktionen auf) |
| **`gemini-4-argon` / `gemini-2.5-flash`** | **`HTTP 404`** | – | – | **Abgeschaltet / Entfernt** aus allen erlaubten Listen |

</details>

<details>
<summary>3. Umsetzung: `gemini-3.8-flash` Standard + automatischer/manueller `gemini-4-carbon` Switch</summary>

1. **Pitwall-Backend &amp; Proxy (`strikerpi:/opt/telemetry-relay/telemetry_relay.py`, gespiegelt in `strikerpi-hub/telemetry-relay/`):**
   * `ALLOWED_GEMINI_MODELS` aktualisiert auf `["gemini-3.8-flash", "gemini-4-carbon", "gemini-4-hydrogen", "gemini-3.5-flash-lite", "gemini-2.5-pro", "gemini-4-neon"]` (`gemini-4-argon` &amp; `gemini-2.5-flash` entfernt).
   * Neues Policy-Feld **`llm_analysis_gemini_model`** (`DEFAULT_ANALYSIS_GEMINI_MODEL = "gemini-4-carbon"`, deaktivierbar per `"inherit"`), exponiert in `PolicyUpdateRequest`, `_default_control_policy()`, `_normalize_policy_llm_fields()`, `/api/approvals/state`, `/api/ollama/gpus` und `/api/llm/status`.
   * **`GeminiProxyRequest.task_kind`:** Steht `task_kind` in `{"diagnosis", "diagnose", "analysis", "analyse", "audit", "forensics", "vr_analysis"}` und ist `llm_analysis_gemini_model` gesetzt, routet `POST /api/llm/gemini` automatisch auf `gemini-4-carbon` (sofern kein explizit anderes Modell angefordert wurde) und liefert `"analysis_switch_active": true`.
   * Aktive Policy auf `SimRacer` über `/api/approvals/policy` umgestellt: `"llm_backend": "gemini"`, `"llm_gemini_model": "gemini-3.8-flash"`, `"llm_analysis_gemini_model": "gemini-4-carbon"`.

2. **Pitwall Web-UI (`/srv/pitwall/web/{index.html,app.js}` &rarr; `http://192.168.178.86:8080/`):**
   * Schnellschalter in `#llmSwitchBar` (*Steuerung &rarr; Agenten &rarr; 2. Schaltweichen*): **`⚡ 3.8 Flash`** (`setLlmGeminiModel('gemini-3.8-flash')`), **`🧠 4 Carbon`** (`setLlmGeminiModel('gemini-4-carbon')`) und **`🔬 Diagnose: 4 Carbon (AN)`** (`toggleLlmAnalysisCarbon()` &harr; `"inherit"`).
   * `#llmGeminiModelSel` auf die aktuellen Modelle aktualisiert; Live-Statuspill `#llmGeminiStatusPill` zeigt aktives Modell plus `Analyse→4-carbon`.

3. **Zentrales Router- &amp; Runtime-Routing (`VanstrikeCyborg` &harr; `SimRacer`):**
   * [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py): `DEFAULT_ANALYSIS_GEMINI_MODEL = "gemini-4-carbon"`, `is_diagnosis_or_analysis_task(prompt, action, task_kind)`, Erweiterung von `resolve_effective_backend()` &amp; `select_llm_target()` sowie CLI-Flags `--task-kind` und `--prompt`. Explizites `--gemini-model` übersteuert den Auto-Switch.
   * [`rig_ollama_vr_analyzer.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_ollama_vr_analyzer.py) setzt automatisch `task_kind="diagnosis"` (wechselt damit bei VR-/Frametime-Diagnosen direkt auf `gemini-4-carbon`).
   * [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) übergibt `prompt=args.prompt` und `action=args.capability` an `select_llm_target()` (mit `TypeError`-Fallback für schlank gemockte Testfunktionen).

4. **`@sarah` Voice-/Slash-Steuerung, hörbare Fehler-Meldung & Qwen Workflow-Monitor (`Archibald` &harr; `SimRacer`):**
   * [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py): `is_sarah_diagnosis_or_analysis()` und `resolve_sarah_gemini_model()` (mit `session_override`, `llm_analysis_gemini_model` &amp; `analysis_switch_active` in allen Gemini- und Auto-Fallback-Pfaden); zudem Behebung fehlender Followup-Parameter (`caller`, `priority`, `origin`, `hop_count`) in `run_prompt_action()`.
   * [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py): Deterministische Sprachbefehle in `_try_apply_engineer_command()` (*„Wechsel auf Carbon“*, *„Zurück auf 3.8 Flash“*, *„Auto-Switch für Analyse“*) sowie Berichtsabruf (*„Qwen-Bericht“* / *„Qwen Workflow-Status“*).
   * [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py): Unterstützt `/model flash|carbon|hydrogen|neon|auto-switch` sowie `/qwen-report`; protokolliert LLM-/Proxy-Fehler via `write_log()` und warnt bei aktiver Sprachausgabe im `30 s`-Takt per TTS.
   * [`sarah_qwen_workflow_monitor.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_qwen_workflow_monitor.py): Zeichnet bei jedem Gemini-Lauf (`3.8-flash`, `4-carbon`, ...) parallel und latenzfrei `think=False`-Rezepte für `qwen3.5:4b` nach `~/ac-pitwall/memories/qwen_4b_workflows.md` auf (ohne parallele Qwen-Gegenprüfung im Gemini-Lauf) und auditiert im Qwen-Betrieb (`qwen3.5:4b` / `9b`) automatisch Workflow-Fehler, Tools und Engpässe in `~/ac-pitwall/memories/sarah_qwen_workflow_report.md` (+ `qwen_audit` in `sarah_agent_status.json` &amp; StrikerPi-Leitstand). Freigegebene `§4`-Regel-Updates und `character_manifest.sha256.json` (`signed: true`) über alle Knoten synchronisiert.

</details>

<details>
<summary>4. Verifikation nach Abschluss aller Edits (`08.12.2026`)</summary>

| Prüfung / System | Geprüfter Befehl / Endpunkt | Beobachtetes Ergebnis |
| :--- | :--- | :--- |
| **StrikerPi API &amp; Proxy** | `/api/llm/status?refresh=1`, `/api/ollama/gpus?refresh=1`, `POST /api/llm/gemini` | `llm_gemini_model="gemini-3.8-flash"`, `llm_analysis_gemini_model="gemini-4-carbon"`; `chat` &rarr; `gemini-3.8-flash` (`1,62 s`), `diagnosis` &rarr; `gemini-4-carbon` (`2,94 s`, `analysis_switch_active=true`) |
| **StrikerPi Relay Test-Suite** | `python -m unittest discover -s . -p 'test_*.py' -v` | **`12` Tests bestanden (`OK`, `8,53 s`)** |
| **Router Switch Unit-Tests** | `test_gemini_analysis_switch.py` (lokal &amp; `SimRacer`) | **`3` Tests bestanden (`OK`)** |
| **Ollama Tool Runtime Tests** | `test_agent_ollama_tool_runtime.py` (lokal) | **`13` Tests bestanden (`OK`, `6,92 s`)** |
| **Sarah Gates, Error-TTS &amp; Qwen-Monitor** | `test_sarah_gates.py` (Dev, `SimRacer` &amp; `Archibald`) | **`19` Tests bestanden (`OK` auf allen `3` Knoten)** |
| **Priming HMAC-v2 &amp; Archibald Dienste** | `character_manifest.sha256.json`, `sarah-agent.service`, `sarah-voice-daemon.service`, `sarah_agent_status.json` | **`signed: true` (`352ae541...`), `sarah_priming_match: True`, `cm_track_match: True`; beide Dienste `active`, `qwen_audit` aktiv** |

</details>

</details>

<details>
<summary><b>Übungsaufgaben &amp; Verifikationsschritte</b></summary>

1. **Pitwall-Schalter &amp; Proxy-Switch direkt gegen StrikerPi prüfen (`VanstrikeCyborg`):**
   ```powershell
   curl.exe -s http://192.168.178.86:8080/api/llm/status?refresh=1
   ```
   Erwartet: `"llm_backend": "gemini"`, `"llm_gemini_model": "gemini-3.8-flash"`, `"llm_analysis_gemini_model": "gemini-4-carbon"`, `"gemini_ready": true`.
2. **Router-Automatik Live vs. Diagnose auf `SimRacer` verifizieren:**
   ```powershell
   ssh simracer "python C:\ac-sandbox\shared\scripts\ollama_router.py --agent sarah --prompt 'Reifendruck Status'"
   ssh simracer "python C:\ac-sandbox\shared\scripts\ollama_router.py --agent rig --task-kind diagnosis --prompt 'VR Frametime Diagnose'"
   ```
   Erwartet: Lauf 1 liefert `"model": "gemini-3.8-flash"` (`"analysis_switch_active": false`), Lauf 2 liefert `"model": "gemini-4-carbon"` (`"analysis_switch_active": true`).
3. **Alle betroffenen Test-Suites lokal ausführen:**
   ```powershell
   python -m unittest discover -s C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts -p "test_gemini*.py" -v
   python -m unittest discover -s C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts -p "test_agent_ollama_tool_runtime.py" -v
   python -m unittest discover -s C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\telemetry -p "test_sarah*.py" -v
   ```

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Tageschronik `08.12.2026`:** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md) · [BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md](../05_Agents/BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md)
* **VR-Audio-Checkliste &amp; Pitwall-Referenz:** [02_vr-audio-und-sarah-boxenfunk-checkliste.md](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md) · [PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md](../05_Agents/PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md)
* **Code &amp; Tests (`VanstrikeCyborg` / `SimRacer` / `Archibald` / `StrikerPi`):** [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`index.html`](../../../strikerpi-hub/telemetry-relay/web/index.html) · [`app.js`](../../../strikerpi-hub/telemetry-relay/web/app.js) · [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`rig_ollama_vr_analyzer.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_ollama_vr_analyzer.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`test_gemini_analysis_switch.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/test_gemini_analysis_switch.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) · [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_qwen_workflow_monitor.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_qwen_workflow_monitor.py) · [`test_sarah_gates.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/test_sarah_gates.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`@sarah Stille Fix` · `gemini-4-argon 404` · `gemini-3.8-flash Live-Default` · `gemini-4-carbon Diagnose-Switch` · `llm_analysis_gemini_model` · `task_kind=diagnosis` · `sarah_chat write_log + TTS Alert` · `Voice /model carbon|flash|auto-switch`

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.

<!-- DOKU-MINIMAP-START -->
<style>
.doku-arch-flow { font-family: var(--vscode-editor-font-family, Consolas, monospace); background: linear-gradient(160deg, rgba(15, 23, 42, 0.96), rgba(17, 24, 39, 0.94)); border: 1px solid rgba(96, 165, 250, 0.35); border-radius: 12px; padding: 14px 16px; margin: 8px 0 0 0; color: #e2e8f0; }
.doku-arch-root { display: flex; flex-wrap: wrap; align-items: center; justify-content: center; gap: 10px; font-weight: 700; font-size: 0.98em; padding: 9px 14px; margin-bottom: 12px; background: linear-gradient(135deg, rgba(37, 99, 235, 0.28), rgba(30, 41, 59, 0.92)); border: 1px solid rgba(96, 165, 250, 0.48); border-radius: 10px; }
.doku-arch-root a { color: #93c5fd !important; text-decoration: none !important; }
.doku-arch-root a:hover { color: #dbeafe !important; text-decoration: underline !important; }
.doku-arch-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(268px, 1fr)); gap: 11px; }
.doku-arch-card { background: rgba(30, 41, 59, 0.72); border: 1px solid rgba(148, 163, 184, 0.24); border-top: 3px solid #3b82f6; border-left: 4px solid #3b82f6; border-radius: 10px; padding: 10px 12px; transition: transform 0.14s ease, border-color 0.14s ease, box-shadow 0.14s ease; }
.doku-arch-card:hover { border-color: #93c5fd; transform: translateY(-2px); box-shadow: 0 6px 18px rgba(0, 0, 0, 0.35); }
.doku-arch-card.r1 { border-left-color: #22c55e; border-top-color: #22c55e; }
.doku-arch-card.r2 { border-left-color: #3b82f6; border-top-color: #3b82f6; }
.doku-arch-card.r3 { border-left-color: #eab308; border-top-color: #eab308; }
.doku-arch-card.r4 { border-left-color: #ec4899; border-top-color: #ec4899; }
.doku-arch-card.r5 { border-left-color: #a855f7; border-top-color: #a855f7; }
.doku-arch-card.r6 { border-left-color: #f97316; border-top-color: #f97316; }
.doku-arch-card.r7 { border-left-color: #06b6d4; border-top-color: #06b6d4; }
.doku-arch-card.r8 { border-left-color: #14b8a6; border-top-color: #14b8a6; }
.doku-arch-card.r9 { border-left-color: #ef4444; border-top-color: #ef4444; }
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 356px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #93c5fd; }
details.doku-minimap[open] { width: min(920px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; border-radius: 14px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 13px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.92)); border-bottom: 1px solid rgba(148, 163, 184, 0.24); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap > summary .minimap-toggle::after { content: "+"; font-size: 1.05em; opacity: 0.85; padding: 0 4px; }
details.doku-minimap[open] > summary .minimap-toggle::after { content: "−"; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 4px; padding: 6px 10px 8px 10px; font-size: 0.7em; color: #cbd5e1; justify-content: space-between; flex-wrap: nowrap; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { display: inline-flex; align-items: center; gap: 3px; background: rgba(30, 41, 59, 0.92); padding: 2px 6px; border-radius: 999px; border: 1px solid rgba(148, 163, 184, 0.26); }
details.doku-minimap .dot { width: 6px; height: 6px; border-radius: 50%; display: inline-block; }
details.doku-minimap .dot.r1 { background: #22c55e; }
details.doku-minimap .dot.r2 { background: #3b82f6; }
details.doku-minimap .dot.r3 { background: #eab308; }
details.doku-minimap .dot.r4 { background: #ec4899; }
details.doku-minimap .dot.r5 { background: #a855f7; }
details.doku-minimap .dot.r6 { background: #f97316; }
details.doku-minimap .dot.r7 { background: #06b6d4; }
details.doku-minimap .dot.r8 { background: #14b8a6; }
details.doku-minimap .dot.r9 { background: #ef4444; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (9 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span><span><i class="dot r8"></i>VPN</span><span><i class="dot r9"></i>Fix</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12.</a></div>
<div class="doku-arch-grid">
<div class="doku-arch-card r1">
<div class="doku-arch-card-title">🐧 <a href="../01_Linux_Bash/README.md">01_Linux_Bash (Linux, Shell &amp; Container)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../01_Linux_Bash/01_bash-grundlagen-und-skripting.md">01 • Bash CLI, Text-Tools, Streams &amp; Expansions</a> <a class="doku-arch-badge" href="../../labs/01_linux_bash/check-env.sh">check-env.sh</a></li>
<li>├─ <a href="../01_Linux_Bash/02_linux-systemadministration-und-interna.md">02 • Inodes, LVM, Prozesse, Boot-Prozess &amp; systemd</a></li>
<li>├─ <a href="../01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">03 • Arch Linux, Omarchy, Remote-SSH &amp; Nginx</a></li>
<li>├─ <a href="../01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">04 • Advanced Bash: Arrays, getopts &amp; Backups</a></li>
<li>└─ <a href="../01_Linux_Bash/05_docker-und-sbx-micro-vms.md">05 • Docker Grundlagen &amp; Sandbox Micro-VMs (sbx)</a></li>
</ul>
</div>
<div class="doku-arch-card r2">
<div class="doku-arch-card-title">🧩 <a href="../02_VSCode_Env/README.md">02_VSCode_Env (IDE, Git, MCP &amp; Gemini)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">01 • VS Code Architektur, Sprachserver (LSP) &amp; Remote</a></li>
<li>├─ <a href="../02_VSCode_Env/02_git-github-und-multi-root-workspaces.md">02 • Git, GitHub Workflow &amp; Multi-Root Workspaces</a> <a class="doku-arch-badge" href="../../git-labor.code-workspace">Workspace</a></li>
<li>├─ <a href="../02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Ollama (:11434) &amp; Ports (Archiv: Proxy)</a> <a class="doku-arch-badge" href="../../.vscode/mcp.json">mcp.json</a></li>
<li>├─ <a href="../02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">04 • Gemini Ökosystem, Google AI Studio &amp; API-Keys</a></li>
<li>└─ <a href="../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund, Parity &amp; Parallel-Limits</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="../03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a> <a class="doku-arch-badge" href="../../notebook-agent-environments/agent_demo.ipynb">.ipynb</a></li>
<li>├─ <a href="../03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>└─ <a href="../03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="../../labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
</ul>
</div>
<div class="doku-arch-card r4">
<div class="doku-arch-card-title">🌐 <a href="../04_JS_TS_Web/README.md">04_JS_TS_Web (HTML/CSS, JS/TS &amp; Web-SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">01 • HTML5, CSS3 &amp; DOM-Manipulation Grundlagen</a> <a class="doku-arch-badge" href="../../labs/04_js_ts_web/rechner.html">rechner.html</a></li>
<li>├─ <a href="../04_JS_TS_Web/02_modernes-javascript-und-typescript.md">02 • Modernes JavaScript (ES6+) &amp; TypeScript</a></li>
<li>└─ <a href="../04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md">03 • Google GenAI SDK (@google/genai) für Web-Apps</a></li>
</ul>
</div>
<div class="doku-arch-card r5">
<div class="doku-arch-card-title">🤖 <a href="../05_Agents/README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="../05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href="../../.github/instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="../05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills &amp; MCP-Tools</a> <a class="doku-arch-badge" href="../../.agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>├─ <a href="../05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">04 • Priming, Memory &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href="../../.github/agents/light.agent.md">@light</a></li>
<li>├─ <a href="../05_Agents/05_workspace-schnittstelle-simracer-und-agenten-terminals.md">05 • Schnittstelle, Terminals &amp; XOR-Mutex</a> <a class="doku-arch-badge" href="../../labs/03_python/sim_agent_bridge.py">Bridge</a></li>
<li>├─ <a href="../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T7</a></li>
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md">Stand 07.12. (Log-Forensik &amp; 9B Thinking-Fix)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12. (Host-Default, VR &amp; Gemini-Switch)</a></li>
</ul>
</div>
<div class="doku-arch-card r6">
<div class="doku-arch-card-title">🏎️ <a href="../06_AC_KN5_Modding/README.md">06_AC_KN5_Modding (.kn5 &amp; Toolchain)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md">01 • .kn5-Format, ext_config &amp; Sandbox-Gate</a> <a class="doku-arch-badge" href="../../labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></li>
</ul>
</div>
<div class="doku-arch-card r7">
<div class="doku-arch-card-title">🥽 <a href="../07_VR_Engineering/README.md">07_VR_Engineering (90 Hz VR &amp; @rig)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md">01 • VR-Architektur, Frametimes &amp; Compositor</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/analyze_vr_compositor.py">analyze_vr_compositor.py</a></li>
<li>├─ <a href="../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md">03 • VR-Settings: VIVE, AC, CM &amp; CSP v0.2.11</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="../08_Heimnetzwerk_VPN/README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
<div class="doku-arch-card r9">
<div class="doku-arch-card-title">🩹 <a href="./README.md">09_Troubleshootings_und_Fixes (Incidents &amp; Runbooks)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">01 • SimRacer BSOD 0x7E (FrameViewKM_x64.sys &amp; 10s-Loop)</a> <a class="doku-arch-badge" href="./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">Fix</a></li>
<li>├─ <a href="./02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">02 • VR-Glitzern, Clipping &amp; @light Sandbox-Routing</a> <a class="doku-arch-badge" href="./02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">Fix</a></li>
<li>└─ <a href="./03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">03 • @sarah Stille (Argon 404) &amp; 3.8 Flash/Carbon Switch</a> <a class="doku-arch-badge" href="./03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">Fix 08.12.</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
