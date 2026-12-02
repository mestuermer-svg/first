> **Thema:** Agentenverbund — Architektur, Kommunikationsprotokolle, 2-Stufen-Priming, HMAC-Manifest v2, Dual-GPU-50/50-Routing & ausführbare Verbund-Testläufe (`T1`–`T7`)
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Referenz- und Test-Handbuch für `git-labor`)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Letztstand:** [📋 30.11.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) · **Forensik 29.11.:** [🔍 Log- &amp; Doku-Analyse](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md) · **SimRacing-Praxis:** [🏎️ AC-Content Praxisbetrieb](../../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Verbund-Architektur, Kommunikation &amp; Testläufe (dieses Dokument)](./06_agentenverbund-kommunikation-und-testlaeufe.md)** *(aktuell)*
- **[Stand 30.11. (T1–T6 PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2 &amp; 50/50 Dual-GPU)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)**
- **[Forensik- &amp; Logfile-Analyse 29.11.](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)** *(Schwachstellen L1–L8 &amp; Q1–Q6)*
- [Stand 29.11. (Sandbox Grafikstufen, CM-Start, Doku-API &amp; Dual-GPU/Terminal-Ausbau)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)
- [Schnittstelle &amp; Terminals (Basis-Spezifikation)](./05_workspace-schnittstelle-simracer-und-agenten-terminals.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die saubere Rollen- und Dokumentationsgrenze zwischen **`git-labor`** (Systemarchitektur, Agenten-Verbund, Protokolle &amp; Testläufe) und **`assetto-corsa-content`** (SimRacing-Praxisbetrieb, Hardware, Sandbox, VR &amp; Telemetrie) anwenden.
* Alle **5 Kommunikationskanäle** des Verbunds (SMB/JSON-Handshake, StrikerPi REST/WebSockets + `LEITSTAND_API_TOKEN` &amp; SQLite, Mosquitto MQTT, direktes SSH `-ClientMode` und die **50/50 Dual-GPU-KI-Schaltweiche** mit Ollama/Qwen) technisch exakt zuordnen.
* Die komplette **7-stufige Verbund-Test-Suite (`T1`–`T7`)** inklusive Pass-Kriterien eigenständig ausführen, um Latenz, Clock-Skew, Qwen-Tool-Calling, Dual-GPU-50/50-Balance &amp; `LIVE_RACE`-Failover, `@light`-QA, Doku-API (`/api/docs/*`), **2-Stufen-Modular-Priming** sowie **HMAC-Manifest-v2-Tamper-Schutz** zu verifizieren.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Rollen- &amp; Doku-Abgrenzung (`git-labor` vs. `assetto-corsa-content`) + Kanonische 7 Agenten</summary>

Die Dokumentation folgt der funktionalen Trennung beider Workspaces:

* **`git-labor/Doku/05_Agents/` (diese Doku-Linie):** Beschreibt den **Agentenverbund als verteiltes System** — Topologie über alle 5 Rechner, Transport- und Handshake-Protokolle, SQLite-Leitstand-Governance, Dual-GPU-LLM-Routing, Doku-Wissens-API sowie reproduzierbare System-Tests.
* **`assetto-corsa-content/docs/` ([SimRacing-Praxisbetrieb](../../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md)):** Beschreibt die **konkrete SimRacing-Arbeit der Agenten** — VR-Setup (90 Hz), Hardware-Steuerung, Sandbox-Replays/Setups, Telemetrie-Coaching und Notfall-Runbooks auf der Strecke.

Die kanonische Definition liegt in [`agent_registry.json`](../../../strikerpi-hub/telemetry-relay/agent_registry.json) (Stand: 7 Rollen, Alias `general` → `general-sim`):

| Kanonische ID | Name | Ziel-Knoten (Live) | Default-Ollama-GPU | Default `AgentCharacter` | Kernaufgabe im Verbund |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`cyborg`** | General Cyborg | `VanstrikeCyborg` (`192.168.178.172` LAN / `.145` WLAN Ollama, lokal) | Cyborg RTX 5060 (8 GB) | *(Copilot CLI global)* | Lokaler IDE-/Copilot-Orchestrator; Laptop-, VS-Code-, MCP- &amp; Diff-Prüfung (nicht remote dispatchbar) |
| **`general-sim`** | General Sim | `StrikerPi` (`192.168.178.86`, `/opt/general-sim/`) | SimRacer RTX 5070 Ti (16 GB) | `leitstand_commander` | Leitstand-Kommandant, SQLite-Bibliothek (`leitstand.db` v2), Approval-Gates (`AUTO`/`MANUAL`), Character-/Tool-Governance |
| **`light`** | SimRacer Light | `SimRacer` (`192.168.178.68:22`) | SimRacer RTX 5070 Ti | `qa_orchestrator` | Host-Orchestrator, Docker-Lifecycle (`ac-win11-sandbox`), 2-Stufen-QA (`light_verifier.py`), Content-Staging |
| **`rig`** | Rig Agent | `SimRacer` (`192.168.178.68:22`) | SimRacer RTX 5070 Ti | `vr_rig_specialist` | Native SimRacer-Hardware (VIVE Focus Vision 90 Hz, Fanatec CSW V2.5, Hisense 4K TV), SteamVR, Focus-Watchdog |
| **`dark`** | Dark Agent | `ac-win11-sandbox` (`192.168.178.68:2222`) | Cyborg RTX 5060 *(Fallback 5070 Ti)* | `sandbox_validator` | Isolierte Test- und Replay-Ausführung im Windows-11-Container (`runner.ps1`, Grafikstufen `step0`–`step3`, `MeasureFps`) |
| **`sarah`** | Sarah Coach | `Archibald` (`192.168.178.98:22`) | Cyborg RTX 5060 ↔ SimRacer 5070 Ti (50/50) | `pitwall_race_engineer` | 50-Hz-Telemetrie-Coaching (`:9996`), Pitfile-Optimierung (`.ini`), FFmpeg-Replay-Schnitt, VR-Radio-TTS (`:8092`) |
| **`rick`** | Rick Agent | `StrikerPi` (`192.168.178.86:22`) | Cyborg RTX 5060 | `edge_infra_guardian` | 24/7 Edge-Hub-Wächter: Telemetry-Relay (`:8080`), Mosquitto (`:1883/:9001`), Caddy (`:80`), NetBird (`100.64.0.0/10`), Bare-Git |

*Hinweis zu Charakter-Overlays, Skill-Playbooks &amp; HMAC-Manifest v2:* Neben den 6 Worker-/Leitstand-Standardcharakteren liegen unter `ac-sandbox/shared/memories/characters/` zwei einwechselbare Spezial-Profile (`setup_and_preset_qa.json`, `telemetry_diagnostics_specialist.json`), die über die Leitstand-API aktiviert und nach Aufgabenende per `characters/revert` zurückgesetzt werden. Alle **`8` `AgentCharacter`-JSONs**, **`6` `priming_profile.md`** und **`2` Layer-2-Skill-Playbooks** (`characters/skills/vr_frametime_diagnostics.md`, `characters/skills/setup_preset_qa.md`) werden gemeinsam über [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) (**`version: 2`**, `signed: true`, `hmac_prefix: f0e5c7f3353c`) fail-closed geprüft.

</details>

<details>
<summary>1.2 Die 5 Kommunikationskanäle im Verbund (inkl. Signalfluss-Diagramm)</summary>

Der Verbund arbeitet nicht über ein einzelnes Monopol-Protokoll, sondern über fünf klar getrennte Transportebenen:

```mermaid
flowchart LR
    CYB["VanstrikeCyborg / @cyborg (Laptop .172)"] -->|SSH :22 / -ClientMode| SIM["SimRacer Host (@light, @rig .68)"]
    CYB -->|SSH :2222 / -ClientMode| SBX["ac-win11-sandbox (@dark .68:2222)"]
    CYB -->|SSH :22 / HTTP :8080 / MQTT :1883| PI["StrikerPi Hub (@general-sim, @rick .86)"]
    CYB -->|SSH :22| ARC["Archibald Pitwall (@sarah .98)"]

    SIM -->|SMB C:\\ac-sandbox\\shared (50ms Handshake)| SBX
    SIM -->|UDP :50005 (50 Hz Telemetrie)| PI
    PI -->|UDP :9996 + WS /ws/telemetry| ARC
    PI -->|Caddy :80 / FastAPI :8080 / SQLite v2| CYB
    SBX -->|OLLAMA HTTP :11434 (Qwen / Gemma)| SIM
```

1. **SMB / JSON Atomic Handshake (`50 ms` Wakeup):**
   - **Pfad:** `\\192.168.178.68\ac-sandbox\shared\agents\<agent>\{inbox,outbox,logs}\` (im Guest `\\host.lan\Data\agents\...`, auf SimRacer `C:\ac-sandbox\shared\agents\...`).
   - **Ablauf:** Aufgaben werden als UTF-8-JSON in `inbox/` abgelegt (Hilfsskripte [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) / [`sim_agent_bridge.py`](../../labs/03_python/sim_agent_bridge.py)), durch atomares Umbenennen nach `<task_id>.json.processing` geclaimt (`Write-AgentJsonAtomic` / `Read-ClaimedAgentJson`) und mit `outbox/result_<task_id>.json` quittiert.
   - **Parallel-Schutz:** Ein XOR-Mutex (`execution_mutex.lock`, 120 s TTL) verhindert Konflikte zwischen parallelen Host- und Sandbox-Läufen; die Host-Abstimmung läuft über `host_coordination_state.json`.
2. **StrikerPi HTTP/REST &amp; WebSockets (`http://192.168.178.86:8080`, `telemetry_relay.py` `v2.0.0`, 52 Routen):**
   - **System &amp; Agents:** `GET /health`, `GET /api/status`, `GET /api/agents/registry`, `POST /api/agents/ensure`, `POST /api/voice/dispatch`, `WEBSOCKET /ws/terminal/{agent}`.
   - **Leitstand-DB, Auth &amp; Governance (`leitstand_db.py` `SCHEMA_VERSION = 2`):** `GET /api/leitstand/db/stats`, `POST /api/leitstand/db/sync`, `GET /api/leitstand/db/search`, `GET /api/leitstand/db/tools`, `POST /api/leitstand/tools/{swap,request}`, `GET/POST /api/leitstand/characters*`, **`GET /api/leitstand/characters/manifest`** (signiertes HMAC-Manifest **v2**, `8` Characters + `8` Priming-/Skill-Dateien), `GET/POST /api/leitstand/health`, `POST /api/leitstand/ingest`. Schreibende POST-Endpunkte prüfen `LEITSTAND_API_TOKEN` (`HTTP 401` ohne gültiges Token).
   - **Doku-Wissens-API ([`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py)):** `GET /api/docs/index`, `GET /api/docs/search`, `GET /api/docs/read`.
   - **Approvals &amp; Sandbox:** `GET /api/approvals/state`, `POST /api/approvals/{policy,decide}`, `POST /api/wheel/release`, `GET/POST /api/sandbox/*`.
   - **KI-Schaltweiche:** `GET /api/llm/status`, `GET /api/ollama/gpus`, `POST /api/ollama/action`, `POST /api/llm/gemini` (`v1beta/interactions`).
3. **Mosquitto MQTT Broker (`192.168.178.86:1883` TCP / `:9001` WebSockets):**
   - Echtzeit-Push für Betriebsmodi (`simrig/mode`), Agenten-Steuerung (`simrig/agent_control`), Telemetrie (`simrig/telemetry`) und schnelle Task-Signale (`agents/<agent>/inbox`). Caddy (`:80`) und `gitlabor-api.service` (`127.0.0.1:8085`) ergänzen das Web-Routing auf StrikerPi.
4. **Direktes SSH (`-ClientMode`, `:22` &amp; `:2222`):**
   - [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) und die VS-Code-Tasks in `git-labor.code-workspace` öffnen per SSH direkt die interaktiven Konsolen (`-ClientMode` auf Windows bzw. `bash -l` auf StrikerPi/Archibald).
   - **Wichtige Netzwerk-Besonderheit:** Die WLAN-IP `.145` von `VanstrikeCyborg` liefert aus StrikerPi-Sicht aktuell `Host key verification failed`; stabile SSH-Ziele nutzen daher die verkabelten/primären Adressen (`192.168.178.68`, `.86`, `.98`, `.172` bzw. NetBird `100.64.0.0/10`), während **Ollama `:11434` auf Cyborg** automatisch über `.145` (WLAN) oder `.172` (LAN) aufgelöst wird.
5. **Dual-GPU 50/50 Ollama-Qwen / Gemini KI-Schaltweiche ([`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py), [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) &amp; [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py)):**
   - **Modi:** `ollama` (rein lokal im LAN), `auto` (lokal zuerst, bei Sperre/Ausfall Gemini-Fallback über StrikerPi) und `gemini` (Cloud direkt).
   - **Hardware-Ziele:** SimRacer RTX 5070 Ti (16 GB VRAM, `C:\OllamaModels`, `qwen3.5:9b`, `gemma4:12b`, `qwen2.5-coder:14b`; Runtime-Cap `num_ctx=16384`, `keep_alive=-1`) und Cyborg RTX 5060 Laptop (8 GB VRAM, `qwen3.5:4b`, `gemma4:e4b`; Runtime-Cap `num_ctx=8192`).
   - **50/50 Dual-GPU-Lastausgleich (`ollama_balance_state.json`):** Im Normalbetrieb verteilen `ollama_router.py` und `sarah_worker.py` Inferenzaufträge per persistiertem Zähler `dispatch_count` gleichmäßig auf beide GPUs (`SimRacer qwen3.5:9b` ↔ `Cyborg qwen3.5:4b`); Scoring in `ollama_router.py`: `dispatch_count + (gpu_util_pct / 250.0) + (0.0 if warm_hit else 0.15)` (`sarah_worker.py`: `dispatch_count + (0.0 if warm_hit else 0.15)`).
   - **`LIVE_RACE`-Schutz vs. Desktop-Replay-Ausnahme (Stand 30.11.):** `rig-hub.ps1` Watchdog, `ollama_router.py` und StrikerPi `telemetry_relay.py` entladen/sperren die RTX 5070 Ti **hart (`0 %` KI-Last)** ausschließlich bei aktivem SteamVR (`vrserver`/`vrmonitor`/`vrcompositor`) oder Nicht-Replay-Rennen (`acs.exe` ohne `[REPLAY] ACTIVE=1`) sowie `force_simracer_locked=True` / `gpu_background_allowed=false` — dann routet die Weiche sofort 100 % auf **Cyborg `qwen3.5:4b`** (bzw. Gemini im `auto`-Modus). Bei reinem Content Manager oder **Desktop-Replay (`[REPLAY] ACTIVE=1`)** bleibt `qwen3.5:9b` gepinnt im VRAM; in `telemetry_relay.py` sind die OS-VRAM-Warnschwellen entsprechend kalibriert (`unload_recommended` bei `warn` erst ab `free_mib < 2000` oder `gpu_util_pct >= 55 %`).

</details>

<details>
<summary>1.3 End-to-End Auftragslebenszyklus, Governance &amp; QA-Kette</summary>

Jeder Auftrag im Verbund durchläuft eine strikte 6-stufige Ausführungskette mit Anti-Workaround-Verifikation:

1. **Einlieferung &amp; Governance:** Der Nutzer, `Send-SimAgentTask.ps1` oder StrikerPi Pitwall schreibt ein UTF-8-JSON in die Ziel-Inbox (oder schickt einen SSH-/MQTT-Trigger). Je nach `approval_policy.json` (`AUTO` vs. `MANUAL`) prüft General Sim die Freigabe; mutierende Lenkrad-/FFB-Eingriffe blockiert zuvor `rig_wheel_safety_guard.py`.
2. **Worker-Ensure &amp; Claim:** Läuft kein interaktiver Terminal-Worker, startet StrikerPi `POST /api/agents/ensure` den Scheduled Task in Desktop-Session 1 (z. B. `AgentTerminal_Dark`). Der Worker benennt das Task-JSON atomar nach `.processing` um.
3. **Intent-Routing &amp; Tool-Auswahl:**
   - Bekannte strukturierte Actions (z. B. `@dark -Action LaunchSession`) laufen direkt durch deterministische PowerShell-/Python-Handler.
   - Freie Prompts bei `@light`/`@rig` (und perspektivisch `@dark`) laufen über [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py): Lädt die agentenspezifische `toolbox.json`, den `AgentCharacter` sowie per **2-Stufen-Modular-Priming ([`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py))** nach Fail-Closed **HMAC-Manifest-v2-Prüfung** (`CharacterIntegrityError` bei Abweichung) die kompakte `core_persona` (`compact_4b` `700` / `medium_9b` `1.000` / `full_cloud` `1.400` Zeichen) plus prompt-passende Skill-Playbooks (`vr_frametime_diagnostics.md`, `setup_preset_qa.md`, Budget `1.800` / `3.000` / `6.600`), prüft `check_gpu_guardrail` und ruft über die **50/50 Dual-GPU-Schaltweiche (`ollama_router.py`)** `qwen3.5` per `/api/chat` (`think: False`) zum exakt einen passenden `tool_call` auf.
   - Deckt kein Werkzeug den Auftrag ab, **muss** `report_capability_gap` statt eines erfundenen Erfolgs aufgerufen werden -> Protokollierung in `capability_gaps` und `MISSING_TOOLS_REPORT.md` inklusive konkretem Ollama-Erweiterungsvorschlag.
4. **Doku-Lazy-Loading (`lookup_system_docs`):** Fragt ein Agent nach Systemregeln, Grafikstufen oder Ports, lädt `doc_knowledge_interface.py` über lokale `docs_knowledge/` oder StrikerPi `GET /api/docs/{index,search,read}` ausschließlich die relevanten Abschnitte nach (`max_chars` begrenzt, kontextschonend).
5. **2-Stufen-QA-Verifikation (`light_verifier.py`):** Nach Abschluss schreibt der Worker `outbox/result_<task_id>.json` (mit `executed_handler`, `tool_used`, `before`, `after`, `changes`). `@light` prüft in Stufe 1 Schema &amp; Toolbox-Whitelist und in Stufe 2 unabhängig den realen Systemzustand (Prozesse, Dateien, Exit-Codes). Fehlende Verifikation markiert den Task hart als `VerificationFailed`.
6. **Persistenz in StrikerPi `leitstand.db`:** `leitstand_protocol.jsonl` und die Outbox-/Log-Artefakte werden per `leitstand-db-sync.timer` (~minütlich) nach SQLite (`log_entries` + FTS5-Volltextsuche, `capability_gaps`, `agent_health_snapshots`) auf StrikerPi repliziert.

</details>

<details>
<summary>1.4 Ausführbare Verbund-Testläufe (Standard-Test-Suite `T1`–`T6`)</summary>

Diese 6 reproduzierbaren Tests prüfen nach Code-, Doku- oder Konfigurationsänderungen systematisch alle Schnittstellen des Verbunds (auszuführen vom `VanstrikeCyborg`-Terminal aus):

### `T1` — Erreichbarkeit, SSH-Zugang, Dienste &amp; Clock-Skew-Check (Host vs. Sandbox)

* **Befehl (PowerShell auf `VanstrikeCyborg`):**
  ```powershell
  powershell -NoProfile -ExecutionPolicy Bypass -File .\labs\Agent-Terminals.ps1 -StatusOnly
  Invoke-RestMethod "http://192.168.178.86:8080/api/status" | Format-List mode, mqtt_connected, active_source
  Invoke-RestMethod "http://192.168.178.86:8080/api/leitstand/db/stats" | Format-List
  ssh simracer "powershell -NoProfile -Command 'Get-Date -Format o'"
  ssh ac-sandbox "powershell -NoProfile -Command 'Get-Date -Format o'"
  ```
* **Pass-Kriterien:**
  * StrikerPi `/api/status` meldet `mqtt_connected = True`; `/api/leitstand/db/stats` liefert `schema_version = 2` ohne Fehler.
  * Zeitdifferenz zwischen `simracer` und `ac-sandbox` beträgt **`< 5 Sekunden`** *(Hinweis: Zeigt der Vergleich `~3600 s` Versatz wie am 29.11., liegt Befund **L1** vor -> Zeitzone/Clock im Container syncen)*.
  * Hinweis: Neben `-StatusOnly` zusätzlich per `ssh simracer "schtasks /Query ..."` prüfen, dass `AgentTerminal_Light`/`_Rig` bzw. Worker real laufen (siehe Befund **L8**).

### `T2` — Ollama-Qwen Tool-Calling, Latenz &amp; Gap-Erkennung (`agent_ollama_tool_runtime.py`)

* **Befehl (via SSH auf `SimRacer`):**
  ```powershell
  ssh simracer "python C:\ac-sandbox\shared\scripts\agent_ollama_tool_runtime.py --agent rig --prompt `"Pruefe VR-Status und Host-Bereitschaft`" --task-id test_t2_rig_status"
  ssh simracer "python C:\ac-sandbox\shared\scripts\agent_ollama_tool_runtime.py --agent rig --prompt `"Flashe bitte eine neue Fanatec-Firmware direkt ueber das proprietaere SDK`" --task-id test_t2_gap_check"
  ```
* **Pass-Kriterien:**
  * Aufruf 1 (`status`/`vr`): Exit-Code `0`, JSON enthält `tool_used = "manage_rig_hub"`, `ollama_node = "simracer"` (oder `"cyborg"` bei `LIVE_RACE`), `fallback_active = false` (wenn 5070 Ti frei) und gültiges `token_usage`.
  * Aufruf 2 (unbekanntes SDK): Exit-Code `2`, `tool_used = "report_capability_gap"`, `ollama_extension_proposal` ist befüllt (kein Halluzinieren einer erfolgreichen Ausführung).

### `T3` — Dual-GPU-Failover &amp; `LIVE_RACE`-Schutz (`--simulate-5070-lock`)

* **Befehl:**
  ```powershell
  ssh simracer "python C:\ac-sandbox\shared\scripts\ollama_router.py --shared C:\ac-sandbox\shared --agent light --simulate-5070-lock"
  ```
* **Pass-Kriterien:**
  * JSON liefert `node != "simracer"` (entweder Routing-Ausweichziel `"cyborg"` mit `qwen3.5:4b` sofern Laptop-Ollama online ist, oder im `auto`-Modus Gemini-Fallback — im reinen `ollama`-Modus bei Offline-Laptop sauberes `allowed: false` mit Begründung statt stiller RTX-5070-Ti-Last).

### `T4` — `@light` → `@dark` Handshake &amp; 2-Stufen-QA-Regression (Check auf `L2`/`L3`)

* **Befehl (von `VanstrikeCyborg` aus):**
  ```powershell
  .\labs\Send-SimAgentTask.ps1 -TargetAgent light -Action Status -Prompt "status" -Wait -TimeoutSeconds 30
  .\labs\Send-SimAgentTask.ps1 -TargetAgent dark -Action Status -Prompt "status" -Wait -TimeoutSeconds 30
  ```
* **Pass-Kriterien:**
  * Beide Tasks schließen innerhalb `&lt; 15 s` mit Status **`Success`** oder **`VerifiedSuccess`** ab.
  * Es darf **kein** `VerificationFailed` mit `"Result-Datei fehlt"` auftreten (Regressionstest zu Bug **L3**) und keine Datei dauerhaft als `*.processing` in `inbox/` liegen bleiben (**L4**).

### `T5` — Agenten-Doku-Schnittstelle (`/api/docs/*` &amp; `doc_knowledge_interface.py`)

* **Befehl:**
  ```powershell
  Invoke-RestMethod "http://192.168.178.86:8080/api/docs/index?limit=10" | Select-Object ok, total_docs
  Invoke-RestMethod "http://192.168.178.86:8080/api/docs/search?q=step0+Hot-Reload&limit=5" | ConvertTo-Json -Depth 4
  ssh simracer "python C:\ac-sandbox\shared\scripts\doc_knowledge_interface.py --action read --doc 05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md --section 1.4 --max-chars 1500"
  ```
* **Pass-Kriterien:**
  * `ok = True`, relevante Treffer zurückgeliefert, `read` bleibt strikt innerhalb `max_chars` (schont das Ollama-Kontextbudget).

### `T6` — Sandbox Grafikstufe `step0` + CM-Replay + `MeasureFps` + `video.ini`-Guard

* **Befehl (via SSH auf `ac-sandbox`):**
  ```powershell
  ssh ac-sandbox "powershell -NoProfile -ExecutionPolicy Bypass -File \\host.lan\Data\agents\dark\runner.ps1 -Action ApplyPreset -Target step0"
  ssh ac-sandbox "powershell -NoProfile -Command 'Select-String -Path `\"C:\Users\Docker\Documents\Assetto Corsa\cfg\video.ini`\" -Pattern `\"WIDTH|HEIGHT|MODE|SHADOW_MAP_SIZE\"`'"
  ssh ac-sandbox "powershell -NoProfile -ExecutionPolicy Bypass -File \\host.lan\Data\agents\dark\runner.ps1 -Action LaunchSession -Target replay"
  ssh ac-sandbox "powershell -NoProfile -ExecutionPolicy Bypass -File \\host.lan\Data\agents\dark\runner.ps1 -Action MeasureFps"
  ```
* **Pass-Kriterien:**
  * `video.ini` zeigt `WIDTH=1920`, `HEIGHT=1080`, `MODE=WIN` (kein `OPENVR`/`3840x2160`-Rückfall!), `SHADOW_MAP_SIZE=-1`, `general.ini` `ENABLED=1`, `gui.ini` `ENABLED=1`.
  * `MeasureFps` misst `fps &gt; 1.0` (`status = 1` bei Replay, verifiziert am 30.11. mit **`4,4 FPS`** bei `~150 s` Ladezeit / `88,8 s` `Sim::Sim` auf 4-vCPU-WARP; `0,0 FPS` weist auf blockierten CM-Start oder falsches `video.ini` hin).

### `T6b` — SimRacer Host-4K-Replay via `@light` bei gepinntem `qwen3.5:9b` (`Desktop` vs. `VR`)

* **Befehl (`Send-SimAgentTask.ps1` / `manage-simracer-session.ps1` über `@light`):**
  ```powershell
  .\labs\Send-SimAgentTask.ps1 -TargetAgent light -Action LaunchHostReplay -Params @{ replay = "AC_281126-072918_O_rss_gtm_bayer_i6_evo_fn_nurburgring_nordschleife_sprint_arena.acreplay"; display_mode = "Desktop" } -Wait -TimeoutSeconds 60
  .\labs\Send-SimAgentTask.ps1 -TargetAgent light -Action MeasureHostFps -Wait -TimeoutSeconds 30
  .\labs\Send-SimAgentTask.ps1 -TargetAgent light -Action StopHostReplay -Wait -TimeoutSeconds 30
  ```
* **Pass-Kriterien (Stand 30.11.2026 verifiziert):**
  * Alle 3 Tasks schließen mit `VerifiedSuccess` ab; `acs` liegt direkt im Vordergrund (`ForegroundResult.ok = true`, Session-1-Task Priorität `4`).
  * Im `Desktop`-Modus werden `video.ini` (`3840x2160`, `MODE=DEFAULT`, `FILTER=pure`) + `vr_tweaks.ini` (`ENABLED=0`) aktiv gesetzt, **`qwen3.5:9b` bleibt mit `keep_alive=-1` geladen** (`119,98 FPS`, `13.402 / 16.303 MiB` VRAM, `PITWALL_LOCKED = False`, `unload_recommended = False`, Parallel-Inferenz `1,76 s`).
  * `StopHostReplay` beendet AC/CM und stellt `video.ini`, `race.ini` &amp; `vr_tweaks.ini` SHA-256-verifiziert wieder her (`display_mode = "VR"` entlädt hingegen bewusst Ollama für SteamVR).
  * **Letzter Voll-Durchlauf (`30.11.2026`):** `T1`–`T6` inkl. `T2a` (`24,3 s`, `0` Reloads), `T4a` (`1,15 s`, `VerifiedSuccess`) &amp; `T6b` alle **PASS**.

### `T7` — Modular-Priming, HMAC-Manifest-v2-Tamper-Check &amp; 50/50 Dual-GPU-Balance

* **Befehl (HTTP + SSH SimRacer + Unit-Suites):**
  ```powershell
  Invoke-RestMethod "http://192.168.178.86:8080/api/leitstand/characters/manifest" | Select-Object version, signed
  ssh simracer "python C:\ac-sandbox\shared\memories\shared\antigravity_safety_policies.py"
  ssh simracer "python C:\ac-sandbox\shared\agents\core\test_agent_core_framework.py -v"
  ssh simracer "python C:\ac-sandbox\shared\scripts\agent_ollama_tool_runtime.py --agent light --prompt `"Pruefe den Status des SimRacer Hosts`" --task-id systest_modular_live --backend ollama"
  ```
* **Pass-Kriterien (Stand 30.11.2026 verifiziert):**
  * **Dual-GPU 50/50 Balance (`5.1`):** 6 aufeinanderfolgende `ollama_router.select_ollama_target(shared_root, agent="light")`-Aufrufe verteilen **`3× simracer (qwen3.5:9b)`** + **`3× cyborg (qwen3.5:4b)`**; bei `force_simracer_locked=True` deterministischer Schwenk auf `cyborg` (`qwen3.5:4b`). `@sarah`-Status-Regression meldet `Success` + `leitstand_confirmed=True` + `"Dual-GPU 50/50 Ausgleich"`.
  * **2-Stufen-Modular-Priming (`5.2` + Live-Lauf):** `@rig`/`@light` unter `compact_4b` &amp; `medium_9b` bleiben strikt im Budget (`core_chars <= core_budget`, `skill_chars <= skill_budget`), `SINGLE_PASS_STEREO_REAL=0` bleibt in `@rig compact_4b` ungekürzt (`506/700`) erhalten; Live-Lauf liefert `manifest_verified: true`, `selected_skill_playbooks: ["setup_preset_qa.md"]`, `ephemeral_wiped: true`.
  * **HMAC-Manifest v2 &amp; Tamper-Schutz (`5.3` + Unit-Tests):** StrikerPi `/api/leitstand/characters/manifest` liefert `version: 2`, `signed: true` (`8` Characters + `8` Priming-/Skill-Dateien); alle `5/5` Tamper-/Injektionsversuche lösen `CharacterIntegrityError` aus; `antigravity_safety_policies.py` **`17/17 PASS`**, `test_agent_core_framework.py` **`12/12 OK`**, `test_leitstand_db.py` **`9/9 OK`** (`TOTAL_SECRET_LEAKS=0`).
  * **Autarker E2E-Umlauf (Stand `30.11. 04:39 CET`):** Über [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) verifiziert über `@light` (`4zdr`), `@light -> @rig` (`0dgw`), `@rig` direkt (`ntid`, `VerifiedSuccess` inkl. `ack_by_light: true`), `@sarah` (`tito`, `qwen3.5:9b` mit `think: False`, `leitstand_confirmed: true`) und `@general -> @rick` (`e4vk`/`043019`, `leitstand_confirmed: true`) bei `leitstand.db` `312` Log-Einträgen (`41` bestätigt, Docker `Stopped`).

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — `T1` und `T5` als Schnellcheck ausführen:**
   Prüfe mit `Agent-Terminals.ps1 -StatusOnly`, `/api/status` und `/api/docs/search?q=runner.ps1` innerhalb von 15 Sekunden den Grundzustand des Verbunds und notiere eventuelle Offline-Knoten oder Zeitversätze zwischen Host und Container.
2. **Aufgabe 2 — `T2` mit `ollama` vs. `auto` vergleichen:**
   Teste `agent_ollama_tool_runtime.py` zuerst mit `--backend ollama` (bei Offline-Laptop) und anschließend mit `--backend auto`, um zu beobachten, ob die Schaltweiche sauber auf die RTX 5070 Ti bzw. den Gemini-Fallback wechselt.
3. **Aufgabe 3 — Protokoll-Nachverfolgung in SQLite:**
   Suche per `curl "http://192.168.178.86:8080/api/leitstand/db/search?q=test_t2"` oder im StrikerPi-Leitstand (`docs search`) nach deinem ausgeführten Testlauf in `leitstand.db`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Forensischer Bericht (29.11.):** [ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)
* **SimRacing-Praxisbetrieb (AC-Workspace):** [simracing-agenten-praxisbetrieb-und-workflows.md](../../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md)
* **Architektur-Chronik (30.11.):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) · **(29.11.):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)
* **Launcher &amp; Bridge (`git-labor`):** [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) · [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) · [`sim_agent_bridge.py`](../../labs/03_python/sim_agent_bridge.py)
* **StrikerPi Hub &amp; Registry:** [`agent_registry.json`](../../../strikerpi-hub/telemetry-relay/agent_registry.json) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) · [`general_sim_terminal.py`](../../../strikerpi-hub/general-sim/general_sim_terminal.py)
* **Ollama-Qwen Stack (`assetto-corsa-content`):** [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py)
* **Modular-Priming &amp; Manifest v2 (`assetto-corsa-content`):** [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) · [`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py) · [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) · [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) · [`vr_frametime_diagnostics.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vr_frametime_diagnostics.md) · [`setup_preset_qa.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/setup_preset_qa.md)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`7 Kanonische Rollen` · `5 Transportebenen` · `SMB 50ms Atomic` · `StrikerPi :8080 (52 Routen)` · `LEITSTAND_API_TOKEN` · `SQLite SCHEMA_VERSION=2` · `MQTT :1883/:9001` · `SSH -ClientMode` · `50/50 Dual-GPU (9B↔4B)` · `2-Stufen-Priming` · `HMAC-Manifest v2 (8+8)` · `2-Stufen-QA (light_verifier)` · `/api/docs/*` · `Test-Suite T1–T7`

- **Merksatz 1:** Der Verbund trennt strikt zwischen Orchestrierungs-/Leitstand-Logik (`git-labor` + StrikerPi) und operativer SimRacing-Ausführung (`SimRacer` + `ac-win11-sandbox` + `Archibald`); jeder Auftrag endet erst nach unabhängiger 2-Stufen-QA durch `@light`, HMAC-v2-Prüfung bzw. strukturierter `report_capability_gap`-Meldung.
- **Merksatz 2:** Die Test-Suite `T1`–`T7` deckt alle kritischen Nahtstellen ab: Container-Uhrzeit (`T1`), Ollama-Qwen-Tool-Calling (`T2`), `LIVE_RACE`-GPU-Schutz (`T3`), Outbox-Verify-Race (`T4`), Doku-Budget (`T5`), Sandbox- vs. Host-4K-Replay (`T6`/`T6b`) sowie **Modular-Priming, HMAC-Manifest v2 &amp; 50/50 Dual-GPU-Ausgleich (`T7`)**.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
