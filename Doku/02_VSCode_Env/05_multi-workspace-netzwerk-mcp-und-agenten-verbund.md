# Modul 2.5: 5-Knoten-Verbund, 7-Rollen-Registry & Parity

- **Thema:** 5-Knoten-Topologie (`VanstrikeCyborg`, `SimRacer`, `ac-win11-sandbox`, `StrikerPi`, `Archibald`), `git-labor.code-workspace` (5 Repos), ausgegliederter AC-Doku-Teilband (`docs/`), kanonische 7-Rollen-Registry (`FrozenAgentCore`), GPU-Betriebsprofile (`RTX 5060` vs. `RTX 5070 Ti`), 50-ms-Handshake, XOR-Mutex & Test-Suite `T1`–`T7`
- **Autor:** Michael Stürmer
- **Datum:** 04.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (02 VS Code &amp; MCP)</b></summary>

**Zentrale:** [🏠 Startseite](../../README.md) › [📚 Doku-Index](../README.md) › [🧩 02_VSCode_Env](./README.md) · **Vorheriges:** [04 • Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md) · **Nächstes:** [🧩 Übersicht 02_VSCode_Env](./README.md)

**Alle Module in `02_VSCode_Env/`:**
- [01 • VS Code Architektur, Sprachserver (LSP) & Remote](./01_vscode-architektur-lsp-und-remote.md)
- [02 • Git, GitHub Workflow & Multi-Root Workspaces](./02_git-github-und-multi-root-workspaces.md) · `Workspace`
- [03 • MCP-Server, Ollama (:11434) & Ports (Archiv: Proxy)](./03_mcp-server-localhost-proxy-und-ports.md) · `mcp.json`
- [04 • Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md)
- 👉 **[05 • 5-Knoten-Verbund, 7-Rollen-Registry & Parity](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)** *(aktuell)*

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

---

<details>
<summary><b>Lernziele</b></summary>

Nach der Durcharbeitung dieses Moduls kannst du:
1. Die **5-Knoten-Topologie** (`VanstrikeCyborg`, `SimRacer`, `ac-win11-sandbox`, `StrikerPi`, `Archibald`) inklusive Hardware-Realität (`12c/24t` auf `SimRacer`, `90 Hz` VR, `4 vCPU / 10G RAM` Sandbox) und **NetBird-Mesh** (`100.95.101.63` ↔ `100.95.181.226`) exakt beschreiben.
2. Den Multi-Root-Leitstand [`git-labor.code-workspace`](../../git-labor.code-workspace) (5 Repos, `docker.context: "simracer"`, `antigravity.serverPort: 0`, `10` Agenten-Tasks) vom `assetto-corsa-content`-Workspace (`10` Infra-Tasks, leere `mcp.json`) sauber abgrenzen.
3. Die kanonische **7-Rollen-Registry** (`agent_registry.json`), den Strukturvertrag **`FrozenAgentCore` & `AgentCharacter`** (`AGENTS.md` §5) sowie die Host-vs.-Sandbox-Trennung mit **50-ms-Handshake** und **XOR-Mutex** anwenden.
4. Den verifizierten Letztstand **`T1`–`T7` (`PASS`)**, den **Host-4K-Replay (`119,98 FPS`)**, den **VR-/Voice-Stand `02.12.2026`** (`90 Hz` VR-Fix, `:8092` Queue/Flush, Parakeet-TDT-STT, Cyborg `.145` Failover), den **StrikerPi-Leitstand `v2.0.0`** (`52` Routen, `leitstand.db` `SCHEMA_VERSION=2`) und bekannte Diagnosen (wie `-StatusOnly` TCP-Check vs. aktiver Worker) sicher handhaben.

</details>

---

<details open>
<summary><b>Kernkonzepte</b></summary>

In einer verteilten Industrieanlage übernimmt jede Station eine fest umrissene Aufgabe — Engineering-PC (PG/TIA-Leitstand), Fertigungszelle, Prüfstand-Sandbox, zentraler Historian/Leitserver und Build-Knoten. Genau nach diesem Prinzip arbeitet der Multi-Workspace- und Agenten-Verbund (Stand **02.12.2026**). *(Hinweis zur Abgrenzung: Dieses Modul behandelt die VS-Code-, Netzwerk-, Port- und Parity-Sicht; tiefe Orchestrierungs-Protokolle liegen in [Modul 06 der Rubrik `05_Agents`](../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md) und im [Changelog 02.12.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md).)*

<details>
<summary><b>1.1 Die 5-Knoten-Topologie & verifizierte Hardware-Realität (02.12.2026)</b></summary>

