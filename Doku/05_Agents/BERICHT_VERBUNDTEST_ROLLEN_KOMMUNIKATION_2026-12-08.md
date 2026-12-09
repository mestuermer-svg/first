> **Thema:** Verbundtest (ohne `@dark` & Sandbox) — Agenten-Abläufe, Fähigkeiten, Kommunikationswege, vollständige Rollen- & Tool-Change-Architektur, Logging-Forensik & Optimierungsvorschläge
> **Autor:** Michael Stürmer / Agentenverbund (`VanstrikeCyborg`, `SimRacer`, `StrikerPi`, `Archibald`)
> **Datum:** 08.12.2026 *(Testfenster: `04:29:40`–`04:37:43 CET` / `03:29:40`–`03:37:43 UTC`)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Letztstand:** [📋 System-Änderungen 08.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md) · **Vorherige Berichte:** [📊 Sarah &amp; SW-Handoff 06.12.](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md) · [🔍 Log-Forensik 29.11.](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)

**Verwandte Module (`05_Agents/`):**
- [04 • Priming, Memory &amp; Multi-Agent-Orchestrierung](./04_agenten-trainieren-primen-und-orchestrieren.md)
- [05 • Workspace-Schnittstelle, Terminals &amp; XOR-Mutex](./05_workspace-schnittstelle-simracer-und-agenten-terminals.md)
- [06 • Agentenverbund, Kommunikation &amp; Testläufe T1–T7](./06_agentenverbund-kommunikation-und-testlaeufe.md)
- [07 • Charakterbereiche primen, erstellen &amp; verteilen](./07_charakterbereiche-primen-erstellen-und-verteilen.md)
- [08 • `@dark` Sandbox-Werkstatt, § 4 &amp; DB v5](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)
- 👉 **[Verbundtest-Bericht 08.12. • Abläufe, Kommunikation, Rollen/Tool-Changes &amp; Forensik (dieser Bericht)](./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md)** *(aktuell)*

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele &amp; Scope des Verbundtests</b></summary>

* Den real getesteten Leistungsstand des Produktivverbunds (**`@general` / `General_SIM`, `@light`, `@rig`, `@sarah`, `@rick`**) über **alle aktiven Transportwege** (HTTP-Gateway, SMB Inbox/Outbox, Handshake + 2-Stufen-QA, Voice-Dispatch &amp; `qwen_workflow_recorder`) einordnen.
* Bewusste Testgrenze verstehen: **`@dark` und Docker-Sandbox (`ac-win11-sandbox`, `:2222`) wurden gemäß ausdrücklicher Vorgabe komplett ausgespart** (`docker ps -a` auf `SimRacer`: Docker Engine gestoppt / Container offline; keinerlei `@dark`-Aufträge ausgelöst).
* Die vollständige Architektur der **`11` freigegebenen Rollen (`AgentCharacter`)**, des autonomen **Rollenwechsels (`FrozenAgentCore`)** sowie dynamischer **Tool-Changes (`standby` &harr; `active`)** zwischen `gemini-4-argon` / `gemini-4-carbon` / `gemini-3.8-flash` und `qwen3.5:4b` / `qwen3.5:9b` technisch nachvollziehen.
* Alle real gemessenen **Schwachpunkte in LLM-Routing, Rollen-Matching, Logging-Konsistenz, Zeichensatz-Encoding und Host-Sync** mit exakten Belegen sowie einem priorisierten **`P0`–`P2`-Optimierungsplan** kennen.

</details>

<details open>
<summary><b>Kernkonzepte &amp; Verbundtest-Auswertung</b></summary>

<details open>
<summary>1. Executive Summary &amp; Reale Testumgebung (08.12.2026)</summary>

Im Produktiv-Verbundtest wurden am **08.12.2026 (`04:29`–`04:37 CET`)** insgesamt **`15` Testläufe plus `5` isolierte Gemini-Modell-Probes** über vier aktive Rechner (`VanstrikeCyborg`, `SimRacer`, `StrikerPi`, `Archibald`) durchgeführt:

1. **Sofortiger Live-Ausfall von `gemini-4-argon` (`VT1`):** Im global aktiven Ausgangsprofil (`llm_backend="gemini"`, `llm_gemini_model="gemini-4-argon"`) schlug bereits der erste Verbund-Dispatch an `@light` (`gs_20261208_032940_0bfb`) nach `6,07 s` mit **`404 not_found`** fehl: Google hat `models/gemini-4-argon` (wie auch `models/gemini-2.5-flash`) serverseitig abgeschaltet und verweist in der Fehlermeldung auf **`models/gemini-4-carbon`**.
2. **Funktionsfähiger Gesamtverbund mit `gemini-3.8-flash`, `gemini-4-carbon` &amp; `qwen3.5`:** Nach temporärer Policy-Umschaltung auf **`gemini-3.8-flash`** (`VT1b`–`VT4c`) und **`ollama` / Qwen** (`VT_QWEN_1`–`VT_QWEN_3`, `VT_GENERAL`) arbeiteten **`@general`, `@light`, `@rig`, `@sarah` (`-Action AskEngineer` + Voice-Dispatch) und `@rick`** sauber zusammen — inklusive Cross-Agent-Delegation (`@light` &rarr; `@rig`), 2-Stufen-QA (`VerifiedSuccess`), **autonomem Rollenwechsel**, **Standby-Tool-Aktivierung**, **Sarah-Voice-Callback (`StrikerPi=True | UDP=True`)** und **`qwen_workflow_recorder`-Mitschnitt (`6` JSONL-Datensätze / Qwen-Einträge in `testsession_qwen_tool_log.md`)**.
3. **`@dark` / Sandbox strikt ausgeschlossen:** `ssh simracer "docker ps -a"` meldete `failed to connect to the docker API at npipe:////./pipe/dockerDesktopLinuxEngine`. `@dark` kommt in diesem Bericht ausschließlich in der statischen Rollenmatrix vor; es erfolgten null Sandbox-Starts oder -Dispatches.
4. **Sauberer Ausgangszustand wiederhergestellt:** Die Pitwall-Policy (`/api/approvals/state`) wurde nach Testabschluss wieder auf `llm_backend="gemini"`, `llm_gemini_model="gemini-4-argon"`, `mode="DELEGATED"`, `effective_mode="ENGINEERING"` zurückgesetzt (`03:37:01Z`), `wheel_release` blieb durchgehend auf `EMERGENCY_REVOKE_PITWALL`.

