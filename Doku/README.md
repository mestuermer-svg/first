> **Thema:** Zentrales Handbuch & Inhaltsverzeichnis der Wissensdatenbank (`Doku/`) im Test- und Lern-Workspace `git-labor`
> **Autor:** Michael Stürmer
> **Datum:** 08.12.2026

# Wissensdatenbank & Lern-Handbuch (`git-labor/Doku`)

Willkommen in der übergeordneten Gesamtdokumentation des **`git-labor` Test- und Lern-Workspaces**. Sie dient als allumfassende Hauptdokumentation über **9 klar getrennte Fachrubriken** inklusive praxisnaher Modding-, VR-, Heimnetz-/VPN- &amp; Troubleshooting-Dokumentation und integriert bereichsspezifisch ausgegliederte Workspace-Dokumentationen (wie das SimRacing- & Sandbox-Teilband in [`assetto-corsa-content/docs/`](../../assetto-corsa-content/docs/README.md)) als nahtlos verknüpfte Teilbände. Alle Module folgen den Vorgaben aus `agent_ruler.md` und `Agent-guidline.md` (beim Öffnen mit ausgeklappter **Doku-Navigation** und **Kernkonzepten**, eingeklappten und um **2 Tabulatorsprünge** eingerückten Subklappbereichen sowie zentraler farbiger Gestaltung über [`.vscode/doku-minimap.css`](../.vscode/doku-minimap.css)).

<details>
<summary><b>Architektur der 9 Lern- &amp; Test-Rubriken</b></summary>