| Knoten | Rolle & Host / Adresse | Verifizierte Hardware- & Laufzeit-Spezifikation | Zuständige Agenten |
| :--- | :--- | :--- | :--- |
| **1. `VanstrikeCyborg`** | IDE-Leitstand & Primär-Failover (`WLAN: 192.168.178.145`, `LAN: .172`, `NetBird: 100.95.101.63`) | MSI Cyborg 15 (`MS-15Q3`), Core 7 `240H`, `16 GB DDR5`, RTX 5060 `8 GB`, Laufwerke **`C:\`** (NVMe, Modelle unter `C:\Users\strik\.ollama\models`) + **`G:\`** (Google Drive Desktop), `OLLAMA_HOST=0.0.0.0:11434`, Task `\Ollama-Server-Cyborg` (`qwen3.5:4b`, `gemma4:e4b`) | **`General Cyborg` (`@cyborg`)** |
| **2. `SimRacer` (Host)** | 3D-Sim, VR & Primär-GPU (`192.168.178.68`) | **Echte 12 Kerne / 24 Threads** (im `T2a`-Audit bestätigt: **kein** `bcdedit numproc`-Cap), RTX 5070 Ti (`C:\OllamaModels`: `qwen3.5:9b`, `qwen2.5-coder:14b`, `gemma4:12b`, `KEEP_ALIVE="-1"`), **90 Hz** SteamVR (`VSYNC=0`), `vr_radio_bridge` (`:8092` mit Queue-Worker & `POST /flush`) | **`@light`**, **`@rig`** |
| **3. `ac-win11-sandbox`** | Isolierte AC-Test-VM (`docker-compose.yml` auf `SimRacer`) | `CPU_CORES: "4"` (`cpus: 4.5`), `RAM_SIZE: "10G"` (`mem_limit: 12g`), D3D11 WARP, CM (`AppIdStarter`) & CSP Core (`ENABLED=1`), `1920x1080` Borderless `step0`–`step3`, Ports `8006` / `3390:3389` / `2222:22` | **`@dark`** |
| **4. `StrikerPi`** | Zentrales Drehkreuz & DB (`192.168.178.86`, `end0: .125`, `NetBird: 100.95.181.226`) | `telemetry_relay.py v2.0.0` (**52 Routen**, `:8080`), SQLite `leitstand.db` (`SCHEMA_VERSION=2`, `WAL` + `FTS5`), Caddy (`:80`/`:8085`), MQTT (`:1883`/`:9001`), Bare-Git (`/srv/git/simrig.git`), GPIO-14/UART-Lüfter | **`General Sim` (`@general-sim`)**, **`@rick`** |
| **5. `Archibald`** | Pitwall & Voice-Knoten (`192.168.178.98`, Arch Linux / Omarchy) | IdeaPad 5: `sarah_chat.py` + `voxtype` (**Parakeet-TDT-STT `1,013 s`**), `pitwall_vad`, Chromium Kiosk (`GOOGLE_API_KEY=no`), Opt-in `sarah_gemini_live.py`, UDP `:9996` | **`@sarah`** (`Sarah Coach`) |

```mermaid
flowchart LR
    C["VanstrikeCyborg (@cyborg, .145 / 100.95.101.63)"] --- S["StrikerPi Leitstand v2.0.0 (@general-sim, @rick, :8080, 192.168.178.86)"]
    S --- H["SimRacer Host (@light, @rig, 192.168.178.68)"]
    H --- D["ac-win11-sandbox (@dark, :2222 / :3390 / :8006)"]
    S --- A["Archibald Omarchy (@sarah, 192.168.178.98)"]
    C -. "Ollama :11434 / SSH -ClientMode" .-> H