</details>

<details>
<summary>2. Agenten-Abläufe &amp; Fähigkeiten im Verbund (Ist-Stand aus Code &amp; Testläufen)</summary>

Die folgende Übersicht beschreibt die real beobachteten Abläufe und Fähigkeiten aller **fünf getesteten Live-Agenten** (plus Dispatcher `General_Cyborg`); `@dark` ist nur zur Abgrenzung aufgeführt.

| Agent &amp; Knoten | Standard-Rolle &amp; LLM-Standard | Kernfähigkeiten &amp; Werkzeuge (aktiv) | Verifizierter Ablauf im Verbundtest |
| :--- | :--- | :--- | :--- |
| **`General Cyborg`** (`VanstrikeCyborg`, `.172`/`.145`) | Copilot Dispatcher (`.copilot/agents/`) | VS Code / Laptop-Steuerung, [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1), `docs_knowledge`-Aufbau | Startet Tasks mit XOR-Mutex (`execution_mutex.lock`) über StrikerPi HTTP `:8080` (`HttpLeitstand`) oder SSH-Fallback (`DirectLegacy`) |
| **`@general` / `General_SIM`** (`SimRacer`, `.68` + `StrikerPi` DB) | `leitstand_commander` (`inherit`) | Routing expliziter `@light`/`@rig`/`@sarah`/`@rick`-Ziele, Auto-Routing, `query_leitstand_protocol`, `review_missing_tools_digest`, `lookup_system_docs`, `report_capability_gap` | [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) pollt `general-SIM/inbox/`, routet `@sarah`/`@rick` ans StrikerPi-Gateway (`/api/voice/dispatch`, `/api/agent-dispatch`), schreibt `@light` in `light/inbox/` und ingestiert Quittungen in `leitstand.db` |
| **`@light`** (`SimRacer` Host, `.68`) | `qa_orchestrator` (`inherit` &rarr; Qwen/Gemini) | **Host-AC/CM/CSP-Orchestrator &amp; 2-Stufen-QA:** `verify_worker_result`, `delegate_to_rig`, `manage_sim_session`, `export_leitstand_protocol`, `lookup_system_docs`, `report_capability_gap`; **Standby:** `manage_cm_csp_config`, `analyze_track_kn5_mips`, `optimize_track_vr_mips`, `manage_sw_tasks` *(Sandbox-Tools nur noch Legacy)* | Bereinigt Prompt via `Get-LightEffectiveIntentPrompt`, unterscheidet Host vs. positive `@dark`-Sandbox, delegiert Hardware/FFB/VR an `@rig` (`light_to_rig_*`), ruft danach [`light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py) auf (`VerifiedSuccess`) und bestätigt `@sarah` direkt via `StrikerPi + UDP :9996` |
| **`@rig`** (`SimRacer` Host, `.68`) | `vr_rig_specialist` (`inherit` &rarr; Qwen/Gemini) | **Host-Hardware, Display, VR &amp; FFB:** `inspect_display_and_nvidia`, `apply_display_sharpness_profile`, `analyze_vr_telemetry`, `apply_vr_stufe3_fixes`, `manage_rig_hub`, `inspect_wheel_ffb_safety`, `propose_or_apply_wheel_ffb_setting`, `lookup_system_docs`, `report_capability_gap`; **Standby:** `manage_vivehub_vr` | Nimmt delegierte Tasks (`light_to_rig_*`) aus `rig/inbox/` entgegen, wendet harte Hardware-Gates an (Fanatec/Boxenstopp-Interlock + `RIG_MANUAL_RELEASE_REQUIRED`), schützt `video.ini` via `Invoke-VrVideoIniGuard`, liefert strikt `Executed` an `@light` zurück |
| **`@sarah`** (`Archibald`, `.98`) | `pitwall_race_engineer` (`inherit` &rarr; `google_gemini_via_strikerpi`) | **Live-Coaching &amp; Sprach-Schnittstelle:** `live_race_coach_and_tts`, `optimize_pitfile_setup`, `delegate_sw_to_light` (`[[DISPATCH:light|...]]` &rarr; `/api/voice/dispatch`), `lookup_system_docs`, `report_capability_gap` | [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) arbeitet per StrikerPi-Poll; besitzt vor dem LLM frühe Keyword-Kurzschlüsse (`ProcessPrompt` vs. `AskEngineer`), nutzt `build_primed_persona_context` und ruft bei LLM-Fragen den `google_gemini_via_strikerpi`-Pfad auf |
| **`@rick`** (`StrikerPi`, `.86`) | `edge_infra_guardian` (`inherit` &rarr; deterministisch/Ollama) | **24/7 Edge/Infra/Git:** `edge_relay_and_mqtt_status`, `lookup_system_docs`, `report_capability_gap` *(ausgenommen von AC/CM/CSP am Host)* | `rick_worker.py` pollt `/opt/rick-agent/inbox/` bzw. HTTP-Queue und prüft `systemd`-Dienste (`telemetry-relay`, `mosquitto`, `rick-agent`, `sshd`); bei `action="status"` komplett ohne LLM-Latenz (~`4 s`) |
| **`@dark`** *(ausgespart)* | `sandbox_validator` (`gemini`) | Docker-Sandbox `ac-win11-sandbox` (`:2222`), `Character Academy`, `workshop_*`-Tools | **Im Verbundtest 08.12. deaktiviert &amp; nicht aufgerufen** (`dockerDesktopLinuxEngine` offline) |

</details>

<details open>
<summary>3. Verbundtest-Protokoll: Alle Testläufe im Detail (`VT0`–`VT5`, `VT_QWEN_*`, `vt_carbon_rig_1`)</summary>

| Test-ID | Task-ID / Ziel-Kette | Backend / Modell | Dauer / Status | `leitstand_confirmed` | Verifiziertes Ergebnis &amp; Befund |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`VT0`** | `-QueryStatus` &amp; `-QueryLeitstand` (`StrikerPi :8080`) | HTTP API / SQLite | &lt; `2 s` · OK | — | `MQTT=online`, `log_entries=550`, `open_gaps=1`, `schema_v=5`. **Bug:** `/api/status` liefert `policy: null` &rarr; Konsole druckt falsch `[MANUAL]` statt `DELEGATED`. |
| **`VT1`** | `gs_20261208_032940_0bfb` (`@general -> @light`) | `gemini-4-argon` | `6,07 s` · **Failed** | `True` | Google API **`404 not_found`** (`models/gemini-4-argon` abgeschaltet). `@light` führte zuvor autonomen Swap `qa_orchestrator -> setup_and_preset_qa` (`03:29:46Z`) + Revert (`03:29:48Z`) durch. |
| **Probe** | `ollama_router.call_gemini_interaction` (5 Modelle) | `google_genai_sdk` | Einzelchecks | — | `gemini-4-argon`: `404`; `gemini-2.5-flash`: `404`; **`gemini-4-neon`**: Text `OK`, **`CALLS: []` (kein Tool-Call)**; **`gemini-4-carbon`** &amp; **`gemini-3.8-flash`**: Text + Tool-Call OK. |
| **`VT1b`** | `gs_20261208_033204_e553` (`@general -> @light`, `AI test setup` validate) | `gemini-3.8-flash` | `15,31 s` · **Failed** | `False` | Swapt fälschlich zu `setup_and_preset_qa`, nutzt Standby-Tool `manage_cm_csp_config`, alle VR/Extra-FX/Pure-Checks OK; Exit `Failed` nur wegen vorbestehendem `UPGRADE_TEXTURES=1 (0xc0000374 Risiko)`. Kein Qwen-Log-Eintrag. |
| **`VT2`** | `gs_20261208_033230_319d` (`@general -> @light -> @rig`) | `gemini-3.8-flash` | `8,1 s` · **VerifiedSuccess** | `True` | `@rig` prüfte `inspect_display_and_nvidia` (`HISENSE`, `RTX 5070 Ti 3840x2160 @ 60Hz`, `4012/16303 MiB`, `621.47`), `@light`-QA bestätigte. Qwen-Recorder `6265bb2840aa`. |
| **`VT3`** | `gs_20261208_033247_dcfe` (`@general -> @light` als `cm_track_architect`) | `gemini-3.8-flash` | `44,63 s` · **VerifiedSuccess** | `True` | Autonomer Rollenwechsel `qa_orchestrator -> cm_track_architect`, aktivierte `analyze_track_kn5_mips` (`11/20`) + `optimize_track_vr_mips` (`12/20`), Scan `ks_silverstone` (`249` Texturen, `1` Kandidat), danach sauberer Revert (**`41 s`** Swap-Overhead). Recorder `9632e5ee15c2`. |
| **`VT4`** | `gs_20261208_033005_4d88` / `voice_...033008_f8e7` (`@sarah` `ProcessPrompt`) | Keyword-Kurzschluss | ~`1 s` · **Success** | *(Umleitung)* | Prompt mit Wort `"Pitwall"` traf `sarah_worker.py:808` (`launch_pitwall.sh` &rarr; fokussierte Chromium `FocusedExisting(0x5640a7fed270)` statt Frage zu beantworten). |
| **`VT4b`** | `gs_20261208_033342_08c7` / `voice_...033346_5037` (`@sarah` `AskEngineer`) | `gemini-3.8-flash` | `9 s` Worker / `16 s` E2E · **Success** | `True` | Umging Keyword-Falle: `google_gemini_via_strikerpi \| Priming=True`, korrekte Standby-Antwort (`Abu Dhabi 2021 Chq`, `:8092`). Log zeigt aber `cm_track_architect.md` SHA-Warnung. |
| **`VT4c`** | `voice_20261208_033404_8f97` (`SarahCoach -> /api/voice/dispatch -> @light`) | `gemini-3.8-flash` | `6,03 s` · **VerifiedSuccess** | **`False`** | `@light` führte `manage_sim_session` (`Get Host`: `rss_formula_hybrid_x_2026 @ abu_dhabi_2021_chq`) aus, meldete `StrikerPi=True \| UDP=True` an `@sarah`. Recorder `24a8de6cbe2d`. |
| **`VT5`** | `gs_20261208_033014_281b` / `voice_...033018_ecd6` (`@rick` `status`) | Deterministisch (non-LLM) | ~`4 s` · **Success** | `True` | Prüfbericht: `telemetry_relay`, `mosquitto`, `rick_agent`, `sshd` alle `active`. Ignoriert Prosa-Prompt-Zusätze bei `action="status"`. |
| **`VT_QWEN_1`** | `gs_20261208_033511_b61f` (`@general -> @light`, `race.ini Get`) | `ollama` / **`qwen3.5:4b` (Cyborg)** | `50,14 s` · **VerifiedSuccess** | `True` | Obwohl `SimRacer 5070 Ti` idle war, routete Balance-State (`44` vs `50`) nach `Cyborg 4B` (`~50 s` inkl. Modell-Ladezeit). Recorder `2d03d8a2ed74`. |
| **`VT_QWEN_2`** | `gs_20261208_033609_a6d5` (`@general -> @light`, `lookup_system_docs`) | `ollama` / **`qwen3.5:4b` (Cyborg)** | `7,81 s` · **VerifiedSuccess** | `True` | `lookup_system_docs` fand `8` Doku-Treffer zu `qwen_tool_workflows_runbook` in `local:C:\ac-sandbox\shared\docs_knowledge`. Recorder `6de4a534529c`. |
| **`VT_QWEN_3`** | `gs_20261208_033626_1fcd` (`@general -> @light -> @rig`, FFB-Check) | `ollama` / **`qwen3.5:4b` (Cyborg)** | `9,46 s` · **VerifiedSuccess** | **`False`** | `inspect_wheel_ffb_safety`: `FF_GAIN=0.8`, `5.3 Nm` (`4.24 Nm`), `LOCK=440.0°`, `Fanatec=True`, `RIG_MANUAL_RELEASE_REQUIRED`. Recorder `eff0879bc2fa`. **3x UTF-8-Mojibake** sichtbar. |
| **`VT_GENERAL`** | `gs_20261208_033642_3554` (`@general` Auto-Route &rarr; `@light`) | `ollama` / **`qwen3.5:4b` (Cyborg)** | `8,82 s` · **VerifiedSuccess** | **`False`** | `@general` routete sauber an `@light` (`manage_sim_session Get`), `VerifiedSuccess`, aber **Gateway meldete `leitstand_confirmed=False`**. |
| **`vt_carbon_rig_1`** | Direkter CLI-Lauf (`@rig`, `--backend gemini --gemini-model gemini-4-carbon`) | `gemini-4-carbon` | `26 s` · **Failed** | `False` | Runtime (`5414+109=5523` Tokens) wählte `analyze_vr_telemetry` (aktivierte sogar `analyze_track_kn5_mips`), doch Subprozess [`rig_ollama_vr_analyzer.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_ollama_vr_analyzer.py) **las `pitwall_control_policy.json` (`gemini-4-argon`) und crashte `rc=1` / `404`!** |