<div class="doku-arch-flow">
<div class="doku-arch-root-wrap">
<div class="doku-arch-root">
<div class="doku-arch-root-title">git-labor Wissensdatenbank (Doku/) &amp; Praxis-Übungslabor (labs/)</div>
<div class="doku-arch-root-links">
<a href="./README.md" title="Zentrales Handbuch (Doku/README.md)">📚 Doku-Zentrale</a>
<a href="./pitwall-logs/index.html" title="Live-Schnittstelle zu Pitwall Agenten-Logs & Auswertungen">📜 Pitwall-Logs UI</a>
<a href="http://192.168.178.86/docs/" title="Live via StrikerPi Caddy :80/docs/">🌐 /docs/ Live</a>
<a href="./05_Agents/09_pitwall-agenten-logs-und-auswertungen.md" title="Synchronisierte Pitwall-Logs & Auswertungen (max. 30/Agent)">📊 Log-Auswertungen</a>
<a href="../README.md" title="Haupt-README des Repositories">🏠 Workspace-Root</a>
<a href="../../assetto-corsa-content/docs/README.md" title="Ausgegliederter SimRacing-Teilband (assetto-corsa-content/docs)">🏎️ Teilband AC-Workspace (docs/)</a>
<a href="../labs/01_linux_bash/check-env.sh" title="Bash Lab: check-env.sh">🐧 Lab 01 (.sh)</a>
<a href="../labs/03_python/sensor_demo.py" title="Python Lab: sensor_demo.py">🐍 Lab 03 (.py)</a>
<a href="../labs/04_js_ts_web/rechner.html" title="Web Lab: rechner.html">🌐 Lab 04 (.html)</a>
</div>
</div>
<div class="doku-arch-stem"></div>
</div>
<div class="doku-arch-bus"></div>
<div class="doku-arch-grid">
<div class="doku-arch-card r1">
<a class="doku-arch-card-head" href="./01_Linux_Bash/README.md" title="Rubrik 01_Linux_Bash öffnen"><span>01_Linux_Bash</span><span class="doku-arch-badge">Linux, Bash & Container</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./01_Linux_Bash/01_bash-grundlagen-und-skripting.md" style="color:inherit;text-decoration:none;flex:1;" title="01_Linux_Bash/01_bash-grundlagen-und-skripting.md">• 01 • Bash CLI, Streams & Expansions</a><a class="doku-arch-badge" href="../labs/01_linux_bash/check-env.sh" title="Direktlink: 01_linux_bash/check-env.sh">Lab .sh</a></div>
<div class="doku-arch-row"><a href="./01_Linux_Bash/02_linux-systemadministration-und-interna.md" style="color:inherit;text-decoration:none;flex:1;" title="01_Linux_Bash/02_linux-systemadministration-und-interna.md">• 02 • Inodes, LVM, Boot, systemd & Net</a><a class="doku-arch-badge" href="./01_Linux_Bash/02_linux-systemadministration-und-interna.md" title="Direktlink: 01_Linux_Bash/02_linux-systemadministration-und-interna.md">LVM/sys</a></div>
<div class="doku-arch-row"><a href="./01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md" style="color:inherit;text-decoration:none;flex:1;" title="01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">• 03 • Arch, Omarchy, SSH & Nginx</a><a class="doku-arch-badge" href="./01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md" title="Direktlink: 01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">Nginx</a></div>
<div class="doku-arch-row"><a href="./01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md" style="color:inherit;text-decoration:none;flex:1;" title="01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">• 04 • Advanced Bash: Arrays & Backups</a><a class="doku-arch-badge" href="./01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md" title="Direktlink: 01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">getopts</a></div>
<div class="doku-arch-row"><a href="./01_Linux_Bash/05_docker-und-sbx-micro-vms.md" style="color:inherit;text-decoration:none;flex:1;" title="01_Linux_Bash/05_docker-und-sbx-micro-vms.md">• 05 • Docker & sbx Micro-VMs</a><a class="doku-arch-badge" href="./01_Linux_Bash/05_docker-und-sbx-micro-vms.md" title="Direktlink: 01_Linux_Bash/05_docker-und-sbx-micro-vms.md">sbx</a></div>
</div>
</div>
<div class="doku-arch-card r2">
<a class="doku-arch-card-head" href="./02_VSCode_Env/README.md" title="Rubrik 02_VSCode_Env öffnen"><span>02_VSCode_Env</span><span class="doku-arch-badge">VS Code, Git, MCP & Gemini</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md" style="color:inherit;text-decoration:none;flex:1;" title="02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">• VS Code Multi-Prozess & LSP</a><a class="doku-arch-badge" href="./02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md" title="Direktlink: 02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">LSP</a></div>
<div class="doku-arch-row"><a href="./02_VSCode_Env/02_git-github-und-multi-root-workspaces.md" style="color:inherit;text-decoration:none;flex:1;" title="02_VSCode_Env/02_git-github-und-multi-root-workspaces.md">• Git 4-Stufen-Workflow & Multi-Root</a><a class="doku-arch-badge" href="../git-labor.code-workspace" title="Direktlink: git-labor.code-workspace">Workspace</a></div>
<div class="doku-arch-row"><a href="./02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md" style="color:inherit;text-decoration:none;flex:1;" title="02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">• MCP-Server, Ollama (:11434) &amp; Ports (Archiv: Proxy)</a><a class="doku-arch-badge" href="../.vscode/mcp.json" title="Direktlink: .vscode/mcp.json">mcp.json</a></div>
<div class="doku-arch-row"><a href="./02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md" style="color:inherit;text-decoration:none;flex:1;" title="02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">• Gemini Ökosystem, API-Keys & Hardware</a><a class="doku-arch-badge" href="./02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md" title="Direktlink: 02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">AI Studio</a></div>
<div class="doku-arch-row"><a href="./02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md" style="color:inherit;text-decoration:none;flex:1;" title="02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">• 5-Knoten-Verbund, 7-Rollen-Registry &amp; Parity</a><a class="doku-arch-badge" href="./02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md" title="Direktlink: 02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">Verbund</a></div>
</div>
</div>
<div class="doku-arch-card r3">
<a class="doku-arch-card-head" href="./03_Python_Coding/README.md" title="Rubrik 03_Python_Coding öffnen"><span>03_Python_Coding</span><span class="doku-arch-badge">Python, uv, Notebooks & SDK</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md" style="color:inherit;text-decoration:none;flex:1;" title="03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">• Moderne Umgebungen (uv & .venv)</a><a class="doku-arch-badge" href="./03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md" title="Direktlink: 03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">uv/.venv</a></div>
<div class="doku-arch-row"><a href="./03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md" style="color:inherit;text-decoration:none;flex:1;" title="03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">• Jupyter Notebooks (Python 3.14)</a><a class="doku-arch-badge" href="../notebook-agent-environments/agent_demo.ipynb" title="Direktlink: notebook-agent-environments/agent_demo.ipynb">.ipynb</a></div>
<div class="doku-arch-row"><a href="./03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md" style="color:inherit;text-decoration:none;flex:1;" title="03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">• Google GenAI SDK (google-genai)</a><a class="doku-arch-badge" href="./03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md" title="Direktlink: 03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">GenAI</a></div>
<div class="doku-arch-row"><a href="./03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md" style="color:inherit;text-decoration:none;flex:1;" title="03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">• Type Hints (Pylance) & pytest</a><a class="doku-arch-badge" href="../labs/03_python/sensor_demo.py" title="Direktlink: 03_python/sensor_demo.py">Lab .py</a></div>
</div>
</div>
<div class="doku-arch-card r4">
<a class="doku-arch-card-head" href="./04_JS_TS_Web/README.md" title="Rubrik 04_JS_TS_Web öffnen"><span>04_JS_TS_Web</span><span class="doku-arch-badge">HTML5, CSS3, DOM & TypeScript</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./04_JS_TS_Web/01_html-css-und-dom-grundlagen.md" style="color:inherit;text-decoration:none;flex:1;" title="04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">• HTML5, CSS3 & Browser-DOM</a><a class="doku-arch-badge" href="./04_JS_TS_Web/01_html-css-und-dom-grundlagen.md" title="Direktlink: 04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">DOM</a></div>
<div class="doku-arch-row"><a href="./04_JS_TS_Web/01_html-css-und-dom-grundlagen.md" style="color:inherit;text-decoration:none;flex:1;" title="04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">• Praxis-App rechner.html</a><a class="doku-arch-badge" href="../labs/04_js_ts_web/rechner.html" title="Direktlink: 04_js_ts_web/rechner.html">App .html</a></div>
<div class="doku-arch-row"><a href="./04_JS_TS_Web/02_modernes-javascript-und-typescript.md" style="color:inherit;text-decoration:none;flex:1;" title="04_JS_TS_Web/02_modernes-javascript-und-typescript.md">• Modernes JS (ES6+) & TypeScript</a><a class="doku-arch-badge" href="./04_JS_TS_Web/02_modernes-javascript-und-typescript.md" title="Direktlink: 04_JS_TS_Web/02_modernes-javascript-und-typescript.md">ES6+/TS</a></div>
<div class="doku-arch-row"><a href="./04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md" style="color:inherit;text-decoration:none;flex:1;" title="04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md">• Node.js & @google/genai SDK</a><a class="doku-arch-badge" href="./04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md" title="Direktlink: 04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md">TS SDK</a></div>
</div>
</div>
<div class="doku-arch-card r5">
<a class="doku-arch-card-head" href="./05_Agents/README.md" title="Rubrik 05_Agents öffnen"><span>05_Agents</span><span class="doku-arch-badge">KI-Agenten, Skills & MCP</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./05_Agents/01_agent-stilfibel-und-didaktik-ruler.md" style="color:inherit;text-decoration:none;flex:1;" title="05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">• Stilfibel & Didaktik-Ruler</a><a class="doku-arch-badge" href="./05_Agents/01_agent-stilfibel-und-didaktik-ruler.md" title="Direktlink: 05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">Ruler</a></div>
<div class="doku-arch-row"><a href="./05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md" style="color:inherit;text-decoration:none;flex:1;" title="05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md">• Erstellen: Instructions & *.agent.md</a><a class="doku-arch-badge" href="../AGENTS.md" title="Direktlink: AGENTS.md">AGENTS.md</a></div>
<div class="doku-arch-row"><a href="./05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md" style="color:inherit;text-decoration:none;flex:1;" title="05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md">• Ausrüsten: Skills, geminiDocs MCP, llms.txt</a><a class="doku-arch-badge" href="../.agents/skills/live-transfer-status-monitor/SKILL.md" title="Direktlink: .agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></div>
<div class="doku-arch-row"><a href="./05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md" style="color:inherit;text-decoration:none;flex:1;" title="05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">• Trainieren: Priming, Memory & General Agent</a><a class="doku-arch-badge" href="./05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md" title="Direktlink: 05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">Orchestrator</a></div>
<div class="doku-arch-row"><a href="./05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md" style="color:inherit;text-decoration:none;flex:1;" title="05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">• Verbund-Kommunikation &amp; Test-Suite T1–T7</a><a class="doku-arch-badge" href="./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md" title="Letztstand 08.12.2026">08.12.</a></div>
</div>
</div>
<div class="doku-arch-card r6">
<a class="doku-arch-card-head" href="./06_AC_KN5_Modding/README.md" title="Rubrik 06_AC_KN5_Modding öffnen"><span>06_AC_KN5_Modding</span><span class="doku-arch-badge">KN5, Blender & ksEditor</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md" style="color:inherit;text-decoration:none;flex:1;" title="06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md">• 01 • KN5-Format, ext_config &amp; Toolchain</a><a class="doku-arch-badge" href="../labs/06_ac_kn5_modding/inspect_kn5.py" title="Direktlink: labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></div>
<div class="doku-arch-row"><a href="./06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md" style="color:inherit;text-decoration:none;flex:1;" title="06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md">• 02 • Track-Mipmapping &amp; cm_track_architect</a><a class="doku-arch-badge" href="../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py" title="track_mip_architect.py">Mips</a></div>
<div class="doku-arch-row"><a href="./06_AC_KN5_Modding/03_kn5-konzept-track-slots-und-cm-integration.md" style="color:inherit;text-decoration:none;flex:1;" title="06_AC_KN5_Modding/03_kn5-konzept-track-slots-und-cm-integration.md">• 03 • KN5-Konzept, Multi-Slots &amp; CM-Integration</a><a class="doku-arch-badge" href="../labs/06_ac_kn5_modding/README.md" title="Direktlink: labs/06_ac_kn5_modding/README.md">Lab 06</a></div>
<div class="doku-arch-row"><a href="./06_AC_KN5_Modding/04_content-manager-und-csp-vollstaendige-einschulung.md" style="color:inherit;text-decoration:none;flex:1;" title="06_AC_KN5_Modding/04_content-manager-und-csp-vollstaendige-einschulung.md">• 04 • CM &amp; CSP Einschulung (@light Operator)</a><a class="doku-arch-badge" href="../../assetto-corsa-content/ac-sandbox/shared/scripts/cm_csp_manager.py" title="cm_csp_manager.py">CM/CSP</a></div>
</div>
</div>
<div class="doku-arch-card r7">
<a class="doku-arch-card-head" href="./07_VR_Engineering/README.md" title="Rubrik 07_VR_Engineering öffnen"><span>07_VR_Engineering</span><span class="doku-arch-badge">90 Hz VR, SteamVR &amp; @rig</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md" style="color:inherit;text-decoration:none;flex:1;" title="07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md">• VR-Architektur, Frametimes &amp; Invarianten</a><a class="doku-arch-badge" href="../labs/07_vr_engineering/analyze_vr_compositor.py" title="Direktlink: labs/07_vr_engineering/analyze_vr_compositor.py">analyze_vr_compositor.py</a></div>
</div>
</div>
<div class="doku-arch-card r8">
<a class="doku-arch-card-head" href="./08_Heimnetzwerk_VPN/README.md" title="Rubrik 08_Heimnetzwerk_VPN öffnen"><span>08_Heimnetzwerk_VPN</span><span class="doku-arch-badge">NetBird, StrikerPi &amp; Remote</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md" style="color:inherit;text-decoration:none;flex:1;" title="08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">• Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a><a class="doku-arch-badge" href="./08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md" title="Direktlink: 08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></div>
</div>
</div>
<div class="doku-arch-card r9">
<a class="doku-arch-card-head" href="./09_Troubleshootings_und_Fixes/README.md" title="Rubrik 09_Troubleshootings_und_Fixes öffnen"><span>09_Troubleshootings_und_Fixes</span><span class="doku-arch-badge">Incidents &amp; Runbooks</span></a>
<div class="doku-arch-rows">
<div class="doku-arch-row"><a href="./09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md" style="color:inherit;text-decoration:none;flex:1;" title="09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">• 01 • SimRacer BSOD 0x7E (FrameViewKM_x64.sys &amp; 10s-Loop)</a><a class="doku-arch-badge" href="./09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md" title="Direktlink: 09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">Fix</a></div>
<div class="doku-arch-row"><a href="./09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md" style="color:inherit;text-decoration:none;flex:1;" title="09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">• 02 • VR-Glitzern, Clipping &amp; @light Sandbox-Routing</a><a class="doku-arch-badge" href="./09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md" title="Direktlink: 09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">Fix 08.12.</a></div>
<div class="doku-arch-row"><a href="./09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md" style="color:inherit;text-decoration:none;flex:1;" title="09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">• 03 • @sarah Stille (Argon 404) &amp; Flash/Carbon Switch</a><a class="doku-arch-badge" href="./09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md" title="Direktlink: 09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">Fix 08.12.</a></div>
</div>
</div>
</div>
</div>