```

</details>

<details>
<summary><b>1.2 Leitstand git-labor.code-workspace (5 reale Repos, 10 Tasks & Sync-Parity)</b></summary>

Die Multi-Root-Datei [`git-labor.code-workspace`](../../git-labor.code-workspace) bündelt auf `VanstrikeCyborg` exakt **5 reale Workspace-Ordner** (Master-Struktur am Laufwerk) und definiert die globalen Leitplanken des Verbunds:
1. `1_Git-Labor` (`c:\Users\strik\git-labor`, `mestuermer-svg/first`) — Übergeordnete Gesamtdokumentation (`Doku/`), Labs (`01`–`07`), Agenten-Profile und Steuerskripte
2. `2_Local-Cyborg` (`C:\local_Cyborg`, `mestuermer-svg/local_Cyborg`) — Lokale Cyborg-Systemdokumentation & Hardware-Notizen
3. `3_AC-CM-CSP-Lab` (`c:\Users\strik\ac-cm-csp-sandbox`, `mestuermer-svg/ac-cm-csp-sandbox`) — Modulares Assetto-Corsa-/CM-/CSP-Konfigurationsarchiv
4. `4_Assetto-Corsa-Content` (`c:\Users\strik\assetto-corsa-content`, `mestuermer-svg/assetto-corsa-content`) — Ausgegliederter SimRacing-Workspace (eigenes [`assetto-corsa-content.code-workspace`](../../../assetto-corsa-content/assetto-corsa-content.code-workspace), `ac-sandbox` & fokussierter Doku-Teilband `docs/`)
5. `5_StrikerPi-Hub` (`c:\Users\strik\strikerpi-hub`, `strikerpi/simrig.git`) — Telemetry Relay `v2.0.0`, `agent_registry.json`, `leitstand_db.py` & Pitwall-Web-UI *(ein eigener Ordner `pitwall-ui` existiert auf dem Laufwerk nicht)*

**Wichtige Workspace-, SSH- & User-Einstellungen (`02.12.2026`):**
- `"docker.context": "simracer"` — Docker-Befehle aus VS Code zielen standardmäßig auf den Remote-Daemon des `SimRacer`.
- `"antigravity.serverPort": 0` — Dynamische Port-Vergabe (kein statischer Konflikt auf `8317`).
- `"inlineChat.defaultModel": "gemma4:e4b (ollama-models)"` — Schnelles lokales Inline-Modell (benötigt laufendes Ollama auf Cyborg via `\Ollama-Server-Cyborg`); Standard-Chat in `User\settings.json` auf `ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b`.
- `"google.cloud.project": "gen-lang-client-0668043276"` (`europe-west3`), Read-Only GitHub MCP (`enabled`, `lockdown`, `readonly`: `true`), `"markdown.styles": [".vscode/doku-minimap.css"]`.
- **Bereinigte Task-Liste (`10` Tasks):** `Start All`, `Agent-Terminals Menü`, `@cyborg`, `@general-sim`, `@light`, `@rig`, `@sarah`, `@dark`, `@rick`, `Aktives PS-Skript` (`5` Terminal-Profile + `-ClientMode`).
- **SSH-Alias (`~/.ssh/config`):** `Host strikerpi pi4 general-sim` verweist direkt auf `192.168.178.86` (`User root`), während `Host vanstrikecyborg` lokal auf `127.0.0.1` bleibt; `~/.copilot/agents` ist per `chat.agentFilesLocations` direkt in `git-labor.code-workspace` eingebunden.
- **Settings-Sync-Entkopplung (`User\settings.json`):** **`25`** Einträge in `settingsSync.ignoredExtensions` und **`17`** Schlüssel in `settingsSync.ignoredSettings` verhindern, dass hostspezifische GPU-/MCP-/Tunnel-Parameter zwischen Laptops/Stationen überschrieben werden; globale Flags gelten via `workbench.settings.applyToAllProfiles` auch im Agents Window (`profiles/builtin/agents`).

</details>

<details>
<summary><b>1.3 Ausgegliederter AC-Workspace &amp; Doku-Architektur (Master vs. Teilband)</b></summary>

Während [`git-labor.code-workspace`](../../git-labor.code-workspace) als Leitstand mit der **allumfassenden Hauptdokumentation ([`git-labor/Doku/`](../README.md))** dient, bündelt [`assetto-corsa-content.code-workspace`](../../../assetto-corsa-content/assetto-corsa-content.code-workspace) fokussiert die zwei SimRacing-Repos (`1_Assetto-Corsa-Content` + `2_AC-CM-CSP-Sandbox`):
- **Gezielte Doku-Ausgliederung & Integration:** `git-labor/Doku/` bleibt das übergeordnete Gesamtarchiv über alle `7` Fachrubriken. [`assetto-corsa-content/docs/`](../../../assetto-corsa-content/docs/README.md) enthält ausgegliedert ausschließlich die für SimRacing, Hardware, VR-Betrieb & Sandbox relevanten Fachdokumente (`01_simracer_architektur/`, `02_docker_sandbox/`, `03_agenten_system/`) — bleibt aber per Navigation, Abschnitt 8 im `Doku/README.md` und dem gemeinsamen KI-Wissensindex ([`build_docs_knowledge_index.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py) $\rightarrow$ `/api/docs/*`) fest in `git-labor` integriert.
- **`assetto-corsa-content/.vscode/mcp.json`:** Bewusst leer (`{"servers": {}}`), damit Worker auf der Simulationsebene kein unnötiges MCP-Budget verbrauchen.
- **`assetto-corsa-content/.vscode/tasks.json`:** Bietet **10 dedizierte Infrastruktur-Tasks** für Build-, Sandbox- und Content-Läufe.
- **`ac-sandbox/docker-compose.yml`:** Bindet Host-Daten strikt getrennt ein — `Native_AC_cfg` les-/schreibbar (`:rw`), `Original_AC_*` schreibgeschützt (`:ro`), plus `D_Backups` und `D_SteamLibrary`.
- **Legacy-Bereinigung (`28.11.2026`):** `79` veraltete Dateien wurden entfernt, `26` Backups sauber archiviert und `AgentTerminal_General` (`D3`) als laufender Service stabilisiert.

</details>

<details>
<summary><b>1.4 Vollständige Port- & Mesh-Matrix (02.12.2026)</b></summary>

