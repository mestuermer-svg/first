# Git-Labor – Test-, Lern- & KI-Agenten-Workspace (`mestuermer-svg/first`)

Dieses Repository ist das zentrale **Test-, Lern- und Entwicklungs-Labor** auf dem Hauptarbeitsplatz (`VanstrikeCyborg`). Die Workspace-Datei [`git-labor.code-workspace`](./git-labor.code-workspace) wird in VS Code als **Sim Werkstatt | General Cyborg** angezeigt und bündelt die fünf Arbeits-Repositories der Sim-Werkstatt.

Das Assetto-Corsa-Content-Projekt behält zusätzlich sein eigenes Workspace [`assetto-corsa-content.code-workspace`](../assetto-corsa-content/assetto-corsa-content.code-workspace), angezeigt als **Assetto Corsa Content**. Dieses Projekt-Workspace bleibt separat; die Sim-Werkstatt bindet das Content-Repository weiterhin als einen ihrer fünf Ordner ein. Das `git-labor` enthält **8 strukturierte Fachrubriken** mit vollständiger Wissensdatenbank unter **[`Doku/`](./Doku/README.md)** sowie praktischen Übungsumgebungen unter **`labs/`** und **`notebook-agent-environments/`**.

---

## 1. Die 8 Lern- & Test-Rubriken im Überblick

