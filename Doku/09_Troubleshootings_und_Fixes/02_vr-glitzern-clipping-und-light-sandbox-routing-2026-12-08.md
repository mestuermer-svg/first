> **Thema:** Troubleshooting &amp; Fix — VR-Glitzern, 15-cm-Früh-Clipping (`AI test setup`) &amp; `@light` `LIVE_RACE_LOCK` Sandbox-Fehlrouting (`08.12.2026`)
> **Autor:** Michael Stürmer
> **Datum:** 08.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (09 Troubleshootings &amp; Fixes)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 09 Troubleshootings &amp; Fixes](./README.md) · **Systemstand:** [📋 08.12.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md)

**Module in `09_Troubleshootings_und_Fixes/`:**
- [01 • SimRacer BSOD `0x7E`, `FrameViewKM_x64.sys` &amp; 10s-`FvKMDSvc`-Ladeschleife](./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md)
- 👉 **[02 • VR-Glitzern, 15-cm-Clipping &amp; `@light` Sandbox-Fehlrouting (`08.12.2026`)](./02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md)** *(aktuell)*
- [03 • `@sarah` stumm im VR-Funk (`gemini-4-argon` `404`/`502`) &amp; `3.8 Flash` / `4 Carbon` Switch (`08.12.2026`)](./03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md) · [🌐 08 Heimnetzwerk &amp; VPN](../08_Heimnetzwerk_VPN/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Erkennen, warum negierte oder boilerplate-behaftete Prompts (`"nicht in der Sandbox"`, `; bei Code-Grenzfaellen an @dark uebergeben.`) unter VR-Laufzeit im `LIVE_RACE_LOCK` landeten statt am Host `SimRacer` zu arbeiten.
* Die Parameterkombination gegen VR-Texturglitzern (`dx11.ini` `MIP_LOD_BIAS=0`, `CMAA` ohne `CMAA_EXTRA_SHARP`/`FFXCAS_PASS`, `FSR OLD_IMPLEMENTATION=1 / SHARPEN=0.15`, `GLARE=2`) und `15 cm`-Fahrzeug-Clipping (`VR_CLIP_PLANES/NEAR_PLANE=0.06`) im `AI test setup` + Live-Config gezielt anwenden und verifizieren.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Symptom A: Host-Aufträge von `@sarah` an `@light` scheitern mit `LIVE_RACE_LOCK`</summary>

* **Beobachtung (`08.12.2026`, `02:30:18` &amp; `02:31:18` CET):**
  * `SimRacer: C:\ac-sandbox\shared\agents\light\outbox\result_voice_20261208_013012_44a3.json`: Enthielt `; bei Code-Grenzfaellen an @dark uebergeben.` &rarr; Substring `@dark` löste Sandbox-Delegation aus &rarr; blockiert durch aktives `acs.exe`/`vrserver.exe` (`error_code: "LIVE_RACE_LOCK"`).
  * `SimRacer: C:\ac-sandbox\shared\agents\light\outbox\result_voice_20261208_013114_460f.json`: Enthielt `"nicht in der Sandbox, sondern am Simracer im Content Manager anpassen soll"` &rarr; `-notmatch "sandbox"` sperrte Host-Zweige, Fallback landete in `sandbox_dark_tasks`.
* **Root Cause:** Reine Positiv-/Negativ-Regex-Prüfung ohne Boilerplate-Filterung und Negationserkennung in [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) sowie fehlende globale Host-Prioritätsregel (`SimRacer` zuerst).
* **Fix &amp; Prävention:**
  1. [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1): `Get-LightEffectiveIntentPrompt` (Boilerplate entfernen), `Test-LightPromptTargetsDarkSandbox` (echtes `@dark`/Container-Ziel vs. negiertes `"nicht in der Sandbox"`/`"am Simracer"`), `Get-LightTaskCategory` Default auf `"session_presets"` (Host).
  2. Globale Regeln [`simracer-host-default.md`](../../../.gemini/config/rules/simracer-host-default.md) &amp; [`simracer-host-default.instructions.md`](../../../.copilot/instructions/simracer-host-default.instructions.md) sowie Updates in `@light`/`@rig`-Profilen (`@rick` bewusst unberührt).

</details>

<details>
<summary>2. Symptom B: `AI test setup` glitzert in VR &amp; Fahrzeug verschwindet `15 cm` vor dem Headset</summary>

* **Beobachtung auf `SimRacer` (`192.168.178.68`):**
  1. **Nah-Clipping (`15 cm` vor der Brille):** In `[GRAPHICS_ADJUSTMENTS:VR_CLIP_PLANES]` stand `NEAR_PLANE=0.22` (`22 cm` Mindestabstand vor der Kamera). Näherte sich das VIVE Focus Vision Headset im Cockpit/nahe der Karosserie an, wurden Mesh-Dreiecke vorab abgeschnitten.
  2. **Glitzern / Flimmern:** Aktive Kombination aus `dx11.ini MIP_LOD_BIAS=-1.0`, `SKYBOX_REFLECTION_GAIN=1.15`, `[GRAPHICS_ADJUSTMENTS:ANTIALIASING] MODE=YEBIS` + `CMAA_EXTRA_SHARP=1` + `FFXCAS_PASS=1`, `video.ini AASAMPLES=2` &amp; `GLARE=3` überschärfte feine Kanten und Reflexionen.
  3. **`[VideoGuard]`-Drift-Risiko in `AI test setup.cmpreset`:** Preset enthielt `FULLSCREEN=1`, `VSYNC=1`, `TRIPLE_BUFFER/ENABLED=1`, `DOF=3`, wodurch beim Laden via CM erneut gegen `Invoke-VrVideoIniGuard` gedriftet worden wäre.

* **Angewandter Fix (Backups `*.bak_20261208_vrfix2` auf `SimRacer`):**
  * **CM CSP Preset + Live `graphics_adjustments.ini`:** `VR_CLIP_PLANES/NEAR_PLANE=0.06` (`FAR_PLANE=4500`), `ANTIALIASING/MODE=CMAA`, `CMAA_EXTRA_SHARP=0`, `FFXCAS_PASS=0`, `FSR/OLD_IMPLEMENTATION=1`, `QUALITY=0.883`, `SHARPEN=0.15`, `TWEAKS/TILT_MIP_BIAS=-0.75`.
  * **CM Video Preset + Live `video.ini` &amp; `dx11.ini`:** `MIP_LOD_BIAS=0`, `SKYBOX_REFLECTION_GAIN=1.0`, `AASAMPLES=4`, `GLARE=2`, `DOF=0`, `FULLSCREEN=0`, `VSYNC=0`, `TRIPLE_BUFFER/ENABLED=0`.
  * **Unberührt gelassen:** `VR_HUD/BASE_OFFSET=-200, 0, 0` (Preset-Standard) und physisches Passthrough-/Tracker-Alignment außerhalb von CM (`src/vr_rig.lua`).

</details>

<details>
<summary>3. Erste Anlaufstelle vor jedem Debugging: Doku &amp; Wissensdatenbank abfragen</summary>

Vor Änderungen oder Vermutungen prüfen Agenten zwingend zuerst die Wissensdatenbank (`docs_knowledge`) oder die Markdown-Dokus:

* **Python-CLI (`VanstrikeCyborg` / `SimRacer`):**
  `C:\ac-sandbox\shared\scripts\doc_knowledge_interface.py --action search --query "<Symptom / Ini-Key / Agent>"`
* **PowerShell-Wrapper:** `C:\ac-sandbox\shared\scripts\Search-AgentDocs.ps1 -Action search -Query "<Thema>"`
* **StrikerPi Pitwall REST API:** `http://192.168.178.86:8080/api/docs/search?q=<Thema>`
* **Volltext-Dokus:** `git-labor\Doku\README.md` (`05_Agents/`, `07_VR_Engineering/`, `09_Troubleshootings_und_Fixes/`) &amp; `assetto-corsa-content\docs\README.md`.

</details>

</details>

<details>
<summary><b>Übungsaufgaben &amp; Verifikationsschritte</b></summary>

1. **Routing-Test für negierte Sandbox-Formulierungen auf `SimRacer`:**
   Prüfen, dass `"nicht in der Sandbox, sondern am Simracer im Content Manager anpassen"` `TargetsDark=False` und `Category=session_presets` ergibt, während `"In ac-win11-sandbox @dark Character testen"` `TargetsDark=True` liefert.
2. **CM/CSP-Validierung auf `SimRacer`:**
   ```powershell
   ssh simracer "C:\Users\Mike\AppData\Local\Programs\Python\Python312\python.exe C:\ac-sandbox\shared\scripts\cm_csp_manager.py --action validate"
   ```
   Erwartet: VR-/Video-/Pure-`2.38`-Checks `PASS` (`rig_20261208.log` zeigt nach dem Preset-Update keinen weiteren `[VideoGuard] Drift`).

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Tageschronik 08.12.2026:** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md)
* **VR-Settings-Kompendium (Nachtrag 08.12.):** [03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)
* **Wissensdatenbank-Skripte:** [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py) · [`build_docs_knowledge_index.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`LIVE_RACE_LOCK Fix` · `nicht in der Sandbox = Host` · `NEAR_PLANE=0.06` · `MIP_LOD_BIAS=0` · `CMAA` · `FFXCAS_PASS=0` · `FSR OLD_IMPLEMENTATION=1` · `VideoGuard Clean` · `docs_knowledge First-Stop`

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
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12. (Host-Default, VR &amp; KB-Pfad)</a></li>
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