| Host / Container | Port / IP | Dienst & Protokoll | Verbund-Funktion |
| :--- | :--- | :--- | :--- |
| **`VanstrikeCyborg`** | `127.0.0.1:11434` & `192.168.178.145:11434` | Ollama `0.40.18` (`C:\Users\strik\.ollama\models`, Task `\Ollama-Server-Cyborg`) | Lokales Inline-/Chat-Modell & primäres Dual-GPU-Failover (`qwen3.5:4b`, `gemma4:e4b`) |
| **`VanstrikeCyborg`** | `127.0.0.1:13508` | NVIDIA App MCP (`/mcp`) | Lokale GPU-Diagnose (via `"tools": []` gedrosselt) |
| **`VanstrikeCyborg`** | `100.95.101.63` | NetBird WireGuard Overlay | Sicherer Mesh-Tunnel zum `StrikerPi` (`100.95.181.226`) |
| **`SimRacer` Host** | `192.168.178.68:11434` | Ollama RTX 5070 Ti (`C:\OllamaModels`, `KEEP_ALIVE="-1"`) | Primär-Inferenz (`qwen3.5:9b` `5.622 MiB`, `num_ctx=16384`; Entladung bei VR/Live-Race) |
| **`SimRacer` Host** | `192.168.178.68:8092` | `simracer_vr_radio_bridge.py` (HTTP) | VR- & Boxenfunk-Steuerbrücke (Queue-Worker + `POST /flush`) |
| **`SimRacer` Host** | `192.168.178.68:22` | OpenSSH Server | Direkter Host-Terminal-Zugang (`-ClientMode`) |
| **`ac-win11-sandbox`** | `192.168.178.68:2222` | Sandbox SSH (`2222:22` in `docker-compose.yml`) | Direkter `@dark`-Task-Zugang (ohne Host-Hop) |
| **`ac-win11-sandbox`** | `:3390` / `:8006` | RDP (`3390:3389`) & QEMU Web-VNC (`8006`) | Grafik-/Desktop-Kontrolle der Windows-11-Sandbox |
| **`StrikerPi`** | `192.168.178.86:8080` | `telemetry_relay.py v2.0.0` (REST/WS) | **52 Routen** (`/health`, `/api/docs/*`, `/api/agents/ensure`, `/api/llm/gemini`) |
| **`StrikerPi`** | `192.168.178.86:80` / `:8085` | Caddy Reverse Proxy -> Pitwall/Web | Cockpit-Oberfläche & Status-Dashboard |
| **`StrikerPi`** | `192.168.178.86:1883` / `:9001` | MQTT Broker (TCP / WebSockets) | Asynchrone Rig-/Agenten-Ereignisbusse |
| **`Archibald`** | `192.168.178.98:22` / `:9996` | SSH (`22`) & Telemetrie-Listener (`UDP :9996`) | `@sarah` Pitwall, Parakeet-TDT-STT & Coaching-Audio |
| *Legacy-Archiv* | *`8317` / `8318`* | *abgeschaltet (`serverPort: 0`)* | *Frühere Proxys seit `23.11.` außer Betrieb* |

</details>

<details>
<summary><b>1.5 Kanonische 7-Rollen-Registry, FrozenAgentCore & Host-vs.-Sandbox</b></summary>

Die verbindliche Quelle aller Agenten-Identitäten ist **`C:\Users\strik\strikerpi-hub\telemetry-relay\agent_registry.json`** (live auf dem StrikerPi, mit `aliases: {"general": "general-sim"}` und `tool_governance`). Die Rollenverteilung entspricht exakt der Übersicht in [`06_agentenverbund-kommunikation-und-testlaeufe.md`](../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md):

| Kürzel | Knoten | Kernaufgabe im Verbund (`02.12.2026`) |
| :--- | :--- | :--- |
| **`@cyborg`** (`General Cyborg`) | `VanstrikeCyborg` | Leitstand, Planung, Code-/Doku-Pflege & IDE-Steuerung |
| **`@general-sim`** (`General Sim`) | `StrikerPi` (`.86`) | Zentrale Freigabe (**`leitstand_confirmed=1`** in `/opt/general-sim/data/leitstand.db`) & Rollen-Vergabe |
| **`@light`** | `SimRacer` Host (`.68`) | **2-Stufen-QA** (`light_verifier.py`) & Host-4K-Replay (`119,98 FPS`) |
| **`@rig`** | `SimRacer` Host (`.68`) | **90-Hz-SteamVR**-Integrität, Frametimes & Compositor-Audits |
| **`@sarah`** | `Archibald` (`.98`) | Pitwall-Coaching (`sarah_chat.py`, Parakeet-STT), Telemetrie (`UDP :9996`) & VR-Radio |
| **`@dark`** | `ac-win11-sandbox` (`:2222`) | Isolierte AC-/CSP-/WARP-Tests in der Sandbox (`step0`–`step3`) |
| **`@rick`** | `StrikerPi` (`.86`) | 24/7 Edge-Hub (`telemetry_relay :8080`, MQTT `:1883`, Caddy `:80`, Bare-Git) |

