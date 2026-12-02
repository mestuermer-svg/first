> **Thema:** Forensischer System-, Doku- & Logfile-Bericht vom 29.11.2026 — Live-Abgleich über alle 5 Knoten, Probleme im Agentenverbund (`L1`–`L8`), Ollama-Qwen-Tiefenanalyse (`Q1`–`Q6`) & Härtungsstrategie (`P0`–`P3`)
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Audit-Stand vom 30.11.2026, ~00:15 CET)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Verbund &amp; Tests:** [🔗 Agentenverbund &amp; Testläufe](./06_agentenverbund-kommunikation-und-testlaeufe.md) · **SimRacing-Praxis:** [🏎️ AC-Content Praxisbetrieb](../../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Forensik- &amp; Logfile-Analyse 29.11. (dieses Dokument)](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)** *(aktuell)*
- **[Verbund-Architektur, Kommunikation &amp; Testläufe](./06_agentenverbund-kommunikation-und-testlaeufe.md)** *(Referenz &amp; Test-Suite T1–T6)*
- [Stand 29.11. (Sandbox Grafikstufen, CM-Start, Doku-API &amp; Dual-GPU/Terminal-Ausbau)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)
- [Stand 28.11. (Labs 06/07, `.kn5`-Repair, VR-Logs &amp; Workspace-Cleanup)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Den realen System- und Dienstestatus aller 5 Netzwerkknoten (`VanstrikeCyborg`, `SimRacer`, `ac-win11-sandbox`, `Archibald`, `StrikerPi`) direkt gegen den Dokumentationsstand in `git-labor/Doku` und `assetto-corsa-content/docs` abgleichen können.
* Alle in den Logfiles vom **29.11.2026** aufgetretenen Problemklassen (`L1`–`L8`) inklusive Root-Causes (Clock-Skew, Handshake-Timeout, Self-Verification-Race, verwaiste `.processing`-Tasks, Historien-Duplikate, Mosquitto-Logflut, Sandbox-`video.ini`-Rückfall) nachvollziehen.
* Die spezifischen Schwachstellen im **Ollama-Qwen-Modul** (`Q1`–`Q6` — blinde Server-Logs, Regex-Bypass, `qwen2.5-coder:14b`-Dead-Code, `26 s`-Failover-Latenz, `90 %`-Priming-Truncation, `num_predict`/`tool_calls`-Handling &amp; Character-Whitelist-Drift) systematisch isolieren und priorisiert (`P0`–`P3`) beheben.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Live-System-Abgleich aller 5 Knoten (Ist-Stand 30.11.2026, ~00:15 CET)</summary>

Der direkte Live-Abgleich per SSH, HTTP-API und SMB-Freigabe über alle 5 Knoten zeigt eine funktionierende Grundinfrastruktur auf StrikerPi und SimRacer, jedoch mit deutlichen Lücken zwischen vermeintlichem (`StatusOnly`) und realem Dienstestatus:

| Knoten | IP / Port | Laufende Dienste / Tasks | Live-Befunde &amp; Abweichungen |
| :--- | :--- | :--- | :--- |
| **VanstrikeCyborg** (Laptop) | `192.168.178.172` (LAN) / `.145` (WLAN) | `@cyborg` (lokale Copilot CLI) | Lokales **Ollama (`127.0.0.1:11434`) OFFLINE** (letzter Start `29.11. 13:25:28`; `server.log` verzeichnete nur 10 Startzeilen mit `default_num_ctx=4096` auf `7.9 GiB` VRAM trotz `OLLAMA_CONTEXT_LENGTH=32768`). Repos: `git-labor` (`M git-labor.code-workspace`), `assetto-corsa-content` (`ahead 1` nicht gepusht). |
| **SimRacer** (Host) | `192.168.178.68:22` | `Ollama-Server-SimRacer` (`Running`), `ac-win11-sandbox` (`Up 6 hours`, `:8006/:2222/:3390`), `SimRacer-Focus-Watchdog`, `SimRacer-Lobby-Stream`, `SimRacer-Telemetry-Sender`, `SimRacer-Pitfile-Backup` (`23:00 LastRes=0`) | Ollama-Modelle auf NVMe `C:\OllamaModels` (`qwen3.5:9b` 6,55 GB, `qwen2.5-coder:14b` 8,99 GB, `gemma4:12b` 8,02 GB; 0 in `/api/ps` geladen). **Falle:** `AgentTerminal_Light` &amp; `AgentTerminal_Rig` stehen auf `Ready` (`LastRes=4294967295` seit 28.11.) und **laufen aktuell nicht** — `Agent-Terminals.ps1 -StatusOnly` meldet sie dennoch als `ONLINE`, weil nur TCP-Port `22` geprüft wird! Doppelte Alt-Tasks (`LightAgentTerminal`, `SimAgent-*-Host`) existieren weiterhin. |
| **ac-win11-sandbox** (Guest) | `192.168.178.68:2222` (`WIN-54U68T9T2FA`) | `AgentTerminal_Dark` (`Running`), `Sandbox_Steam` (`Running`); `acs.exe` &amp; CM aktuell beendet | `dark-status.json` (`29.11. 19:21:08`): `52,33 GB` frei auf `C:`, `5946 MB` freier RAM, `CSP 0.2.11.0`, `216` Autos, `27` Strecken, `204` Setups, `ollama_endpoint: http://192.168.178.68:11434`. **Kritisch:** `video.ini` (`19:21:16`) wurde auf Host-VR-4K-Werte (`3840x2160`, `MODE=OPENVR`, `AASAMPLES=4`, `SHADOW_MAP_SIZE=2048`, `FILTER=pureVR`) zurückgesetzt! Zudem liegt ein feststeckender Task in `dark\inbox\task_stop_stuck_1795952688365.json.processing`. |
| **StrikerPi** (24/7 Edge Hub) | `192.168.178.86:22/:80/:8080/:1883` | `caddy.service`, `gitlabor-api.service` (`:8085`), `mosquitto.service` (`:1883/:9001`), `rick-agent.service`, `telemetry-relay.service` (`mode: ENGINEERING`, `mqtt_connected: true`) | SQLite `leitstand.db`: `SCHEMA_VERSION = 2`, `39` Tools, `39` Zuordnungen, `204` `log_entries` (`23` vom 29.11.), `11` `capability_gaps`, `sync_run #3437` (`status: ok`). `ssh_audit_20261129.jsonl`: 6 Einträge, 0 Fehler. Hinweis: `GET /api/agents` &amp; `/api/ollama/status` liefern 404 (Endpunkte heißen u. a. `/api/leitstand/*` &amp; `/api/llm/status`). |
| **Archibald** (Pitwall) | `192.168.178.98:22` | — | **OFFLINE** (`SSH Connection timed out`, `rick status.json`: `archibald_ssh: false`). `sarah_20261129.log` enthält am 29.11. exakt **1 Zeile** (`[10:48:51] Sarah Coach Worker gestartet`). |

</details>

<details>
<summary>1.2 Doku-vs.-System-Abgleich (`git-labor/Doku` &amp; `assetto-corsa-content/docs`)</summary>

Der Abgleich beider Dokumentationsbäume gegen Code, Compose-Dateien, SQLite-Schema und Agenten-Registry deckte sechs systematische Drift-Bereiche auf:

1. **Direkter Code-Widerspruch bei Sandbox-Grafikstufen (`runner.ps1` vs. Doku vom 29.11.):**
   - **Realität im Code ([`runner.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/runner.ps1)):** `Get-SandboxGraphicsTierSpecs` (`L323–354`) definiert für **alle 4 Stufen (`step0`–`step3`)** `Width = 1920; Height = 1080` (Borderless Fullscreen) mit `RenderScale = 0.45 / 0.60 / 0.75 / 1.0`, `AaSamples = "0"` und `GuiTweaks = "1"`. `Sync-SandboxOverlayFromHost` (`L392–400`) erzwingt `gui.ini [BASIC] ENABLED=1` und `taskbar.ini`.
   - **Veraltete/widersprüchliche Doku:** [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md`](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md) (`L85, L91–94, L168`), [`NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md`](./NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md) (`L38–39`), [`ac-sandbox/shared/agents/README.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/README.md) (`L45`), `TOOLBOX.md` (`L21–22`) und [`memories/sandbox/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/priming_profile.md) (`L7–10`) nennen noch `640x360`..`1280x720` und `RenderScale 0.45..0.80` (`L7` von `priming_profile.md` instruiert `@dark` sogar fälschlich, `gui` und `taskbar` auf `ENABLED=0` zu setzen!).
2. **Container-Ressourcen &amp; Ports (`docker-compose*.yml` vs. Docs):**
   - [`docker-compose.yml`](../../../assetto-corsa-content/ac-sandbox/docker-compose.yml) konfiguriert `CPU_CORES: "4"`, `cpus: 4.5`, `RAM_SIZE: "10G"`, `mem_limit: 12g`, `RDP :3390` und `:rw`-Mounts für `D_Backups`/`D_SteamLibrary`/`Native_AC_cfg`.
   - Mehrere Docs in `git-labor/Doku` und `assetto-corsa-content/docs` nennen weiterhin veraltete Werte (`6` oder `8 vCPUs`, `12 GB RAM`, `RDP :3389` oder Sandbox lokal auf `VanstrikeCyborg`).
3. **StrikerPi Relay &amp; SQLite Leitstand-DB (`v2.0.0` / `SCHEMA_VERSION = 2` vs. alte Docs):**
   - [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) läuft als `version="2.0.0"` mit `52` Routen; [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) nutzt `SCHEMA_VERSION = 2` (`39` Tools, `204` Logs, `db swap`/`chars`/`char-req`/`char-revert`/`health`, `/api/docs/*`).
   - [`strikerpi-hub/README.md`](../../../strikerpi-hub/README.md), [`BIBLIOTHEKS_ORGANISATION_LEITFADEN.md`](../../../strikerpi-hub/general-sim/BIBLIOTHEKS_ORGANISATION_LEITFADEN.md), [`rollen-terminals-pitwall-umsetzung.md`](../../../assetto-corsa-content/docs/03_agenten_system/rollen-terminals-pitwall-umsetzung.md) und [`PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md`](./PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md) zitieren teilweise noch `v1.3`/`v1.4`/`v2.1`, `schema_migrations v1`, `29` Tools, `104` Logs oder bezeichnen `systemd`-Timer/DB-UI als „noch offen". [`05_workspace-schnittstelle-simracer-und-agenten-terminals.md`](./05_workspace-schnittstelle-simracer-und-agenten-terminals.md) (`L48`) behauptet sogar noch, eine Pi-SQLite-DB sei nicht Bestandteil dieser Ausbaustufe.
4. **Veraltete Pfade, Hardware-Angaben &amp; gelöschte Skripte:**
   - **`D:\OllamaModels`** (am 29.11. auf NVMe `C:\OllamaModels` umgezogen) steht noch in `05_multi-workspace...md`, `PITWALL_STEUERUNG...md`, `agenten-system-architektur-uebersicht.md` und 4 Priming-Profilen.
   - **Port `:8317`** (deaktiviert via `antigravity.serverPort: 0`) ist in `AGENTS.md`, `Doku/README.md` und beiden `05_multi-workspace...md` noch als aktiv geführt.
   - **Falsche Hardware-/Pfadwerte:** `120 Hz` statt `90 Hz` VR-Standard, `64 GB` statt `31,92 GB` SimRacer-RAM, `cfg\setups\` statt `Documents\Assetto Corsa\setups\`, `D:\ac-sandbox`-Junction, `27` statt `76` Extensions, fehlender Port `:8092` (`simracer_vr_radio_bridge.py`), Phantom-Stack Grafana+TimescaleDB, falsche Behauptung `user-invocable: false` in `.github/agents/*.agent.md`, sowie Verweise auf gelöschte Skripte (`Invoke-SimAgentSsh.ps1`, `Invoke-DarkAgent.ps1`, `connect_*_terminal.ps1` als Primärweg in [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) `L63–77`).
   - [`agent_registry.json`](../../../strikerpi-hub/telemetry-relay/agent_registry.json) (`L38–40`) markiert `general-sim` mit `"deployment_state": "deployed"`, aber gleichzeitig `"terminal_available": false` und `"dispatchable": false`.
5. **Struktur-, Link-, Index- &amp; Repo-Sync-Lücken:**
   - **Divergierende Dubletten:** [`05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md`](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md) existiert sowohl in `Doku/02_VSCode_Env/` als auch in `Doku/05_Agents/` mit auseinanderlaufenden Ständen (und `05_`-Präfix-Kollision). Zudem existieren Text-/Abschnittsdubletten in `rollen-terminals-pitwall-umsetzung.md` (`L65`/`L74`), `system-letztstand-simracer-sandbox-2026-11-24.md` (zweimal `8.`) und `SANDBOX_ANLEITUNG.md` (zweimal `### 6.`).
   - **74 defekte/malformierte Links:** `45×` Triple-Slash-UNC (`file:///192.168.178.68/...`) in `HISENSE_TV...25.md`, `SYSTEM_ARCHITEKTUR...25.md` &amp; `...26.md`; `2×` falsche Dateinummern in `.github/instructions/gemini-api.instructions.md`; `6×` nicht existierendes `README%20ACC.md` in `assetto-corsa-content/.github/agents/*.agent.md`; `11×` Root-relatives `/ac-sandbox/...` in `agenten-system-architektur-uebersicht.md`; `10×` `/ai/sandboxes/...` in `docker.md`.
   - **[`docs_index.json`](../../../assetto-corsa-content/ac-sandbox/shared/docs_knowledge/docs_index.json) (`77` Docs, `1092` Abschnitte):** Es fehlen `AGENTS.md`, alle `*.agent.md`, `SKILL.md`, die READMEs von `06_AC_KN5_Modding`/`07_VR_Engineering`, `ac-sandbox/README.md` sowie die 5 Host-`TOOLBOX.md`-Dateien; `date`-Felder sind bei ~64 Zeichen abgeschnitten; beide divergierenden `05_multi-workspace`-Kopien werden doppelt indexiert.
   - **Laptop-Clone vs. SimRacer-SMB-Drift:** Auf dem SimRacer-Share (`\\192.168.178.68\ac-sandbox\shared`) liegen alle 5 `memories/host/*/{toolbox.json,TOOLBOX.md}`, neuere Scripts (`light_verifier.py`, `leitstand_protocol.py`, `start-ollama-simracer.ps1`) und `555 KB` Historie, die im lokalen Laptop-Repo `c:\Users\strik\assetto-corsa-content` noch fehlen (`149 KB` Historie, `0` Host-Toolboxes).

#### Change-Freeze-geschützte Dateien (`AGENTS.md` §4 — erfordern separate Diff-Freigabe!)

Folgende Konfigurations- und Agentendateien weisen bestätigte Abweichungen auf, dürfen aber gemäß Change-Freeze erst **nach expliziter Diff-Vorschau und Nutzerfreigabe** bearbeitet werden:

| Geschützte Datei | Festgestelltes Problem | Notwendige Anpassung (nach Freigabe) |
| :--- | :--- | :--- |
| [`AGENTS.md`](../../AGENTS.md) | Nennt `5` statt `7` Rubriken, Port `:8317`, UTF-8-Mojibake in `L1–34`/`L74–122`, alte 5er-Minimap, §5 fehlt | Auf `7` Rubriken heben, Mojibake bereinigen, Port `:8317` entfernen, §5 `FrozenAgentCore` ergänzen |
| [`general-sim.agent.md`](../../.github/agents/general-sim.agent.md) | Verortet General Sim auf Laptop, nutzt ungültigen Parameter `-Agent general-ssh` und gelöschtes `Invoke-SimAgentSsh.ps1` | Zielhost auf StrikerPi korrigieren, `-Agent general-sim` + direktes SSH eintragen |
| [`dark/light/rig/sarah/rick.agent.md`](../../.github/agents/) | Change-Freeze-Abschnitt fehlt in den 5 Worker-Definitionen | Einheitlichen §4 Change-Freeze-Schutzblock ergänzen |
| [`assetto-corsa-content/.github/agents/*.agent.md`](../../../assetto-corsa-content/.github/agents/) | `general.agent.md` (`L32`) verstößt gegen §4 Change-Freeze (direkte Workspace-Edits); alle 6 enthalten kaputte `README%20ACC.md`-Links | §4-Konformität herstellen und Links auf `../../docs/README.md` bzw. `README.md` korrigieren |
| [`gemini-api.instructions.md`](../../.github/instructions/gemini-api.instructions.md) | `L58–59` verlinken falsche Dateinummern (`02_arch-linux...`, `03_docker-und-sbx...`) | Auf `03_arch-linux-omarchy-und-remote-ssh.md` und `05_docker-und-sbx-micro-vms.md` korrigieren |

</details>

<details>
<summary>1.3 Forensische Auswertung der Logfiles vom 29.11.2026 (Problemklassen L1–L8)</summary>

Ausgewertet wurden alle Logs unter `\\192.168.178.68\ac-sandbox\shared\agents\*\logs\`, sämtliche 29.11.-Outbox/Inbox-Artefakte, StrikerPi `leitstand.db`, `journalctl` und die Sandbox-AC/CSP-Logs:

| ID | Problemklasse | Konkrete Evidenz aus den Logs (29.11.2026) | Root Cause &amp; Auswirkung |
| :--- | :--- | :--- | :--- |
| **L1** | **1-Stunden-Uhrzeitversatz in der Sandbox** | Host stellt `replay_bmw_nords_1795948922885` um `11:42:02+01:00` ein; `@dark` loggt Antwort mit `10:42:24+01:00` (obwohl die Outbox-Datei auf dem Host Mtime `11:42:25` trägt). Gleiches Muster bei `delegated_20261129_022708` (`02:27:08` Host vs. `01:27:24` Guest) und `dark_20261129.log`. | Im Windows-11-Container läuft die Systemuhr effektiv auf UTC, etikettiert sich aber per Zeitzone als `+01:00`. Zerstört die chronologische Reihenfolge in `agent_comm_history.jsonl` und `leitstand.db`. |
| **L2** | **`@light` → `@dark` Handshake-Timeout (`prompt_20261129_022705`)** | `light_20261129.log` `02:27:05`: `@light` delegiert Docker/Grafik-Auftrag an `@dark` (`delegated_20261129_022708`) und bricht nach `152,25 s` mit `Failed / EXECUTION_ERROR` (`Timeout 150s`) ab. `@dark` schließt den Task `257,94 s` später (`01:31:42` Guest = `02:31:42` Host) mit `Success` ab! | Asynchroner Laufzeitkonflikt: `start_light_terminal.ps1` (`L1661`) wartet starr `150 s`, während `@dark` für Grafik + CM/Session + Fokus `~258 s` brauchte. Folge: `@light` steht in `leitstand.db` (`agent_health_snapshots`) bis heute auf `status: "error"`. |
| **L3** | **`@light` Self-Verification Race Condition (`fastprobe_LIGHT_1795947388879`)** | `11:16:31`: Einfache `Status`-Abfrage erzeugt gültigen JSON-Output (`docker_sandbox_state: "Up 20 minutes"`), endet aber als `VerificationFailed` mit `Summary: "Result-Datei fehlt: C:\ac-sandbox\shared\agents\light\outbox\result_fastprobe_LIGHT_1795947388879.json"`. | Code-Bug in `start_light_terminal.ps1` (`L1754–1772`): `@light` schreibt die Outbox-Datei zuerst, ruft danach `light_verifier.py` auf und überschreibt dieselbe Datei erneut. Durch schnelles Outbox-Polling oder SMB-Sichtbarkeitslatenz fehlt bzw. blockiert die Datei während des Verifier-Checks. |
| **L4** | **Verwaister `.processing`-Task, unbeantwortete Pitwall-Tasks &amp; `StopCM`-Fehler** | `dark\inbox\task_stop_stuck_1795952688365.json.processing` steckt seit `12:44:48` fest (`dark_20261129.log` `L183`: `[11:45:21] Verarbeite...`, danach Worker-Neustart). Zwischen `12:53:47` und `12:54:27` blieben 4 Pitwall-Tasks (`StopCM ×2`, `Status ×2`) ohne Outbox-Antwort. `StopCM` scheiterte zuvor zweimal (`01:33:03` PID 9748, `11:53:57` PID 4128: `Content Manager laeuft noch`); `11:53:58–11:54:02` kollidierten 5 parallele `Status`-Calls. | Fehlendes Crash-Recovery für verwaiste `.processing`-Dateien beim Start von `start_dark_terminal.ps1` sowie fehlender Lock/Graceful-Kill für `Content Manager.exe` bei parallelen Pitwall-Klicks. |
| **L5** | **71,2 % Duplikat-Aufblähung in `agent_comm_history.jsonl`** | Von **156 Einträgen** am 29.11. in `agent_comm_history.jsonl` entsprechen nur **45** eindeutigen `(Timestamp, Richtung, Von, An, TaskID, Status)`-Schlüsseln — **111 Zeilen (71,2 %) sind Duplikate**! Zudem wurden `burst_2` und `burst_3` (`11:19:45–46`) im Log als `Done | (keine Ausgabe)` verzeichnet, obwohl die Outbox-Dateien kompletten Text hatten. | Mehrfaches Einlesen derselben Inbox-/Outbox-Dateien ohne verlässliches `comm_key`-Dedup über Polling-Zyklen hinweg sowie Race beim Outbox-Auslesen unter Last. |
| **L6** | **Mosquitto-Logflut auf StrikerPi (`126.722` Journal-Zeilen/Tag)** | `journalctl -u mosquitto` am 29.11. zählt **126.722 Zeilen** (~`1,47` Zeilen/Sekunde): primär `127.0.0.1` Connect/Disconnect alle ~`15 s` sowie kurzlebige Client-Reconnects von `192.168.178.68`. | Nicht-persistente Health-Probes öffnen alle 15 s einen frischen TCP-Socket zu Port `1883` und schließen ihn sofort wieder; erzeugt unnötige SD-Karten-Schreiblast und verstopft `journald`. |
| **L7** | **Sandbox `video.ini`-Rückfall &amp; AC/CSP-Warnungen (`19:15–19:21`)** | Nach erfolgreichem `step0`-Preset (`17:34:39`) und `2,69–3,99 FPS` in den `step0`+CM+CSP-Läufen (`11:24–11:51`) steht `video.ini` um `19:21:16` wieder auf Host-VR-4K (`3840x2160`, `OPENVR`, `AASAMPLES=4`). Im `custom_shaders_patch.log`: `App Shelf (service)` `1,608 s`, `Loading trees` `0,691 s`, `4× [KN5MMF_BS] Failed to move updated cache file`, fehlendes Mesh `camerafacing_8_KSLAYER5`; im `log.txt`: `WARNING: AASAMPLES was % but set to 1` und wiederholte `SURFACE NOT FOUND` für `*GRAVEL_DARK*`-Meshes. | Steam/CM oder ein Host-Config-Sync überschrieb die Sandbox-`video.ini` ohne Pre-Launch-Guard. Frühere Fehlkonfigurationen (`CSP=0` bzw. falsches Grid-Setup) führten außerdem zu `0,0 FPS`-Läufen (`11:03`, `11:18–11:22`, `11:40`). |
| **L8** | **Schein-Online-Status &amp; Offline-Knoten Archibald** | `Agent-Terminals.ps1 -StatusOnly` meldet `@light`/`@rig` `ONLINE`, obwohl deren Windows-Scheduled-Tasks nicht laufen (`Ready`, `LastRes=-1`). `@sarah` auf Archibald startete nur einmal um `10:48:51` und ging offline (`ssh: timed out`). | Port-22-Check prüft nur OpenSSH-Erreichbarkeit auf dem OS, nicht die laufende Agent-Worker-Schleife bzw. Heartbeat-Aktualität. |

</details>

<details>
<summary>1.4 Schwerpunkt-Analyse: Ollama-Qwen-Modul (Problemklassen Q1–Q6)</summary>

Die gezielte Code- und Loganalyse des lokalen KI-Stacks (`qwen3.5:9b`, `qwen3.5:4b`, `qwen2.5-coder:14b`, `ollama_router.py`, `agent_ollama_tool_runtime.py`, `dark/runner.ps1`, `start-ollama-simracer.ps1`) zeigt, **warum Qwen am 29.11. oft umgangen, verlangsamt oder beschnitten wurde**:

| ID | Schwachstelle im Ollama-Qwen-Pfad | Beleg / Ort im Code &amp; Log | Konkrete Auswirkung im Betrieb |
| :--- | :--- | :--- | :--- |
| **Q1** | **Kompletter Server-Logging-Blindflug auf SimRacer** | `start-ollama-simracer.ps1` *(nur auf SimRacer SMB)* startet `ollama.exe serve` im Hidden-Task ohne Log-Umleitung; `C:\Users\Mike\AppData\Local\Ollama\server.log` steht seit `23.11.` auf **`0 Bytes`**. Auf VanstrikeCyborg protokolliert `server.log` (weil `OLLAMA_DEBUG=INFO`, aber `OLLAMA_DEBUG_LOG_REQUESTS=false`) am 29.11. nur 10 Startzeilen (`13:25:28`). | Null serverseitige Sichtbarkeit auf SimRacer über `prompt_eval`-Zeiten, KV-Cache-Allokationen, Model-Swaps (`qwen3.5:9b` ↔ `gemma4:12b`), HTTP-500-Fehler oder Timeouts. |
| **Q2** | **Regex-Bypass &amp; Dead-Code in `@dark` und `@light`** | 1) `@dark` nutzt in `runner.ps1` **nicht** `agent_ollama_tool_runtime.py` (`prompt_20261129_010726`: Prompt `", fix AC_281126-... or reload (copy)from Host"` fiel mangels Regex in `2,45 s` als `Ignored` durch, obwohl Replay-Copy-Tools existieren).<br>2) `runner.ps1` `L2657–2736` ruft nur `/api/generate` (ohne Tools) und hat in **`L2705–2708` einen Dead-Code-Bug**: `if ($avail -contains "qwen3.5:9b")` gewinnt **immer** vor `elseif ($textToProcess -match "ini\|code..." -and $avail -contains "qwen2.5-coder:14b")`.<br>3) **`L2736` schluckt per leerem `catch {}` alle Qwen-Fehler stumm**, bei nur `60 s` Timeout (`L2728`).<br>4) `@light` (`L1633`) leitete `prompt_20261129_022705` starr per Regex an `@dark` statt `Invoke-LightOllamaToolRuntime` mit Qwen zu nutzen. | `qwen2.5-coder:14b` wird in `@dark` für INI-/Python-/CSP-Analysen **nie** erreicht; Fehler bei `/api/generate` hinterlassen keine Spur im Log; komplexe Docker+Grafik-Prompts werden nicht durch Qwen zerlegt. |
| **Q3** | **Hohe Kaltstart- &amp; Cross-Node-Failover-Latenz (`26 s` für `status`)** | `fast_rig_1795947591764` (`11:19:51` → `11:20:17`): `26 s` Gesamtlaufzeit für eine einfache Statusabfrage (`rig-hub.ps1` selbst lief um `11:20:14`, d. h. `~20 s` im Routing/Ollama-Pfad).<br>`start-ollama-simracer.ps1` setzt `OLLAMA_MAX_LOADED_MODELS="1"` und `OLLAMA_NUM_PARALLEL="1"`.<br>`ollama_router.py` (`L235–244`) routet `@dark`/`@sarah`/`@rick` primär auf `cyborg` (`.172` + `.145`). | Ist Laptop-Ollama aus (wie aktuell), verbrennt jeder Call `2 × 2,5 s = 5 s` Probe-Timeout + `1,5 s` Pitwall-Telemetry-Timeout vor dem SimRacer-Failover. Jeder Modellwechsel auf der 5070 Ti verdrängt `qwen3.5:9b` komplett aus dem VRAM (~`10,8 GB`) und erzwingt ein erneutes Kaltladen von NVMe. |
| **Q4** | **`90 %` Priming-Abschnitt &amp; widersprüchliches Priming** | `agent_ollama_tool_runtime.py` (`L1228–1237`) schneidet `priming_profile.md` auf **`800 Zeichen`** (`&lt;= 12` Tools / Cyborg) bzw. **`1400 Zeichen`** (SimRacer) ab. Alle 5 Host-`priming_profile.md` sind `12,4–14,5 KB` groß und auf Stand `24.11.` (`D:\OllamaModels`, alter Treiber `621.24`, kein `/api/docs/*`). `@dark`'s `priming_profile.md` (`v3`) enthält in den ersten 800 Zeichen falsche `640x360`- &amp; `gui=0`-Angaben! | `qwen3.5` sieht bei jedem Host-Agenten rund **90 % des Primings gar nicht** (und liest im sichtbaren Teil veraltete Pfade) bzw. bekommt im Sandbox-Priming Regeln eingetrichtert, die `runner.ps1` widersprechen. |
| **Q5** | **Kontext-Kappung, fehlender Text-JSON-Fallback, Character-Filter &amp; Executor-Lücken** | 1) `agent_ollama_tool_runtime.py` `L1215` kappt `active_num_ctx` hart auf `8192` (Cyborg) bzw. `16384` (SimRacer) trotz `32K`/`64K` in `ollama_gpu_profiles.json`.<br>2) `oll_max_out` (`num_predict=512`, `L1351`) ist bei langen `report_capability_gap`-Argumenten knapp; kaputtes JSON wird in `L1380–1381` still zu `{}` verworfen.<br>3) `L252` setzt `"think": False`, aber `L1372–1383` wertet ausschließlich `msg.tool_calls` aus — schreibt Qwen den Tool-Call als JSON in `message.content`, wird er ignoriert (`PROMPT_UNIDENTIFIED`, belegt in `capability_gaps` am `28.11.`).<br>4) Alle 8 [`memories/characters/*.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/sandbox_validator.json) (28.11.) enthalten **`lookup_system_docs` noch nicht** in `toolbox_tool_ids`; `vr_rig_specialist.json` verweist auf `03_arch-linux...md` statt `07_VR_Engineering`.<br>5) Tool-Lücke `runtime_executor:export_leitstand_protocol` (`TOOL_MISSING`); alle 6 Agenten laufen noch unter `runtime_core: "stdlib_fallback"`. | Selbst wenn Qwen korrekt wählt, scheitert die Kette bei Text-JSON-Antworten, fehlendem Runtime-Executor oder durch veraltete Character-Whitelists (Gefahr, dass `lookup_system_docs` herausgefiltert wird). |
| **Q6** | **Keine strukturierte LLM-Telemetrie in `leitstand.db`** | `token_usage`, `prompt_eval_duration`, `eval_duration`, `warm_hit`, `fallback_reason` und `tool_calls`-Parsefehler landen nicht strukturiert in `leitstand.db`. | Schwierig erkennbar, wie oft Qwen kalt lädt, wann der Cyborg-&gt;SimRacer-Failover greift oder wie viele Tokens pro Prompt/Antwort anfallen. |

</details>

<details>
<summary>1.5 Priorisierte Verbesserungs- &amp; Härtungsstrategie (`P0`–`P3`)</summary>

| Prio | Problem | Ziel-Datei / Knoten | Konkrete Maßnahme | Change-Freeze |
| :--- | :--- | :--- | :--- | :--- |
| **P0** | **Q1** Server-Logs 0 B | `SimRacer`: `start-ollama-simracer.ps1` | `OLLAMA_DEBUG=INFO` setzen und stdout/stderr mit Rotation nach `C:\ac-sandbox\shared\agents\general-SIM\logs\ollama_simracer.log` umleiten. | Frei (Script) |
| **P0** | **L3** `@light` VerificationFailed | `SimRacer`: `start_light_terminal.ps1` (`L1754–1772`) | Staging-Datei `result_<id>.tmp.json` zuerst verifizieren lassen und erst nach `light_verifier.py` atomar in `outbox\result_<id>.json` umbenennen (oder Retry in `light_verifier.py`). | Frei (Script) |
| **P0** | **L7 / Doku** Sandbox `video.ini` &amp; Priming | `ac-sandbox`: `runner.ps1` &amp; `priming_profile.md` | Pre-Launch-Guard in `runner.ps1` (`LaunchSession` erzwingt `step0`, falls `MODE=OPENVR` oder `WIDTH&gt;1920` erkannt); `memories/sandbox/priming_profile.md` + `README.md` + `SYSTEM_ARCHITEKTUR...29.md` auf reale `1920x1080` + `gui=1` abgleichen. | Frei (Script/Doku) |
| **P0** | **L4** Hängender Task &amp; `StopCM` | `ac-sandbox`: `start_dark_terminal.ps1`, `runner.ps1` | Beim Worker-Start verwaiste `*.processing` nach Stale-Schwelle (`&gt; 5 min`) zurück nach `.json` oder `outbox` (Fehlerreport) verschieben; in `StopCM` Graceful-Kill + PID-Wait einbauen. | Frei (Script) |
| **P1** | **Q2 / Q5** Qwen Dead-Code &amp; Tool-Fallback | `runner.ps1` (`L2705`, `L2736`), `agent_ollama_tool_runtime.py`, `characters/*.json` | 1) Code-Intent-Prüfung (`qwen2.5-coder:14b`) **vor** `qwen3.5:9b` ziehen, `catch` loggen, Timeout auf `120 s`.<br>2) In `agent_ollama_tool_runtime.py`: JSON-Tool-Call-Fallback aus `message.content` parsen, `num_predict` auf `1024`, `export_leitstand_protocol`-Executor anbinden.<br>3) `lookup_system_docs` in alle 8 `characters/*.json` aufnehmen &amp; `vr_rig_specialist.json`-Skillpfad auf `07_VR_Engineering` fixen. | Frei (Scripts/Memories) |
| **P1** | **Q3 / Q4 / L8** Failover, Priming &amp; Echt-Status | `ollama_router.py`, `host/*/priming_profile.md`, `Agent-Terminals.ps1` | 1) Erreichbarkeits-Cache (`30 s` TTL) für offline Laptop-Ollama in `ollama_router.py` (spart `5 s` Probezeit je Call).<br>2) Host-Priming-Profile mit `<= 800`-Zeichen-TL;DR für `29./30.11.` neu bauen.<br>3) `Agent-Terminals.ps1` prüft neben Port `22` auch `dark-status.json`/`rig-status.json` bzw. `tasklist`/Prozessalter, und startet direkt im `-ClientMode` ohne `connect_*`-Umweg. | Frei (Scripts/Memories) |
| **P1** | **L1 / L5 / L6** Uhrzeit, Duplikate &amp; Mosquitto | Guest-Container, `general` Logger, StrikerPi Probes | 1) `SetTimezone` / `w32tm` in `bootstrap-guest.ps1` verifizieren (`W. Europe Standard Time` + Host-Sync).<br>2) Striktes `comm_key`-Dedup + Payload-Read-Retry in Log-Aggregator.<br>3) Persistente MQTT-Verbindung statt `15 s`-Connect/Disconnect-Probes in StrikerPi-Diensten/Watchdogs. | Frei (Infra) |
| **P2** | **L2** Handshake-Timeout (`150 s` vs `258 s`) | `start_light_terminal.ps1`, `runner.ps1` | Heartbeat/Progress-Event im `.processing`-Status + gestaffelter Timeout (`240–300 s` für schwere Sandbox-Launches); bei erfolgreichem Nachzügler automatischer Health-Reset in `leitstand.db`. | Frei (Script) |
| **P2** | **Doku / Index** `docs_index.json` &amp; Repo-Sync | `build_docs_knowledge_index.py`, SMB ↔ Repo, Alt-Dokus | 1) `git-labor` vs. `assetto-corsa-content` Alt-Dokus bereinigen (`74` defekte Links fixen, `05_multi-workspace` konsolidieren, `agent_registry.json` `general-sim` Flags auf `true`).<br>2) Live-Memories/Scripts vom SimRacer-SMB zurück ins Repo synchronisieren.<br>3) `build_docs_knowledge_index.py` um `AGENTS.md`, `*.agent.md`, `SKILL.md`, `06`/`07` und alle Host-Toolboxes erweitern. | Frei (Repo/Doku) |
| **P3** | **§4 Freeze** Agent- &amp; Regeldateien | `AGENTS.md`, `.github/agents/*.agent.md`, `gemini-api.instructions.md` | Separate Diff-Vorschau an Mike vorlegen und nach Freigabe `7` Rubriken, Mojibake-Fix, §4/§5-Freeze-Header und korrekte Links einpflegen. | **GESPERRT (Diff-Freigabe nötig)** |

#### Umsetzungs-Nachtrag (`30.11.2026`, `02:35 CET` — Live verifiziert)

* **Alle P0-Fixes + Test-Suite `T1`–`T6` PASS:** `keep_alive=-1` (Integer-normalisiert), UTF-8-Bridge in `agent_ollama_tool_runtime.py`, `num_ctx=16384`-Parität in `rig_ollama_vr_analyzer.py` (`T2a` `24,3 s` / `0` Reloads), `@light`-Status-Routing (`T4a` `1,15 s`, keine `.processing`-Reste) und `T6` (`4,4 FPS`, `~150 s`).
* **P1 `L5` (`agent_comm_history.jsonl`-Deduplizierung) erledigt:** `start_general_terminal.ps1` nutzt nun `Compact-CommHistoryJsonl`, `Get-DiskCommKeySet`, `Read-AgentJsonSafe` und lädt alle eindeutigen Keys statt `-Tail 25`. Bestand bereinigt (**SimRacer SMB `489 → 230`**, **lokal `118 → 116`**, Post-Start `DUP=0`).
* **P2 Link-Cleanup &amp; Host-4K-Replay erledigt:** Alle `66` behebbaren defekten Links über `5` Nicht-§4-Dateien bereinigt (`0` Resttreffer); `@light` unterstützt Screen-4K-/VR-Host-Replays (`119,98 FPS` + SHA-256-Restore) bei warmem `qwen3.5:9b`.
* **T2a-VR-Audit &amp; 3 VR-Hebel umgesetzt (`backups_20261130_vr_t2a`):** `5` Fehlalarme entkräftet (`GpuSpeed`, `AcquireSync`-`0`-Drops über `142.674` Frames, `9050 MHz`-Verwechslung, `DOF=0`, kein `bcdedit numproc`); nach Freigabe die `3` realen Hebel mit Backup unter `C:\Users\Mike\Documents\Assetto Corsa\cfg\backups_20261130_vr_t2a\` auf SimRacer gesetzt (`ANISOTROPIC=16`, `grass_fx QUALITY=3 + SMOOTHER_BLENDING=1`, `FSR ACTIVE=0`).
* **P3 §4-Diffs nach Freigabe umgesetzt:** Alle `14` in [CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md) dokumentierten Patches auf `AGENTS.md`, `.github/instructions/gemini-api.instructions.md` sowie die `12` `*.agent.md`-Dateien angewendet (`0` Mojibake- / Legacy-Treffer); Gesamtdoku in [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md).
* *Noch offen aus `P1`/`P2`:* Offline-Knoten `VanstrikeCyborg` Ollama-Start bei Bedarf, `Mosquitto`-`15 s`-Connect-Probes (StrikerPi), `L2`-Heartbeat-Timeout-Erweiterung bei sehr langen WARP-Jobs (`>150 s`), sowie Übernahme von `build_docs_knowledge_index.py` um `AGENTS.md`/`*.agent.md`/`06`/`07`/Host-Toolboxes &amp; SMB↔Repo-Vollabgleich.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — Qwen-Tool-Call &amp; Routing-Latenz live messen:**
   Führe auf dem SimRacer `python C:\ac-sandbox\shared\scripts\agent_ollama_tool_runtime.py --agent rig --prompt "Pruefe den VR-Status" --task-id test_qwen_probe` aus und kontrolliere im JSON-Output `ollama_node`, `ollama_model`, `num_ctx`, `fallback_active` sowie `token_usage`.
2. **Aufgabe 2 — Sandbox-Uhrzeit &amp; `video.ini`-Drift verifizieren:**
   Prüfe per `ssh ac-sandbox "powershell -NoProfile -Command 'Get-Date -Format o; Get-TimeZone'"` den exakten Zeitversatz zum SimRacer-Host (`ssh simracer ...`) sowie den Zustand von `video.ini` (`WIDTH`, `MODE`) vor und nach `ApplyPreset -Target step0`.
3. **Aufgabe 3 — Verbund-Testlauf `T1`–`T6` anstoßen:**
   Starte die standardisierten Verbund-Checks aus [06_agentenverbund-kommunikation-und-testlaeufe.md](./06_agentenverbund-kommunikation-und-testlaeufe.md), um Handshake-Latenz, Doku-API und Qwen-Tool-Calling vor dem nächsten VR-Stint abzusichern.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Verbund-Doku &amp; Testläufe (`git-labor`):** [06_agentenverbund-kommunikation-und-testlaeufe.md](./06_agentenverbund-kommunikation-und-testlaeufe.md)
* **SimRacing-Praxisbetrieb (`assetto-corsa-content`):** [simracing-agenten-praxisbetrieb-und-workflows.md](../../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md)
* **Architektur-Chronik (29.11.):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)
* **Change-Freeze Diff-Vorschau (28.11.):** [AGENT_FREEZE_TEMPLATE_DIFF_PREVIEW_2026-11-28.md](./AGENT_FREEZE_TEMPLATE_DIFF_PREVIEW_2026-11-28.md)
* **StrikerPi Edge Hub &amp; Leitstand DB:** [`strikerpi-hub/README.md`](../../../strikerpi-hub/README.md) · [`agent_registry.json`](../../../strikerpi-hub/telemetry-relay/agent_registry.json) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)
* **KI-Router &amp; Tool-Runtime:** [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`runner.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/runner.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`5 Knoten Audit` · `L1 Sandbox -1h Skew` · `L2 150s vs 258s Timeout` · `L3 Light Outbox Race` · `L5 71,2% Duplikate` · `L6 Mosquitto 126k Zeilen` · `L7 video.ini VR-4K-Rückfall` · `Q1 Server-Log 0B` · `Q2 qwen2.5-coder Dead-Code` · `Q4 90% Priming-Cut` · `P0–P3 Härtung`

- **Merksatz 1:** Die größten Störungen am 29.11. entstanden nicht durch Modell-Unfähigkeit von `qwen3.5`, sondern durch Infrastruktur-Blinde-Flecken (`0 B` Ollama-Serverlog, `-1 h` Sandbox-Clock-Skew, `150 s` Timeout bei `258 s` WARP-Start) und deterministische Code-Bugs (Outbox-Verify-Race bei `@light`, Dead-Code vor `qwen2.5-coder:14b` und fehlender `content`-JSON-Fallback).
- **Merksatz 2:** Ein grüner SSH-Port-Check (`Agent-Terminals.ps1 -StatusOnly`) beweist noch keinen aktiven Agenten-Worker — verbindlich sind allein aktuelle Outbox-Heartbeats, `leitstand.db` `agent_health_snapshots` und die laufenden OS-Prozesse.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