</details>

<details open>
<summary>4. Kommunikations-Architektur &amp; Transportwege im Verbund</summary>

Der Verbund nutzt fünf verschränkte Kommunikationskanäle, gesteuert über [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1), [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py), [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) sowie die Dateisystem-Warteschlangen auf `SimRacer`:

```mermaid
sequenceDiagram
    autonumber
    participant GC as "General_Cyborg (VanstrikeCyborg)"
    participant SP as "StrikerPi (:8080 Leitstand & DB)"
    participant GS as "General_SIM (SimRacer)"
    participant L as "@light (SimRacer Host)"
    participant R as "@rig (SimRacer Host)"
    participant S as "@sarah (Archibald)"
    participant RK as "@rick (StrikerPi)"

    Note over GC,SP: Transportwahl in Send-SimAgentTask.ps1 via XOR-Mutex
    GC->>SP: POST /api/general-sim/dispatch (HttpLeitstand)
    SP->>GS: SSH-Queue (general-SIM/inbox/gs_*.json)
    alt Ziel = @light oder @rig
        GS->>L: SMB inbox/gs_*_light.json (Host-Regel: SimRacer zuerst)
        opt Hardware / Display / VR / FFB noetig
            L->>R: delegate_to_rig -> rig/inbox/light_to_rig_*.json
            R-->>L: rig/outbox/result_light_to_rig_*.json (Status: Executed)
            L->>L: Stage-2 QA via light_verifier.py
        end
        L-->>GS: light/outbox/result_*.json (Status: VerifiedSuccess / Failed)
        L-->>SP: host_coordination_protocol.jsonl + Ingest
    else Ziel = @sarah oder @rick
        GS->>SP: POST /api/voice/dispatch bzw. /api/agent-dispatch
        SP->>S: Poll -> ~/ac-pitwall/inbox/voice_*.json -> LLM/AskEngineer
        SP->>RK: Poll -> /opt/rick-agent/inbox/voice_*.json -> systemd Check
        S-->>SP: ~/ac-pitwall/outbox/result_*.json
        RK-->>SP: /opt/rick-agent/outbox/result_*.json
        SP-->>GS: HTTP-Antwort an General_SIM
    end
    GS-->>SP: Record-GeneralProtocol -> leitstand_protocol.jsonl & /api/leitstand/ingest
    GS-->>GC: general-SIM/outbox/result_*.json (via Polling /api/general-sim/result)

    Note over S,L: Sprach-Direktpfad ohne General_SIM (VT4c)
    S->>SP: [[DISPATCH:light|...]] -> POST /api/voice/dispatch
    SP->>L: Direkt in light/inbox/voice_*.json (DriverVoice_Sarah)
    L-->>S: /api/voice/confirm (StrikerPi=True) + UDP :50005 -> :9996 (TTS)
```