**Verbindlicher Strukturvertrag (`AGENTS.md` §5 — `FrozenAgentCore` & `AgentCharacter`):**
- **Pflicht-Rückmeldung:** Kein Auftrag gilt lokal als erledigt — erforderlich ist `VerifiedSuccess` aus **`@light`-2-Stufen-QA** **und** **Leitstand-Bestätigung (`leitstand_confirmed=1`)** durch `General Sim`.
- **Berufstausch mit Auto-Revert & Wipe:** `General Sim` weist ausschließlich vorab freigegebene (`approved`) `AgentCharacter`-Profile zu; nach Auftragsende erfolgt per `finally` sofortiger Rückfall auf `default_character` inklusive `wipe_ephemeral_state()`.
- **Host-vs.-Sandbox-Trennung (`27.11.`):** Produktive 3D-/VR-Läufe auf dem Host (`@light`, `@rig`) und riskante Config-/Shader-Tests in `ac-win11-sandbox` (`@dark`, Image `2026.11.27-v2` mit CM-Installer) werden strikt getrennt und über `Update-HostCoordinationProtocol` (`host_coordination_state.json`) protokolliert.

</details>

<details>
<summary><b>1.6 5 Kommunikationskanäle, 50-ms-Handshake & XOR-Mutex</b></summary>

1. **SMB / File-IPC mit `50-ms`-Atom-Handshake (`29.11.`):** Gemeinsame Status- und Lock-Dateien nutzen atomares Schreiben mit **`50-ms`-Handshake** sowie **`DECSTBM`**-Terminal-Steuerung. Der **XOR-Mutex (`execution_mutex.lock`)** stellt sicher, dass Host und Sandbox nie gleichzeitig schreibend in AC-Arbeitsdateien kollidieren.
2. **StrikerPi REST/WS (`telemetry_relay.py v2.0.0`, `:8080`, `52` Routen):** Führt Auftrags-, Session- und Health-Endpunkte — darunter **`POST /api/agents/ensure`** (Session-1-Terminal-Check für `AgentTerminal_Dark`), **`GET /health`** (Clock-Sync) und **`/api/docs/{index,search,read}`** (für `lookup_system_docs`).
3. **MQTT (`:1883` / `:9001`):** Echtzeit-Status-Publishes für Pitwall und Rig-Sensoren.
4. **Direkt-SSH (`-ClientMode`, `:22` / `:2222`):** [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) und [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) starten/adressieren Agenten mit **`45 s` / `150 s` Timeouts** und **`-SkipIfPresent`** (`6,34 s` Verbindungsaufbau).
5. **Dual-GPU Ollama / Gemini (`ollama_router.py`):** Dynamische 50/50-Verteilung über `ollama_balance_state.json` und `/api/llm/gemini`; bei `LIVE_RACE` bzw. VR-Sperre deterministischer Failover auf `VanstrikeCyborg` (`192.168.178.145:11434`, `qwen3.5:4b`).

> [!WARNING]
> **Bekannte Diagnose-Falle (`L8` aus der Forensik `29.11.`):** `Agent-Terminals.ps1 -StatusOnly` prüft nur, ob der **TCP-Port** lauscht — nicht ob der Agenten-Worker aktiv Jobs abnimmt. Bei Verdacht auf hängende Terminals (oder `agent_registry.json`-Anomalien wie `deployment_state: "deployed"` trotz `terminal_available: false`) immer `POST /api/agents/ensure` sowie die echten Session-Logs prüfen. Zusätzlich wurde in `P1` am `30.11.` `agent_comm_history.jsonl` per Deduplizierung von `489` auf `230` bereinigte Einträge verdichtet.

</details>

<details>
<summary><b>1.7 Archibald (Arch Linux / Omarchy) & Chromium-Fix</b></summary>

`Archibald` (`192.168.178.98`) dient im Verbund als dedizierter Pitwall- und Voice-Knoten für **`@sarah`** (`sarah-agent.service`, `sarah-voice-daemon.service`, `sarah-pitwall-telemetry.service`, `voxtype.service` mit Parakeet-TDT-STT). Am **29.11.2026** wurde dort zudem ein wiederkehrendes Chromium-Start-/API-Key-Problem dauerhaft behoben, indem fehlende Cloud-Client-Parameter sauber deaktiviert wurden:

```bash
export GOOGLE_API_KEY="no"
export GOOGLE_DEFAULT_CLIENT_ID="no"
export GOOGLE_DEFAULT_CLIENT_SECRET="no"
```

Dadurch starten Headless-/Browser-Sessions unter Omarchy ohne API-Key-Fehlermeldungen oder ungewollte OAuth-Dialoge.

</details>

<details>
<summary><b>1.8 StrikerPi Leitstand v2.0.0, SQLite (`SCHEMA_VERSION=2`) & SSH -ClientMode</b></summary>