</details>

<details>
<summary><b>1. Rubrik: Linux (Bash), Systemsteuerung & Container (<code>01_Linux_Bash/</code>)</b></summary>

* **[Übersicht der Rubrik 01](./01_Linux_Bash/README.md)**

* **[01_bash-grundlagen-und-skripting.md](./01_Linux_Bash/01_bash-grundlagen-und-skripting.md)**

  Terminal vs. Shell vs. Kernel, Navigation, Textfilter (`grep`, `awk`, `cut`, `sort`), Streams (0, 1, 2, `2>&1`, `&>`), Here-Docs, Pipes, `tee`, Environment (`$PATH`), Aliases, ANSI-Prompts (`PS1`) und Shell Expansions.

* **[02_linux-systemadministration-und-interna.md](./01_Linux_Bash/02_linux-systemadministration-und-interna.md)**

  Inodes, Hard-/Softlinks, `/etc/passwd` & `/etc/shadow`, Dateirechte & Spezial-Bits (SUID, SGID, Sticky-Bit `1777`), Prozesse, Signale, Job Control (`&`, `jobs`, `nohup`), Boot-Prozess (UEFI/GRUB/systemd Targets), LVM Online-Expansion, systemd-Timer, Netzwerkdiagnose (`ss`, `tcpdump`) & Firewalls (`firewalld`, SELinux).

* **[03_arch-linux-omarchy-und-remote-ssh.md](./01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md)**

  Rolling-Release-Wartung mit `pacman`, systemd-Dienste (`systemctl`, `journalctl`), Omarchy (Hyprland inkl. `idle_inhibit`), SSH-Keys (`ed25519`), `~/.ssh/config`, VS Code Remote-SSH, Nginx sowie **Caddy (`:80`) & gehärtete Node.js-API (`gitlabor-api.service` / [`strikerpi-services/`](../labs/01_linux_bash/strikerpi-services/))**.

* **[04_fortgeschrittenes-bash-skripting-und-automatisierung.md](./01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md)**

  Advanced Bash: Arithmetik (`$((...))` & `bc`), Kontrollstrukturen (`if [[ ... ]]`, Regex `=~`), Schleifen, Arrays (`declare -A`), Funktionen (`local`), `getopts`, API-Fetch mit `curl`/`jq`, Backup-Rotation (`tar.gz`), Verzeichnis-Monitor und Dialoge (`whiptail`).

* **[05_docker-und-sbx-micro-vms.md](./01_Linux_Bash/05_docker-und-sbx-micro-vms.md)**

  Klassisches Docker vs. Docker Sandboxes CLI (`sbx`), isolierte Linux-Micro-VMs ohne Docker Desktop, Secret-Proxy und Read-Only-Mounts (`:ro`).

</details>

<details>
<summary><b>2. Rubrik: VS Code Environment, Git, MCP & LLM (<code>02_VSCode_Env/</code>)</b></summary>

* **[Übersicht der Rubrik 02](./02_VSCode_Env/README.md)**

* **[01_vscode-architektur-lsp-und-remote.md](./02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md)**

  Projekt Monaco, Electron (`disable-hardware-acceleration`), Prozesstrennung (Renderer vs. Extension Host), Language Server Protocol (LSP), `VS Code 1.146` Agents Window (`applyToAllProfiles`, `ollama.ollama`) und Remote-SSH über `5` Knoten inkl. `docker.context: "simracer"`.

* **[02_git-github-und-multi-root-workspaces.md](./02_VSCode_Env/02_git-github-und-multi-root-workspaces.md)**

  Der 4-Stufen-Workflow in Git (`Strg+Shift+G`), `.git`-Interna, `.gitignore` gegen das 100-MB-Limit, **5-Ordner-Multi-Root-Workspace ([`git-labor.code-workspace`](../git-labor.code-workspace))** inkl. `5_StrikerPi-Hub` und bereinigter `10 + 10` Agenten-/Infra-Tasks.

* **[03_mcp-server-localhost-proxy-und-ports.md](./02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md)**

  MCP-Inventar (`User`/`Workspace` `1+1`, `.mcp.json` `17`, `.copilot` `19` mit **`128`-Tool-Budget `"tools": []`** & NTFS-`0600`-ACLs), **Ollama (`:11434`, `C:\OllamaModels`, `OLLAMA_KEEP_ALIVE="-1"`)**, `antigravity.serverPort: 0`, StrikerPi `telemetry_relay v2.0.0` (`:8080`, `52` Routen), VR Radio Bridge (`:8092`) & Proxy-Archiv (`8317`/`8318`).

* **[04_gemini-oekosystem-ai-studio-und-api-keys.md](./02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md)**

  Google AI Pro vs. Gemini API, `google-genai 3.2.0` (`Interactions` & `Decisions API`), Vertex AI (`gen-lang-client-0668043276`, `europe-west3`), StrikerPi LAN-Bridge `/api/llm/gemini`, **Google ToS Audit (`26.11.`, `✅ KONFORM`)**, `VanstrikeCyborg`-Hardware (`MS-15Q3`) & **Ollama `0.40.18` Fallback**.

* **[05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md](./02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)**

  **5-Knoten-Topologie (`30.11.2026`)**, verifizierte Hardware (`SimRacer` `12c/24t` & `90 Hz` VR, Host-4K-Replay `119,98 FPS`, `ac-win11-sandbox` WARP + `step0`–`step3`), kanonische **7-Rollen-Registry**, `FrozenAgentCore`, `50-ms`-Handshake & Test-Suite `T1`–`T6` (`PASS`).

</details>

<details>
<summary><b>3. Rubrik: Python Coding, Notebooks & GenAI (<code>03_Python_Coding/</code>)</b></summary>