* **XOR-Mutex-Transportwahl:** [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) erwirbt einen lokalen/SimRacer-`execution_mutex.lock` (`HttpLeitstand` bevorzugt, `DirectLegacy` über SMB/SSH nur bei Erreichbarkeits-Fallback), damit HTTP-Gateway und Direkt-Dateiquelle sich nicht überschreiben.
* **`@sarah` &rarr; `@light` Direktkreis (`VT4c`):** Statt über `General_SIM` schreibt StrikerPi Fahrer-Sprachaufträge direkt als `voice_*.json` (`DriverVoice_Sarah`) in `light/inbox/`. `@light` bestätigt nach QA doppelt: über StrikerPi HTTP `/api/voice/confirm` (`StrikerPi=True`) **und** per UDP-Multicast/Direct-Packet von Port `:50005` an `:9996` (`UDP=True`) zur Sprachausgabe im Cockpit (`:8092`).
* **Qwen-Workflow-Recorder (`VT2`, `VT3`, `VT4c`, `VT_QWEN_*`):** Nach erfolgreichem `Executed` / `VerifiedSuccess` schreibt [`qwen_workflow_recorder.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/qwen_workflow_recorder.py) automatisch einen deduplizierten JSONL-Eintrag (`general-SIM/logs/qwen_workflow_runs.jsonl`) sowie die kuratierte Runbook-Sektion in [`testsession_qwen_tool_log.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/testsession_qwen_tool_log.md).

</details>

<details open>
<summary>5. Rollen-Übersicht (`11` Profile) &amp; Mechanik von Rollenwechsel + Tool-Changes</summary>

<details open>
<summary>5.1 Vollständige Übersicht aller 11 freigegebenen `AgentCharacter`-Rollen</summary>

Die kanonische Rollen-Bibliothek liegt auf StrikerPi in `leitstand.db` (Schema `v5`, Abfrage `leitstand_db.py chars`) sowie gespiegelt in `C:\ac-sandbox\shared\memories\characters/*.json`:

| # | `character_id` | Typ / Rev | Standard-Agent (`DEFAULT_CHARACTER_BY_AGENT`) | `allowed_hosts` | Primäre `toolbox_tool_ids` |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | **`leitstand_commander`** | Default | `general-sim` | `strikerpi, cyborg, simracer` | `query_leitstand_protocol`, `review_missing_tools_digest`, `lookup_system_docs`, `report_capability_gap` |
| `2` | **`qa_orchestrator`** | Default | `light` | `simracer, cyborg` | `verify_worker_result`, `delegate_to_rig`, `delegate_to_dark`, `manage_sim_session`, `manage_docker_sandbox`, `manage_sw_tasks`, `export_leitstand_protocol`, `lookup_system_docs`, `report_capability_gap` |
| `3` | **`vr_rig_specialist`** | Default | `rig` | `simracer` | `inspect_display_and_nvidia`, `apply_display_sharpness_profile`, `analyze_vr_telemetry`, `apply_vr_stufe3_fixes`, `manage_rig_hub`, `inspect_wheel_ffb_safety`, `propose_or_apply_wheel_ffb_setting`, `lookup_system_docs`, `report_capability_gap` |
| `4` | **`sandbox_validator`** *(ausgespart)* | Default | `dark` | `sandbox, ac-sandbox` | `12` Sandbox-/Academy-Tools (`workshop_*`, `manage_academy_software`, `practice_character_skill`, `draft_character_profile`, `get_sandbox_status`, `list_sandbox_and_host_content`, `read_sandbox_logs`, `lookup_system_docs`, `query_gemini_docs`, `report_capability_gap`) |
| `5` | **`pitwall_race_engineer`** | Default | `sarah` | `archibald, cyborg` | `live_race_coach_and_tts`, `optimize_pitfile_setup`, `delegate_sw_to_light`, `lookup_system_docs`, `report_capability_gap` |
| `6` | **`edge_infra_guardian`** | Default | `rick` | `strikerpi` | `edge_relay_and_mqtt_status`, `lookup_system_docs`, `report_capability_gap` |
| `7` | **`cm_csp_operator`** | Swappable (`v1.0.1`, Rev `2`) | *(Swap-Rolle)* | `simracer, sandbox, ac-sandbox, cyborg` | `manage_cm_csp_config`, `manage_sim_session`, `analyze_track_kn5_mips`, `optimize_track_vr_mips`, `verify_worker_result`, `manage_docker_sandbox`, `export_leitstand_protocol`, `lookup_system_docs`, `report_capability_gap` |
| `8` | **`cm_track_architect`** | Swappable (`v1.0.0`, Rev `1`) | *(Swap-Rolle)* | `simracer, sandbox, ac-sandbox, cyborg` | `analyze_track_kn5_mips`, `optimize_track_vr_mips`, `lookup_system_docs`, `report_capability_gap` |
| `9` | **`setup_and_preset_qa`** | Swappable | *(Swap-Rolle — Altlast!)* | `sandbox, ac-sandbox, simracer` | `get_sandbox_status`, `validate_setups`, `apply_sandbox_preset`, `lookup_system_docs`, `report_capability_gap` |
| `10` | **`telemetry_diagnostics_specialist`** | Swappable | *(Swap-Rolle)* | `simracer, cyborg` | `analyze_vr_telemetry`, `manage_rig_hub`, `inspect_display_and_nvidia`, `lookup_system_docs`, `report_capability_gap` |
| `11` | **`vivehub_vr_expert`** | Swappable | *(Swap-Rolle)* | `simracer, sandbox, ac-sandbox, cyborg` | `manage_vivehub_vr`, `analyze_vr_telemetry`, `apply_vr_stufe3_fixes`, `manage_rig_hub`, `inspect_display_and_nvidia`, `lookup_system_docs`, `report_capability_gap` |

</details>

<details open>
<summary>5.2 Wie Rollenwechsel (`FrozenAgentCore`) &amp; Tool-Changes (`standby` &harr; `active`) funktionieren</summary>

Rollenwechsel und Werkzeugwechsel sind zweistufig in [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py), [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py), [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) und [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) verankert:

1. **Autonome Bedarfserkennung vor dem Task (`detect_autonomous_character_swap`):** Noch bevor ein LLM-Call startet, prüft der Kern den Prompt gegen freigegebene Rollen (`allowed_hosts` muss zum Knoten passen, z. B. `simracer`). Erkennt er ein Ziel-Rollen-Signal (z. B. `cm_track_architect` in `VT3` oder das Wort `preset` in `VT1b`), stößt `request_character_swap()` einen Wechsel an.
2. **Sperrschutz (`Dual-Gate` in `character_model.py`):** Steht eine Rolle in `IN_EDITING_STATES` / `workshop_role_locks.json` auf `"In Bearbeitung"`, wird sie für Live-Agenten gesperrt (`check_active_role_usable`). Nur freigegebene Rollen (`approved`) mit gültiger **HMAC-SHA256-Signatur (`character_manifest.sha256.json` v2)** dürfen geladen werden.
3. **2-Stufen-Modular-Priming &amp; Bindung (`bind_character`):** Je nach Zielmodell lädt `priming_loader.py` den Rollenkontext abgestuft (`compact_4b` für `qwen3.5:4b`, `medium_9b` für `qwen3.5:9b`, `full_cloud` mit `core_budget=1400` / `skill_budget=6600` für Gemini) plus die zugehörigen Playbooks (`characters/skills/*.md`). Gleichzeitig wird ein **`role_work_journal`** in `leitstand.db` eröffnet.
4. **Dynamisches Tool-Magazin (`standby` &harr; `active`) je Modell-Budget:**
   * **Harte Tool-Limits:** `qwen3.5:4b` darf maximal **`12` aktive Tools** laden (`thinking=False`), `qwen3.5:9b` maximal **`20` Tools**, Cloud-Gemini maximal **`64` Tools** (`include_standby_tools=True`).
   * **Domänen-Expansion (`_expand_9b_domain_standby_tools` &amp; `_activate_character_standby_tools`):** Braucht die geladene Rolle Tools aus der `standby`-Reserve (wie in `VT3`: `analyze_track_kn5_mips` `11/20` und `optimize_track_vr_mips` `12/20`), schiebt die Runtime sie für die Task-Laufzeit ins aktive Magazin (`magazin_tool_swaps`) und de-aktiviert bei Platzmangel selten genutzte aktive Tools (`LIFO`-Prinzip).
   * **Laufzeit-Eskalation (`report_capability_gap` / `request_general_sim`):** Stellt erst das Modell fest, dass eine Kompetenz fehlt, meldet es über `report_capability_gap` bzw. `general_sim_character_request` an `General_SIM`, der fehlende Rollen/Tools per `leitstand_db.py` nachführen kann.