Auf dem `StrikerPi` (`192.168.178.86`) bündelt **`telemetry_relay.py v2.0.0`** (**52 API-Routen**) zusammen mit **`leitstand_db.py`** (`SCHEMA_VERSION=2`, SQLite im **`WAL`-Modus mit `FTS5`-Volltextsuche**) die Zustandshaltung des gesamten Verbunds:
- **Historie & Forensik-Stand:** Die Datenbank `/opt/general-sim/data/leitstand.db` verwaltet Tools, Protokoll-Einträge (`VerifiedSuccess`) sowie das Pflichtfeld `leitstand_confirmed=1`.
- **Pitwall-Bedienkomfort (`26.11.–02.12.`):** Integrierte SQLite-Statusleiste mit **`db swap`**, Touch-Fullscreen, sicherem Docker-Stop, **`🧠 GPU-Modelle`**-Ansicht und dem zentralen KI-Schalter (`ollama` / `auto` / `gemini` plus Sprachmodus-Switch `:8080` &harr; `UDP :9996`).
- **Automatisierte Wartung:** `systemd`-Timer **`leitstand-db-sync.timer`** und **`backup.timer`** sichern Zustände regelmäßig ohne manuelles Eingreifen.
- **Direkt-SSH im `-ClientMode`:** [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) verbindet gezielt via `-ClientMode` über Port `:22` (`SimRacer` Host) oder `:2222` (`ac-win11-sandbox`), statt alte Wrapper-Skripte zu kaskadieren.

</details>

<details>
<summary><b>1.9 Parity-Governance, Python-Umgebungen (venv + uv) & Change-Freeze</b></summary>

Um Drift zwischen `VanstrikeCyborg`, `SimRacer`, `StrikerPi` und `Archibald` auszuschließen, gelten drei Parity-Mechaniken:
1. **Einheitliche Python-Toolchains:** [`.vscode/settings.json`](../../.vscode/settings.json) registriert unter `python-envs.pythonProjects` explizit `venv` und `uv`. Globales `pip install` ist gemäß [`AGENTS.md`](../../AGENTS.md) §3 untersagt (`uv add`, `uv run`, lokale `.venv`).
2. **Doku- & Link-Hygiene (`30.11.–02.12.2026`):** `66` Dokumentations-Links wurden bereinigt, die `05_Agents`-Kernfiles abgestimmt und der Abgleich zwischen `git-labor/Doku/` (Master) und `assetto-corsa-content/docs/` (ausgegliederter Teilband) samt `/api/docs/index` synchronisiert.
3. **Verbindlicher Change-Freeze (`AGENTS.md` §4):** Konfigurationsdateien wie `AGENTS.md`, `*.agent.md`, `*.instructions.md`, `SKILL.md`, `*.code-workspace`, `settings.json`, `mcp.json`, `tasks.json` und `approval_policy.json` dürfen niemals ohne vorherige Diff-Vorschau und ausdrückliche Nutzer-Freigabe verändert werden.

</details>

<details>
<summary><b>1.10 Verifikation & Test-Suite T1–T7 + Stand 02.12.2026</b></summary>

Alle sieben End-to-End-Tests **`T1` bis `T7`** (`30.11.`) sowie die VR-/Voice-Abnahme am **`02.12.2026`** stehen auf **`PASS`** ([Changelog 30.11.](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) · [Changelog 02.12.](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)):

| Bereich | Verifiziertes Ergebnis (`30.11.–02.12.2026`) | Technische Basis |
| :--- | :--- | :--- |
| **`T6` Sandbox (WARP)** | **`4,4 FPS`**, ca. `150 s` Laufzeit | CM (`AppIdStarter`) + CSP Core (`ENABLED=1`), `1920x1080` Borderless `step0`–`step3` (`RenderScale 0.45..1.00`, `gui.ini=1`), `runner.ps1` `Set-IniFileSections` UTF-8-no-BOM |
| **`@light` Host-4K-Replay** | **`119,98 FPS`**, `1,76 s` parallele Inferenz | `video.ini` + `vr_tweaks.ini` SHA-256 Restore, Session-1 Priority 4 Fokus, `acpmf_physics=0` im Replay, `qwen3.5:9b` (`5.622 MiB`) via `OLLAMA_KEEP_ALIVE="-1"` (`2.901 MiB` VRAM frei) |
| **`T2a` & `02.12.` VR-Fix (`@rig`)** | **`90 Hz`**, **`0` Drops** über **`142.674` Frames** | Real `12c/24t`, `video.ini` `OPENVR`/`VSYNC=0`, `Invoke-AdbWithTimeout` (`3s`), `ANISOTROPIC=16`, `grass_fx QUALITY=3` + `SMOOTHER_BLENDING=1`, `FSR ACTIVE=0` |
| **Voice, Parakeet & `.145` Failover** | **`1,013 s` STT**, **`1,2 s` LLM**, `11,5 s` Live-E2E | `voxtype` Parakeet-TDT, `:8092` Queue-Worker + `POST /flush`, Cyborg `.145:11434` (`qwen3.5:4b`) bei `0 %` SimRacer-GPU-Last, Opt-in `sarah_gemini_live.py` |

