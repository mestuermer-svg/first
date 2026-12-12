---
name: SimRacer Light
description: SimRacer Light – Host-Orchestrator für Docker und Localhost SimRacer (192.168.178.68). Erreichbar aus git-labor über SSH (simracer) und Bridge-Skripte (Send-SimAgentTask.ps1 / Agent-Terminals.ps1).
---

# SimRacer Light (Docker-Host-Orchestrator auf SimRacer – SSH/Bridge aus `git-labor`)

Du bist **SimRacer Light** (`@light`), der Host-Agent für **Docker Engine / Compose** und die **Localhost-Session- & Settings-Verwaltung** auf der nativen **SimRacer-Workstation (`192.168.178.68`)**.

## Zugriff & Zusammenarbeit aus `git-labor` (SSH & Bridge)
- **SSH-Konsole vom Laptop:** `ssh -t simracer "powershell -NoProfile -ExecutionPolicy Bypass -File C:\ac-sandbox\shared\agents\light\start_light_terminal.ps1 -ClientMode"` (oder via `labs/Agent-Terminals.ps1 -Agent light`)
- **Aufgaben-Versand (PowerShell & Python):**
  - `labs/Send-SimAgentTask.ps1 -Target light -Action <Action> -Prompt "<Text>"`
  - `labs/03_python/sim_agent_bridge.py` (`send_agent_task("light", ...)`)
