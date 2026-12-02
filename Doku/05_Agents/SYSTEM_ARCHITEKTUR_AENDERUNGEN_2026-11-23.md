> **Thema:** System-Letztstand 23.11.2026 – ToS-konformer Umbau, Agenten-Change-Freeze, Host-vor-SSH-Priorität, 2-Knoten-Ollama-GPU-Integration, Leitstand-Persistenz & Live-Kommunikationsaudit
> **Autor:** Michael Stürmer
> **Datum:** 23.11.2026

# 5.7 System-Letztstand (23.11.2026): ToS-Bereinigung, Ollama-Hybrid-Architektur & Leitstand-Persistenz

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ Stand 24.11. (Parity, Qwen 3.5 & Nacharbeiten)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md) · **Nächstes:** [Änderungsprotokoll 11.11. (MQTT, Gatekeeper & Caddy) ➡️](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-11.md)

**Alle Module in `05_Agents/`:**
- [01 • Agent-Stilfibel, Didaktik-Ruler & 7-Stufen-Aufbau](./01_agent-stilfibel-und-didaktik-ruler.md)
- [02 • Agenten erstellen: Instructions, Rules & Prompts](./02_agenten-erstellen-instructions-rules-und-prompts.md) · `gemini.instructions`
- [03 • Agenten ausrüsten: Skills & MCP-Tools](./03_agenten-ausruesten-skills-und-mcp-tools.md) · `SKILL.md`
- [04 • Priming, Memory & Multi-Agent-Orchestrierung](./04_agenten-trainieren-primen-und-orchestrieren.md) · `@light`
- [05 • Schnittstelle, Terminals & XOR-Mutex](./05_workspace-schnittstelle-simracer-und-agenten-terminals.md) · `Bridge`
- [06 • Multi-Workspace Netzwerk & 6-Rollen-Verbund](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
- [Letztstand 25.11. (Architektur v5, Toolbox & Pitwall v2.1)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-25.md)
- [Praxis-Referenz 25.11. (Hisense 4K-TV & ClearType)](./HISENSE_TV_DISPLAY_OPTIMIERUNG_2026-11-25.md)
- [Stand 24.11. (Parity, Qwen 3.5 & Nacharbeiten)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md)
- 👉 **[Stand 23.11. (ToS-Bereinigung, Ollama & Pitwall v1.5)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-23.md)** *(aktuell)*
- [Änderungsprotokoll 11.11. (MQTT, Gatekeeper & Caddy)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-11.md)
- [Pitwall & Systemreferenz (NotebookLM-Quelle)](./PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md)
- [Boxencrew & Teamchef Konzept (NotebookLM)](./PITWALL_BOXENCREW_TEAMCHEF_KONZEPT_NOTEBOOKLM.md)

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code & MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

Dieses Dokument hält den verbindlichen Architektur- und Konfigurationsstand vom **23.11.2026** fest: den vollständigen Rückbau inoffizieller OAuth-/Gateway-Proxys, die wiederhergestellte Agenten-Trennung mit verbindlichem Selbstschutz (`Change-Freeze`), die Host-vor-SSH-Priorisierung, das 2-Knoten-Ollama-GPU-Setup samt VR-Schutz sowie die am 23.11.2026 live gemessene Netz-, SMB-, Mosquitto- und Pitwall-Kommunikation zwischen `VanstrikeCyborg`, `SimRacer`, `StrikerPi` und `Archibald`.

> [!NOTE]
> **Anschluss-Protokoll (24.11.2026):** Alle nachfolgenden Änderungen (`C: -> D:`-Archivierung `+110,71 GB`, `76` Extensions Sync, `Cyborg-*-RO`-Shares, `qwen3.5:9b`/`4b`, RTX-5070-Ti-Lastbeweis, Workspace-Agenten-Filter, XOR-Mutex, Parallel-Ressourcenlimits &amp; `bcdedit numproc 12`-Befund) sowie das **Register der Nacharbeiten** stehen in [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md`](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md).

<details>
<summary><b>Lernziele</b></summary>

Nach dem Durcharbeiten dieses Protokolls kannst du:
1. begründen, warum inoffizielle OAuth-/LLM-Gateways (`:8317`, `llm-gateway`, fremde GCP-Projekt-IDs) entfernt wurden und wie `hybrid_llm_router.py` lokal über Ollama (`:11434`) sowie offiziell über Vertex AI ADC (`gen-lang-client-0668043276` / `europe-west3`) routet,
2. den verbindlichen **Change-Freeze** für Agenten-, Policy- und Workspace-Dateien anwenden, ohne regulären Sim-, Setup- und Code-Betrieb zu blockieren,
3. die Prioritätssteuerung (`priority: 1` Host/Leitstand vor `priority: 2` SSH-Cyborg), das einheitliche `General Sim`-Leitstand-Routing (`hop_count < 2`) und die ScheduledTask-Persistenz beim Workspace-Wechsel nachvollziehen,
4. das 2-Knoten-Ollama-GPU-Verhalten auf RTX 5070 Ti (`16 GB VRAM`) und RTX 5060 Laptop (`8 GB VRAM` / `16 GB RAM`) inkl. `LIVE_RACE`-VRAM-Freigabe steuern,
5. reale Transportwege (UDP `:50005`, Mosquitto `:1883`/`9001`, WebSocket `:8080`, SMB `:445`, SSH `:22`) sowie offene Restpunkte vor einer Testfahrt prüfen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary><b>1. ToS-Compliance &amp; Proxy-Rückbau (Kein `:8317`, kein Gateway, saubere Projekte)</b></summary>

Zur dauerhaften Einhaltung der Google Terms of Service wurde das System konsequent auf offizielle Pfade zurückgebaut:
- **Workspaces &amp; Repo-Konfigurationen bereinigt:** In [`git-labor.code-workspace`](../../git-labor.code-workspace), [`assetto-corsa-content.code-workspace`](../../../assetto-corsa-content/assetto-corsa-content.code-workspace), [`git-labor/.vscode/settings.json`](../../.vscode/settings.json) und [`git-labor/.vscode/extensions.json`](../../.vscode/extensions.json) wurden sämtliche Proxy-/Gateway-Keys (`antigravityCopilot.*`, `github.copilot.llm-gateway.*`, `acpHub.*`), `mcp.servers`-Dubletten und Proxy-Extension-Empfehlungen (`neometric.google-acp-for-copilot`, `andrewbutson.github-copilot-llm-gateway`) entfernt sowie `antigravity.serverPort` analog zum SimRacer auf `0` (dynamisch statt festem Port `8317`) gestellt.
- **Terminal-Tasks &amp; Startskripte auf beiden Knoten bereinigt (`23.11.2026, 18:01 Uhr`):** In [`start-sandbox.ps1`](../../../assetto-corsa-content/ac-sandbox/start-sandbox.ps1) (Laptop &amp; SimRacer `C:\ac-sandbox\start-sandbox.ps1`) wurde der veraltete Schritt-1-Healthcheck auf `CLIProxyAPI :8317` (`http://127.0.0.1:8317/v1/models` / `'Antigravity for Copilot'`) durch den `Ollama LLM-Server (:11434)`-Check (`http://127.0.0.1:11434/api/tags`) ersetzt. Auf dem SimRacer wurden außerdem `C:\ac-sandbox\shared\agents\general\start_general_terminal.ps1` (entfernt den alten `:8317`-Check in Zeile 994) und `D:\git-labor\git-labor.code-workspace` (`0` verbleibende `8317`-/Proxy-/Bridge-Treffer) synchronisiert; in [`assetto-corsa-content/.vscode/tasks.json`](../../../assetto-corsa-content/.vscode/tasks.json) und [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) nutzt `@general` nun durchgängig [`connect_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/connect_general_terminal.ps1) im persistenten `-ClientMode`.
- **Globale VS Code User-Settings &amp; Provider bereinigt (`23.11.2026, 14:25 Uhr`):** In `AppData\Roaming\Code\User\settings.json` (`80` Keys, Backup `.bak_20261123_1423`) wurden alle reaktivierten Sync-Reste (`copilot-llm-gateway/*`, `github.copilot.llm-gateway.*`, `antigravityCopilot.*`, `acpHub.*`, `geminiAggregator.*`, `geminiCode.useDirectAPI`) entfernt, `geminicodeassist.project` auf `gen-lang-client-0668043276` gesetzt, `task.allowAutomaticTasks` auf `"off"` gestellt sowie `"ollama.endpoint": "http://127.0.0.1:11434"` und `"ollama.inferenceTimeoutMinutes": 10` eingetragen. In `chatLanguageModels.json` (`7` Einträge) wurde der ungültige Eintrag `"Google 2"` entfernt und der lokale Eintrag auf `"Ollama"` vereinheitlicht (behebt den *„provider group Ollama ... not found“*-Fehler).
- **MCP-Konsolidierung abgeschlossen (`93 → 6` eindeutige Server, `23.11.2026, 15:00 Uhr`):** Alle `4` aktiv genutzten globalen Basis-Server (`geminiDocs`, `microsoft-learn`, `chrome-devtools`, `markitdown`) liegen zentral in `User/mcp.json`; alle `12` überwiegend deaktivierten `datacloud_*_remote`-Einträge sowie doppeltes `github` (Copilot-GitHub-MCP läuft integriert) und `nvidia-app` (`0` Tools) wurden entfernt. [`git-labor/.vscode/mcp.json`](../../.vscode/mcp.json) hält ausschließlich die `2` Workspace-spezifischen Server (`local-workspace-filesystem` und `io.github.shariqriazz/google-ai-search-mcp` mit `gen-lang-client-0668043276` / `europe-west3`); [`git-labor/.mcp.json`](../../.mcp.json), [`assetto-corsa-content/.vscode/mcp.json`](../../../assetto-corsa-content/.vscode/mcp.json) sowie beide `*.code-workspace`-Dateien sind frei von Dubletten und veralteten `node ...\mcp_proxy.js`-Wrappern (`.gitignore` ergänzt; `Agent-Terminals.ps1` und `start_general_terminal.ps1` auf Ollama `:11434` umgestellt; Backups unter `_mcp_backups_20261123_1441` bzw. `_mcp_backups_20261123_1458`).
- **Offizieller Cloud-Zugriff:** Ausschließlich über Google Cloud SDK (`gcloud auth application-default login` / Vertex ADC im Projekt `gen-lang-client-0668043276`, Region `europe-west3`), offizielle SDKs (`google-genai`, `@google/genai`, `google-antigravity`) oder Umgebungsvariable `GEMINI_API_KEY`.
- **Verifizierter Stand &amp; verbleibende Nebenpunkte (Stand 23.11.2026, 15:00 Uhr):**
  - **16 unnötige Proxy-/Gateway-/Wrapper-Extensions entfernt &amp; gegen Auto-Reinstall gesperrt (`0` verblieben):** Alle `7` kritischen Proxy-/Gateway-Extensions plus die `9` redundanten Drittanbieter-KI-Extensions (`aaronduino.gemini`, `galacticgit.gemini-chat`, `tcchan.gemini-code`, `floopy-potato.gemini-commit-message`, `printfn.gemini-improved`, `denizhandaklr.copilot-vscode-deepseek`, `hidenobunagai.nvidia-nim-provider`, `pedrogoulartbranco.vscode-ai-code-reviewer`, `hypermystic.optimise-code`) sind deinstalliert und in `settingsSync.ignoredExtensions` eingetragen (`74` aktive Extensions gesamt).
  - Port `127.0.0.1:8317` wird legitim von `agy.exe` (`PID 16364`, `antigravity.serverPort`) genutzt.
  - Verbleibende optionale Nebenpunkte: Klartext-GitHub-PAT in `~/.gemini/config/mcp_config.json` (Zeile 35) rotieren; inaktive `:8317`-Altlasten in Archibalds `pitwall.code-workspace` (`[ARCHIVIERT]`, `cli_proxy_api` ist dort `inactive`) bei Reaktivierung von `Archibald` bereinigen; alte gelöschte `GEMINI_API_KEY`-User-Variable bei Bedarf mit neuem AI-Studio-Key überschreiben oder löschen und `gcloud auth login` / `gcloud auth application-default login` erneuern.

</details>

<details>
<summary><b>2. Verbindlicher Selbstschutz (Change-Freeze für Agenten-Konfigurationen)</b></summary>

Um unkontrollierte Selbständerungen durch KI-Agenten auszuschließen, gilt in beiden Workspaces (`AGENTS.md`, globales `General Cyborg`, alle 6 Agenten in `git-labor/.github/agents/` und die wiederhergestellten 6 Agenten in `assetto-corsa-content/.github/agents/`):
- **Normalbetrieb uneingeschränkt:** Reguläre Projektdateien (Code, Python/PowerShell/Bash-Skripte, Setup-Pitfiles `.ini`, Doku, Logs) dürfen jederzeit bearbeitet werden.
- **Change-Freeze-Sperre:** Eigenmächtige Änderungen, Überschreibungen oder Löschungen an `*.agent.md`, `AGENTS.md`, `*.instructions.md`, `SKILL.md`, `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json` und `tasks.json` sind strikt untersagt. Änderungen erfordern immer vorherige Diff-Vorschau + explizite Nutzer-Freigabe.
- **Verbindliche Sprachregel (Default: Deutsch in Text &amp; Sprach-Modus):** Die Standard-Kommunikationssprache für alle Agenten, Terminals und den Live-Sprachmodus (`Talker`) ist **immer Deutsch**. Auch wenn der Nutzer zwischendurch einen englischen Satz oder Fachbegriff nutzt, wechselt das System **nicht** dauerhaft auf Englisch, sondern kehrt automatisch zu Deutsch zurück (es sei denn, der Nutzer verlangt ausdrücklich eine Antwort auf Englisch).

</details>

<details>
<summary><b>3. Host-vor-SSH-Priorität (`priority: 1` vs. `2`) &amp; Leitstand-Routing (`General Sim`)</b></summary>

Die Multi-PC-Orchestrierung folgt einer deterministischen Vorrangschaltung wie in einer SPS-Ablaufkette:
- **Prioritätsregel:** Host-lokale und Leitstand-Aufträge (`priority: 1`, `origin: "host"`) werden stets vor eingehenden SSH-Aufträgen aus `git-labor` / `General Cyborg` (`priority: 2`, `origin: "ssh_cyborg"`) abgearbeitet (`Get-SortedInboxTasks`).
- **Einheitliches Weiterleitungsprotokoll:** Jeder Agent prüft bei jedem Prompt/Task die Zuständigkeit: (1) Eigenes Ressort → lokal in Queue einreihen; (2) Kollegen-Auftrag (`@general`, `@light`, `@rig`, `@dark`, `@sarah`, `@rick`) → geordnet an `General Sim` (`general-SIM/inbox`, `action: "RouteToAgent"`, `hop_count < 2`) übergeben und in `AGENT_KOMMUNIKATION_HISTORIE.md` / `ssh_audit_*.jsonl` protokollieren.
- **Queue-Default in Tooling:** [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) *(sowie die am 28.11.2026 abgelöste Vorläuferbrücke `Invoke-SimAgentSsh.ps1`)* markiert Aufträge standardmäßig mit `priority: 2`, `origin: "ssh_cyborg"`.

</details>

<details>
<summary><b>4. Leitstand-Persistenz beim Workspace-Wechsel (`General Sim`)</b></summary>

Ob `General Sim` beim Verlassen des Workspace `assetto-corsa-content` weiterläuft, hängt vom Startmodus ab:
- **Persistenter Hintergrundbetrieb (Standard über `launch_general_host_terminal.ps1`):** Der Windows-ScheduledTask `AgentTerminal_General` startet `start_general_terminal.ps1` als eigenständigen minimierten Host-Worker (`AtLogOn`, `DontStopIfGoingOnBatteries`, `RestartCount 3`). Dieser läuft **nahtlos im Hintergrund weiter**, wenn du in VS Code zu `git-labor` wechselst oder VS Code schließt (am 23.11.2026 live verifiziert: `State = Running`).
- **VS-Code-Terminal (`connect_general_terminal.ps1`):** Öffnet die Konsole im **`-ClientMode`** (`Test-HostGeneralWorkerActive`). Das Schließen des VS-Code-Fensters beendet dann nur den Client-Viewer, nicht den Leitstand-Worker.
- **Remote-Worker-Persistenz:** Auf StrikerPi laufen `telemetry-relay.service`, `mosquitto.service`, `rick-agent.service`, `caddy.service` und `gitlabor-api.service` via systemd 24/7. Auf Archibald laufen `sarah-pitwall-telemetry.service` und `sarah-agent.service` im User-Systemd (`omARCHy`). Auf SimRacer läuft **`AgentTerminal_Light`** (`State = Running`, `PID = 80864`) mit erweitertem Session-1-App-Start (Steam, Content Manager, SteamVR), Fahrzeug-/Streckenwahl und Session-Ende-Docker-Handoff (`HandoffToSandbox`); `AgentTerminal_Rig` steht im Status `Ready` (SSH-Einzelbefehle funktionieren sofort).

</details>

<details>
<summary><b>5. 2-Knoten-Ollama-GPU-Architektur, VR-VRAM-Schutz &amp; `hybrid_llm_router.py`</b></summary>

Ollama nutzt lokale NVIDIA-GPUs direkt per CUDA-VRAM-Allokation über [`setup-ollama-node.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/setup-ollama-node.ps1) und wird vom VR-Watchdog sowie dem Hybrid-Router gesteuert:

| Knoten | GPU / RAM | Bind &amp; Limits | Verifizierte Modelle &amp; Ablage | Rolle &amp; VR-Schutz |
| :--- | :--- | :--- | :--- | :--- |
| **`SimRacer` (`.68`)** | **RTX 5070 Ti (16 GB GDDR7 VRAM)**, 32 GB RAM | `0.0.0.0:11434`, LAN-Firewall `192.168.178.0/24` (`-Program ollama.exe`), `MAX_LOADED=1`, `FLASH_ATTN=1`, `KEEP_ALIVE=5m` | `gemma4:12b` (`7,47 GiB`), `qwen2.5-coder:14b` (`8,37 GiB`) unter `D:\OllamaModels` (`15,84 GB`, 22 Dateien; `C:` `56,61 GB` frei) | Primärer LAN-LLM-Server (`Ollama 0.40.16`, Task `Ollama-Server-SimRacer = Running`) außerhalb des Rennbetriebs. Bei Start von AC (`acs`, `acs_x86`), **Content Manager** oder **aktiven VR-Sessions** (`vrserver`, `vrmonitor`, `vrcompositor`, `vrdashboard`) entlädt [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1) geladene Modelle sofort per `keep_alive: 0` aus dem VRAM und pausiert Docker (`docker pause`). |
| **`VanstrikeCyborg`** | **RTX 5060 Laptop (8 GB GDDR7 VRAM)**, 16 GB DDR5 | `127.0.0.1:11434` (localhost), `MAX_LOADED=1`, `FLASH_ATTN=1`, `KV_CACHE_TYPE=q8_0`, `KEEP_ALIVE=2m` | `gemma4:e4b` (`6,13 GiB`, 7.5B `Q4_K_M`, 131k Kontext) | Mobiler Fallback &amp; `LIVE_RACE`-Ersatz (`Ollama 0.40.16`, Task `Ollama-Server-Laptop = Running`). `e4b` bleibt mit 8-Bit-KV-Cache (`q8_0`) auch bei großen Kontexten komplett innerhalb der 8 GB GPU-VRAM, sodass die 16 GB System-RAM nicht durch CPU-Offloading blockiert werden. |
| **`Archibald` (`.98`) &amp; `StrikerPi` (`.86`)** | Keine dedizierte NVIDIA-GPU | Client-Abfrage über LAN | nutzt SimRacer `:11434` | Reine LAN-Clients (nur wenn `mode != LIVE_RACE`). |

- **Verifizierter Live-Rollout &amp; [`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py) (23.11.2026):**
  - Auf beiden Knoten läuft **Ollama `0.40.16`** persistent über eigene Windows-ScheduledTasks (`Ollama-Server-Laptop` und `Ollama-Server-SimRacer`, jeweils mit expliziten Umgebungsvariablen und vollem `powershell.exe`-Pfad).
  - Auf SimRacer wurden zwei von Windows Defender Firewall automatisch angelegte eingehende `Block`-Regeln für `ollama.exe` entfernt, die Allow-Regel `Ollama LAN (SimRig 192.168.178.0/24)` per `-Program` fest an `ollama.exe` gebunden und diese Logik in [`setup-ollama-node.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/setup-ollama-node.ps1) verankert.
  - **Live-Diagnose mit `hybrid_llm_router.py --check` (`PITBOX_SETUP`):** `strikerpi_relay.online = true`, `simracer_ollama.online = true` (`gemma4:12b`, `qwen2.5-coder:14b`), `laptop_ollama.online = true` (`gemma4:e4b`); im `general`-Modus routet der Router automatisch auf `simracer_ollama` (`gemma4:12b`), mit `--workload code` auf `simracer_ollama` (`qwen2.5-coder:14b`).
- **Stand Remote-Sync &amp; Watchdog:** [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1) wurde am 23.11.2026 mit den erweiterten AC-/CM-/SteamVR-Triggern und `Invoke-OllamaVramUnload` **live auf SimRacer synchronisiert** (`SimRacer-Focus-Watchdog = Running`, 0 Parser-Fehler); auf StrikerPi (`rick_worker.py`) und Archibald (`sarah_worker.py`) stehen ggf. noch Skript-Abgleiche aus.

</details>

<details>
<summary><b>6. Zusammenarbeit: Lokales Ollama ↔ Cloud-Modelle (Entweder-Oder vs. Hybrid-Verbund)</b></summary>

In der Praxis stellt sich oft die Frage, ob lokales Ollama und Cloud-KIs (Google Gemini / Vertex AI / GitHub Copilot) **nur abwechselnd** nutzbar sind oder **echt zusammenarbeiten**. Die klare Trennung entspricht einer industriellen SPS-/Edge-Steuerung mit übergeordnetem Leitrechner:

- **Pro Einzelaufruf (Single Inference): striktes Entweder-Oder.** Genau *ein* Sprachmodell berechnet den jeweiligen Antwort-Stream — entweder ein lokales GGUF-Modell über Ollama (`192.168.178.68:11434` bzw. `127.0.0.1:11434`) oder ein Cloud-Modell (`vertex_adc` / `GEMINI_API_KEY` / VS-Code-Provider). Zwei Modelle teilen sich niemals denselben Token-Stream.
- **Auf System-, Agenten- und Workflow-Ebene: echte Zusammenarbeit im Hybrid-Verbund.** Verschiedene Knoten, Aufgaben oder Nachrichtenschritte greifen ineinander, sodass lokale GPUs Routine-, Log- und Datenschutzlast abfangen, während die Cloud tiefe Architektur-, Planungs- oder Multimodal-Schritte übernimmt.

#### Entscheidungslogik in [`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py) (`select_route()`)

```mermaid
flowchart TD
    S["Start: Anfrage an hybrid_llm_router.py (task_tier, workload)"] --> C{"--tier cloud?"}
    C -- "Ja" --> V{"prefer_vertex und vertex_adc vorhanden (oder kein Key)?"}
    V -- "Ja" --> VNODE["Ziel: vertex_adc (Projekt gen-lang-client-0668043276, europe-west3)"]
    V -- "Nein (GEMINI_API_KEY gesetzt)" --> GKEY["Ziel: gemini_api_env (GEMINI_API_KEY)"]
    C -- "Nein (auto oder local)" --> PI["StrikerPi :8080/health abfragen (simrig_mode)"]
    PI --> SR{"mode != LIVE_RACE und SimRacer :11434 online?"}
    SR -- "Ja" --> SRO["Ziel: simracer_ollama (general: gemma4:12b / code: qwen2.5-coder:14b)"]
    SR -- "Nein" --> LP{"Laptop :11434 online?"}
    LP -- "Ja" --> LPO["Ziel: laptop_ollama (general: gemma4:e4b / code falls vorhanden: qwen2.5-coder:7b)"]
    LP -- "Nein" --> AUTO{"--tier auto?"}
    AUTO -- "Ja" --> V
    AUTO -- "Nein (--tier local)" --> OFF["Ziel: offline (garantiert kein Cloud-Abfluss)"]
```

#### Die 4 konkreten Kooperationsmuster im Setup

| Muster | Wie lokal &amp; Cloud zusammenspielen | Nutzen für das SimRig / Git-Labor |
| :--- | :--- | :--- |
| **1. Automatische Kaskade &amp; Failover (`--tier auto`)** | Router wählt im Engineering-Betrieb `simracer_ollama`, weicht bei `LIVE_RACE` auf `laptop_ollama` aus und eskaliert ohne aktives Ollama automatisch auf `vertex_adc`. | Unterbrechungsfreier Betrieb auch unterwegs, ohne VR-VRAM auf dem SimRacer anzutasten. |
| **2. Arbeitsteilige Pipeline (Edge-Vorfilter → Cloud-Synthese)** | Ein Skript oder lokaler Worker (`--tier local`) extrahiert/klassifiziert große Telemetrie-, `.ini`- oder Log-Mengen kostenfrei; nur das kompakte Ergebnis geht per `--tier cloud` an Gemini. Umgekehrt erstellt die Cloud den Plan, den lokale Skripte abarbeiten. | Minimiert Cloud-Tokenverbrauch, schont Quotas und hält Rohlogs lokal. |
| **3. Fließender Wechsel im VS-Code-Chat** | In `chatLanguageModels.json` stehen offizielle Cloud-Provider (`vendor: "gemini"`) neben lokalen Knoten (`vendor: "ollama-models"` über `ollama.ollama`). Pro Chat-Nachricht umschaltbar bei identischem Gesprächskontext. | Kurze Rückfragen kostenfrei mit Ollama, komplexe Diffs oder Architekturfragen direkt danach mit Gemini. |
| **4. Paralleler 5-Knoten-Betrieb** | Während am Laptop komplexer Code mit Antigravity / Vertex AI entsteht, nutzen `@sarah` (Archibald) oder `@rick` (StrikerPi) im `!= LIVE_RACE`-Betrieb parallel den SimRacer-Ollama-Endpunkt über LAN. | Saubere Lastverteilung auf zwei GPUs plus Cloud ohne gegenseitige Blockade. |

#### Praxis-Aufrufe von [`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py)

```powershell
# Reiner Diagnose- und Routen-Check (keine bezahlte API-Anfrage)
C:\Users\strik\.local\python-env\Scripts\python.exe labs\03_python\hybrid_llm_router.py --check

# Standard-Automatik für Code-Aufgaben (SimRacer qwen2.5-coder:14b -> Laptop -> Vertex ADC)
C:\Users\strik\.local\python-env\Scripts\python.exe labs\03_python\hybrid_llm_router.py --tier auto --workload code --prompt "Analysiere race.ini"

# Strikt lokal (bricht bei Offline mit status 'offline' ab, sendet niemals an Cloud)
C:\Users\strik\.local\python-env\Scripts\python.exe labs\03_python\hybrid_llm_router.py --tier local --prompt "Fasse die Session-Logs zusammen"

# Direkt in die Cloud über Vertex AI ADC oder alternativ über GEMINI_API_KEY
C:\Users\strik\.local\python-env\Scripts\python.exe labs\03_python\hybrid_llm_router.py --tier cloud --cloud-model gemini-2.5-pro --prompt "Erstelle einen Refactoring-Plan"
C:\Users\strik\.local\python-env\Scripts\python.exe labs\03_python\hybrid_llm_router.py --tier cloud --no-vertex --prompt "Kurzcheck via GEMINI_API_KEY"
```

#### Verbrauch, Quotas &amp; Reset-Zyklen (Überblick nach Provider)

| Anbieter / System | Verbrauchs- &amp; Quota-Übersicht | Reset-Zyklus &amp; Besonderheit |
| :--- | :--- | :--- |
| **Google Antigravity (`agy` CLI / IDE)** | Befehl `/usage` bzw. `/quota` öffnet das *Models &amp; Quota*-Panel für Gemini-, Claude- und GPT-Kontingente. | **Pro/Ultra:** Rolling-Refresh alle **5 Stunden** plus Wochenlimit · **Free:** wöchentlich. |
| **GitHub Copilot (VS Code)** | Klick auf das **Copilot-Status-Icon** in der Statusleiste oder `github.com/settings/billing` (*Metered usage → Copilot*). | Monatlicher Reset jeweils am **1. des Monats um 00:00 UTC**. |
| **Vertex AI ADC / Gemini API Key** | **Google Cloud Console** (Quotas &amp; Billing für `gen-lang-client-0668043276`) bzw. **Google AI Studio**. | Kein 5h-Reset; nutzungsbasierte Abrechnung mit RPM-/TPM-Ratenlimits. |
| **Lokales Ollama (`:11434`)** | `ollama ps` (aktuell im VRAM geladene Modelle) bzw. `hybrid_llm_router.py --check`. | **Unbegrenzt / kein Token-Limit / kein Reset** — nur lokal begrenzt durch GPU-VRAM. |

- **Grenze:** Der Router teilt eine *einzelne* Frage nicht selbstständig 50/50 auf lokal und Cloud auf, und im VS-Code-Chat wählst du das Modell bewusst pro Nachricht im Dropdown.

</details>

<details>
<summary><b>7. Verifizierter Live-Kommunikationscheck &amp; Netzwerk (23.11.2026)</b></summary>

1. **Telemetrie-Kette (`SimRacer` → `StrikerPi` → `Archibald`):**
   - `SimRacer-Telemetry-Sender` (`ac_telemetry_sender.py`) und `SimRacer-Lobby-Stream` (`:8090`) laufen, `SimRacer-Focus-Watchdog` läuft, Docker Desktop ist aus (ideal für 120 Hz VR).
   - `StrikerPi` (`192.168.178.86`): `mosquitto` (`:1883` MQTT, `:9001` WS, `persistence true`, `allow_anonymous true`), `telemetry-relay` (`:8080/health`, 50 Hz UDP-Eingang auf `:50005` mit verifiziertem Paketzähler +150 Pakete in 3 s), `caddy` (`:80`), `gitlabor-api` (`:8085`) und `rick-agent` alle `active`.
   - `Archibald` (`192.168.178.98`): Nach WoL durch SimRacer erwacht, `launch_pitwall.sh` hat Chromium Vollbild auf Workspace 1 (`http://192.168.178.86:8080/`, `active_clients: 1`) gestartet; `sarah-pitwall-telemetry` (UDP `:9996`) und `sarah-agent` sind `active`.
2. **StrikerPi LAN vs. WLAN:**
   - **LAN-Update (Live-Check 23.11.2026):** Ethernet-Interface **`end0`** ist nun per LAN verbunden (**`192.168.178.125`**, `metric 1024`) parallel zu `wlan0` (**`192.168.178.86`**, `5 GHz`, `-52 dBm`, `433 MBit/s`, `Power save: on`, `metric 1024`). Dienste (`ac_telemetry_sender.py`, Archibald und Router) adressieren derzeit noch `.86` bis zur Adressumstellung bzw. Route-Priorisierung; für produktiven MJPEG-/noVNC-Verkehr sollte komplett über `.125` (`end0`) geroutet werden.
3. **SMB-Freigaben &amp; Adressierung:**
   - SimRacer-Shares (`ac-sandbox`, `AssettoCorsa`, `C`, `D`) sind über `:445` erreichbar (`\\192.168.178.68\ac-sandbox` funktioniert; einen Share `ac-shared` gibt es nicht).
   - **Update (23.11.2026, Pitwall &amp; Policy-Trennung):** Die unveränderte Change-Freeze-Datei `approval_policy.json` (`AUTO`) bleibt unberührt. Die operative Steuerung auf dem SimRacer liegt jetzt zusätzlich in `C:\ac-sandbox\shared\agents\general-SIM\pitwall_control_policy.json` (`DELEGATED`, `agents_paused`, `gpu_background_allowed`, 5 `@light`-Kategorien), gebunden an `start_light_terminal.ps1`, `start_general_terminal.ps1` und die StrikerPi-Pitwall (`:8080`).
   - **DHCP-Drift auf Cyborg:** Cyborg hat aktuell `192.168.178.145` (alt in Skript-Checks: `.172`). Eine feste DHCP-Lease in der FRITZ!Box verhindert künftige SSH-Rückkanal-Timeouts.
   - **Geplanter Ausbaupunkt (auf später verschoben):** FRITZ!Box-Netzwerktrennung (aktuelles WLAN als isoliertes Gastnetz `192.168.179.0/24`, sicheres neues Heimnetz-WLAN + LAN für SimRig-Knoten unter Beibehaltung von `192.168.178.0/24`).

</details>

<details>
<summary><b>8. Verifizierte Testfahrt (`testdrive_20261123_070115`), VR-Fix &amp; `Antigravity`-Presets</b></summary>

Die erste Testfahrt wurde im 2-Ebenen-Verbund ([`record-simracer-testdrive.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/record-simracer-testdrive.ps1) auf SimRacer: `1.135` Ticks, `112` Events; [`monitor_testdrive_cyborg.py`](../../labs/03_python/monitor_testdrive_cyborg.py) auf VanstrikeCyborg: `411` Ticks) vollständig aufgezeichnet und in [`AUSWERTUNG_testdrive_20261123_070115.md`](../../Systemtests/Testdrive_testdrive_20261123_070115/AUSWERTUNG_testdrive_20261123_070115.md) ausgewertet:

- **Vorher-Befund (07:07–07:16 Uhr) &amp; VR-Ursache:** 7 `acs.exe`-Abstürze (`0xc0000374` Heap Corruption in `ntdll.dll`) unter älterem CSP `v0.2.11` (vor Update auf `v0.3.1/4302` um `07:17:56`), dazu ein schwarzes linkes Auge und &gt;356 `vrcompositor` `AcquireSync WAIT_TIMEOUT`-Timeouts durch Single Pass Stereo, VRS, Masking Stencil, FSR, Extra FX, `BACKGROUND_PAUSE=1` und `VSYNC=1`.
- **Angewendeter VR-Fix &amp; Backups auf SimRacer:**
  - Backup der 5 Original-INIs unter `C:\Users\Mike\Documents\Assetto Corsa\cfg\_backup_vrfix_20261123\`.
  - Korrigiert: `extension\vr_tweaks.ini` (`SINGLE_PASS_STEREO_REAL/ENABLED=0`, `USE_VRS=0`, `MASKING_STENCIL/ENABLED=0`, `VR_HUD/BASE_OFFSET=0, 0, 0`), `extension\dxgi_tweaks.ini` (`TRIPLE_BUFFERING=0`, `TRUE_BORDERLESS=0`, `BACKGROUND_PAUSE=0`), `extension\extra_fx.ini` (`BASIC/HBAO/SSLR=0`), `extension\graphics_adjustments.ini` (`FSR/ACTIVE=0`, `FFXCAS_PASS=0`, `EXTRAFX_INTEGRATION=0`), `video.ini` (`DOF=0`, `FXAA=0`, `TRIPLE_BUFFER/ENABLED=0`, `VSYNC=0`, `FULLSCREEN=0`, `1920x1080`).
- **Gesicherte Content-Manager-Presets `Antigravity`:**
  - `C:\Users\Mike\AppData\Local\AcTools Content Manager\Presets\Custom Shaders Patch Presets\Antigravity.ini`
  - `C:\Users\Mike\AppData\Local\AcTools Content Manager\Presets\Video Settings\Antigravity.cmpreset`
  - Archiv-Kopien in `C:\ac-sandbox\shared\presets_managed\antigravity\` (`Antigravity_CSP.ini`, `Antigravity_Video.cmpreset`).
- **Post-Fix-Testrunde (`PID 108064`, 07:31:03–07:34:46, `222,9 s`, `rss_formula_hybrid_x_2026` @ `lasvegas23`):**
  - `0` Abstürze; SteamVR `vrcompositor` lieferte **`15.169` Presents, `0` dropped frames, `0` reprojected frames** bei `90 Hz`-Ziel (`AvgApplicationCPUTimeMS: 7,93 ms`, `AvgApplicationGPUTimeMS: 9,68 ms`, Compositor CPU `0,58 ms` / GPU `0,08 ms`).
  - SimRacer-Ressourcen (`n=145` Samples): CPU Ø `51,2 %` (P95 `72,5 %`, Max `100 %`), RAM max. `21,78 GB` (`66 %`), RTX 5070 Ti GPU Ø `56,9 %` (P95 `92 %`, Max `97 %`), VRAM max. `13.325 / 16.303 MB`, Temp max. `73,98 °C`, Power max. `284,4 W`.
- **Nächste Tuning-Hebel aus den Logs:**
  1. **VIVE Hub DP `Driver FPS: 45` &amp; `HAGS: On`:** Reduzierte Render-FPS (`CpuRenderTime 8,6–10,3 ms`) und rund 70 `AcquireSync WAIT_TIMEOUT`-Warnungen → Windows **HAGS** deaktivieren.
  2. **Windows Defender (`MsMpEng`):** `526,64` CPU-Sekunden und max. `462,5 MB` RAM (aktuell nur 1 `ExclusionPath`) → Ausschlüsse für Steam/`assettocorsa`, `Documents\Assetto Corsa` und `VIVE Hub` ergänzen.
  3. **Bildschärfe-Reserve:** `ANISOTROPIC=8` oder `16` (`video.ini`) und Standalone-CAS (`FFXCAS_PASS=1` mit `FSR/ACTIVE=0`) testen.
  4. **StrikerPi `LIVE_RACE` (`Local\acpmf_static`):** `ac_telemetry_sender.py` hielt `acpmf_static` offen und störte das CSP-Mapping (`0` `LIVE_RACE`-Ticks trotz Ø `48,45 Hz` UDP-Versand).
  5. **Replay-Handoff (`replay\temp\`):** AC speicherte `AC_231126-073444_O_rss_formula_hybrid_x_2026_lasvegas23_.acreplay` (`5,43 MB`, `14.041` Frames) in `replay\temp\` (`manage-simracer-session.ps1` künftig auf `replay\temp\` erweitern).

</details>

<details>
<summary><b>9. SimRacer 1-zu-1 VS-Code-Sync, Pitwall-Steuerungskonsole (<code>:8080</code>), Light-Mandat &amp; Altlasten-Archiv</b></summary>

- **SimRacer VS-Code-Bereinigung &amp; Parity-Sync (kein SMB-SQLite-Sharing):**
  - Auf `SimRacer` (`Mike`) wurden `19` Proxy-/Gateway-/Wrapper-Extensions deinstalliert und `6` offizielle Extensions (`google.geminicodeassist`, `google.google-antigravity`, `google.gemini-cli-vscode-ide-companion`, `openai.chatgpt`, `openai.codex-audio`, `eamodio.gitlens`, `vscode-icons-team.vscode-icons`, plus bestehendes `ollama.ollama`) auf exakt **`27`** identische Extensions verifiziert.
  - Backups in `C:\Users\Mike\AppData\Roaming\Code\User\_mcp_backups_20261123` (`SimRacer`) und `C:\Users\strik\AppData\Roaming\Code\User\_mcp_backups_20261123_sync` (`VanstrikeCyborg`).
  - Identische Sync-Sperrlisten auf beiden PCs: `26` IDs in `settingsSync.ignoredExtensions` und `17` Keys in `settingsSync.ignoredSettings` (`python.defaultInterpreterPath` auf Laptop von `-python.defaultInterpreterPath` korrigiert); `simracer.code-workspace`, `chatLanguageModels.json` (`"Ollama"` @ `127.0.0.1:11434`), `User/mcp.json` (`geminiDocs`, `microsoft-learn`, `chrome-devtools`, `nvidia-app`), `C:\ac-sandbox\.vscode\mcp.json` (`local-workspace-filesystem`), `C:\local_Simracer\.vscode\settings.json` (`{}`) und `git-labor.code-workspace` (`"ollama.ollama"`) bereinigt.
  - **Nachzug Extension-Empfehlungen &amp; Copilot-MCP-Discovery (`17:04–17:17 Uhr`):**
    - Auf beiden PCs (`VanstrikeCyborg` und `SimRacer`) in `User/settings.json` `"extensions.ignoreRecommendations": true` und `"extensions.showRecommendationsOnlyOnDemand": true` gesetzt; veraltete Empfehlungs-IDs entfernt aus `C:\local_Cyborg\.vscode\extensions.json` (`lpyedge.gemini-cli-mcp`, `tcchan.gemini-code`, `printfn.gemini-improved`), `assetto-corsa-content.code-workspace` (`printfn.gemini-improved`) sowie auf `SimRacer` aus `C:\ac-sandbox\.vscode\extensions.json` (inkl. Junction `D:\ac-sandbox`) und `D:\git-labor\.vscode\extensions.json`.
    - **Data-Cloud-MCP-Leck in VS Code Chat abgestellt:** VS Code las über den aktiven Standardwert `"copilot": true` in `chat.mcp.discovery.enabled` automatisch `C:\Users\strik\.copilot\mcp-config.json` (`copilot.null.*` mit `12` `datacloud_*_remote`-Altlasten + `nvidia-app`/Figma etc.) ein. Durch `"copilot": false` in `chat.mcp.discovery.enabled` auf beiden PCs wird diese Auto-Discovery unterdrückt (die Datei `.copilot\mcp-config.json` selbst bleibt Windows-ACL-geschützt und kann bei Bedarf manuell für die Copilot-CLI bereinigt werden).
- **Pitwall-Steuerungskonsole (`http://192.168.178.86:8080/`, `telemetry_relay.py v1.5.0`):**
  - Neue Navigationsleiste (`🏁 Telemetrie` $\leftrightarrow$ `🛡️ Agenten & Light`), **`🎙️ Antigravity Sprachchat`**-Button (`https://antigravity.google`), globale Schalter für **Alle Agenten pausieren** (`agents_paused`), **GPU &amp; Hintergrundarbeit** (`gpu_background_allowed` mit Live-RTX-5070-Ti-`nvidia-smi` &amp; Ollama-Status), **Not-Aus**, **`🤖 Einzel-Agenten-Steuerung`** (`agent_states`: `general`, `light`, `rig`, `dark`, `sarah`, `rick` jeweils einzeln schaltbar auf `active` | `paused` | `disabled`) sowie 5 `@light`-Delegationskategorien, Freigabe-Warteschlange (`/api/approvals/*`) und Audit-Log.
  - **NotebookLM-Referenzquelle:** Vollständige Bedienungs- und Schnittstellenreferenz unter [`PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md`](./PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md).
- **Agenten-Terminals, Cross-Agent-Schreibschutz, `context_subset` &amp; `weight_score` live ausgerollt (`23.11.2026, 23:07 Uhr`):**
  - **Sauberes ASCII-Header-Rendering &amp; Live-Pitwall-Gate in allen 5 Terminals:** `start_general_terminal.ps1`, `start_light_terminal.ps1`, `start_rig_terminal.ps1`, `start_dark_terminal.ps1` und `start_sarah_terminal.ps1` rendern den mehrzeiligen ASCII-Header zeilenweise mit `$esc[2K`-Padding (keine Geisterzeichen rechts neben dem Banner) und zeigen direkt darunter `Pitwall-Gate: Modus=... | Verbund=... | GPU-BG=...` inkl. Hotkeys (`pause`, `resume`, `auto`, `delegated`, `manual`, `ok`, `nein`). Alle 9 Dateien sind per `SHA256` mit `\\192.168.178.68\ac-sandbox\shared\...` synchronisiert.
  - **Cross-Agent-Guard &amp; Action-Whitelist:** Weder über `Send-SimAgentTask.ps1` noch über `sim_agent_bridge.py`, `start_light_terminal.ps1`, `runner.ps1` oder `rick_worker.py` darf ein Agent eigene oder fremde `.agent.md`-, `SKILL.md`-, `AGENTS.md`-, Policy-, Workspace- oder Worker-Skripte ändern (`RunScript` auf SimRacer ist auf `shared\scripts\*.ps1` eingeschränkt).
  - **Anti-Halluzination (`context_subset` + `memory_scope`) &amp; MQTT-Wakeup:** `Send-SimAgentTask.ps1` und `sim_agent_bridge.py` weisen jedem Auftrag automatisch das passende `context_subset` sowie `memories/sandbox` (`@dark`) vs. `memories/host/<agent>` zu und triggern parallel zum SMB-Share Mosquitto MQTT (`agents/<target>/inbox` auf `:1883`).
  - **Prädiktives Ressourcen-Dispatching (`weight_score` &amp; `High-Weight Queue`):** [`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py) berechnet vorab deterministisch `weight_score` (`low`, `medium`, `high`) und parkt schwere Aufträge während `LIVE_RACE` bei erschöpftem Cloud-Budget in `Systemtests/high_weight_queue/`.
  - **Sandbox (`@dark`) Offline-Ollama, Read-Only Host-Mounts &amp; Entfernung der Sarah-Kopie (`23.11.2026, 23:18 Uhr`):**
    - **Read-Only Host-Festplattenzugriff auf SimRacer vervollständigt:** In `C:\ac-sandbox\docker-compose.simracer.yml` auf dem SimRacer fehlten bislang die 5 `:ro`-Mounts aus `docker-compose.yml`. Beide Dateien sind jetzt 1:1 synchronisiert (`Original_AC_Content:ro`, `Original_AC_Settings:ro`, `Original_AC_Replays:ro`, `Original_AC_Screens:ro`, `Original_AC_Downloads:ro` sowie `D_SteamLibrary`), sodass `@dark` Pakete und Fahrzeuge direkt von der Host-Platte im Content Manager installieren kann, ohne Originaldaten zu überschreiben.
    - **Offline-Ollama-Anbindung für `@dark`:** `runner.ps1`, `start_dark_terminal.ps1` und `bootstrap-guest.ps1` binden `@dark` direkt an den lokalen SimRacer-Ollama-Server (`http://192.168.178.68:11434` bzw. `http://host.lan:11434` mit `qwen2.5-coder:14b` und `gemma4:12b`) an. Damit arbeitet `@dark` komplett ohne Internetzugang im lokalen Container-Netz.
    - **Redundante Sarah-Kopie aus der Sandbox entfernt:** `AgentTerminal_Sarah` wurde aus `launch_guest_terminals.ps1`, `bootstrap-guest.ps1` und `start-sandbox.ps1` entfernt (und `start_sarah_terminal.ps1` im Sandbox-Share deaktiviert), da `@sarah` produktiv und nativ auf `Archibald` (`192.168.178.98`, `sarah-agent.service` &amp; `sarah-pitwall-telemetry.service`) läuft.
  - **Live-Stream- &amp; Sandbox-720p-Tuning (-5 % Sicherheitsreserve), TV-Auto-Regie &amp; `@sarah` Cyborg-GPU-Offload (`23.11.2026, 23:41 Uhr`):**
    - **Sandbox 720p Low-Latency Replay:** `runner.ps1` und `bootstrap-guest.ps1` konfigurieren `video.ini` im Windows-11-Gast automatisch auf `1280x720` (`30 FPS Cap`, `AASAMPLES=0`, `SHADOW_MAP_SIZE=0`, `MIRROR/SIZE=0`, `extra_fx=0`), wodurch 3-Sekunden-Standbilder bei Replays eliminiert werden.
    - **Pitwall Lobby-Streams (`:8090` $\rightarrow$ `:8080`):** `sim_stream_server.py` und `telemetry_relay.py` unterstützen jetzt direkte Kamera-Umschaltung (`📺 TV (F3)`, `🏎️ Cockpit (F1)`, `🎬 Action (F6)`, `🔀 Mix (F2)`, `🎥 Auto-Regie` im 18s-Takt) sowie **`⛶ Video-Vollbild`** bei 5 % Sicherheitsreserve unter dem Limit (`Eco: 13 FPS @ 800p`, `Standard: 18 FPS @ 912p`, `Flüssig: 22 FPS @ 960p`).
    - **`@sarah` Cyborg-GPU-Mitnutzung &amp; Reservierungs-Sperre (`sarah_cyborg_gpu_allowed`):** Während VR-/Rennsessions auf dem SimRacer bleibt die RTX 5070 Ti zu 100 % für VR geschützt; `sarah_worker.py` auf `Archibald` lagert KI-Berechnungen dann automatisch auf die **RTX 5060 (`gemma4:e4b`)** des `VanstrikeCyborg`-Laptops (`0.0.0.0:11434`) aus. Über den neuen Pitwall-Schalter **`💻 Cyborg-Laptop GPU fuer @sarah: ERLAUBT / 🔒 RESERVIERT (Nur Du am Laptop)`** lässt sich dieser Zugriff jederzeit mit einem Tipp unterbinden, wenn der Laptop exklusiv für eigene Arbeit genutzt wird.
- **`[ENTFERNT / ARCHIVIERT – 23.11.2026]`:** Alle `CLIProxyAPI` (`:8317`), `llm-gateway` (`:8420`), `antigravityCopilot`, `acpHub`, `mcp_proxy.js`, `"Google 2"` sowie `19` Wrapper-Extensions sind entfernt und in den Modulen als Archiv markiert.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Testfahrt-Checkliste &amp; Freigabe prüfen:** Führe die komplette 6-Schritte-Checkliste (VS Code → Agenten-Terminals → Sandbox → native Testfahrt mit Auto-Watchdog) in [system-letztstand-ollama-leitstand-2026-11-23.md](../../../assetto-corsa-content/docs/03_agenten_system/system-letztstand-ollama-leitstand-2026-11-23.md) durch und prüfe nach dem nächsten Tuning-Lauf in [`AUSWERTUNG_testdrive_20261123_070115.md`](../../Systemtests/Testdrive_testdrive_20261123_070115/AUSWERTUNG_testdrive_20261123_070115.md) die Effekte von HAGS-Off und Defender-Exclusions.
2. **VS-Code-Reload, Settings Sync &amp; Hybrid-Routing prüfen:** Führe in VS Code `Developer: Reload Window` (bzw. `Ollama: Refresh Models`) und einmal `Settings Sync: Sync Now` aus; verifiziere anschließend beide lokalen Modi mit `C:\Users\strik\.local\python-env\Scripts\python.exe labs\03_python\hybrid_llm_router.py --tier auto --workload code --check`.
3. **Router im `LIVE_RACE`-Failover prüfen:** Vergleiche die `hybrid_llm_router.py --check`-Routenwahl im Zustand `PITBOX_SETUP` (`simracer_ollama`) vs. `LIVE_RACE` (`laptop_ollama`).
4. **StrikerPi `.125` &amp; Remote-Sync angleichen:** Stelle Dienste bei Bedarf schrittweise von StrikerPi WLAN (`.86`) auf LAN `end0` (`.125`) um, synchronisiere `rick_worker.py`/`sarah_worker.py` und pulle auf `SimRacer` `D:\git-labor` nach dem Push vom Laptop.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

- **Nachfolge-Protokoll (24.11.2026 &amp; Nacharbeiten-Register):** [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md`](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-24.md)
- **Testfahrt-Auswertung (`testdrive_20261123_070115`):** [`AUSWERTUNG_testdrive_20261123_070115.md`](../../Systemtests/Testdrive_testdrive_20261123_070115/AUSWERTUNG_testdrive_20261123_070115.md)
- **Testfahrt-Recorder &amp; Observer:** [`record-simracer-testdrive.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/record-simracer-testdrive.ps1) · [`monitor_testdrive_cyborg.py`](../../labs/03_python/monitor_testdrive_cyborg.py)
- **AC-Workspace-Letztstand &amp; Testfahrt-Checkliste (Abschnitt 6):** [`system-letztstand-ollama-leitstand-2026-11-23.md`](../../../assetto-corsa-content/docs/03_agenten_system/system-letztstand-ollama-leitstand-2026-11-23.md)
- **Vorgänger-Protokoll (11./12./14.11.2026):** [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-11.md`](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-11.md)
- **Hybrid-LLM-Router:** [`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py)
- **SSH- &amp; Queue-Dispatch:** [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) · [`sim_agent_bridge.py`](../../labs/03_python/sim_agent_bridge.py) *(frühere `Invoke-SimAgentSsh.ps1` am 28.11.2026 entfernt)*
- **Ollama-Setup &amp; Watchdog:** [`setup-ollama-node.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/setup-ollama-node.ps1) · [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1)
- **Leitstand-Persistenz:** [`launch_general_host_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/launch_general_host_terminal.ps1) · [`connect_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/connect_general_terminal.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

- **ToS-Bereinigung &amp; MCP-Konsolidierung:** Keine inoffiziellen OAuth-/LLM-Proxys (`:8317`, `llm-gateway`, `aicode-consumers`), sondern Ollama lokal + offizielles Google SDK mit Vertex ADC (`gen-lang-client-0668043276`); `26` Proxy-/Gateway-/Wrapper-Extensions sind auf beiden PCs über `settingsSync.ignoredExtensions` gesperrt (`19` auf SimRacer deinstalliert), `27` offizielle Extensions vereinheitlicht, `settings.json` (`ignoreRecommendations`/`showRecommendationsOnlyOnDemand` + `chat.mcp.discovery.enabled.copilot: false`), `simracer.code-workspace`, `extensions.json` &amp; `chatLanguageModels.json` bereinigt und MCP auf **`6`** Server auf dem Laptop bzw. sauber bereinigte Server auf SimRacer verschlankt (`127.0.0.1:8317` gehört legitim zu `agy.exe`).
- **Live-Ollama-Verbund (`v0.40.16`):** Beide Endpunkte laufen persistent als ScheduledTask (`Ollama-Server-Laptop` mit `gemma4:e4b`; `Ollama-Server-SimRacer` auf `D:\OllamaModels` mit `gemma4:12b` + `qwen2.5-coder:14b` &amp; `-Program`-Firewall-Freigabe ohne Auto-Block); `hybrid_llm_router.py --check` routet live grün.
- **Testfahrt `testdrive_20261123_070115` &amp; VR-Fix:** Nach Korrektur von 5 AC-/CSP-INIs (`_backup_vrfix_20261123`) lief `PID 108064` (`222,9 s`) mit `0` Abstürzen und `15.169` Presents / `0` dropped frames; Einstellungen als CM-Presets **`Antigravity`** (`.ini` + `.cmpreset`) gesichert.
- **Change-Freeze &amp; Persistenz:** Geschützte Agenten-/Policy-/Workspace-/VS-Code-Dateien niemals ohne Diff-Vorschau + Nutzer-Freigabe ändern; `AgentTerminal_General`, `Ollama-Server-Laptop` und `Ollama-Server-SimRacer` laufen über ScheduledTasks eigenständig weiter.
- **Live-Netz &amp; Optimierungspunkte:** StrikerPi hat zusätzlich LAN **`end0` (`192.168.178.125`)** aktiv; für noch ruhigere VR-Frametimes stehen HAGS-Off, Defender-Exclusions (`MsMpEng` 526 s), `ANISOTROPIC`/CAS, `Local\acpmf_static`-Handling und `replay\temp\` an.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md">Letztstand 29.11.</a></div>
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
<li>├─ <a href="../05_Agents/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">06 • Multi-Workspace Netzwerk &amp; 7-Rollen-Verbund</a></li>
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md">Stand 28.11. (Labs 06/07, Cleanup &amp; KN5-Fix)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md">Letztstand 29.11. (Sandbox step0–3, Doku-API &amp; Terminals)</a></li>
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
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