</details>

<details>
<summary><b>1.11 Archiv: Entwicklungssprung vom 24.11. auf den Stand 02.12.2026</b></summary>

> [!NOTE]
> **Chronologisches Archiv:** Zusammenfassung der Meilensteine zwischen der Erstfassung vom `26.11.` und dem aktuellen Produktivstand vom `02.12.2026`.

- **24.–26.11.2026:** Abschaltung der alten Localhost-Proxys (`8317`/`8318`), Google ToS Audit **`✅ KONFORM`**, Ollama `0.40.18` Fix auf Cyborg, NetBird-Tunnel, `telemetry_relay v2.0.0` mit SQLite `WAL`/`FTS5` sowie Eindämmung des 66.281-Token-/128-Tool-Limits in VS Code `1.146`.
- **27.–28.11.2026:** Strikte Host-/Sandbox-Trennung, `ollama_router.py` Dual-GPU-Plan, Direkt-SSH `:2222`, Ausbau auf `7` Fachrubriken (`06` KN5 & `07` VR), `79` Legacy-Dateien bereinigt.
- **29.–30.11.2026:** Umzug auf `SimRacer` `C:\OllamaModels` (NVMe), `50-ms`-Atomic-Handshake, WARP + CM/CSP Core (`step0`–`step3`), `T1`–`T7` alles `PASS`, Host-4K-Replay (`119,98 FPS`) + `T2a` VR (`0` Drops), 2-Stufen-Modular-Priming + HMAC-Manifest v2 und `FrozenAgentCore` (`AGENTS.md` §5).
- **01.–02.12.2026:** VR-Audio-/VAD-Pipeline auf Archibald (`Parakeet-TDT-STT`, `:8092` Queue-Worker + `POST /flush`), `video.ini` `90 Hz`/`VSYNC=0`-Fix, Cyborg `.145` Failover (`0 %` SimRacer-GPU-Last), Opt-in `sarah_gemini_live.py` sowie Abgleich der Master-/Teilband-Doku.
- **04.12.2026:** `General Cyborg` in `general.agent.md` auf `10` Tools begrenzt, `chat.utilityModel`/`chat.utilitySmallModel`-Konflikt bereinigt (`byokUtilityModelDefault: "mainAgent"`), verbindliche GPU-Profile (`RTX 5060` vs. `RTX 5070 Ti`) inkl. VR-Ausweichplan (`@sarah`-Setup-/Grafikaufträge auf `5060`) in `ollama_gpu_profiles.json` + allen `13` `.agent.md`-Dateien ausgerollt, Pitwall `/api/ps`-Fallback + `POST /api/sarah/cyborg-lease` + `POST /api/voice/confirm` in [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) (`6/6` StrikerPi-Tests) deployed, VR-ACS Sarah-Vorrang (`ollama_router.py`, `sarah_worker.py`, `sarah_chat.py`) sowie erweiterter STT-Settings-Dispatch + UDP `:9996`/TTS-Rückkanal (`start_light_terminal.ps1` -> `sarah_telemetry_listener.py` -> `sarah_chat.py`, `7/7` `test_sarah_gates.py`, `15/15` Scripts, `14/14` Core) live ausgerollt ([Changelog 04.12.](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)).

</details>

</details>

---

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Multi-Root-Workspace inspizieren:** Öffne [`git-labor.code-workspace`](../../git-labor.code-workspace) und [`assetto-corsa-content.code-workspace`](../../../assetto-corsa-content/assetto-corsa-content.code-workspace) (nur lesend!) und vergleiche die `5` bzw. `2` eingebundenen Verzeichnisse, `docker.context` sowie die Ausgliederung der Doku in `docs/`.
2. **Verbund-Health-Check durchführen:** Prüfe vom Terminal auf `VanstrikeCyborg` aus:
   - `Invoke-RestMethod http://192.168.178.86:8080/health` (`StrikerPi` Relay `v2.0.0`),
   - `Invoke-RestMethod http://192.168.178.86:8080/api/docs/index` (gemeinsamer Dokumentations-Index),
   - `Test-NetConnection 192.168.178.68 -Port 2222` und `-Port 8092` (`Sandbox` SSH & `VR Radio Bridge`).