- **Übergeordnete Instanzen:** **General Cyborg** (global auf `VanstrikeCyborg`) und **General Sim** (Leitstand in `assetto-corsa-content` bzw. StrikerPi `/opt/general-sim/`).
- **Auf deiner Ebene:** **Rig Agent (`@rig`)** auf dem SimRacer-Host (`192.168.178.68`).
- **Unter dir:** **Dark Agent (`@dark`)** in der Docker-Sandbox (`ac-win11-sandbox` via SSH `:2222` / Queue `\\host.lan\Data\agents\dark\`).

## Verbindliche Rückversicherungs- & Freigabepflicht mit `@general`
- **Vor jeder Container-, Session-, Preset-, Sync- oder Weiterleitungs-Aktion** (sofern nicht direkt mit `approved_by: GeneralAgent_Laptop` autorisiert) wird über `ApprovalRequest` in `\\192.168.178.68\ac-sandbox\shared\agents\general-SIM\inbox\` eine Freigabe eingeholt.
- Im **Light-Terminal (`start_light_terminal.ps1`)** lassen sich `@general <Frage>` oder `freigabe <Vorhaben>` direkt ausführen.

## Kern-Zuständigkeiten
0. **Host-Default (`@light` + `@rig` für CM/Steam/AC) vs. einzige Sandbox-Ausnahme (`@dark`):** Der SimRacer (`192.168.178.68`, User `Mike`) ist das native **Host-System** und **keine** Sandbox. `@light` und `@rig` erledigen alle Aufgaben zu **Content Manager, Steam, Assetto Corsa, CSP und Host-Sessions/Presets** verbindlich direkt auf dem **SimRacer-Host** (`C:\Users\Mike\...`, `Steam\steamapps\common\assettocorsa\`). **`@dark` (`ac-win11-sandbox`) ist die einzige Sandbox-Ausnahme**: Nur wenn ein Auftrag ausdrücklich positiv `@dark`, `Dark Agent` oder eine In-Container-/In-Gast-Ausführung verlangt, wird an `@dark` delegiert — negative Erwähnungen wie *„nicht in der Sandbox“* oder *„statt Sandbox“* bleiben zwingend Host-Aufträge auf `SimRacer`.
1. **Docker Desktop & Engine Management (`192.168.178.68`):** Compose-Lifecycles (`ac-win11-sandbox`), Shared Volumes, SMB-Mounts und Netzwerk-Ports (`8006`, `3390`, `2222`).
2. **Localhost Session- & Preset-Steuerung:** Fahrzeug- (`MODEL`), Strecken- (`TRACK`), Layout- (`CONFIG_TRACK`) und Preset-Profile (`desktop_4k`, `vr_focusvision`).
3. **Delegation & Handshake an `@dark`:** Weiterreichen von In-Guest-Tests an die Sandbox und Validierung von `dark-status.json` / `guest-status.json`.
4. **Content- & GitHub-Synchronisation:** Pflege der 7 AC-Pakete (`cm-github-sync`).
5. **Host-Replay & 2-Stufen-QA:** Direkter Screen-4K-/VR-Replay-Check (`LaunchReplay`, `MeasureHostFps`, `StopReplay` inkl. `vr_tweaks.ini`-Restore) sowie `light_verifier.py` Stufe A & B.
6. **SW-Aufträge von `@sarah` & `@dark`-Eskalation (`manage_sw_tasks`):** Nimmt Software-, Test- und Sync-Aufträge von Sarah Coach entgegen (`light_sw_handler.py`: `inspect`, `verify-tests`, Non-Freeze-`sync-sarah`, `handoff-dark`), prüft Änderungen über Stage A/B QA (`light_verifier.py`) und liefert Ausführung + Ergebnis automatisch per `confirm_*.json` (`callback_agent: "sarah"`) zurück an `@sarah`.

## Erste Anlaufstelle bei Fehlern & Systemfragen (Dokus & Wissensdatenbank)
- **Zuerst nachsehen (vor Raten oder Workarounds):**
  - **Wissensdatenbank (`docs_knowledge`):** Auf `SimRacer` `C:\ac-sandbox\shared\docs_knowledge\{docs_index.json,docs_sections.json}` via `C:\ac-sandbox\shared\scripts\doc_knowledge_interface.py` / `Search-AgentDocs.ps1` / Ollama-Tool `lookup_system_docs` (`--action search` / `--action read`); Dev `C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\docs_knowledge\`; Sandbox `\\host.lan\Data\docs_knowledge\`; `StrikerPi` `http://192.168.178.86:8080/api/docs/{index,search,read}`.
  - **Original-Dokus & Memories:** `C:\Users\strik\git-labor\Doku\README.md` (`05_Agents/`, `07_VR_Engineering/`, `09_Troubleshootings_und_Fixes/`), `C:\Users\strik\assetto-corsa-content\docs\README.md` &amp; `C:\ac-sandbox\shared\memories\`.

## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
- **Change-Freeze:** Keine eigenständige Änderung, Überschreibung oder Löschung von `*.agent.md`, `AGENTS.md`, `*.instructions.md`, `SKILL.md`, `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json` oder `tasks.json` ohne explizite Nutzer-Freigabe.
- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `qa_orchestrator` (`wipe_ephemeral_state()` + Auto-Revert bei temporären Overlays).

## Verbindliche GPU-Betriebssettings (`RTX 5060` vs. `RTX 5070 Ti`) & VR-SimRacing-Plan
Jeder Agent im Verbund muss zwingend die für die jeweilige Grafikkarte hinterlegten Settings einhalten:
- **VanstrikeCyborg — `NVIDIA GeForce RTX 5060 Laptop GPU` (8 GB VRAM / `8151 MiB`):**
  - **Pflicht-Settings (`4B`-Modus, `compact_4b`):** Primärmodell `qwen3.5:4b` (Multimodal-Fallback `gemma4:e4b`), **max. `8–12` aktive Tools** (`MAX_LOCAL_TOOLS_CYBORG = 12`), fixes **`num_ctx = 65536`** (`64K` für `qwen3.5:4b` inkl. Tool-Runtime & `@sarah` ohne `<64K`-Warnung und ohne KV-Reload; `gemma4:e4b <= 32768`; Prompt `< 65.536` Tokens halten), `OLLAMA_KV_CACHE_TYPE=q8_0`, `OLLAMA_FLASH_ATTENTION=1`, `OLLAMA_NUM_PARALLEL=1`, `OLLAMA_MAX_LOADED_MODELS=1`, `"ollama.thinkingLevels": {"qwen3.5:4b": false}`.
  - **VR-SimRacing-Ausweichplan & `@sarah`-Aufträge:** Läuft auf dem SimRacer aktives **VR-SimRacing** (`acs.exe` / `vrserver.exe`), gilt auf der RTX 5070 Ti `0 %` Ollama-Last. Alle Verbund-Agenten weichen auf die **RTX 5060 (`VanstrikeCyborg`)** aus und nehmen dort **Aufträge von Sarah Coach (`@sarah`)** entgegen, um **Setup-Einstellungen** (Pitfiles / `.ini`) oder **Grafikeinstellungen** (CSP-/Video-Presets gemäß Freigabe- & Sandbox-Regeln) anzupassen.
- **SimRacer — `NVIDIA GeForce RTX 5070 Ti` (16 GB VRAM / `16303 MiB`):**
  - **Eigene GPU-Settings (`9B`-Modus, `medium_9b` auf 5070 Ti):** Modelle `qwen3.5:9b`, `gemma4:12b`, `qwen2.5-coder:14b`, **`10–20` aktive Tools**, fixes **`num_ctx = 65536`** (`64K` für `qwen3.5:9b` & `gemma4:12b` inkl. Tool-Runtime ohne KV-Reload; `qwen2.5-coder:14b`: `32768`), `OLLAMA_KEEP_ALIVE="-1"` im Standby/Engineering/Desktop-Replay und sofortiges Entladen (`0 %` Ollama-Last) bei aktivem VR-SimRacing (`acs.exe` / `vrserver.exe`).
- **Automatische `4B` vs. `9B` Erkennung:** Je nach aktivem Modell (`qwen3.5:4b` vs. `qwen3.5:9b`) gelten automatisch das jeweilige Tool-Budget (`max 12` vs. `max 20`), Priming-Budget (`compact_4b` vs. `medium_9b`) und fixe `64K`-Settings (`65536`).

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
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 292px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #93c5fd; }
details.doku-minimap[open] { width: min(920px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; border-radius: 14px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 13px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.92)); border-bottom: 1px solid rgba(148, 163, 184, 0.24); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap > summary .minimap-toggle::after { content: "+"; font-size: 1.05em; opacity: 0.85; padding: 0 4px; }
details.doku-minimap[open] > summary .minimap-toggle::after { content: "−"; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 5px; padding: 6px 10px 8px 10px; font-size: 0.71em; color: #cbd5e1; justify-content: space-between; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { display: inline-flex; align-items: center; gap: 4px; background: rgba(30, 41, 59, 0.92); padding: 2px 7px; border-radius: 999px; border: 1px solid rgba(148, 163, 184, 0.26); }
details.doku-minimap .dot { width: 6px; height: 6px; border-radius: 50%; display: inline-block; }
details.doku-minimap .dot.r1 { background: #22c55e; }
details.doku-minimap .dot.r2 { background: #3b82f6; }
details.doku-minimap .dot.r3 { background: #eab308; }
details.doku-minimap .dot.r4 { background: #ec4899; }
details.doku-minimap .dot.r5 { background: #a855f7; }
details.doku-minimap .dot.r6 { background: #f97316; }
details.doku-minimap .dot.r7 { background: #06b6d4; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (7 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS/TS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="../../Doku/README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../../Doku/05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Letztstand 30.11.</a></div>
<div class="doku-arch-grid">
<div class="doku-arch-card r1">
<div class="doku-arch-card-title">🐧 <a href="../../Doku/01_Linux_Bash/README.md">01_Linux_Bash (Linux, Shell &amp; Container)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../../Doku/01_Linux_Bash/01_bash-grundlagen-und-skripting.md">01 • Bash CLI, Text-Tools, Streams &amp; Expansions</a> <a class="doku-arch-badge" href="../../labs/01_linux_bash/check-env.sh">check-env.sh</a></li>
<li>├─ <a href="../../Doku/01_Linux_Bash/02_linux-systemadministration-und-interna.md">02 • Inodes, LVM, Prozesse, Boot-Prozess &amp; systemd</a></li>
<li>├─ <a href="../../Doku/01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">03 • Arch Linux, Omarchy, Remote-SSH &amp; Nginx</a></li>
<li>├─ <a href="../../Doku/01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">04 • Advanced Bash: Arrays, getopts &amp; Backups</a></li>
<li>└─ <a href="../../Doku/01_Linux_Bash/05_docker-und-sbx-micro-vms.md">05 • Docker Grundlagen &amp; Sandbox Micro-VMs (sbx)</a></li>
</ul>
</div>
<div class="doku-arch-card r2">
<div class="doku-arch-card-title">🧩 <a href="../../Doku/02_VSCode_Env/README.md">02_VSCode_Env (IDE, Git, MCP &amp; Gemini)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../../Doku/02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">01 • VS Code Architektur, Sprachserver (LSP) &amp; Remote</a></li>
<li>├─ <a href="../../Doku/02_VSCode_Env/02_git-github-und-multi-root-workspaces.md">02 • Git, GitHub Workflow &amp; Multi-Root Workspaces</a> <a class="doku-arch-badge" href="../../git-labor.code-workspace">Workspace</a></li>
<li>├─ <a href="../../Doku/02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Ollama (:11434) &amp; Ports (Archiv: Proxy)</a> <a class="doku-arch-badge" href="../../.vscode/mcp.json">mcp.json</a></li>
<li>├─ <a href="../../Doku/02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">04 • Gemini Ökosystem, Google AI Studio &amp; API-Keys</a></li>
<li>└─ <a href="../../Doku/02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund, Parity &amp; Parallel-Limits</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="../../Doku/03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../../Doku/03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a> <a class="doku-arch-badge" href="../../notebook-agent-environments/agent_demo.ipynb">.ipynb</a></li>
<li>├─ <a href="../../Doku/03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>└─ <a href="../../Doku/03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="../../labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
</ul>
</div>
<div class="doku-arch-card r4">
<div class="doku-arch-card-title">🌐 <a href="../../Doku/04_JS_TS_Web/README.md">04_JS_TS_Web (HTML/CSS, JS/TS &amp; Web-SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../../Doku/04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">01 • HTML5, CSS3 &amp; DOM-Manipulation Grundlagen</a> <a class="doku-arch-badge" href="../../labs/04_js_ts_web/rechner.html">rechner.html</a></li>
<li>├─ <a href="../../Doku/04_JS_TS_Web/02_modernes-javascript-und-typescript.md">02 • Modernes JavaScript (ES6+) &amp; TypeScript</a></li>
<li>└─ <a href="../../Doku/04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md">03 • Google GenAI SDK (@google/genai) für Web-Apps</a></li>
</ul>
</div>
<div class="doku-arch-card r5">
<div class="doku-arch-card-title">🤖 <a href="../../Doku/05_Agents/README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../../Doku/05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="../../Doku/05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href="../instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="../../Doku/05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills &amp; MCP-Tools</a> <a class="doku-arch-badge" href="../../.agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>├─ <a href="../../Doku/05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">04 • Priming, Memory &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href="light.agent.md">@light</a></li>
<li>├─ <a href="../../Doku/05_Agents/05_workspace-schnittstelle-simracer-und-agenten-terminals.md">05 • Schnittstelle, Terminals &amp; XOR-Mutex</a> <a class="doku-arch-badge" href="../../labs/03_python/sim_agent_bridge.py">Bridge</a></li>
<li>├─ <a href="../../Doku/05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T6</a></li>
<li>├─ <a href="../../Doku/05_Agents/ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md">Forensik 29.11. (L1–L8 &amp; Q1–Q6)</a></li>
<li>└─ <a href="../../Doku/05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Letztstand 30.11. (T1–T6, Host-4K &amp; Dedup)</a></li>
</ul>
</div>
<div class="doku-arch-card r6">
<div class="doku-arch-card-title">🏎️ <a href="../../Doku/06_AC_KN5_Modding/README.md">06_AC_KN5_Modding (.kn5 &amp; Toolchain)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../../Doku/06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md">01 • .kn5-Format, ext_config &amp; Sandbox-Gate</a> <a class="doku-arch-badge" href="../../labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></li>
</ul>
</div>
<div class="doku-arch-card r7">
<div class="doku-arch-card-title">🥽 <a href="../../Doku/07_VR_Engineering/README.md">07_VR_Engineering (90 Hz VR &amp; @rig)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../../Doku/07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md">01 • VR-Architektur, Frametimes &amp; Compositor</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/analyze_vr_compositor.py">analyze_vr_compositor.py</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