* **[Übersicht der Rubrik 03](./03_Python_Coding/README.md)**

* **[01_python-setup-uv-venv-und-notebooks.md](./03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md)**

  Warum man niemals global `pip install` nutzt, Paketmanagement mit `uv` (`pyproject.toml`, `uv.lock`), `.venv`-Aktivierung und Jupyter Notebooks (`notebook-agent-environments/`).

* **[02_gemini-api-python-sdk-und-interactions.md](./03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md)**

  Das aktuelle `google-genai` SDK (statt `google-generativeai`), `client.interactions.create`, Structured Outputs mit Pydantic und Function Calling.

* **[03_python-automatisierung-datenanalyse-und-tests.md](./03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md)**

  Statische Typannotationen für Pylance, plattformunabhängige Pfade mit `pathlib.Path`, Unit-Tests mit `pytest` und BigFrames-Grundlagen.

* **[04_python-labor-skripte-architektur-und-datenfluss.md](./03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md)**

  Vollständige Code-Analyse aller Skripte in [`labs/03_python/`](../labs/03_python/README.md): `sensor_demo.py`, `sim_agent_bridge.py`, `hybrid_llm_router.py`, `agent_priming_forge.py` & `monitor_testdrive_cyborg.py`.

* **[05_sandbox-rollen-freeze-und-sqlite-versionierung.md](./03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md)** · [`sandbox_roles_freeze_db_lab.py`](../labs/03_python/sandbox_roles_freeze_db_lab.py)

  **Lernmodul Python Lab + Agenten:** `@dark` Sandbox Start-Examples (`9` Rollen), Freezed-Area-Interlocks (`FrozenAgentCore` / §4 / `{{TOKEN}}`), LIFO-Magazin-Swaps (`finally`) &amp; SQLite Schema **v5** (`character_versions` + `role_work_journal_fts` mit `difflib` &amp; `hmac`), inkl. direktem [Lab-Lernskript](../labs/03_python/LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md).

* **[NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md](./03_Python_Coding/NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md)**

  Flacher Gemini-NotebookLM-Bericht mit Szenen, Ablaufgrafiken und Original-Code-Karten für die Videoübersicht des Python-Labors.

</details>

<details>
<summary><b>4. Rubrik: JS & TS, HTML & CSS (<code>04_JS_TS_Web/</code>)</b></summary>

* **[Übersicht der Rubrik 04](./04_JS_TS_Web/README.md)**

* **[01_html-css-und-dom-grundlagen.md](./04_JS_TS_Web/01_html-css-und-dom-grundlagen.md)**

  Zusammenspiel von HTML5, CSS3 und Browser-DOM, Typumwandlung von Texteingaben (`Number()`) und das komplette Praxisprojekt `rechner.html`.

* **[02_modernes-javascript-und-typescript.md](./04_JS_TS_Web/02_modernes-javascript-und-typescript.md)**

  Browser vs. Node.js, ES6+ Syntax, `async/await` mit `fetch`, statische Typsicherheit in TypeScript (`interface`, Union Types), `tsconfig.json` sowie das **StrikerPi Live-Lab ([`ts-linux-lab/`](../labs/04_js_ts_web/ts-linux-lab/))** mit Deployment via [`Deploy-ToStrikerPi.ps1`](../labs/04_js_ts_web/Deploy-ToStrikerPi.ps1).

* **[03_gemini-sdk-typescript-und-web-apps.md](./04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md)**

  Das aktuelle `@google/genai` SDK in TypeScript/Node.js, JSON-Schemata (`Type.OBJECT`) und sichere Trennung von Frontend und Backend-API-Keys.

</details>

<details>
<summary><b>5. Rubrik: Agents – Erstellen, Ausrüsten, Trainieren & Orchestrieren (<code>05_Agents/</code>)</b></summary>

* **[Übersicht der Rubrik 05](./05_Agents/README.md)**

* **[01_agent-stilfibel-und-didaktik-ruler.md](./05_Agents/01_agent-stilfibel-und-didaktik-ruler.md)**

  Die verbindlichen Regeln aus `Agent-guidline.md` und `agent_ruler.md`: Schreibstil, offene Doku-Navigation &amp; `Kernkonzepte`, geschlossene &amp; `2` Tabulatorsprünge eingerückte Subklappen, farbige Gestaltung via [`.vscode/doku-minimap.css`](../.vscode/doku-minimap.css), 7-Stufen-Aufbau und Chips.

* **[02_agenten-erstellen-instructions-rules-und-prompts.md](./05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md)**

  Unterschied Prompt vs. Instruction vs. Rule vs. Custom Agent (`*.agent.md`), Speicherorte (`AGENTS.md`, `.github/instructions/`, `.github/agents/`) und `applyTo`.

* **[03_agenten-ausruesten-skills-und-mcp-tools.md](./05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md)**

  Agenten gegen veraltetes Wissen ausrüsten (`Agent_setup.md` & `SKILL.md`): `geminiDocs` MCP, `llms.txt`, offizielle Gemini-Skills (`skills.sh` / Context7) und eigene `SKILL.md`-Pakete.

* **[04_agenten-trainieren-primen-und-orchestrieren.md](./05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md)**

  Priming-Methodik, 3-Stufen-Memory (`/memories/`), Evaluierung (`analyze-prompt`) und die Architektur um den **General Agenten** auf `VanstrikeCyborg`.

* **[05_workspace-schnittstelle-simracer-und-agenten-terminals.md](./05_Agents/05_workspace-schnittstelle-simracer-und-agenten-terminals.md)**

  Task-Queue (`inbox/` $\rightarrow$ `outbox/`), Freigabe-Gate (`@rig`/`@light` ↔ `@general`) inkl. Policy `AUTO`/`MANUAL` & MQTT-Anbindung, SSH-Launcher (`Agent-Terminals.ps1` / `-ClientMode`), `@rick` auf StrikerPi (`simrig.git`), [`AGENT_KOMMUNIKATION_HISTORIE.md`](../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/AGENT_KOMMUNIKATION_HISTORIE.md) und Bridge-Skripte.

* **[05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md](./05_Agents/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)**

  5-Knoten-Topologie (Laptop, SimRacer, Sandbox, Archibald, StrikerPi), Multi-Root-Workspace, Port-Matrix, **7-Rollen-Verbund** (`@cyborg`, `@general-sim [LIVE auf StrikerPi]` + Legacy `@general`), Dual-GPU Ollama und Handshake mit Pre-Flight-Check.

* **[06_agentenverbund-kommunikation-und-testlaeufe.md](./05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md)**

  **Verbund-Referenz &amp; Test-Suite `T1`–`T7`** (5 Transportkanäle, `LEITSTAND_API_TOKEN`, 50/50 Dual-GPU `9B ↔ 4B`, 2-Stufen-Modular-Priming &amp; HMAC-Manifest v2).

* **[07_charakterbereiche-primen-erstellen-und-verteilen.md](./05_Agents/07_charakterbereiche-primen-erstellen-und-verteilen.md)**

  **Charakter-Praxishandbuch:** Charakterbereiche (`4B`/`9B`/Cloud) primen, neue `AgentCharacter`-JSONs &amp; Skill-Playbooks erstellen, per HMAC-Manifest v2 signieren/ausrollen und `allowed_hosts`-Kompatibilitätsmatrix nutzen.

* **[08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md](./05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)**

  **`@dark` Sandbox-Werkstatt, Freezed-Area &amp; Schema v5 (`05.12.2026`):** Alle `9` Charakterrollen als Start-Examples in `ac-win11-sandbox` (`start_examples/`), `8` Freezed-Area-Schnittstellen (§4 / `In Bearbeitung` Lock), Software-/Tool-/LLM-Entwicklung, Swap-Tests mit `@general-sim` &amp; gemeinsame Versionierung/Arbeitsjournal (`character_versions` + `role_work_journal_fts`).