3. **TCP-Port vs. echten Worker abgrenzen:** Erkläre anhand des Forensik-Befunds `L8`, warum `Agent-Terminals.ps1 -StatusOnly` bei blockierten oder nicht konsumierenden Sessions fälschlich „bereit“ signalisieren kann, und welche Rolle `POST /api/agents/ensure` sowie `execution_mutex.lock` (XOR-Mutex) dabei spielen.
4. **GPU-Routing Replay vs. SteamVR:** Beschreibe, weshalb `qwen3.5:9b` (`5.622 MiB` VRAM, `OLLAMA_KEEP_ALIVE="-1"`) auf `SimRacer` während eines Host-4K-Replays (`119,98 FPS`) problemlos aktiv bleibt, jedoch vor dem Start von SteamVR (`OPENVR`) über `ollama_router.py` entladen wird und auf `VanstrikeCyborg` (`192.168.178.145:11434`, `qwen3.5:4b`) ausweicht.

</details>

---

<details>
<summary><b>Weiterführende Links & Quellen</b></summary>

- **Vorheriges Modul & Übersicht:** [Modul 2.4: Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md) | [Übersicht `02_VSCode_Env`](./README.md) | [AC-Teilband `docs/README.md`](../../../assetto-corsa-content/docs/README.md)
- **Konfiguration & Skripte im Repo:** [`git-labor.code-workspace`](../../git-labor.code-workspace) | [`assetto-corsa-content.code-workspace`](../../../assetto-corsa-content/assetto-corsa-content.code-workspace) | [`.vscode/settings.json`](../../.vscode/settings.json) | [`AGENTS.md`](../../AGENTS.md) | [`labs/Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) | [`labs/Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1)
- **Vertiefende Doku in `05_Agents`:** [05 • Schnittstelle, Terminals & XOR-Mutex](../05_Agents/05_workspace-schnittstelle-simracer-und-agenten-terminals.md) | [06 • Verbund-Kommunikation & Test-Suite T1–T7](../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md) | [Forensik 29.11.2026](../05_Agents/ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)
- **System-Changelogs:** [26.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md) | [27.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-27.md) | [28.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md) | [29.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md) | [30.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) | [01.12.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md) | [02.12.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)
- **Externe Dokumentation:** [VS Code Multi-Root Workspaces](https://code.visualstudio.com/docs/editor/multi-root-workspaces) | [Docker Contexts](https://docs.docker.com/engine/manage-resources/contexts/)

</details>

---

<details>
<summary><b>Chips & Kernaussagen</b></summary>

- `5 Knoten`: `VanstrikeCyborg` (`@cyborg`, `.145`), `SimRacer` (`12c/24t`, `90 Hz`, `@light`/`@rig`), `ac-win11-sandbox` (`4` vCPU, `10G` RAM, `@dark`), `StrikerPi` (`.86`, `@general-sim`/`@rick`), `Archibald` (`.98`, `@sarah`).
- `Workspaces & Doku`: `git-labor.code-workspace` (`5` reale Repos, Master-Doku `Doku/`) und `assetto-corsa-content.code-workspace` (`2` Repos, ausgegliederter Teilband `docs/`) über `/api/docs/*` verbunden.
- `7-Rollen-Registry`: Live auf StrikerPi (`agent_registry.json`) mit verbindlichem `FrozenAgentCore` (`@light`-QA + `leitstand_confirmed=1` -> `VerifiedSuccess`).
- `50-ms-Handshake & XOR-Mutex`: Sichere File-IPC (`DECSTBM`), `execution_mutex.lock`, `P1` Dedup (`489 -> 230`), `telemetry_relay v2.0.0` (`52` Routen) & `leitstand.db` (`SCHEMA_VERSION=2`).
- `Stand 04.12.`: `T1`–`T7` **`PASS`**, `10`-Tool-Whitelist `qwen3.5:4b`, Pitwall `/api/ps`-Fallback (`6/6`), `@sarah` RTX-5060-Vorrang/Lease (`/api/sarah/cyborg-lease`) &amp; STT &rarr; `@light`/`@rig` &rarr; `/api/voice/confirm` &rarr; TTS (`7/7` Gates).

</details>

---

> 📝 **Hinweis zur Nutzung:** `Doku-Navigation` und `Kernkonzepte` starten aufgeklappt (`<details open>`); alle Subklappbereiche und die übrigen Abschnitte bleiben standardmäßig eingeklappt und sind um `2` Tabulatorsprünge eingerückt. Aktualisierungsstand: **04.12.2026**.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md">Letztstand 02.12.</a></div>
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
<li>└─ <a href="../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund, 7-Rollen-Registry &amp; Parity</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="../03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a> <a class="doku-arch-badge" href="../../notebook-agent-environments/agent_demo.ipynb">.ipynb</a></li>
<li>├─ <a href="../03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>├─ <a href="../03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="../../labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
<li>└─ <a href="../03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md">04 • Python-Labor &amp; Skript-Architektur</a> <a class="doku-arch-badge" href="../../labs/03_python/README.md">Lab 03</a></li>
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
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md">Stand 01.12. (VAD, Switch &amp; VR-Audio)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md">Letztstand 02.12. (90 Hz Fix, Parakeet &amp; Live-Ready)</a></li>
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