| Rubrik | Dokumentation (`Doku/`) | Praxis- & Testbereich | Themenfokus |
| :--- | :--- | :--- | :--- |
| **01 – Linux (Bash)** | [`Doku/01_Linux_Bash/`](./Doku/01_Linux_Bash/README.md) | [`labs/01_linux_bash/`](./labs/01_linux_bash/check-env.sh) | Bash-Skripting (`set -euo pipefail`), Pipes, Arch Linux (`pacman`, `systemd`), Omarchy (Hyprland), SSH & Docker Sandboxes (`sbx`). |
| **02 – VS Code Env** | [`Doku/02_VSCode_Env/`](./Doku/02_VSCode_Env/README.md) | [`.vscode/mcp.json`](./.vscode/mcp.json) / [`AppData\...\User\mcp.json`](file:///C:/Users/strik/AppData/Roaming/Code/User/mcp.json) | VS Code Multi-Prozess-Architektur, LSP, Git 4-Stufen-Workflow, Multi-Root-Workspaces, konsolidierte MCP-Server (`4` global + `2` Workspace), **Ollama (`:11434`)**, SimRacer-1-zu-1-Sync & Gemini Ökosystem *(Altlast `CLIProxyAPI :8317`-Proxy am 23.11.2026 entfernt/archiviert)*. |
| **03 – Python Coding** | [`Doku/03_Python_Coding/`](./Doku/03_Python_Coding/README.md) | [`labs/03_python/`](./labs/03_python/sensor_demo.py) & [`notebook-agent-environments/`](./notebook-agent-environments/README.md) | Moderne Umgebungen mit `uv` & `.venv`, Jupyter Notebooks (Python 3.14), `google-genai` SDK & Interactions API, Pylance Type Hints & `pytest`. |
| **04 – JS & TS (Web)** | [`Doku/04_JS_TS_Web/`](./Doku/04_JS_TS_Web/README.md) | [`labs/04_js_ts_web/rechner.html`](./labs/04_js_ts_web/rechner.html) | HTML5, CSS3, Browser-DOM, modernes JavaScript (ES6+, `async/await`), statisch typisiertes TypeScript (`tsconfig.json`), Node.js & `@google/genai`. |
| **05 – Agents** | [`Doku/05_Agents/`](./Doku/05_Agents/README.md) | [`AGENTS.md`](./AGENTS.md), [`.github/instructions/`](./.github/instructions/gemini-api.instructions.md) & [`.agents/skills/`](./.agents/skills/) | Verbindliche Stilfibel & Didaktik-Ruler (`<details>`-Regel), Agenten erstellen (`*.agent.md`, `*.instructions.md`), mit Skills & MCP (`geminiDocs`) ausrüsten, primen/trainieren & orchestrieren. |
| **06 – AC `.kn5` Modding** | [`Doku/06_AC_KN5_Modding/`](./Doku/06_AC_KN5_Modding/README.md) | [`labs/06_ac_kn5_modding/`](./labs/06_ac_kn5_modding/README.md) | Binäres `.kn5`-Format (`sc6969`, Texturen, Shader-Slots, `collider.kn5`), Multi-`.kn5`-Layouts (`models_<layout>.ini`), non-destruktives Track-Mipmapping (`vr_mips_opt.zip`, `ksMultilayer`), CM/CSP-Integration & `@dark` Sandbox-Gate. |
| **07 – VR Engineering** | [`Doku/07_VR_Engineering/`](./Doku/07_VR_Engineering/README.md) | [`labs/07_vr_engineering/`](./labs/07_vr_engineering/README.md) | VR-Signalweg (`90 Hz` / `11,11 ms`), SteamVR `vrcompositor.txt`-Diagnose (`AcquireSync`), AC/CSP-VR-Invarianten (`Single Pass Stereo`, `pureVR`) & `@dark -> @rig` Testworkflow. |
| **08 – Heimnetzwerk & VPN** | [`Doku/08_Heimnetzwerk_VPN/`](./Doku/08_Heimnetzwerk_VPN/README.md) | [`01_heimnetzwerk-netbird-vpn-und-remote.md`](./Doku/08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md) | Heimnetz-Topologie (`192.168.178.0/24`), NetBird Cloud & `StrikerPi` Routing-Peer (`100.95.181.226`), Port-Matrix, Firewall/Safety-Härtung & Antigravity Remote Control. |

---

## 2. Schnellzugriff auf die wichtigsten Einstiegspunkte

* **[Zentrales Handbuch & Inhaltsverzeichnis (`Doku/README.md`)](./Doku/README.md)** – Komplette Übersicht aller Lernskripte und Lab-Module.
* **[Projektregeln für KI-Agenten (`AGENTS.md`)](./AGENTS.md)** – Gemeinsames Grundgesetz für GitHub Copilot & Google Antigravity.
* **[Gemini API Guidelines (`.github/instructions/gemini-api.instructions.md`)](./.github/instructions/gemini-api.instructions.md)** – Automatische Regeln für Python-, JS/TS- und Notebook-Dateien (`google-genai`, `@google/genai`, `client.interactions.create`, `geminiDocs` MCP).
* **[Didaktik-Ruler & Stilfibel (`Doku/05_Agents/01_agent-stilfibel-und-didaktik-ruler.md`)](./Doku/05_Agents/01_agent-stilfibel-und-didaktik-ruler.md)** – Vorgabe für ausklappbare `<details>`-Strukturen und Chips.

---

## 3. Verwendung des Multi-Root-Workspaces

1. **Sim-Werkstatt öffnen:** `C:\Users\strik\git-labor\git-labor.code-workspace` starten; VS Code zeigt den Titel **Sim Werkstatt | General Cyborg**.
2. **Git Source Control (`Strg + Shift + G`):** Alle eingebundenen Repositories werden getrennt angezeigt und können unabhängig voneinander über den 4-Stufen-Workflow (*Working Directory $\rightarrow$ Stage $\rightarrow$ Commit $\rightarrow$ Sync/Push*) verwaltet werden.

<!-- DOKU-MINIMAP-START -->
<style>
.doku-arch-flow { font-family: var(--vscode-editor-font-family, Consolas, monospace); background: rgba(20, 24, 33, 0.92); border: 1px solid rgba(100, 140, 220, 0.35); border-radius: 10px; padding: 14px 16px; margin: 10px 0; color: #e2e8f0; }
.doku-arch-root { text-align: center; font-weight: 700; font-size: 1.04em; padding: 8px 12px; margin-bottom: 12px; background: linear-gradient(135deg, rgba(37, 99, 235, 0.28), rgba(15, 23, 42, 0.9)); border: 1px solid rgba(96, 165, 250, 0.5); border-radius: 8px; }
.doku-arch-root a { color: #93c5fd !important; text-decoration: none !important; }
.doku-arch-root a:hover { text-decoration: underline !important; }
.doku-arch-grid { display: grid; grid-template-columns: repeat(auto-fit, minmax(275px, 1fr)); gap: 10px; }
.doku-arch-card { background: rgba(30, 41, 59, 0.78); border: 1px solid rgba(148, 163, 184, 0.28); border-left: 4px solid #3b82f6; border-radius: 8px; padding: 9px 11px; transition: transform 0.12s ease, border-color 0.12s ease; }
.doku-arch-card:hover { border-color: #60a5fa; transform: translateY(-1px); }
.doku-arch-card.r1 { border-left-color: #22c55e; }
.doku-arch-card.r2 { border-left-color: #3b82f6; }
.doku-arch-card.r3 { border-left-color: #eab308; }
.doku-arch-card.r4 { border-left-color: #ec4899; }
.doku-arch-card.r5 { border-left-color: #a855f7; }
.doku-arch-card.r6 { border-left-color: #f97316; }
.doku-arch-card.r7 { border-left-color: #06b6d4; }
.doku-arch-card.r8 { border-left-color: #14b8a6; }
.doku-arch-card-title { font-weight: 700; font-size: 0.95em; margin-bottom: 6px; padding-bottom: 4px; border-bottom: 1px dashed rgba(148, 163, 184, 0.25); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #60a5fa !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.85em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 5px; border-radius: 4px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.18); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.75em; padding: 0 5px; margin-left: 4px; border-radius: 4px; background: rgba(59, 130, 246, 0.22); color: #93c5fd !important; border: 1px solid rgba(96, 165, 250, 0.35); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 250px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.94); border: 1px solid rgba(96, 165, 250, 0.65); border-radius: 10px; box-shadow: 0 8px 26px rgba(0, 0, 0, 0.65); backdrop-filter: blur(8px); transition: width 0.18s ease, max-height 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #60a5fa; }
details.doku-minimap[open] { width: min(860px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 12px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.9)); border-bottom: 1px solid rgba(148, 163, 184, 0.25); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 4px; padding: 5px 10px 7px 10px; font-size: 0.72em; color: #94a3b8; justify-content: space-between; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { background: rgba(30, 41, 59, 0.9); padding: 2px 6px; border-radius: 4px; border: 1px solid rgba(148, 163, 184, 0.25); }
details.doku-minimap .minimap-body { padding: 8px 12px 4px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (8 Rubriken &amp; Labs)</span><span title="Klicken zum Vergrößern / Einklappen">⛶</span></summary>
<div class="minimap-preview-strip"><span>01 Linux</span><span>02 VSCode</span><span>03 Python</span><span>04 JS/TS</span><span>05 Agents</span><span>06 KN5</span><span>07 VR</span><span>08 VPN</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root">🏛️ <a href="Doku/README.md">VanstrikeCyborg — git-labor Lern- &amp; Test-Architektur (Doku-Index)</a>  |  <a href="README.md">Repo-README</a>  |  <a href="AGENTS.md">AGENTS.md</a>  |  <a href="notebook-agent-environments/README.md">Notebooks</a></div>
<div class="doku-arch-grid">
<div class="doku-arch-card r1">
<div class="doku-arch-card-title">🐧 <a href="Doku/01_Linux_Bash/README.md">01_Linux_Bash (Linux, Shell &amp; Container)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/01_Linux_Bash/01_bash-grundlagen-und-skripting.md">01 • Bash CLI, Text-Tools, Streams &amp; Expansions</a> <a class="doku-arch-badge" href="labs/01_linux_bash/check-env.sh">check-env.sh</a></li>
<li>├─ <a href="Doku/01_Linux_Bash/02_linux-systemadministration-und-interna.md">02 • Inodes, LVM, Prozesse, Boot-Prozess &amp; systemd</a></li>
<li>├─ <a href="Doku/01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">03 • Arch Linux, Omarchy, Remote-SSH &amp; Nginx</a></li>
<li>├─ <a href="Doku/01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">04 • Advanced Bash: Arrays, getopts &amp; Backups</a></li>
<li>└─ <a href="Doku/01_Linux_Bash/05_docker-und-sbx-micro-vms.md">05 • Docker Grundlagen &amp; Sandbox Micro-VMs (sbx)</a></li>
</ul>
</div>
<div class="doku-arch-card r2">
<div class="doku-arch-card-title">🧩 <a href="Doku/02_VSCode_Env/README.md">02_VSCode_Env (IDE, Git, MCP &amp; Gemini)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">01 • VS Code Architektur, Sprachserver (LSP) &amp; Remote</a></li>
<li>├─ <a href="Doku/02_VSCode_Env/02_git-github-und-multi-root-workspaces.md">02 • Git, GitHub Workflow &amp; Multi-Root Workspaces</a> <a class="doku-arch-badge" href="git-labor.code-workspace">Workspace</a></li>
<li>├─ <a href="Doku/02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Localhost-Proxy &amp; Port-Diagnose (8317)</a></li>
<li>└─ <a href="Doku/02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">04 • Gemini Ökosystem, Google AI Studio &amp; API-Keys</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="Doku/03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a></li>
<li>├─ <a href="Doku/03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>└─ <a href="Doku/03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
</ul>
</div>
<div class="doku-arch-card r4">
<div class="doku-arch-card-title">🌐 <a href="Doku/04_JS_TS_Web/README.md">04_JS_TS_Web (HTML/CSS, JS/TS &amp; Web-SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">01 • HTML5, CSS3 &amp; DOM-Manipulation Grundlagen</a> <a class="doku-arch-badge" href="labs/04_js_ts_web/rechner.html">rechner.html</a></li>
<li>├─ <a href="Doku/04_JS_TS_Web/02_modernes-javascript-und-typescript.md">02 • Modernes JavaScript (ES6+) &amp; TypeScript</a></li>
<li>└─ <a href="Doku/04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md">03 • Google GenAI SDK (@google/genai) für Web-Apps</a></li>
</ul>
</div>
<div class="doku-arch-card r5">
<div class="doku-arch-card-title">🤖 <a href="Doku/05_Agents/README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="Doku/05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href=".github/instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="Doku/05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills (SKILL.md) &amp; MCP-Tools</a> <a class="doku-arch-badge" href=".agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>└─ <a href="Doku/05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">04 • Agenten trainieren, primen &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href=".github/agents/light.agent.md">@light</a> <a class="doku-arch-badge" href=".github/agents/rig.agent.md">@rig</a></li>
</ul>
</div>
<div class="doku-arch-card r6">
<div class="doku-arch-card-title">🏎️ <a href="Doku/06_AC_KN5_Modding/README.md">06_AC_KN5_Modding (.kn5 &amp; Toolchain)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md">01 • `.kn5`-Binärformat, ext_config &amp; Sandbox-Gate</a> <a class="doku-arch-badge" href="labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></li>
<li>├─ <a href="Doku/06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md">02 • Track-Mipmapping, VR &amp; cm_track_architect</a></li>
<li>└─ <a href="Doku/06_AC_KN5_Modding/03_kn5-konzept-track-slots-und-cm-integration.md">03 • `.kn5`-Konzept, Multi-Slots &amp; CM-Integration</a> <a class="doku-arch-badge" href="labs/06_ac_kn5_modding/README.md">Lab 06</a></li>
</ul>
</div>
<div class="doku-arch-card r7">
<div class="doku-arch-card-title">🥽 <a href="Doku/07_VR_Engineering/README.md">07_VR_Engineering (90 Hz VR &amp; @rig)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="Doku/07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md">01 • VR-Architektur, Frametimes &amp; Compositor-Diagnose</a> <a class="doku-arch-badge" href="labs/07_vr_engineering/analyze_vr_compositor.py">analyze_vr_compositor.py</a></li>
<li>└─ <a href="labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="Doku/08_Heimnetzwerk_VPN/README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="Doku/08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="Doku/08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