5. **Garantierter Rückbau nach Task-Ende (`runtime_finally` + `on_task_finished`):** Unabhängig vom Ausgang (`VerifiedSuccess` oder `Failed`) laufen in `finally`: (a) Rückstufung aller temporär aktivierten Magazin-Tools auf `standby`, (b) Rückwechsel auf `DEFAULT_CHARACTER_BY_AGENT` (`revert_reason: "runtime_finally"`), (c) **`wipe_ephemeral_state()`** zum Löschen flüchtiger Task-Memory-/Cache-Keys und Temp-Dateien (in `VT3` z. B. komplett protokolliert bis `03:33:34Z`).

```mermaid
flowchart LR
    A["Prompt eingeht<br/>(z. B. VT3: cm_track_architect)"] --> B["detect_autonomous_character_swap<br/>(allowed_hosts + HMAC-v2 + Lock-Check)"]
    B -->|"Swap erlaubt"| C["bind_character + Priming<br/>(4B compact / 9B medium / Gemini full_cloud)"]
    B -->|"Standardrolle reicht"| D["Default-Rolle<br/>(@light=qa_orchestrator / @rig=vr_rig_specialist)"]
    C --> E["_activate_character_standby_tools<br/>(Standby -> Active bis 12 / 20 / 64 Limit)"]
    D --> E
    E --> F["Tool-Ausfuehrung &amp; Verifikation<br/>(light_verifier.py + Qwen-Recorder)"]
    F --> G["runtime_finally:<br/>Tools -> standby + Role-Revert + wipe_ephemeral_state()"]
```

</details>

</details>

<details open>
<summary>6. Forensik: Nachgewiesene Schwachpunkte in Logging, Kommunikation, Routing &amp; Rollen</summary>

Alle 12 folgenden Schwachstellen wurden im Verbundtest am **08.12.2026** direkt durch Logs, JSON-Outboxes oder Tool-Outputs nachgewiesen:

| # | Kategorie | Nachgewiesener Schwachpunkt | Konkreter Beleg aus Verbundtest (`08.12.2026`) |
| :-: | :--- | :--- | :--- |
| **`S1`** | **LLM / Cloud-API** | **`gemini-4-argon` &amp; `gemini-2.5-flash` serverseitig `404` abgeschaltet; kein Fallback bei `llm_backend="gemini"`** | `VT1` (`gs_20261208_032940_0bfb`) scheiterte in `6,07 s` mit `404 not_found` (`update your code to use models/gemini-4-carbon`). Automatischer Ollama-Fallback greift nur im Modus `auto`, nicht bei `gemini`. |
| **`S2`** | **LLM / Config-Drift** | **`gemini-4-carbon` fehlt in `ALLOWED_GEMINI_MODELS`; `gemini-4-neon` ruft keine Tools auf** | Direkte Probe: `gemini-4-neon` lieferte `CALLS: []`; `gemini-4-carbon` beherrscht Tool-Calls, fehlt aber in [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) &amp; `telemetry_relay.py`. |
| **`S3`** | **LLM / Subprozess** | **Subprozess `rig_ollama_vr_analyzer.py` ignoriert CLI-Override `--gemini-model`** | In `vt_carbon_rig_1` wählte `agent_ollama_tool_runtime.py` erfolgreich `gemini-4-carbon`, doch `rig_ollama_vr_analyzer.py` las starr `pitwall_control_policy.json` (`gemini-4-argon`) und stürzte mit `rc=1` / `404` ab. |
| **`S4`** | **Rollen-Matching** | **`setup_and_preset_qa` gewinnt bei `"Preset ..."` gegen `cm_csp_operator` und trägt tote Sandbox-Tools** | In `VT1` &amp; `VT1b` weckte `"Preset 'AI test setup'"` `setup_and_preset_qa` (mit den nach `SANDBOX_AC_CM_RETIRED` obsoleten Tools `validate_setups` &amp; `apply_sandbox_preset`). Auf Gemini gelang `manage_cm_csp_config` nur wegen `include_standby_tools=True`; unter Qwen (`False`) bleibt das Tool unsichtbar! |
| **`S5`** | **Tool-Swap Latenz** | **Serielle StrikerPi/SMB/SSH-Swaps erzeugen `41 s` Overhead für `2 s` Nutzarbeit** | In `VT3` (`gs_20261208_033247_dcfe_light`) dauerten `1` Rollenwechsel + `2` Tool-Aktivierungen (`03:32:53Z–03:33:03Z`) + `2` Tool-Reverts + `1` Rollen-Revert + Wipe (`03:33:18Z–03:33:34Z`) zusammen **`41 s`** (bei `44,63 s` Gesamtlaufzeit). |
| **`S6`** | **Leitstand-Status** | **Inkonsistentes `leitstand_confirmed=False` bei `@rig`-Handshake, Auto-Route &amp; `/api/voice/dispatch`** | `VT_QWEN_1` &amp; `VT_QWEN_2` meldeten `leitstand_confirmed=True`, während `VT_QWEN_3` (`@light -> @rig`), `VT_GENERAL` (`@general`-Auto-Routing) und `VT4c` (`/api/voice/dispatch` &rarr; `light/outbox/result_*.json`) trotz `VerifiedSuccess` und realem DB-/Protokoll-Schreiben `leitstand_confirmed=False` an das Gateway/CLI zurückgaben. |
| **`S7`** | **Pitwall Status-API** | **`Send-SimAgentTask.ps1 -QueryStatus` zeigt falsch `[MANUAL]` wegen `/api/status` (`policy: null`)** | `VT0`: `/api/status` gibt `{"mode":"ENGINEERING","policy":null}` zurück, sodass `Send-SimAgentTask.ps1` fälschlich `[MANUAL]` anzeigt, obwohl `/api/approvals/state` eindeutig `policy.mode="DELEGATED"` führt. |
| **`S8`** | **DB-Status-Drift** | **`leitstand_db.py health` spiegelt weder aktiven `gemini`-Modus noch echte Altlasten sauber wider** | Im Post-Test-Snapshot (`03:39Z`) stehen `light`, `rig` und `rick` in `health` auf `provider_mode="ollama"` trotz aktiver Policy `gemini`; `general-sim` zeigt `active_character_id="general_sim_default"` statt `default_character_id="leitstand_commander"`; `light` trägt einen offenen Alt-Gap (`03.12.`), und `dark` hängt seit `2026-12-03` auf `cm_track_architect`. |
| **`S9`** | **Worker-Routing** | **Frühe Keyword-Fallen bei `@sarah` (`ProcessPrompt`) &amp; non-LLM-Starre bei `@rick` + Prompt-Verstümmelung** | `VT4`: Das Wort `"Pitwall"` feuerte in `sarah_worker.py:808` blind `launch_pitwall.sh`. `VT5`: `@rick` `action="status"` ignoriert jede Prosa-Frage. Zudem hinterließ `Get-LightEffectiveIntentPrompt` in `VT3` das Artefakt `"...am SimRacer Host ( )."` im `qwen_workflow_runs.jsonl`-Log. |
| **`S10`** | **Dual-GPU-Balancer** | **Balance-Score lenkt `@light`/`@rig`-Host-Tasks auf `Cyborg 4B` statt freie `SimRacer 9B`** | Obwohl `SimRacer RTX 5070 Ti` komplett idle war (`7 %` Last, `3983/16303 MiB`), routete [`ollama_balance_state.json`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/ollama_balance_state.json) (`simracer: 44`, `cyborg: 50`, `last_node: "cyborg"`) alle `4` Qwen-Tests auf `qwen3.5:4b` (Cyborg; `VT_QWEN_1` `50,14 s`). |
| **`S11`** | **Encoding &amp; Timezones** | **3-fach-UTF-8-Mojibake über PowerShell/WMI-Hops &amp; gemischte CET/UTC-Log-Zeitstempel** | `VT_QWEN_3`: Aus `geprüft` / `440.0°` / WMI `USB-Eingabegerät` wurden über JSON/PS5.1-Hops `geprÃƒÂ¼ft`, `440.0Ã‚Â°` und `USB-EingabegerÃ¯Â¿Â½t`. Logs mischen CET (`[04:36:xx]` in `light`/`rig`/`general`/`sarah`) und UTC (`[03:30:18]` in `rick-worker.log` &amp; `gs_20261208_033626_1fcd`). |
| **`S12`** | **Logging, Rotation &amp; Sync** | **Unrotierte `20,77 MB`-Logs, unterdrücktes Failure-Recipe &amp; `Archibald` CIFS-/SHA-Drift** | `ollama_simracer.log` erreicht `20.777.427` Bytes, `AGENT_KOMMUNIKATION_HISTORIE.md` `2.613.984` Bytes ohne Rotation. Bei `VT1b` (`Failed` wegen vorbestehendem `UPGRADE_TEXTURES=1`) blieb `qwen_replay_recipe=null`. Auf `Archibald` ist `/mnt/ac-sandbox` unmounted &rarr; `cm_track_architect.md` löst in `sarah_20261208.log` bei jedem Lauf eine SHA-256-Warnung aus. |

