> **Thema:** Systemänderungen 08.12.2026 (inkl. Nachtrag 09.12.) — Globale SimRacer-Host-Regel (`@light`/`@rig`), `@light` Sandbox-Routing-Fix (`start_light_terminal.ps1`), `AI test setup` VR-Optik-Fix (`NEAR_PLANE=0.06` / `MIP_LOD_BIAS=0` / `CMAA` / `FSR`), Erste Anlaufstelle `docs_knowledge`, `Argon4` &rarr; `Qwen 3.5` Workflow-Recorder, **Gemini `3.8 Flash` + `4 Carbon` Switch**, **Pitwall via Caddy (`:80` &amp; `:8080`), entkoppeltes UI (`web/` &amp; `Seiten-Modus`/`2. Schaltweichen`), Chrome-Kiosk (Archibald), Standby-/SteamVR-Fix, Uhrzeit/IdeaPad-Akku** sowie **VIVE-Mic/STT/Wake-Word-Upgrade (`09.12.`)**
> **Autor:** Michael Stürmer
> **Datum:** 09.12.2026 *(Basis 08.12.2026 + Nachtrag UI-Pagination &amp; VR-Audio/STT)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Tagesprotokolle (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · 👉 **[📋 Letztstand 10.12.2026 (Freeze-Einheit, Rollen &amp; DB v5)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-10.md)** · **[📋 Stand 08.12.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md)** · [📊 Verbundtest-Bericht (`08.12.`)](./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md) · [🩹 Incident 02 (`08.12.`)](../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md) · [🩹 Incident 03 (`@sarah` Gemini `404` &amp; `Flash`/`Carbon`-Switch)](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md) · [🥽 VR-Kompendium](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)

**Vorherige Tagesstände:** [📋 Stand 07.12.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md) · [📋 Stand 06.12.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md) · [📋 Stand 04.12.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md) · [🧪 Verbund &amp; Tests `T1`–`T7`](./06_agentenverbund-kommunikation-und-testlaeufe.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die Ursache des `LIVE_RACE_LOCK`-Fehlroutings bei Sprachaufträgen von `@sarah` an `@light` (`02:30` / `02:31` CET am `08.12.2026`) im Detail nachvollziehen.
* Die globale Zuständigkeitsgrenze verstehen: **`SimRacer` Host (`@light` + `@rig`)** für AC/CM/CSP/Steam/VR, **`@dark` (`ac-win11-sandbox`)** als einzige Sandbox-Ausnahme (negierte Erwähnungen bleiben Host), und **`@rick` (`StrikerPi`)** davon unberührt.
* Die Anpassungen am Preset **`AI test setup`** (CM Video + CSP) und den aktiven Dateien (`video.ini`, `dx11.ini`, `graphics_adjustments.ini`) gegen 15-cm-Früh-Clipping und Überschärfungs-Glitzern einordnen.
* Die verbindliche Regel **Erste Anlaufstelle: Dokus &amp; Wissensdatenbank (`docs_knowledge`)** inkl. aller exakten Pfade, Skripte und HTTP-Endpunkte für alle Agenten kennen.
* Den Abend-Fix vom `08.12.2026` verstehen: Abschaltung von `gemini-4-argon` (`404`/`502`), Pitwall-Umstellung auf **`gemini-3.8-flash`** (Live) + automatischen/manuellen Diagnose-/Analyse-Switch auf **`gemini-4-carbon`** (`llm_analysis_gemini_model`, `task_kind`, `@sarah` Voice/Slash &amp; TTS-Fehleralert).

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Forensik `@sarah` &rarr; `@light` (`02:30` / `02:31` CET): Warum Host-Aufträge im `LIVE_RACE_LOCK` landeten</summary>

Am **08.12.2026 um `02:30:18` und `02:31:18` CET** liefen zwei Sprachaufträge von Michael über `@sarah` an `@light` (`C:\ac-sandbox\shared\agents\light\outbox\result_voice_20261208_013012_44a3.json` &amp; `013114_460f.json`) fälschlich in `[Light Agent] Sandbox-Start & @dark-Delegation blockiert` (`error_code: "LIVE_RACE_LOCK"`), obwohl explizit der **Content Manager am Host SimRacer** gemeint war:

1. **Fall `voice_20261208_013012_44a3` (`02:30:18` CET):** Enthielt den Handoff-Standard-Nachsatz `; bei Code-Grenzfaellen an @dark uebergeben.`. Ein naives `-match "dark"` in [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) wertete das als expliziten `@dark`-Sandbox-Auftrag.
2. **Fall `voice_20261208_013114_460f` (`02:31:18` CET):** Enthielt *"dass das **nicht in der Sandbox**, sondern am **Simracer im Content Manager** anpassen soll"*. Ein naives `-notmatch "sandbox|dark"` in den Host-/Rig-Zweigen blockierte wegen des Wortes `sandbox` den Host-Pfad; der alte `Default`-Zweig in `Get-LightTaskCategory` fiel dann automatisch auf `"sandbox_dark_tasks"` zurück.

**Code-Behebung in `start_light_terminal.ps1` (verifiziert `5/5` Routing-Tests &amp; `ParseErrors=0`):**
* **`Get-LightEffectiveIntentPrompt` (Zeile `322`):** Bereinigt Sarah-Boilerplate (`; bei Code-Grenzfaellen an @dark uebergeben.`, Parenthesen-Zusätze), bevor Zielrouting bewertet wird.
* **`Test-LightPromptTargetsDarkSandbox` (Zeile `335`):** Prüft positiven `@dark`/Container-Willen (`ac-win11-sandbox`, `in der sandbox`, `:2222`, `Character Academy`) und schließt negierte Formulierungen (`nicht in der sandbox`, `statt sandbox`, `am/auf simracer`) explizit als Host-Auftrag aus.
* **`Get-LightTaskCategory` (Zeile `352`):** Standardkategorie auf `"session_presets"` (Host) umgestellt statt `"sandbox_dark_tasks"`; Host-CM-/CSP-Signale (`$targetsHostCmCsp`) steuern direkt die Host-Zweige an.
* Neu-Deploy auf `SimRacer`: `AgentTerminal_Light` neu gestartet (`PID 14980`, `light_20261208.log` ab `03:27:06`).

</details>

<details>
<summary>2. Globale Host-Regel (`SimRacer` zuerst, `@dark` einzige Sandbox-Ausnahme, `@rick` außen vor)</summary>

Nach Nutzer-Anweisung und expliziter Change-Freeze-Freigabe gilt global im gesamten Verbund:

* **Verbindlicher Standard-Zielhost für AC / CM / CSP / Steam / VR:** **`SimRacer` (`192.168.178.68`, SSH `simracer`, User `Mike`)** mit nativen Pfaden (`C:\Users\Mike\AppData\Local\AcTools Content Manager\Presets\`, `C:\Users\Mike\Documents\Assetto Corsa\cfg\`, `D:\SteamLibrary\steamapps\common\assettocorsa\` bzw. `C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\`). Weder `VanstrikeCyborg` noch `C:\ac-sandbox` / `ac-win11-sandbox` (`:2222`) sind die maßgebliche AC-/CM-Laufzeitquelle.
* **Zuständige Host-Agenten:** **`@light`** und **`@rig`** auf `SimRacer`. **`@rick`** auf `StrikerPi` (`192.168.178.86`, Edge/Relay/MQTT/Git) hat damit **nichts zu tun** und bleibt unverändert auf seine Edge-Aufgaben begrenzt.
* **Einzige Sandbox-Ausnahme (`@dark`):** Nur explizit positive Aufträge an `@dark` / `Dark Agent` oder In-Container-Arbeit in `ac-win11-sandbox` (Character Academy, isolierte Tests) gehen an `@dark`. Negative Nennungen wie *„nicht in der Sandbox“* oder *„statt Sandbox“* bleiben zwingend **Host-Aufträge auf `SimRacer`**.

**Aktualisierte Governance- &amp; Profil-Dateien:**
* Globale Antigravity-Regel: [`~/.gemini/config/rules/simracer-host-default.md`](../../../.gemini/config/rules/simracer-host-default.md) (`trigger: always_on`)
* Globale Copilot-Instruction: [`~/.copilot/instructions/simracer-host-default.instructions.md`](../../../.copilot/instructions/simracer-host-default.instructions.md) (`applyTo: "**"`)
* Agenten-Definitionen (`@light` &amp; `@rig`): [`~/.copilot/agents/light.agent.md`](../../../.copilot/agents/light.agent.md) (weiterhin strikt `2` Terminal-Tools), [`~/.copilot/agents/rig.agent.md`](../../../.copilot/agents/rig.agent.md), sowie in `git-labor/.github/agents/` &amp; `assetto-corsa-content/.github/agents/`
* Priming &amp; Toolboxes: [`host/light/`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/light/priming_profile.md) &amp; [`host/rig/`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.md) (`priming_profile.md`, `priming_profile.json`, `toolbox.json`), synchronisiert auf `SimRacer` (`C:\ac-sandbox\shared\memories\`) und `StrikerPi` (`/opt/general-sim/priming/`).

</details>

<details>
<summary>3. `AI test setup` + Live-VR-Config auf `SimRacer`: Clipping- &amp; Glitzer-Abhilfe</summary>

Vorausgegangene `.bak_20261208_vrfix2`-Backups dokumentieren den Ausgangszustand vor der Bereinigung auf **`SimRacer` (`192.168.178.68`)**. Alle Anpassungen erfolgten in beiden CM-Presets (`Custom Shaders Patch Presets\AI test setup.ini` &amp; `Video Settings\AI test setup.cmpreset`) sowie den aktiven AC-/CSP-Dateien (`cfg\video.ini`, `cfg\dx11.ini`, `cfg\extension\graphics_adjustments.ini`):

| Bereich / Datei | Parameter | Vorher (`.bak_20261208_vrfix2`) | Nachher (`08.12.2026` verifiziert) | Wirkung |
| :--- | :--- | :--- | :--- | :--- |
| `graphics_adjustments.ini` &amp; `AI test setup.ini` | `[VR_CLIP_PLANES] NEAR_PLANE` | `0.22` (`FAR_PLANE=4500`) | **`0.06`** (`FAR_PLANE=4500`) | Behebt `15 cm`-Früh-Clipping nahe der Cockpit-/Brillenposition |
| `graphics_adjustments.ini` &amp; `AI test setup.ini` | `[ANTIALIASING] MODE` / `CMAA_EXTRA_SHARP` / `FFXCAS_PASS` | `YEBIS` / `1` / `1` | **`CMAA`** / **`0`** / **`0`** | Reduziert Kanten-Grieseln ohne Doppel-Schärfung |
| `graphics_adjustments.ini` &amp; `AI test setup.ini` | `[FSR] OLD_IMPLEMENTATION` / `QUALITY` / `SHARPEN` | *(nicht alt)* / `0.883` / *(std)* | **`1`** / **`0.883`** / **`0.15`** (`DEBUG_MODE=0`) | Entschärft Hochfrequenz-Glitzern in VR |
| `AI test setup.ini` &amp; `graphics_adjustments.ini` | `[TWEAKS] TILT_MIP_BIAS` | *(nicht explizit)* | **`-0.75`** | Ausgewogene Schräg-Schärfe ohne Texturflimmern |
| `dx11.ini` &amp; `AI test setup.cmpreset` (`GraphicsData`) | `MIP_LOD_BIAS` / `SKYBOX_REFLECTION_GAIN` | `-1.0` (`dx11.ini`) / `1.15` | **`0`** / **`1.0`** | Verhindert Überschärfungs-Schimmern auf Asphalt &amp; Leitplanken |
| `video.ini` &amp; `AI test setup.cmpreset` (`VideoData`) | `AASAMPLES` / `GLARE` / `DOF` | `2` / `3` / `3` (`cmpreset`) | **`4`** / **`2`** / **`0`** | Stabilere Kantenglättung, weniger Blend-Glitzern |
| `video.ini` &amp; `AI test setup.cmpreset` (`[VideoGuard]`) | `FULLSCREEN` / `VSYNC` / `TRIPLE_BUFFER/ENABLED` | `1` / `1` / `1` (`cmpreset`) | **`0`** / **`0`** / **`0`** | Konvergiert mit `rig-hub.ps1` `Invoke-VrVideoIniGuard` (`rig_20261208.log` letzter Eintrag `02:49:29`, danach `0` Drift) |
| `vr_tweaks.ini` | `USE_VRS` / `VR_HUD/BASE_OFFSET` | `0` / `-200, 0, 0` | **`0`** / **`-200, 0, 0`** *(unverändert)* | Harte VR-Invariante gewahrt (`SINGLE_PASS_STEREO_REAL` bleibt `0`) |

*Hinweis zu Brillen-vs.-Fahrzeug-Offset:* `VR_HUD/BASE_OFFSET=-200, 0, 0` ist das gemeinsame VR-HUD-Offset aller Presets und blieb bewusst unangetastet. Das physische Mixed-Reality-/Passthrough-Tracking-Alignment zwischen Brille und Fahrzeugmodell liegt außerhalb der Content-Manager-Presets (u. a. im Tracker-/Lua-Setup wie `src/vr_rig.lua`).

*Prüfstatus `cm_csp_manager.py --action validate`:* Alle VR-/Video-/Pure-`2.38`-Checks bestanden (`PASS`); als einziger vorbestehender Befund verbleibt `general.ini [OPTIMIZATIONS_GPU] UPGRADE_TEXTURES=1 (0xc0000374 Risiko)` (bewusst unverändert belassen).

</details>

<details>
<summary>4. Pflicht-Anker für alle Agenten: Dokus &amp; Wissensdatenbank (`docs_knowledge`) als erste Anlaufstelle</summary>

Bei **jeder Fehlerbeseitigung** und **jeder Systemfrage** (Pfade, Hardware-Fakten, VR-Invarianten, Services, bekannte Incidents) müssen Agenten **zuerst** die bestehende Dokumentation und die strukturierte Wissensdatenbank konsultieren, bevor sie raten oder Workarounds bauen:

| Komponente | Knoten / Umgebung | Exakter Pfad bzw. Endpunkt |
| :--- | :--- | :--- |
| **Wissensdatenbank JSON (kontextschonend)** | `VanstrikeCyborg` (Dev) | `C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\docs_knowledge\{docs_index.json,docs_sections.json}` |
| **Wissensdatenbank JSON** | `SimRacer` (`192.168.178.68`) | `C:\ac-sandbox\shared\docs_knowledge\{docs_index.json,docs_sections.json}` |
| **Wissensdatenbank JSON** | `@dark` (`ac-win11-sandbox`) | `\\host.lan\Data\docs_knowledge\{docs_index.json,docs_sections.json}` |
| **Wissensdatenbank JSON &amp; HTTP-API** | `StrikerPi` (`192.168.178.86`) | `/opt/telemetry-relay/docs_knowledge/` · `http://192.168.178.86:8080/api/docs/{index,search,read}` |
| **Such- &amp; Lese-Interfaces** | Lokal / Host / Sandbox / Ollama | [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py) · [`Search-AgentDocs.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/Search-AgentDocs.ps1) · Ollama-Tool `lookup_system_docs` (`--action search --query "<Fehler/Thema>"`, dann `--action read --doc "<ref>"`) |
| **Index-Rebuild-Skript** | `VanstrikeCyborg` | [`build_docs_knowledge_index.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py) |
| **Haupt-Doku (`git-labor/Doku/`)** | `VanstrikeCyborg` | [`C:\Users\strik\git-labor\Doku\README.md`](../README.md) (insb. `05_Agents/`, `07_VR_Engineering/`, `09_Troubleshootings_und_Fixes/`) |
| **AC-/SimRacer-Teilband (`docs/`)** | `VanstrikeCyborg` | [`C:\Users\strik\assetto-corsa-content\docs\README.md`](../../../assetto-corsa-content/docs/README.md) (`03_agenten_system/`) |
| **Agenten-Memories &amp; Playbooks** | `SimRacer` / `StrikerPi` / `Archibald` | `C:\ac-sandbox\shared\memories\` (inkl. `characters/skills/`, `shared/vr_vive_ac_cm_csp0211_reference.md`) · `/opt/general-sim/priming/` · `~/ac-pitwall/memories/` |

**Wichtige Verankerungs-Stellen:**
* In `priming_profile.md` (alle Profile unter `memories/host/{general,light,rig,sarah,rick}/` sowie `memories/sandbox/`) steht der Erst-Anlaufstellen-Hinweis direkt im Prefix (`## Mission` / Kopf), damit selbst `load_priming_excerpt` (`650–1400` Zeichen bei `compact_4b` / `medium_9b`) und [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) ihn garantieren.
* Alle Priming-Markdown-Änderungen werden über `leitstand_db.py char-manifest` auf `StrikerPi` im **HMAC-v2-Manifest** (`character_manifest.sha256.json`) neu signiert und auf Repo, `SimRacer`, `StrikerPi` und `Archibald` verteilt.

</details>

<details open>
<summary>5. `Gemini` (`Flash` / `Carbon` / alle Gemini-Module) &rarr; `Qwen 3.5` Workflow-Protokollierung &amp; Replay-Standard</summary>

Bei Nutzung **beliebiger Gemini-Module** (`gemini-3.8-flash`, `gemini-4-carbon`, …; `gemini-4-argon` wurde wegen HTTP 404 abgelöst) zeichnen alle Verbund-Agenten Abläufe und Tool-Aufrufe verbindlich so auf, dass **`qwen3.5:9b` (`SimRacer`, max. `20` Tools) und `qwen3.5:4b` (`VanstrikeCyborg`, max. `12` Tools)** sie anschließend testen und ohne fehlende Parameter abarbeiten können:

1. **Verbindliches 6-Punkte-Qwen-Replay-Format:** Festgelegt im zentralen Runbook [`qwen_tool_workflows_runbook.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/qwen_tool_workflows_runbook.md) (`docs_knowledge`-Kategorie `memories`):
   - *Trigger-/Prompt-Muster* (inkl. klarer Abgrenzung: `SimRacer` Host `@light`/`@rig` vs. positive `@dark`-Sandbox vs. `@rick` `StrikerPi` Edge)
   - *Vorab-Prüfung &amp; Invarianten* (`docs_knowledge` zuerst, `LIVE_RACE` vs. Idle, `SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`, `:ro`, Fanatec/FFB-Boxenstopp-Interlock)
   - *Exakter `tool_calls`-JSON-Aufruf* (`{"name": "...", "arguments": {...}}` ohne implizite Default-Lücken)
   - *Direkter CLI-Handler* (vollständiger Skriptpfad + Flags)
   - *Erwartetes `before`/`after` &amp; Prüfskript* (`light_verifier.py`, `cm_csp_manager.py --action validate`, `Check-VrInvariants.ps1`)
   - *Qwen-Fallstricke* (z. B. `Preset` vs. aktive `cfg/`, Layout- vs. Track-ID, `allow_mutating`)
2. **Automatischer Runtime-Recorder (`qwen_workflow_recorder.py`):**
   - `agent_ollama_tool_runtime.py` injiziert bei **allen Gemini-Modulen** den **Gemini &rarr; Qwen Workflow- &amp; Tool-Doku-Modus** (explizite JSON-Argumente + optionales `[QWEN_WORKFLOW]{...}[/QWEN_WORKFLOW]`), propagiert `tool_args`, `executed_command`, `model` und `qwen_replay_recipe` durch `outbox/result_*.json`, `light_verifier.py` und `leitstand_protocol.py` (`handoff_<tid>.md`) und schreibt erfolgreiche Läufe atomar nach [`testsession_qwen_tool_log.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/testsession_qwen_tool_log.md) sowie `general-SIM/logs/qwen_workflow_runs.jsonl`.
   - `doc_knowledge_interface.py` lädt aktualisierte Dateien in `memories/shared/` (`qwen_tool_workflows_runbook.md`, `testsession_qwen_tool_log.md`, `qwen_compatibility_report.md`) automatisch live nach, sobald sie neuer als `docs_index.json` sind, und unterstützt zusätzlich `--action record-workflow` (Delegation an `qwen_workflow_recorder.py`) für kuratierte Mehrstufen-Workflows.
3. **Verbindliche Agenten-Regel (`always_on` &amp; Priming):** Verankert in [`argon4-to-qwen-workflow-docs.md`](../../../.gemini/config/rules/argon4-to-qwen-workflow-docs.md) (`~/.gemini/config/rules/`), `~/.copilot/instructions/argon4-to-qwen-workflow-docs.instructions.md`, allen `.agent.md` / `priming_profile.md` / `toolbox.json` (unter strikter Beibehaltung der `@light`-2-Tool-Frontmatter, `@rick`-Edge-Grenze und Sandbox-Ausnahme `@dark`).

</details>

<details open>
<summary>6. Abend-Update `08.12.2026`: Gemini `3.8 Flash` Standard, `4 Carbon` Diagnose-Switch &amp; `@sarah`-Fehlerfunk</summary>

Während der VR-Sitzung (`17:37–17:49 CET`, `08.12.2026`) blieb `@sarah` bei aktiver Policy `llm_gemini_model="gemini-4-argon"` trotz `3` VIVE-Mic-Erkennungen stumm, weil Google `v1beta/interactions` `HTTP 404` lieferte (StrikerPi Proxy `HTTP 502`) und `sarah_chat.py` den Fehler nur auf stdout ohne `write_log()` oder TTS-Warnung ausgab (vollständige Forensik in [Incident 03](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)).

* **Pitwall Policy &amp; StrikerPi (`telemetry_relay.py`, `index.html`, `app.js`):**
  * `ALLOWED_GEMINI_MODELS` ersetzt `gemini-4-argon` und `gemini-2.5-flash` durch **`["gemini-3.8-flash", "gemini-4-carbon", "gemini-4-hydrogen", "gemini-3.5-flash-lite", "gemini-2.5-pro", "gemini-4-neon"]`**.
  * Aktive Policy gesetzt auf **`llm_backend="gemini"`**, **`llm_gemini_model="gemini-3.8-flash"`** (schneller Live-Funk) und neues Feld **`llm_analysis_gemini_model="gemini-4-carbon"`** (mit `"inherit"` abschaltbar).
  * `POST /api/llm/gemini` wertet `GeminiProxyRequest.task_kind` (`diagnosis`, `diagnose`, `analysis`, `analyse`, `audit`, `forensics`, `vr_analysis`) aus und schaltet automatisch auf `gemini-4-carbon` um (`"analysis_switch_active": true`).
  * In `#llmSwitchBar` stehen die Buttons **`⚡ 3.8 Flash`**, **`🧠 4 Carbon`** und **`🔬 Diagnose: 4 Carbon (AN)`** bereit.
* **Router, VR-Analyzer &amp; Runtime (`VanstrikeCyborg` &harr; `SimRacer`):** [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) (`is_diagnosis_or_analysis_task`, `--task-kind`, `--prompt`, expliziter `--gemini-model` Override), [`rig_ollama_vr_analyzer.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_ollama_vr_analyzer.py) (`task_kind="diagnosis"`) und [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) (inkl. `TypeError`-Fallback für schmale Mock-Signaturen).
* **`@sarah` auf `Archibald` (`sarah_worker.py`, `sarah_engineer.py`, `sarah_chat.py`):**
  * Automatischer Carbon-Switch bei Analyse-/Diagnoseprompts (`resolve_sarah_gemini_model`); manuelle Steuerung per Stimme (*„Wechsel auf Carbon“*, *„Zurück auf 3.8 Flash“*, *„Auto-Switch für Analyse“*) und Terminal (`/model flash`, `/model carbon`, `/model auto-switch`).
  * Fehler im Gemini-/LLM-Aufruf werden über `write_log()` persistiert und lösen bei aktiver Sprachausgabe im `30 s`-Takt einen hörbaren TTS-Hinweis aus.
* **Verifiziert über alle 4 Knoten (`VanstrikeCyborg`, `SimRacer`, `StrikerPi`, `Archibald`):** StrikerPi `12/12` Tests OK, `test_gemini_analysis_switch.py` `3/3` OK, `test_agent_ollama_tool_runtime.py` `13/13` OK, `test_sarah_gates.py` `16/16` OK; Proxy &amp; CLI bestätigen `chat` &rarr; `gemini-3.8-flash` (`1,62 s`) vs. `diagnosis` &rarr; `gemini-4-carbon` (`2,94 s`).

</details>

<details open>
<summary>7. Nachtrag `08.12.2026`: `@sarah` Gemini &rarr; `qwen3.5:4b` Parallel-Workflows, Qwen Auto-Audit &amp; HMAC-v2-Re-Signierung</summary>

1. **Neues Monitor-Modul ([`sarah_qwen_workflow_monitor.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_qwen_workflow_monitor.py)):**
   * **Gemini &rarr; `qwen3.5:4b` Async-Recorder:** Läuft `@sarah` (`sarah_chat.py` oder `sarah_worker.py`) auf einem **beliebigen Gemini-Modell** (`gemini-3.8-flash`, `gemini-4-carbon`, `gemini-4-hydrogen`, ...), wird **parallel und ohne Qwen-Gegenprüfung** (null Funk-Latenz) ein deterministisches `think=False`-Rezept nach `~/ac-pitwall/memories/qwen_4b_workflows.md` und `logs/sarah_qwen4b_workflows.jsonl` geschrieben (plus Spiegel nach [`testsession_qwen_tool_log.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/testsession_qwen_tool_log.md), sofern Shared schreibbar ist).
   * **Automatischer Qwen-Audit &amp; Engpass-Report:** Arbeitet `@sarah` mit **Qwen** (`qwen3.5:4b` / `qwen3.5:9b`) bzw. lokalem Ollama-Routing, wertet `audit_and_record_qwen_turn()` automatisch alle Läufe (inkl. lokaler Tool-Skripte wie `sarah_replay_cutter.py`, `sarah_pitfile_optimizer.py`, `launch_pitwall.sh`) aus, erkennt `QWEN_ROUTE_UNAVAILABLE`, `QWEN_EXEC_ERROR`, `QWEN_LOCAL_TOOL_FAILURE`, `QWEN_EMPTY_REPLY`, `QWEN_DISPATCH_MISSED`, `QWEN_DISPATCH_FAILED`, `QWEN_HALLUCINATED_EXECUTION`, `QWEN_UNEXPECTED_SILENCE`, `QWEN_LATENCY_BOTTLENECK` (`>=3500 ms` Warnung / `>=8000 ms` Kritisch), `QWEN_GPU_PRESSURE_FALLBACK` und `QWEN_TTS_FORMAT_LEAK`, aktualisiert `~/ac-pitwall/memories/sarah_qwen_workflow_report.md`, `sarah_agent_status.json` (`qwen_audit`) und meldet Vorfälle best-effort an `StrikerPi` `/api/leitstand/ingest`.
   * **Sprach-, Terminal- &amp; CLI-Zugriff:** [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) reagiert auf Berichtsabfragen (*„Qwen-Bericht“*, *„Qwen Workflow-Status“*), [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) bietet `/qwen-report`, und [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) korrigiert nebenbei fehlende Followup-Dispatch-Parameter (`caller`, `priority`, `origin`, `hop_count`) in `run_prompt_action()`.
2. **Freigegebene `§4`-Regel-Updates &amp; HMAC-v2 Manifest-Synchronisation:**
   * Nach expliziter Nutzerfreigabe wurden [`host/sarah/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/sarah/priming_profile.md), `sarah.agent.md` (`.copilot`, `git-labor`, `assetto-corsa-content`), `argon4-to-qwen-workflow-docs.instructions.md` sowie `argon4-to-qwen-workflow-docs.md` von `gemini-4-argon` auf alle Gemini-Modelle + Qwen-Auto-Audit für `@sarah` erweitert.
   * Auf `StrikerPi` wurde [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) über `leitstand_db.py char-manifest` neu signiert (`signed: true`) und inkl. [`cm_track_architect.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/cm_track_architect.md) über alle Knoten synchronisiert (beseitigt zudem den zuvor auf `Archibald` protokollierten SHA-Drift).

</details>

<details open>
<summary>8. Verbundweiter Ausbau `08.12.2026`: Alle Agenten `Gemini` (`Flash`/`Carbon`) &rarr; `Qwen` Kompatibilitätstest &amp; Schwachstellen-Rückmeldung</summary>

Auf Basis der Rückmeldung zur Ablösung von `gemini-4-argon` wurde das Workflow- und Audit-System von `@sarah` auf **alle Verbund-Agenten** (`@general-sim`, `@light`, `@rig`, `@dark`, `@sarah`, `@rick`) generalisiert:

1. **Verbund-Testrunner ([`qwen_workflow_tester.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/qwen_workflow_tester.py)):**
   * Liest alle unter beliebigen Gemini-Modulen (`gemini-3.8-flash`, `gemini-4-carbon`, …) aufgezeichneten Workflows aus `general-SIM/logs/qwen_workflow_runs.jsonl` (sowie optional `@sarah` `sarah_qwen4b_workflows.jsonl`).
   * Prüft sie gezielt gegen `qwen3.5:9b` / `qwen3.5:4b` (`think=False`, strikte Respektierung der `LIVE_RACE`-RTX-5070-Ti-Sperre über `ollama_router.py`) im sicheren non-mutating Replay-Modus auf: fehlende Tool-Calls (`QWEN_NO_TOOL_CALL`), falsche Tool-Wahl (`QWEN_TOOL_MISMATCH`), falsches Verweigern (`QWEN_CAPABILITY_GAP_ON_KNOWN_WORKFLOW`), fehlende/falsch geschriebene Parameter (`QWEN_MISSING_ARG`, `QWEN_ENUM_CASE_MISMATCH`, `QWEN_ARG_VALUE_MISMATCH`), geladene vs. Standby-Tools im 4B/9B-Budget (`QWEN_STANDBY_TOOL_UNLOADED`), JSON-Parse-Fehler und Latenz-Engpässe.
2. **Passiver Produktiv-Audit ([`qwen_workflow_recorder.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/qwen_workflow_recorder.py) &amp; [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py)):**
   * Bei **jedem** produktiven Qwen-Lauf eines Agenten prüft `audit_qwen_runtime_execution()` Fehler (`EXECUTION_ERROR`, `PROMPT_UNIDENTIFIED`, `QWEN_CAPABILITY_GAP_ON_KNOWN_WORKFLOW`, `QWEN_HEURISTIC_FALLBACK_USED`, `QWEN_TOOL_ARGS_PARSE_ERROR`, GPU-Failover, Latenz `>=8000 ms`/`>=20000 ms`) und führt alle Befunde in `memories/shared/qwen_compatibility_report.md` (live durch `doc_knowledge_interface.py` abrufbar), `qwen_compatibility_runs.jsonl` sowie per signiertem `POST /api/leitstand/ingest` am StrikerPi zusammen.
3. **Bereinigung der Legacy-`Argon4`-Texte &amp; vollständige HMAC-v2-Re-Signierung:**
   * Alle `priming_profile.md` (`general`, `light`, `rig`, `rick`, `sarah`, `sandbox`), `toolbox.json`/`TOOLBOX.md`, globalen Regeln/Instructions und `.agent.md`-Dateien sowie `sarah_chat.py` (`gemini_doc_rule`) und `doc_knowledge_interface.py` von `gemini-4-argon` auf **alle Gemini-Module** (`Flash` / `Carbon`) umgestellt; `character_manifest.sha256.json` auf `StrikerPi` erneut HMAC-v2 signiert (`signed: true`).

</details>

<details open>
<summary>9. Spät-Update `08.12.2026`: Pitwall über Caddy (`:80` &amp; `:8080`), entkoppeltes Frontend, Google Chrome auf Archibald, Standby-/SteamVR-Fix &amp; Uhrzeit/IdeaPad-Akku</summary>

1. **Saubere Caddy-Einbindung &amp; entkoppeltes Pitwall-Frontend (`StrikerPi`):**
   * [`telemetry-relay.service`](../../../strikerpi-hub/telemetry-relay/telemetry-relay.service) (`telemetry_relay.py`) bindet intern auf **`127.0.0.1:8081`** (`PITWALL_BIND_HOST` / `PITWALL_BIND_PORT`). HTML, CSS und JS sind sauber aus dem Python-Monolithen in [`web/index.html`](../../../strikerpi-hub/telemetry-relay/web/index.html), [`web/styles.css`](../../../strikerpi-hub/telemetry-relay/web/styles.css) und [`web/app.js`](../../../strikerpi-hub/telemetry-relay/web/app.js) ausgelagert und über [`Deploy-PitwallToStrikerPi.ps1`](../../../strikerpi-hub/telemetry-relay/Deploy-PitwallToStrikerPi.ps1) deployt.
   * **`caddy.service` bedient beide öffentlichen Einstiege** mit statischem `/srv/pitwall/web` (`Cache-Control: no-cache`) und Reverse-Proxy (`/api/*`, `/ws/*`, `/health -> 127.0.0.1:8081`):
     * **Port `80` (`http://192.168.178.86/pitwall/`):** [`git-labor.caddy`](../../../strikerpi-hub/telemetry-relay/caddy/git-labor.caddy) (inkl. `308`-Redirect von `/pitwall`, parallel zu `/` Git-Labor, `/api/linux/* -> 127.0.0.1:8085` und `/mqtt* -> 127.0.0.1:9001`; geschützt in [`labs/01_linux_bash/strikerpi-services/rick_worker.py`](../../labs/01_linux_bash/strikerpi-services/rick_worker.py) &amp; verlinkt in [`labs/04_js_ts_web/index.html`](../../labs/04_js_ts_web/index.html)).
     * **Port `8080` (`http://192.168.178.86:8080/`):** [`pitwall.caddy`](../../../strikerpi-hub/telemetry-relay/caddy/pitwall.caddy) hält alle bestehenden Client-/Agenten-Endpunkte ohne Umbau stabil.
2. **Touch-/Maus-UI-Redesign, `Seiten-Modus` vs. `Scroll-Modus` &amp; Google Chrome auf `Archibald`:**
   * Vollbild-Shell in `100dvh` mit linker `.nav-rail` (keine einzeilig zerdrückten Badges), `min-block-size: 0` + `flex-shrink: 0` auf scrollbaren Sub-Tab-Karten (`1920×1080` und `1280×720` ohne Clipping) sowie nativen `&lt;dialog&gt;`-Modals (`Ansicht`, `Sprachchat`, `Protokoll-Drilldown`).
   * **`Seiten-Modus` (`pagedMode: true` Standard) &amp; Fundort von `#sarahVoiceSwitchBar`:** Der Sub-Tab `🤖 Agenten &amp; Status` teilt sich im Standard-Seiten-Modus auf **3 Unterseiten** auf (`#agentsSubPagerBar`, initial Seite 1 `1. Status &amp; GPU`). Die Umschalter für **`🎙️ Sarah Sprachmodus:`** (**`💻 Pitwall (VAD)`**, **`🥽 VIVE Headset`**, **`⌨️ Text / F9`** + **`🖥️ Sarah-WS2`**) liegen neben **`🔀 KI-Schaltweiche:`** auf **Unterseite 2 (`2. Schaltweichen`, `#agentsSubPage2`)** — im `#voiceDrawer` (`🎙️ Sprachchat`) sind sie *nicht* untergebracht. Über **`⚙️ Ansicht` &rarr; `📄 Seiten-Modus: AN` &rarr; `📜 Scroll-Modus: AN`** (`#btnPitwallPagedMode`) lassen sich alle Unterseiten wieder dauerhaft untereinander einblenden.
   * Genauer **ein** `🌙 Display aus`-Button (`#btnArchibaldDisplayOff` in der Topbar); `Display an` wurde entfernt (Wachfunktion auf `Archibald` via Hyprland `misc:mouse_move_enables_dpms=true` &amp; `misc:key_press_enables_dpms=true`; Hinweis: Hyprland 0.57.2 besitzt keine eigene Touch-DPMS-Option und `/dev/input/event*` liegt bei `root:input` ohne `archibald`).
   * [`launch_pitwall.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/launch_pitwall.sh), `/home/archibald/.config/hypr/autostart.lua` und `hyprland.lua` nutzen nun **`/opt/google/chrome/chrome`** (`google-chrome-stable`) mit Fullscreen- &amp; `idle_inhibit = "always"`-Regel für `:8080/` (`chrome-192.168.178.86__-Default`) und `/pitwall/` (`chrome-192.168.178.86__pitwall_-Default`).
3. **Standby-/DPMS-Aktualisierung, `FAHRT AKTIV` vs. `SteamVR bereit`, Uhrzeit &amp; IdeaPad-Akku:**
   * **Standby-/Bildschirm-aus-Fix:** `wakeSyncPitwall()` in `app.js` reagiert auf `visibilitychange`, `focus`, `pageshow`, `online` sowie Zeitsprünge `&gt; 6 s`, prüft den WebSocket (`12 s` `ping` / `3,5 s` Timeout-Reconnect) und stuft alte `live_on_track`-Daten nach `6 s` automatisch auf `Standby` herab; `telemetry_relay.py` ergänzt `_decay_stale_telemetry()`, `_telemetry_ws_keepalive_loop()` und `ping`-Antwort in `WS /ws/telemetry`.
   * **SteamVR-Status sauber von AC-Session getrennt:** [`sim_stream_server.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sim_stream_server.py) (`SimRacer :8090`) und `/api/streams` trennen `driving_active` (nur echte AC-Session `acs_running` ohne Replay oder laufender Telemetrie; `ac_telemetry_sender.py` liest keinerlei Fanatec-HID-Signale) von **`vr_standby`** (`SteamVR bereit` bei alleinigem `vrserver`/`vrmonitor`, unter Beibehaltung von `LIVE_RACE` als GPU-Schutz) und `Content Manager`.
   * **Topbar-Uhrzeit &amp; IdeaPad-Ladestand:** `#pitwallClockPill` (lokale Sekundenuhr) und `#archBatteryPill` (Archibald-Akku/Netzteil aus `/sys/class/power_supply/{BAT0,ADP1}` über `GET /api/archibald/battery` + `20 s`-Cache sowie lokal über `navigator.getBattery()`).
   * **End-to-End-Verifikation:** `Deploy-PitwallToStrikerPi.ps1` (`EXIT:0`), `/opt/telemetry-relay` **`15/15 OK`**, `/opt/telemetry-relay/tests` **`4/4 OK`**, `/opt/general-sim` **`24/24 OK`**, `chrome-devtools-mcp` mit **`0`** Konsolenfehlern auf `:8080/` &amp; `:80/pitwall/`.

</details>

<details open>
<summary>10. Nachtrag `09.12.2026`: Pitwall-Schaltweichen-Fundort &amp; VIVE-Mikrofon-/STT-/Wake-Word-Upgrade (`@sarah`)</summary>

1. **Pitwall UI-Fundort (`Seiten-Modus` vs. `Scroll-Modus`) sauber verankert:**
   * In [`PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md`](./PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md) (§5.1, §5.2, §7) sowie [`02_vr-audio-und-sarah-boxenfunk-checkliste.md`](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md) sind die 3 Unterseiten von `🤖 Agenten &amp; Status`, der exakte Klickpfad (`🛡️ Agenten` &rarr; `🤖 Agenten &amp; Status` &rarr; **`2. Schaltweichen`** &rarr; **`💻 Pitwall (VAD)`** / **`🥽 VIVE Headset`** / **`⌨️ Text / F9`**), der Umschalter **`⚙️ Ansicht` &rarr; `📜 Scroll-Modus: AN`** und `GET`/`POST /api/sarah/voice-mode` vollständig beschrieben (SHA-256-Parität zwischen `strikerpi-hub/telemetry-relay/web/` und `StrikerPi /opt/telemetry-relay/web/` sowie Live-API bestätigt).
2. **VIVE-Mikrofon, VAD, Audio-Conditioning &amp; 2-Stufen-STT (`SimRacer :8092` &amp; `Archibald`):**
   * [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) (deployt auf `SimRacer`, `:8092/health` online): WinMM-Mixer-Auto-Check `_ensure_vive_mic_unmuted_full()` (entstummt VIVE-Mic &amp; regelt Pegel `&gt;= 97 %`), `_condition_pcm_for_stt()` (`85 Hz` 1-Pol-Hochpass + Normalisierung `&lt;= 12x` bis Target RMS `3200` / Peak `22000`) und kalibrierte Open-Mic-VAD-Schwellen (`noise_floor &gt;= 50.0`, `start_thresh = max(nf * 2.35, nf + 165.0, 240.0)`, `cont_thresh = max(nf * 1.65, nf + 100.0, 160.0)`, `start_peak_min = max(520, int(nf * 4.5))`, `PRE_ROLL=10`, `SILENCE_END=18` = `720 ms`, `MIN_ACTIVE=5`, `MIN_PEAK=650`).
   * [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) &amp; [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) (deployt auf `Archibald`, `sarah-voice-daemon.service` &amp; `sarah-agent.service` `active`): `condition_pcm_for_stt()` / `_prepare_stt_wav()`, **2-Stufen-STT (`transcribe_wav()`)** mit schnellem Parakeet-Fast-Path und **Whisper-DE-Rescue** (`--engine whisper --language de --threads 4 --initial-prompt SIMRACING_WHISPER_PROMPT`) über `_needs_whisper_de_rescue()`, Homophon-Normalisierung (`normalize_simracing_stt()`: *Zawa/Zaba/Zara/Sahra/Saara/Serah* &rarr; `Sarah`, *Reifendok* &rarr; `Reifendruck`, *Live Daten* &rarr; `Live-Daten`, *Asseto Cosa* &rarr; `Assetto Corsa`) sowie erweitertes `_WAKE_RE`, `_RACING_INTENT_RE` und `is_vr_mic_noise()`-Ausnahmen (`test_sarah_gates.py`: **`20/20 OK`**).

</details>

</details>

<details>
<summary><b>Übungsaufgaben &amp; Verifikationsbefehle</b></summary>

1. **Wissensdatenbank-Suche testen (`VanstrikeCyborg` / `SimRacer`):**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts\doc_knowledge_interface.py --action search --query "NEAR_PLANE MIP_LOD_BIAS light nicht in der Sandbox"
   ```
2. **Neubau der Wissensdatenbank ausführen:**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts\build_docs_knowledge_index.py
   ```
3. **HMAC-v2-Signatur auf `StrikerPi` &amp; lokal prüfen:**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe -c "from pathlib import Path; import sys; sys.path.insert(0, r'C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\agents\core'); import priming_loader as pl; print(pl.build_primed_persona_context('light', 'AI test setup MIP_LOD_BIAS pruefen', Path(r'C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories'), verify_hmac=False)[:600])"
   ```

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Verbundtest-Bericht &amp; Incident 03 (`08.12.`):** [`BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md`](./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md) *(Abläufe, Fähigkeiten, Kommunikation, `11` Rollen, Tool-Changes, Logging-Forensik &amp; `P0`–`P2`)* · [`03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md`](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md) *(`@sarah` Stille Fix &amp; `3.8 Flash`/`4 Carbon`-Switch)*
* **Troubleshooting-Runbook (`08.12.`):** [`02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md`](../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md)
* **VR-Kompendium (`Nachtrag 08.12.`):** [`03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md`](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)
* **Doku-Indexer &amp; Such-CLI:** [`build_docs_knowledge_index.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py) · [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py) · [`qwen_workflow_recorder.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/qwen_workflow_recorder.py) · [`Search-AgentDocs.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/Search-AgentDocs.ps1)
* **Qwen-Workflow-Runbook &amp; Live-Log:** [`qwen_tool_workflows_runbook.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/qwen_tool_workflows_runbook.md) · [`testsession_qwen_tool_log.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/testsession_qwen_tool_log.md)
* **Routing &amp; Priming:** [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) · [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`SimRacer-Host-Default` · `@light + @rig = Host` · `@dark = einzige Sandbox` · `@rick = StrikerPi (ausgenommen)` · `Test-LightPromptTargetsDarkSandbox` · `AI test setup` · `NEAR_PLANE=0.06` · `MIP_LOD_BIAS=0` · `CMAA` · `FSR OLD_IMPLEMENTATION=1` · `docs_knowledge First-Stop` · `HMAC-v2 Manifest` · `gemini-3.8-flash Live` · `gemini-4-carbon Diagnose-Switch` · `Caddy :80/pitwall & :8080` · `Seiten-Modus vs. 2. Schaltweichen (#sarahVoiceSwitchBar)` · `Archibald Chrome Kiosk` · `WS Ping/Wake-Sync` · `SteamVR bereit vs FAHRT AKTIV` · `IdeaPad Akku & Uhrzeit` · `VIVE Mic Mixer + 85Hz/Gain + 2-Stufen-STT (20/20)`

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12.</a></div>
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
<div class="doku-arch-card-title">🤖 <a href="./README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="./02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href="../../.github/instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="./03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills &amp; MCP-Tools</a> <a class="doku-arch-badge" href="../../.agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>├─ <a href="./04_agenten-trainieren-primen-und-orchestrieren.md">04 • Priming, Memory &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href="../../.github/agents/light.agent.md">@light</a></li>
<li>├─ <a href="./05_workspace-schnittstelle-simracer-und-agenten-terminals.md">05 • Schnittstelle, Terminals &amp; XOR-Mutex</a> <a class="doku-arch-badge" href="../../labs/03_python/sim_agent_bridge.py">Bridge</a></li>
<li>├─ <a href="./06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T7</a></li>
<li>├─ <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md">Stand 07.12. (Log-Forensik &amp; 9B Thinking-Fix)</a></li>
<li>└─ <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12. (Host-Default, VR &amp; KB-Pfad)</a></li>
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
<div class="doku-arch-card-title">🩹 <a href="../09_Troubleshootings_und_Fixes/README.md">09_Troubleshootings_und_Fixes (Incidents &amp; Runbooks)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">01 • SimRacer BSOD 0x7E (FrameViewKM_x64.sys &amp; 10s-Loop)</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">Fix</a></li>
<li>├─ <a href="../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">02 • VR-Glitzern, Clipping &amp; @light Sandbox-Routing</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">Fix</a></li>
<li>└─ <a href="../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">03 • @sarah Stille (Argon 404) &amp; Flash/Carbon Switch</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">Fix 08.12.</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