* **[09_pitwall-agenten-logs-und-auswertungen.md](./05_Agents/09_pitwall-agenten-logs-und-auswertungen.md)** · [`pitwall-logs/index.html`](./pitwall-logs/index.html) · [`http://192.168.178.86/docs/`](http://192.168.178.86/docs/)

  **Pitwall-Logs &amp; Auswertungs-Schnittstelle direkt in der Doku (`08.12.2026`):** Live-UI, Markdown-Sync ([`sync_doku_pitwall_logs.py`](../labs/03_python/sync_doku_pitwall_logs.py)) &amp; CLI (`doc_knowledge_interface.py --action pitwall-logs|pitwall-eval`) — **neueste Logs immer oben, max. `30` aktive Einträge je Agent**.

* **[BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md](./05_Agents/BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md)**

  **Fachbericht 06.12.2026** (`@sarah` Live-Fixes `:8092`-Single-Instance-Mutex &amp; `max_rpm` Offset `412`, Sprachmodul `+5%`/`auto`, `@light`-SW-Handoff `manage_sw_tasks` &rarr; `last_light_confirmations.json`, § 4-Rollout inkl. **HMAC v2** &amp; `@dark` `qwen3.5:9b`-Log-Forensik).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md)**

  **Letztstand 08.12.2026** (Globale `SimRacer`-Host-Default-Regel für `@light`+`@rig` &amp; `@dark`-Sandbox-Ausnahme, `@rick` ausgenommen, `start_light_terminal.ps1`-Routing-Fix für negierte Sandbox-Hinweise, `AI test setup` VR-Optik-/Clipping-Fix `NEAR_PLANE=0.06` / `MIP_LOD_BIAS=0` / `CMAA` / `FSR`, **verbindliche Erste Anlaufstelle `docs_knowledge`**, **Abend-Fix `@sarah` / Pitwall auf `gemini-3.8-flash` (Live) + `gemini-4-carbon` Diagnose-/Analyse-Switch** inkl. `sarah_chat.py` TTS-/Log-Fehleralert).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md)**

  **Stand 07.12.2026** (VS-Code-Chat-Forensik `SimRacer Light` / `qwen3.5:9b`, `"ollama.thinkingLevels": {"qwen3.5:9b": false}` gegen Stream-Drop in `ollama.ollama-0.0.14`, Härtung von `~/.copilot/agents/light.agent.md` auf `2` Terminal-Tools + Sofort-Dispatch via `Send-SimAgentTask.ps1` &amp; Konfigurationsprüfung).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md)**

  **Stand 06.12.2026** (VS Code `1.149.0` Agent-Fenster `Sessions`, **`6` globale Verbund-Agenten in `~/.copilot/agents/`**, `@rig` `vivehub_vr_expert` &amp; Nachtrag `@sarah`/`@light`-SW-Handoff + Live-Abnahme).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)**

  **Stand 04.12.2026** (`10`-Tool-Whitelist `general.agent.md`, Bereinigung `chat.utilityModel`, verbindliche GPU-Profile `RTX 5060` vs. `RTX 5070 Ti`, Pitwall `/api/ps`-Fallback (`6/6` Tests), **VR-ACS Sarah-Vorrang/Lease `/api/sarah/cyborg-lease`** sowie **STT &rarr; `@light`/`@rig` &rarr; `/api/voice/confirm` &rarr; TTS (`7/7` Gates)**).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)**

  **Letztstand 02.12.2026** (VR-Testlauf `00:45–01:05` Forensik &amp; [Testlauf-Bericht 02.12.](./05_Agents/BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md), `video.ini` `OPENVR`/`VSYNC=0`/`90 Hz` SteamVR-Fix, `adb` 3s-Timeout, **Cyborg `.145` `qwen3.5:4b` Failover**, **Parakeet-TDT-STT (`1,013 s`)**, **`:8092` Queue-Worker + `POST /flush`**, echter `@light -> @rig` Leitstand-Dispatch &amp; **`sarah_gemini_live.py` (`--check-ready`)**).

* **[BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md](./05_Agents/BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)**

  Auswertung des 20-minütigen Red-Bull-Ring-VR-Testlaufs (`Bestzeit 1:16.904`, `142× AcquireSync`), Compositor- und Voice-Latenzbehebung (`24–162 s` &rarr; `1,2 s` LLM / `11,5 s` Live-E2E) inklusive Verifikation `voice_1796171912411`.

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)**

  Stand 01.12.2026 (VR-Audio-/Mikrofon-Audit `:8092`, `sarah_worker.py` Gemini-422-Fix, **`sarah_chat.py` + `voxtype small` DE**, **kontinuierliches VAD-Freisprechen (`pitwall_vad`)**, **bidirektionaler Sprachmodus-Switch `Pitwall :8080` &harr; `UDP :9996`** &amp; **Qwen vs. Gemini für `@sarah`**).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)**

  Stand 30.11.2026 (`T1`–`T7` PASS, Host-4K-Replay `119,98 FPS`, Watchdog-/Pitwall-Kalibrierung, P1-Dedup `489 → 230`, T2a-VR-Audit, §4-Diff-Umsetzung, **2-Stufen-Modular-Priming (`priming_loader.py`)**, **HMAC-Manifest v2 (`8+8`)** &amp; **50/50 Dual-GPU-Lastausgleich**).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)**

  Stand 29.11.2026 (Archibald Chromium API-Key-Fix, NVMe `C:\OllamaModels`, Terminal-DECSTBM &amp; 50-ms-Handshake, Sandbox UTF-8 `graphics_adjustments.ini` Fix, CM-Replay-Start &amp; Grafikstufen `step0`–`step3`, Hot-Reload vs. Neustart, `@dark`-Priming &amp; **Agenten-Doku-Schnittstelle `/api/docs/*`**).

* **[NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md](./05_Agents/NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md)**

  NotebookLM Audio-Bericht &amp; flache Systemzusammenfassung (`29.11.2026`).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md)**

  Stand 28.11.2026 (Labs `06_AC_KN5_Modding` &amp; `07_VR_Engineering`, `.kn5`-Repair &amp; VR-Startlog-Auswertung, Workspace-/Task-Cleanup `10+10`, direkter `-ClientMode`, `79` Altlasten entfernt, `D3` aktiv).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-27.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-27.md)**

  Stand 27.11.2026 (Host-vs.-Sandbox-Trennung, Light/Rig-Koordination, Pitwall SQLite/Tool-Swap/Touch-Terminals, Auto-Dual-GPU-Routing &amp; Nachmittags-Härtung: Timeouts, `:2222`-SSH/WebSocket, Token-Limits, `@light`-Executors &amp; `@dark`-Grafik/Replay/`SkipIfPresent`).

* **[NOTEBOOKLM_AUDIO_BERICHT_2026-11-27.md](./05_Agents/NOTEBOOKLM_AUDIO_BERICHT_2026-11-27.md)**

  NotebookLM Audio-Bericht &amp; flache Systemzusammenfassung (`27.11.2026`).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md)**

  Stand 26.11.2026 (Cyborg Ollama `0.40.18`-Reparatur, Pro-GPU-Kontextprofile für RTX 5070 Ti &amp; 5060, Fallback-Routing `ollama_router.py`, zentrale **KI-Schaltweiche**, Pitwall-Tab `🧠 GPU-Modelle`, 7-Rollen-Registry **LIVE auf StrikerPi** &amp; Archibald-Lüfter-Entwurf).