</details>

<details open>
<summary>7. Priorisierte Verbesserungsvorschläge zur Optimierung (`P0`–`P2`)</summary>

| Prio | Adressierte Befunde | Konkrete technische Optimierung (Change-Freeze-konform umzusetzen) |
| :-: | :--- | :--- |
| **`P0`** | **`S1`, `S2`, `S3`** | **`gemini-4-argon` &amp; `gemini-2.5-flash` sofort durch `gemini-4-carbon` (Default) + `gemini-3.8-flash` ersetzen:** `ALLOWED_GEMINI_MODELS` in `ollama_router.py` und `telemetry_relay.py` aktualisieren, `gemini-4-neon` entfernen/kennzeichnen (kein Tool-Call) und in allen Subprozessen (`rig_ollama_vr_analyzer.py` u. a.) den CLI-Parameter `--gemini-model` / Env-Override strikt vor `pitwall_control_policy.json` priorisieren. Optional bei `404` automatisch auf `gemini-4-carbon` oder `auto`-Fallback wechseln. |
| **`P0`** | **`S4`** | **`setup_and_preset_qa` umbauen &amp; `cm_csp_operator`-Routing schärfen:** In `memories/characters/setup_and_preset_qa.json` &amp; `leitstand.db` tote Sandbox-Tools (`validate_setups`, `apply_sandbox_preset`) entfernen oder Rolle archivieren, und `detect_autonomous_character_swap` bei `"Preset"`, `"CM"`, `"CSP"`, `"Video Settings"` auf Host-Ziele eindeutig zu `cm_csp_operator` (mit aktivem `manage_cm_csp_config`) lenken. |
| **`P1`** | **`S6`, `S7`, `S8`** | **`leitstand_confirmed` &amp; Status-Endpunkte vereinheitlichen:** (1) In `Send-SimAgentTask.ps1 -QueryStatus` direkt `/api/approvals/state` (statt `/api/status` mit `policy: null`) auswerten. (2) Bei `@light -> @rig`-Delegation und `/api/voice/dispatch` die synchrone Bestätigung (`leitstand_confirmed=true`) konsequent an `light/outbox/` &amp; `general-SIM/outbox/` durchreichen. (3) `leitstand_db.py health` beim Start/Heartbeat mit effektiver Policy (`provider_mode`) und `default_character_id` synchronisieren sowie den verwaisten Alt-Gap vom `03.12.` (`open_gaps=1`) schließen. |
| **`P1`** | **`S5`, `S10`** | **Batch-Tool-Swap &amp; GPU-affines Qwen-Routing:** (1) `character_swap` + alle benötigten `standby`-Tools in **einen einzigen StrikerPi-API-/DB-Batch-Call** (und ebenso beim `runtime_finally`-Revert) zusammenlegen &rarr; drückt den Swap-Overhead von **`41 s` auf ~`2–4 s`**. (2) In `ollama_router.py` den Load-Balancer für `@light`/`@rig` (Tool-Heavy/Host) bei freier `RTX 5070 Ti` hart zu **`SimRacer` (`qwen3.5:9b`)** pinnen (`equal_dual_gpu` nur noch bei echter GPU-Last >`60 %` auf `Cyborg 4B` kippen), plus `keep_alive`-Warmup nutzen. |
| **`P1`** | **`S9`, `S12`** *(CIFS)* | **`@sarah` Keyword-Weiche entschärfen &amp; `Archibald`-Sync reparieren:** (1) In `sarah_worker.py` `launch_pitwall.sh` nur noch bei reinem Steuerbefehl (z. B. `oeffne/starte Pitwall`), nicht bei Informationsfragen mit Wort `"Pitwall"`, auslösen. (2) `/mnt/ac-sandbox` auf `Archibald` per `fstab`/`systemd`-Automount (inkl. Fallback-`rsync` im Worker-Start) anbinden und `~/ac-pitwall/memories/characters/skills/cm_track_architect.md` sofort synchronisieren, um die `16+` SHA-Warnungen in `sarah_20261208.log` zu beenden. (3) Bei `Get-LightEffectiveIntentPrompt` leere Klammern `\(\s*\)` sauber mitentfernen. |
| **`P2`** | **`S11`, `S12`** *(Logs/Recorder)* | **UTF-8-Durchgängigkeit, UTC-Standard &amp; Log-Rotation:** (1) Konsequent `utf-8` (ohne BOM) in PowerShell `5.1` (`[Console]::OutputEncoding`, `.NET [IO.File]::WriteAllText` statt `Out-File`/`ConvertTo-Json` Windows-ANSI) sowie WMI-Strings in Python sauber dekodieren. (2) In allen Agent-Logs ein einheitliches ISO-8601-Format **inkl. Offset (`+01:00` oder `Z`)** erzwingen (`rick-worker.log` vs. SimRacer-Logs). (3) Log-Rotation (max. `5 MB` / `7` Tage Archiv) für `ollama_simracer.log` (`20,77 MB`) und `AGENT_KOMMUNIKATION_HISTORIE.md` (`2,61 MB`) einführen. (4) Im `qwen_workflow_recorder.py` ein optionales `partial_diagnostic_recipe` für reine Pre-Check-Warnungen (wie `VT1b`) loggen. |

> **Umsetzungsstatus `P0` (`08.12.2026`, Abend-Fix — Behoben &amp; Verifiziert):** Die Punkte **`S1`, `S2`, `S3` (`P0`)** sind vollständig umgesetzt: `gemini-4-argon` und `gemini-2.5-flash` wurden aus `ALLOWED_GEMINI_MODELS` entfernt, die Pitwall-Policy läuft auf **`gemini-3.8-flash`** (Live-Standard) plus automatischem/manuellem Diagnose-/Analyse-Switch auf **`gemini-4-carbon`** (`llm_analysis_gemini_model`, `task_kind="diagnosis"`, `rig_ollama_vr_analyzer.py`, `ollama_router.py`, `sarah_chat.py` / `sarah_worker.py` / `sarah_engineer.py` inkl. `write_log()`- &amp; TTS-Fehleralert). Details siehe [Incident 03](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md).

</details>

</details>

<details>
<summary><b>Übungsaufgaben &amp; Verifikationsbefehle</b></summary>

1. **Pitwall-Policy &amp; erlaubte Gemini-Modelle live prüfen (`VanstrikeCyborg`):**
   ```powershell
   curl.exe -s http://192.168.178.86:8080/api/approvals/state
   ```
2. **Leitstand-DB Rollenbestand, Status &amp; Tool-Audit auf `StrikerPi` abrufen:**
   ```powershell
   ssh strikerpi "python3 /opt/general-sim/leitstand_db.py health"
   ssh strikerpi "python3 /opt/general-sim/leitstand_db.py chars"
   ```
3. **Qwen-Workflow-Recorder-Läufe und GPU-Balancer-Stand auf `SimRacer` inspizieren:**
   ```powershell
   ssh simracer 'powershell -NoProfile -Command "Get-Content -Encoding UTF8 C:\ac-sandbox\shared\agents\general-SIM\logs\ollama_balance_state.json; Get-Content -Encoding UTF8 C:\ac-sandbox\shared\agents\general-SIM\logs\qwen_workflow_runs.jsonl | Select-Object -Last 6"'
   ```
4. **Bericht in lokaler &amp; StrikerPi-Wissensdatenbank suchen (`docs_knowledge`):**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts\doc_knowledge_interface.py --action search --query "BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION gemini-4-carbon standby_tools"
   curl.exe -s "http://192.168.178.86:8080/api/docs/search?q=BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION"
   ```

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Tagesstand &amp; Host-Regel (`08.12.`):** [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md`](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md) · [`02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md`](../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md)
* **Agenten-Kern, Rollen &amp; Priming:** [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) · [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) · [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py)
* **Runtime, Router &amp; Kommunikation:** [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) · [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py)
* **Qwen-Workflow-Runbook &amp; Live-Recorder:** [`qwen_tool_workflows_runbook.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/qwen_tool_workflows_runbook.md) · [`testsession_qwen_tool_log.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/testsession_qwen_tool_log.md) · [`qwen_workflow_recorder.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/qwen_workflow_recorder.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Verbundtest 08.12.` · `Ohne @dark & Sandbox` · `gemini-4-argon 404` · `gemini-4-carbon Tool-Calling OK` · `gemini-4-neon keine Tool-Calls` · `11 AgentCharacter-Rollen` · `Standby-Tool-Swap 41s Overhead` · `leitstand_confirmed Drift` · `SimRacer 9B vs Cyborg 4B` · `UTF-8 Mojibake & CET/UTC` · `Archibald CIFS/SHA-Drift` · `P0-P2 Optimierungsplan`

</details>

---
*Hinweis:* Erstellt auf Basis der real am `08.12.2026` ausgeführten Verbundtests (`gs_20261208_032940_0bfb` bis `gs_20261208_033642_3554`, `voice_20261208_033008_f8e7` bis `033404_8f97`, `vt_carbon_rig_1`) ohne Veränderung an `§ 4`-Change-Freeze-Laufzeitcode.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md">Verbundtest 08.12.</a></div>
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
<li>├─ <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12. (Host-Default, VR &amp; Qwen-Recorder)</a></li>
<li>└─ <a href="./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md">Verbundtest-Bericht 08.12. (Rollen, Comm &amp; Forensik)</a></li>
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
<li>└─ <a href="../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">02 • VR-Glitzern, Clipping &amp; @light Sandbox-Routing</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">Fix</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