* **[Rollen-, Terminal- und Pitwall-Umsetzung](../../assetto-corsa-content/docs/03_agenten_system/rollen-terminals-pitwall-umsetzung.md)**

  Kanonische Rollen-IDs (`agent_registry.json`), General-Cyborg/General-Sim-Trennung (**LIVE** auf StrikerPi) und Legacy-Übergang.

* **[PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md](./05_Agents/PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md)**

  Komplette Pitwall- (`v2.2.0`) &amp; Architektur-v5-Referenz (inkl. GPU-Modelle, KI-Schaltweiche &amp; REST/WS-API) für NotebookLM.

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-25.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-25.md)**

  Stand 25.11.2026 (Architektur v5, Werkzeugkoffer, `light_verifier.py` QA, Pitwall v2.1 &amp; 64K-Ollama-Umstellung).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md)**

  Stand 24.11.2026 (`C: -> D:`-Archivierung, 76-Ext-Parity, `qwen3.5:9b`/`4b`, RTX-5070-Ti-Lastbeweis, Workspace-Agenten-Filter, XOR-Mutex, Parallel-Limits &amp; **9-Fälle-Nacharbeiten-Register**).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-23.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-23.md)**

  ToS-Bereinigung (`:8317`-Proxy-Rückbau), 2-Knoten-Ollama-GPU-Setup, Change-Freeze, Pitwall `v1.5.0` &amp; Testfahrt-Auswertung (`testdrive_20261123_070115`).

* **[SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-11.md](./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-11.md)**

  Änderungsprotokoll (MQTT, Gatekeeper, Relay-Logik, Caddy `:80` + `gitlabor-api.service` `:8085` + TS-Labs & Pitwall-Display) mit verifiziertem Ist-Stand.

* **Direktlinks (Agent-Dateien, Skills & Regeln):**
  * **Custom Agents:** [`General Cyborg` (Global)](../../.copilot/agents/general.agent.md) · Globale Agent-Fenster-Dispatcher ([`general-sim`](../../.copilot/agents/general-sim.agent.md), [`light`](../../.copilot/agents/light.agent.md), [`rig`](../../.copilot/agents/rig.agent.md), [`dark`](../../.copilot/agents/dark.agent.md), [`sarah`](../../.copilot/agents/sarah.agent.md), [`rick`](../../.copilot/agents/rick.agent.md)) · [`General Sim` (AC-Legacy)](../../assetto-corsa-content/.github/agents/general.agent.md) · [`general_sim_terminal.py` (Pi `LIVE`)](../../strikerpi-hub/general-sim/general_sim_terminal.py) · [`rig.agent.md`](../.github/agents/rig.agent.md) · [`light.agent.md`](../.github/agents/light.agent.md) · [`dark.agent.md`](../.github/agents/dark.agent.md) · [`sarah.agent.md`](../.github/agents/sarah.agent.md) · [`rick.agent.md`](../.github/agents/rick.agent.md)
  * **Launcher & StrikerPi:** [`Agent-Terminals.ps1`](../labs/Agent-Terminals.ps1) · [`agent_registry.json`](../../strikerpi-hub/telemetry-relay/agent_registry.json) · [`strikerpi-hub/README.md`](../../strikerpi-hub/README.md)
  * **Regeln & Instructions:** [`AGENTS.md`](../AGENTS.md) · [`gemini-api.instructions.md`](../.github/instructions/gemini-api.instructions.md) · [`vscode-experte.instructions.md`](../../.copilot/instructions/vscode-experte.instructions.md)
  * **Skills (`SKILL.md`):** [`live-transfer-status-monitor` (Workspace)](../.agents/skills/live-transfer-status-monitor/SKILL.md) · [`live-transfer-status-monitor` (Gemini)](../.gemini/skills/live-transfer-status-monitor/SKILL.md) · [`managing-python-dependencies`](../../.copilot/skills/managing-python-dependencies/SKILL.md)

</details>

<details>
<summary><b>6. Rubrik <code>06_AC_KN5_Modding/</code> (Assetto Corsa `.kn5`-Format, Modding &amp; Sandbox-Gate)</b></summary>

* **[Übersicht der Rubrik 06 (`06_AC_KN5_Modding/README.md`)](./06_AC_KN5_Modding/README.md)**

  Rubrik-Übersicht für `.kn5`-Modding und Asset-Inspektion.

* **[01_kn5-format-entwicklungsumgebung-und-setup.md](./06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md)**

  `.kn5`-Containeraufbau, Blender/`ksEditor`/CM Showroom, non-destruktives `ext_config.ini` &amp; `@dark` Sandbox-Test.

* **[02_track-mipmapping-vr-opt-und-tool-workflow.md](./06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md)**

  Non-destruktives Track-Mipmapping (`PNG` &rarr; POT `DXT1`/`DXT5` in `extension/vr_mips_*.zip` via `magick.exe`), Monza-2023-Referenz, `@dark`/`qwen3.5:9b`-Toolchain (`track_mip_architect.py`) &amp; Rolle `cm_track_architect`.

* **[03_kn5-konzept-track-slots-und-cm-integration.md](./06_AC_KN5_Modding/03_kn5-konzept-track-slots-und-cm-integration.md)**

  Vertiefung am Praxisfall **Abu Dhabi (`night_acu_yasmarina`)**: `4`-Schichten-`.kn5`-Konzept, Multi-`.kn5`-Layouts über `models_<layout>.ini`, `ksMultilayer`-Sampler-Slots (`txDiffuse`/`txMask`/`txDetailA`), additives CSP (`loaded` + lokale `ext_config.ini`), `ui_track.json` &amp; CM-Quick-Drive-`.cmpreset`.

* **[04_content-manager-und-csp-vollstaendige-einschulung.md](./06_AC_KN5_Modding/04_content-manager-und-csp-vollstaendige-einschulung.md)**

  Vollständige Einschulung für `@light` (`cm_csp_operator`) in **Content Manager (`0.8.2895.40668`)** &amp; **CSP (`v0.2.11 b3465`)**: `Values.data`-Regel, Preset-Schemata, 5-Schichten-CSP-Kaskade, Modul-Referenz, Pitwall-Freigabe-Matrix (`DELEGATED` / `LIGHT_AUTO` vs. `@rig` Wheel-Safety) &amp; `cm_csp_manager.py`.

* **Praxis-Lab 06 (`labs/06_ac_kn5_modding/`)**

  [`README.md`](../labs/06_ac_kn5_modding/README.md) · [`inspect_kn5.py`](../labs/06_ac_kn5_modding/inspect_kn5.py) · [`test_inspect_kn5.py`](../labs/06_ac_kn5_modding/test_inspect_kn5.py) · [`ext_config_template.ini`](../labs/06_ac_kn5_modding/templates/ext_config_template.ini) · [`ext_config_track_vr_opt_template.ini`](../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini)

</details>

<details>
<summary><b>7. Rubrik <code>07_VR_Engineering/</code> (VR-Architektur, Frametime-Diagnose &amp; Invarianten)</b></summary>

* **[Übersicht der Rubrik 07 (`07_VR_Engineering/README.md`)](./07_VR_Engineering/README.md)**

  Rubrik-Übersicht für 90-Hz-VR-Betrieb am SimRacer.

* **[01_vr-architektur-frametimes-und-diagnose.md](./07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md)**

  VR-Signalweg, `11,111 ms`-Budget, SteamVR-Compositor-Diagnose (`AcquireSync`), CSP-Invarianten &amp; `@dark -> @rig`.

* **[02_vr-audio-und-sarah-boxenfunk-checkliste.md](./07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)**

  4-Phasen-Prüfliste für den nächsten VR-Testlauf (`:8092` Bridge-Trockencheck, `VIVE Focus Vision` Audio-Routing, Cockpit-Mikrofon &amp; Lenkrad-PTT-Auslegung).

* **[03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md](./07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)**

  Vollständige Settings-Referenz für `@dark` &amp; `@light`: VIVE `RRServer`, SteamVR (`2.19.6`), AC `video.ini` / `oculus.ini`, Content Manager (`0.8.2895`), CSP `v0.2.11` (`vr_tweaks`, `graphics_adjustments`, `extra_fx`, `dxgi_tweaks`, `grass_fx`, `smart_mirror`) &amp; 3-Schicht-Drift-Absicherung.

* **Praxis-Lab 07 (`labs/07_vr_engineering/`)**

  [`README.md`](../labs/07_vr_engineering/README.md) · [`analyze_vr_compositor.py`](../labs/07_vr_engineering/analyze_vr_compositor.py) · [`Check-VrInvariants.ps1`](../labs/07_vr_engineering/Check-VrInvariants.ps1)

</details>

<details>
<summary><b>8. Rubrik <code>08_Heimnetzwerk_VPN/</code> (Heimnetz <code>192.168.178.0/24</code>, NetBird VPN &amp; Remote-Zugriff)</b></summary>

* **[Übersicht der Rubrik 08 (`08_Heimnetzwerk_VPN/README.md`)](./08_Heimnetzwerk_VPN/README.md)**

  Rubrik-Übersicht für Heimnetzwerk-Topologie, NetBird Mesh-VPN und sichere Fernwartung.

* **[01_heimnetzwerk-netbird-vpn-und-remote.md](./08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md)**

  Heimnetz-IP-Plan (`192.168.178.0/24`), NetBird Cloud (`api.netbird.io:443`) &amp; `StrikerPi` Routing-Peer (`100.95.181.226`, `ip_forward=1`, `MASQUERADE`), Client-Profile (`default` vs. `Nord5`), `NETBIRD-RT-FWD-IN` ACLs, interne Port-Matrix (`Caddy`, `SSH`, `TightVNC`, `RDP`, `Ollama`, `Pitwall`), Security-/Safety-Härtung &amp; **Antigravity Remote Control** (`antigravity.google.com`).

</details>

<details>
<summary><b>9. Rubrik <code>09_Troubleshootings_und_Fixes/</code> (System-Incidents, Forensik &amp; Runbooks)</b></summary>

* **[Übersicht der Rubrik 09 (`09_Troubleshootings_und_Fixes/README.md`)](./09_Troubleshootings_und_Fixes/README.md)**

  Rubrik-Übersicht für dokumentierte Systemstörungen, Minidump-/Log-Forensik und reproduzierbare Fix-Runbooks.

* **[01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md](./09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md)**

  `SIMRACER` BSOD `0x0000007E` (`nt!_purecall` in `FrameViewKM_x64.sys`), Rekonstruktion der `25934×`-`SCM ID 7045`-Schleife (`FvKMDSvc`, `21438` `MessageBus`-Dateien), `LastAliveStamp`-Abgleich (`21:39:50` vs. `22:01:59.567`), NVI2-Bereinigung, `NVIDIA App 11.0.9.585` / `FrameView SDK 1.9.12728.38614306`, In-Place-Refresh `621.47 WHQL` &amp; Verifikation.

* **[02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md](./09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md)**

  `@light` `LIVE_RACE_LOCK`-Fehlrouting (`voice_20261208_013012` / `013114`, negiertes *„nicht in der Sandbox“*), `start_light_terminal.ps1`-Fix, `AI test setup` + Live-VR-Fix (`NEAR_PLANE=0.06`, `MIP_LOD_BIAS=0`, `CMAA`/`FSR`, `[VideoGuard]`) &amp; Wissensdatenbank First-Stop (`08.12.2026`).

* **[03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md](./09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)**

  `@sarah` stumm im VR-Boxenfunk (`gemini-4-argon` `404`/`502` &amp; stille Fehlerbehandlung in `sarah_chat.py`), Modellbereinigung auf **`gemini-3.8-flash`** (Live-Standard) + automatischen/manuellen Diagnose-/Analyse-Switch auf **`gemini-4-carbon`** über StrikerPi-Proxy, Pitwall Web-UI, `ollama_router.py` &amp; `@sarah` Voice/Slash (`08.12.2026`).

</details>

<details>
<summary><b>10. Ausgegliederte Workspace-Fachdokumentationen (Integrierte Teilbände)</b></summary>

Während `git-labor/Doku/` alle `8` Fachrubriken übergreifend bündelt, führen fokussierte Teil-Workspaces eigene schlanke `docs/`- bzw. `README`-Bäume ausschließlich für ihre Domäne — bleiben aber hier zentral verankert und über den gemeinsamen KI-Wissensindex ([`build_docs_knowledge_index.py`](../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py) $\rightarrow$ `http://192.168.178.86:8080/api/docs/index`) abrufbar:

| Workspace-Ordner (`git-labor.code-workspace`) | Ausgegliederter Doku-Teilband | Enthaltene Fachbereiche (ohne fachfremden Ballast) |
| :--- | :--- | :--- |
| **`4_Assetto-Corsa-Content`** (`assetto-corsa-content`) | **[`assetto-corsa-content/docs/README.md`](../../assetto-corsa-content/docs/README.md)** (`19` Dokumente) | SimRacer-Host &amp; Hardware (`01_simracer_architektur/`), Docker-Win11-Sandbox `ac-win11-sandbox` (`02_docker_sandbox/`), operativer SimRacing-Agentenbetrieb ([`simracing-agenten-praxisbetrieb-und-workflows.md`](../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md), [`rollen-terminals-pitwall-umsetzung.md`](../../assetto-corsa-content/docs/03_agenten_system/rollen-terminals-pitwall-umsetzung.md)) sowie [`ac-sandbox/README.md`](../../assetto-corsa-content/ac-sandbox/README.md) |
| **`3_AC-CM-CSP-Lab`** (`ac-cm-csp-sandbox`) | **[`ac-cm-csp-sandbox/README.md`](../../ac-cm-csp-sandbox/README.md)** | Modulares Content-Manager- &amp; Custom-Shaders-Patch-Konfigurationsarchiv ([`03_CM_AppData_Presets_Data`](../../ac-cm-csp-sandbox/03_CM_AppData_Presets_Data/Data/README.md)) |
| **`5_StrikerPi-Hub`** (`strikerpi-hub`) | **[`strikerpi-hub/README.md`](../../strikerpi-hub/README.md)** · **[`BIBLIOTHEKS_ORGANISATION_LEITFADEN.md`](../../strikerpi-hub/general-sim/BIBLIOTHEKS_ORGANISATION_LEITFADEN.md)** | 24/7 Edge-Hub (`telemetry_relay.py v2.0.0`, MQTT, Caddy, Bare-Git) &amp; SQLite-Leitstand-Governance (`SCHEMA_VERSION=2`) |
| **`2_Local-Cyborg`** (`C:\local_Cyborg`) | **[`local_Cyborg/README.md`](../../../../local_Cyborg/README.md)** | Lokale Hardware-, Treiber-, BIOS- &amp; Arbeitsplatz-Dokumentation für `VanstrikeCyborg` |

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
details.doku-minimap .dot.r8 { background: #14b8a6; }
details.doku-minimap .dot.r9 { background: #ef4444; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (9 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span><span><i class="dot r8"></i>VPN</span><span><i class="dot r9"></i>Fix</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="./README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../README.md">Repo-README</a> · <a href="../AGENTS.md">AGENTS.md</a> · <a href="../notebook-agent-environments/README.md">Notebooks</a> · <a href="./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12.</a></div>
<div class="doku-arch-grid">
<div class="doku-arch-card r1">
<div class="doku-arch-card-title">🐧 <a href="./01_Linux_Bash/README.md">01_Linux_Bash (Linux, Shell &amp; Container)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./01_Linux_Bash/01_bash-grundlagen-und-skripting.md">01 • Bash CLI, Text-Tools, Streams &amp; Expansions</a> <a class="doku-arch-badge" href="../labs/01_linux_bash/check-env.sh">check-env.sh</a></li>
<li>├─ <a href="./01_Linux_Bash/02_linux-systemadministration-und-interna.md">02 • Inodes, LVM, Prozesse, Boot-Prozess &amp; systemd</a></li>
<li>├─ <a href="./01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">03 • Arch Linux, Omarchy, Remote-SSH &amp; Nginx</a></li>
<li>├─ <a href="./01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">04 • Advanced Bash: Arrays, getopts &amp; Backups</a></li>
<li>└─ <a href="./01_Linux_Bash/05_docker-und-sbx-micro-vms.md">05 • Docker Grundlagen &amp; Sandbox Micro-VMs (sbx)</a></li>
</ul>
</div>
<div class="doku-arch-card r2">
<div class="doku-arch-card-title">🧩 <a href="./02_VSCode_Env/README.md">02_VSCode_Env (IDE, Git, MCP &amp; Gemini)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">01 • VS Code Architektur, Sprachserver (LSP) &amp; Remote</a></li>
<li>├─ <a href="./02_VSCode_Env/02_git-github-und-multi-root-workspaces.md">02 • Git, GitHub Workflow &amp; Multi-Root Workspaces</a> <a class="doku-arch-badge" href="../git-labor.code-workspace">Workspace</a></li>
<li>├─ <a href="./02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Ollama (:11434) &amp; Ports (Archiv: Proxy)</a> <a class="doku-arch-badge" href="../.vscode/mcp.json">mcp.json</a></li>
<li>├─ <a href="./02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">04 • Gemini Ökosystem, Google AI Studio &amp; API-Keys</a></li>
<li>└─ <a href="./02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund, 7-Rollen-Registry &amp; Parity</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="./03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a> <a class="doku-arch-badge" href="../notebook-agent-environments/agent_demo.ipynb">.ipynb</a></li>
<li>├─ <a href="./03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>├─ <a href="./03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="../labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
<li>├─ <a href="./03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md">04 • Python-Labor &amp; Skript-Architektur</a> <a class="doku-arch-badge" href="../labs/03_python/README.md">Lab 03</a></li>
<li>└─ <a href="./03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md">05 • Sandbox-Rollen, §4-Freeze &amp; SQLite v5</a> <a class="doku-arch-badge" href="../labs/03_python/sandbox_roles_freeze_db_lab.py">Lab .py</a></li>
</ul>
</div>
<div class="doku-arch-card r4">
<div class="doku-arch-card-title">🌐 <a href="./04_JS_TS_Web/README.md">04_JS_TS_Web (HTML/CSS, JS/TS &amp; Web-SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./04_JS_TS_Web/01_html-css-und-dom-grundlagen.md">01 • HTML5, CSS3 &amp; DOM-Manipulation Grundlagen</a> <a class="doku-arch-badge" href="../labs/04_js_ts_web/rechner.html">rechner.html</a></li>
<li>├─ <a href="./04_JS_TS_Web/02_modernes-javascript-und-typescript.md">02 • Modernes JavaScript (ES6+) &amp; TypeScript</a></li>
<li>└─ <a href="./04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md">03 • Google GenAI SDK (@google/genai) für Web-Apps</a></li>
</ul>
</div>
<div class="doku-arch-card r5">
<div class="doku-arch-card-title">🤖 <a href="./05_Agents/README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="./05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href="../.github/instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="./05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills &amp; MCP-Tools</a> <a class="doku-arch-badge" href="../.agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>├─ <a href="./05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">04 • Priming, Memory &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href="../.github/agents/light.agent.md">@light</a></li>
<li>├─ <a href="./05_Agents/05_workspace-schnittstelle-simracer-und-agenten-terminals.md">05 • Schnittstelle, Terminals &amp; XOR-Mutex</a> <a class="doku-arch-badge" href="../labs/03_python/sim_agent_bridge.py">Bridge</a></li>
<li>├─ <a href="./05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T7</a></li>
<li>├─ <a href="./05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md">08 • @dark Sandbox-Examples, §4 &amp; DB v5</a></li>
<li>├─ <a href="./05_Agents/09_pitwall-agenten-logs-und-auswertungen.md">09 • Pitwall-Logs &amp; Auswertungen (max. 30/Agent)</a> <a class="doku-arch-badge" href="./pitwall-logs/index.html">Live UI</a></li>
<li>├─ <a href="./05_Agents/BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md">Bericht 06.12. (Sarah Fixes, SW-Handoff &amp; Qwen-9B)</a></li>
<li>├─ <a href="./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md">Stand 06.12. (Agent-Fenster, SW-Handoff &amp; Dispatcher)</a></li>
<li>├─ <a href="./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md">Stand 07.12. (9B Thinking-Fix &amp; @light Dispatch)</a></li>
<li>└─ <a href="./05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12. (Host-Default, VR &amp; KB-Pfad)</a></li>
</ul>
</div>
<div class="doku-arch-card r6">
<div class="doku-arch-card-title">🏎️ <a href="./06_AC_KN5_Modding/README.md">06_AC_KN5_Modding (.kn5 &amp; Toolchain)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./06_AC_KN5_Modding/01_kn5-format-entwicklungsumgebung-und-setup.md">01 • .kn5-Format, ext_config &amp; Sandbox-Gate</a> <a class="doku-arch-badge" href="../labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></li>
<li>├─ <a href="./06_AC_KN5_Modding/02_track-mipmapping-vr-opt-und-tool-workflow.md">02 • Track-Mipmapping, VR &amp; cm_track_architect</a></li>
<li>└─ <a href="./06_AC_KN5_Modding/03_kn5-konzept-track-slots-und-cm-integration.md">03 • .kn5-Konzept, Multi-Slots &amp; CM-Integration</a> <a class="doku-arch-badge" href="../labs/06_ac_kn5_modding/README.md">Lab 06</a></li>
</ul>
</div>
<div class="doku-arch-card r7">
<div class="doku-arch-card-title">🥽 <a href="./07_VR_Engineering/README.md">07_VR_Engineering (90 Hz VR &amp; @rig)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md">01 • VR-Architektur, Frametimes &amp; Compositor</a> <a class="doku-arch-badge" href="../labs/07_vr_engineering/analyze_vr_compositor.py">analyze_vr_compositor.py</a></li>
<li>├─ <a href="./07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md">03 • VR-Settings: VIVE, AC, CM &amp; CSP v0.2.11</a></li>
<li>└─ <a href="../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="./08_Heimnetzwerk_VPN/README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="./08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="./08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
<div class="doku-arch-card r9">
<div class="doku-arch-card-title">🩹 <a href="./09_Troubleshootings_und_Fixes/README.md">09_Troubleshootings_und_Fixes (Incidents &amp; Runbooks)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">01 • SimRacer BSOD 0x7E (FrameViewKM_x64.sys &amp; 10s-Loop)</a> <a class="doku-arch-badge" href="./09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">Fix</a></li>
<li>├─ <a href="./09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">02 • VR-Glitzern, Clipping &amp; @light Sandbox-Routing</a> <a class="doku-arch-badge" href="./09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">Fix 08.12.</a></li>
<li>└─ <a href="./09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">03 • @sarah Stille (Argon 404) &amp; Flash/Carbon Switch</a> <a class="doku-arch-badge" href="./09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">Fix 08.12.</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
