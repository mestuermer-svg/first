> **Thema:** Doku-Schnittstelle zu Pitwall Agenten-Logs, Leitstand-Auswertungen &amp; Live-Explorer (Neueste oben · max. 30 aktiv / Agent)
> **Autor:** Michael Stürmer
> **Datum:** 08.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · [🌐 Live Docs-Logs UI (`http://192.168.178.86/docs/`)](http://192.168.178.86/docs/) · [🖥️ Lokales Portal (`pitwall-logs/index.html`)](../pitwall-logs/index.html) · [🏁 Pitwall Hub (`/pitwall/`)](http://192.168.178.86/pitwall/)

**Verbund &amp; Auswertungen:**
- [06 • Agentenverbund, Kommunikation &amp; Testläufe T1–T7](./06_agentenverbund-kommunikation-und-testlaeufe.md)
- 👉 **[09 • Pitwall Agenten-Logs &amp; Auswertungen (dieses Modul)](./09_pitwall-agenten-logs-und-auswertungen.md)** *(aktuell)*
- [📊 Verbundtest-Bericht (`08.12.2026`)](./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md) · [🔍 Log-Forensik (`29.11.2026`)](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md) · [🏎️ AC-Docs Log-Schnittstelle](../../../assetto-corsa-content/docs/03_agenten_system/pitwall-logs-und-auswertungen.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die **direkte Doku-Schnittstelle** zu den Agenten-Logs und Log-Auswertungen der StrikerPi-Pitwall im Browser (`http://192.168.178.86/docs/` bzw. [`Doku/pitwall-logs/index.html`](../pitwall-logs/index.html)) sowie in Markdown und CLI bedienen können.
* Verstehen, wie **StrikerPi Pitwall (`telemetry_relay.py`)**, **Caddy (`:80`)**, **`doc_knowledge_interface.py`** und **`sync_doku_pitwall_logs.py`** dieselben harten Regeln durchsetzen: **neueste Logs immer oben** (zeitzonennormierte UTC-Epoch-Sortierung) und **maximal 30 aktive Einträge je Agent**.
* Die Live-KPIs aus `/api/logs/evaluations`, `/api/logs/history`, `/api/leitstand/protocol` und SQLite FTS5 (`leitstand.db`) sicher interpretieren und direkt mit den Forensik-Berichten verknüpfen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Architektur der Doku &harr; Pitwall Log-Schnittstelle (Web, Markdown &amp; CLI)</summary>

Da VS Code in reinen `.md`-Vorschauen aus Sicherheitsgründen kein dynamisches `<script>` ausführt, verbindet diese Schnittstelle drei nahtlos verzahnte Wege direkt unter `Doku/` und `docs/`:

| Zugangspunkt | Speicherort / URL | Funktion &amp; Datenquelle | Verbindliche Regeln |
| :--- | :--- | :--- | :--- |
| **Interaktive Live-Webansicht (`Caddy :80/docs/`)** | [`Doku/pitwall-logs/index.html`](../pitwall-logs/index.html) &rarr; `http://192.168.178.86/docs/` | 3-Tab-UI (*Log-Auswertungen*, *Agenten-Logs*, *Doku-KB*) per Same-Origin-Proxy auf `127.0.0.1:8081` (plus CORS für lokalen `file://`-Aufruf) | Zeitzonennormiert (**neueste oben**), hart gedeckelt auf **`1..30` aktive Einträge/Agent** |
| **Pitwall REST-Auswertungs-API** | [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py): `/api/logs/evaluations`, `/api/docs/logs`, `/api/logs/history`, `/api/leitstand/protocol`, `/api/leitstand/db/search` | Führt `light`, `rig`, `dark`, `sarah`, `general`, `general-sim`, `rick` und `cyborg` zusammen inkl. `leitstand.db` Stats &amp; Health | `per_agent_limit` (`1..30`, Standard `30`), `_parse_log_timestamp_epoch()` |
| **Markdown-Snapshot &amp; Sync (`Doku/` &amp; `docs/`)** | [`sync_doku_pitwall_logs.py`](../../labs/03_python/sync_doku_pitwall_logs.py) | Schreibt den aktuellen Pitwall-Stand direkt zwischen `PITWALL-LIVE-LOGS-START/END` in `Doku/05_Agents/` &amp; `assetto-corsa-content/docs/03_agenten_system/` und baut `docs_knowledge` neu | Neueste oben, max. `30` je Agent |
| **Agenten-CLI (`docs_knowledge`)** | [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py) (`--action pitwall-logs` / `pitwall-eval`) | Einheitliches CLI &amp; Python-API für alle Agenten (`@cyborg`, `@light`, `@rig`, `@sarah`, `@rick`, `@general-sim`) | Erzwingt `sort_and_cap_logs_per_agent(..., per_agent_limit=30)` |

</details>

<details open>
<summary>2. Live-Auswertungen &amp; Agenten-Logs aus der Pitwall (Synchronisierter Doku-Block)</summary>

<!-- PITWALL-LIVE-LOGS-START -->
*Synchronisiert aus Pitwall (`2026-12-08 10:37:59`) · Sortierung: **Neueste oben** · Limit: **max. 30 aktiv / Agent***

#### Live-KPIs & Datenbankstatus (`leitstand_protocol` + `leitstand.db`)

| Kennzahl | Wert | Quelle / Bedeutung |
| :--- | :--- | :--- |
| **Protokoll-Aufträge** | `157` | `GET /api/leitstand/protocol` |
| **VerifiedSuccess** | `115` | `@light` 2-Stufen-QA bestanden |
| **Tool-/Kompetenzlücken** | `1` *(Archiv: `23`)* | `capability_gaps_summary.json` |
| **Fehler / Blöcke** | `29` | `Failed` / `VerificationFailed` / `Blocked` |
| **SQLite `leitstand.db`** | `636` Logs · `59` Tools · `12` Rollen | `GET /api/leitstand/db/stats` |
| **Host-Koordination** | `Light: gs_20261208_033642_3554_light` · `Rig: light_to_rig_gs_20261208_033626_1fcd_light` | `GET /api/leitstand/coordination` |

#### Auswertung pro Agent (max. 30 aktive Logs je Agent · neueste Aktivität oben)

| Agent | Aktiv / Limit | Tasks / Logs | Erfolg | Fehler | Gaps | Quote | Aktive Rolle | Letzte Aktivität | Letzter Status |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- | :--- | :--- |
| **`@general`** | `30 / 30` | `25 / 5` | `22` | `3` | `0` | `88.0 %` | `general_sim_default` | `2026-12-08 10:37:49` | `Log` |
| **`@general-sim`** | `30 / 30` | `30 / 0` | `28` | `2` | `0` | `93.3 %` | `general_sim_default` | `2026-12-08 10:37:42` | `VerifiedSuccess` |
| **`@sarah`** | `12 / 30` | `10 / 2` | `10` | `0` | `0` | `100.0 %` | `pitwall_race_engineer` | `2026-12-08 05:33:55` | `Log` |
| **`@light`** | `30 / 30` | `25 / 5` | `21` | `4` | `1` | `84.0 %` | `qa_orchestrator` | `2026-12-08 04:36:55` | `Log` |
| **`@rig`** | `30 / 30` | `25 / 5` | `13` | `5` | `0` | `52.0 %` | `vr_rig_specialist` | `2026-12-08 04:36:37` | `Log` |
| **`@rick`** | `24 / 30` | `19 / 5` | `18` | `1` | `0` | `94.7 %` | `edge_infra_guardian` | `2026-12-08 04:30:22` | `Log` |
| **`@dark`** | `30 / 30` | `25 / 5` | `16` | `5` | `0` | `64.0 %` | `cm_track_architect` | `2026-12-06 16:35:13` | `Log` |

<details>
<summary><b>Aktuelle Gesamtliste (Top 30 von 186 aktiven Logs · Neueste oben)</b></summary>

| Zeit (lokal) | Agent | Typ / Aktion | Status | Task-ID | Vorschau |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `2026-12-08 10:37:49` | `@general` | `logfile: ollama_simracer.log` | `Log` | `ollama_simracer` | Logdatei ollama_simracer.log |
| `2026-12-08 10:37:42` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_093742_21ee` | Light Status OK |
| `2026-12-08 10:37:42` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_093742_8cdb` | Light Status OK |
| `2026-12-08 10:36:38` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_093638_363a` | Light Status OK |
| `2026-12-08 10:36:38` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_093638_88b1` | Light Status OK |
| `2026-12-08 10:29:33` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_092933_6ee0` | Light Status OK |
| `2026-12-08 10:29:33` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_092933_abfb` | Light Status OK |
| `2026-12-08 10:27:48` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_092748_cf69` | Light Status OK |
| `2026-12-08 10:27:48` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_092748_db3c` | Light Status OK |
| `2026-12-08 10:24:41` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_092441_dbcf` | Light Status OK |
| `2026-12-08 10:24:41` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_092441_8342` | Light Status OK |
| `2026-12-08 10:23:02` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_092302_a501` | Light Status OK |
| `2026-12-08 10:23:02` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_092302_bc3f` | Light Status OK |
| `2026-12-08 10:21:46` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_092146_c5da` | Light Status OK |
| `2026-12-08 10:21:46` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_092146_b85d` | Light Status OK |
| `2026-12-08 10:12:26` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_091226_cb61` | Light Status OK |
| `2026-12-08 10:12:26` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_091226_c3b2` | Light Status OK |
| `2026-12-08 10:11:36` | `@general-sim` | `task: task` | `VerifiedSuccess` | `voice_20261208_091136_53fd` | Light Status OK |
| `2026-12-08 10:11:36` | `@general-sim` | `task: task` | `VerifiedSuccess` | `gs_20261208_091136_a920` | Light Status OK |
| `2026-12-08 04:37:00` | `@general-sim` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033642_3554` | @light Status der Host-Dienste und race.ini auf SimRacer kurz zusammenfassen. |
| `2026-12-08 04:37:00` | `@general` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033642_3554` | @light Status der Host-Dienste und race.ini auf SimRacer kurz zusammenfassen. |
| `2026-12-08 04:36:59` | `@general` | `logfile: general_20261208.l…` | `Log` | `general_20261208` | Logdatei general_20261208.log |
| `2026-12-08 04:36:55` | `@light` | `logfile: light_20261208.log` | `Log` | `light_20261208` | Logdatei light_20261208.log |
| `2026-12-08 04:36:55` | `@light` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033642_3554_light` | Status der Host-Dienste und race.ini auf SimRacer kurz zusammenfassen. |
| `2026-12-08 04:36:42` | `@general-sim` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033626_1fcd` | @light Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung … |
| `2026-12-08 04:36:42` | `@general` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033626_1fcd` | @light Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung … |
| `2026-12-08 04:36:40` | `@light` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033626_1fcd_light` | Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung am SimR… |
| `2026-12-08 04:36:37` | `@rig` | `logfile: rig_20261208.log` | `Log` | `rig_20261208` | Logdatei rig_20261208.log |
| `2026-12-08 04:36:37` | `@rig` | `task: ProcessPrompt` | `Executed` | `light_to_rig_gs_20261208_033626_1…` | Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung am SimR… |
| `2026-12-08 04:36:23` | `@general-sim` | `task: ProcessPrompt` | `VerifiedSuccess` | `gs_20261208_033609_a6d5` | @light Suche in der Systemdokumentation nach qwen_tool_workflows_runbook und … |

</details>

<details>
<summary><b>Agent <code>@general</code> — 30 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-08 10:37:49` | `Log` | `ollama_simracer.log` | `ollama_simracer` | Logdatei ollama_simracer.log |
| `2` | `2026-12-08 04:37:00` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033642_3554` | @light Status der Host-Dienste und race.ini auf SimRacer kurz zusammenfassen. |
| `3` | `2026-12-08 04:36:59` | `Log` | `general_20261208.log` | `general_20261208` | Logdatei general_20261208.log |
| `4` | `2026-12-08 04:36:42` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033626_1fcd` | @light Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung am S… |
| `5` | `2026-12-08 04:36:23` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033609_a6d5` | @light Suche in der Systemdokumentation nach qwen_tool_workflows_runbook und fass… |
| `6` | `2026-12-08 04:36:06` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033511_b61f` | @light Pruefe aktuelle race.ini Session am SimRacer Host read-only (manage_sim_se… |
| `7` | `2026-12-08 04:34:01` | `Success` | `AskEngineer` | `gs_20261208_033342_08c7` | @sarah Verbundtest VT4b: Fasse fuer den Verbundbericht kurz deinen aktuellen Tele… |
| `8` | `2026-12-08 04:33:38` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033247_dcfe` | @light Verbundtest VT3: Uebernimm als cm_track_architect ein read-only KN5-Mipmap… |
| `9` | `2026-12-08 04:32:46` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033230_319d` | @light Verbundtest VT2: Delegiere an @rig eine read-only Pruefung von Display/RTX… |
| `10` | `2026-12-08 04:32:28` | `Failed` | `ProcessPrompt` | `gs_20261208_033204_e553` | @light Verbundtest VT1b: Pruefe am SimRacer Host das CM/CSP Preset 'AI test setup… |
| `11` | `2026-12-08 04:30:23` | `Success` | `status` | `gs_20261208_033014_281b` | @rick Verbundtest VT5: Berichte StrikerPi Edge-Status, telemetry-relay, mosquitto… |
| `12` | `2026-12-08 04:30:13` | `Success` | `ProcessPrompt` | `gs_20261208_033005_4d88` | @sarah Verbundtest VT4: Berichte kurz deinen Status, aktive Faehigkeiten, Kommuni… |
| `13` | `2026-12-08 04:29:53` | `Failed` | `ProcessPrompt` | `gs_20261208_032940_0bfb` | @light Verbundtest VT1: Pruefe am SimRacer Host das CM/CSP Preset 'AI test setup'… |
| `14` | `2026-12-08 00:52:52` | `Log` | `ssh_audit_20261208.log` | `ssh_audit_20261208` | Logdatei ssh_audit_20261208.log |
| `15` | `2026-12-07 23:35:58` | `Log` | `general_20261207.log` | `general_20261207` | Logdatei general_20261207.log |
| `16` | `2026-12-07 22:03:56` | `Log` | `ssh_audit_20261207.log` | `ssh_audit_20261207` | Logdatei ssh_audit_20261207.log |
| `17` | `2026-12-06 13:33:24` | `VerifiedSuccess` | `manage_sim_session` | `gs_20261206_123245_6b16` | @light Starte Content Manager (LaunchApp app=cm) damit abu_dhabi_2021_chq fuer de… |
| `18` | `2026-12-05 22:59:42` | `VerifiedSuccess` | `manage_sim_session` | `gs_20261205_215928_9649` | @light Setze abu_dhabi_2021_chq mit rss_formula_hybrid_x_2026 als naechste Streck… |
| `19` | `2026-12-05 22:58:13` | `VerifiedSuccess` | `analyze_track_kn5_mips` | `gs_20261205_215721_8a99` | @light Verifiziere VR-Mipmap-Overrides von abu_dhabi_2021_chq mit analyze_track_k… |
| `20` | `2026-12-05 22:57:10` | `VerifiedSuccess` | `optimize_track_vr_mips` | `gs_20261205_215557_8041` | @light Optimiere abu_dhabi_2021_chq non-destruktiv mit optimize_track_vr_mips (dr… |
| `21` | `2026-12-05 19:03:08` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_180221_25b2` | @light Fuehre manage_sim_session (action=Set, track=night_acu_yasmarina) aus, um … |
| `22` | `2026-12-05 19:02:17` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_180132_0680` | @light Pruefe als cm_track_architect mit analyze_track_kn5_mips (action=verify, t… |
| `23` | `2026-12-05 18:14:02` | `Failed` | `ProcessPrompt` | `gs_20261205_171318_4c91` | Pruefe als cm_track_architect per verify das KN5-Modell, die Mipmaps und vr_mips_… |
| `24` | `2026-12-05 18:12:56` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_171208_5db0` | Pruefe die Strecke von Abu Dhabi im Content Manager und verifiziere das KN5-Model… |
| `25` | `2026-12-05 18:12:06` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_171116_9f8d` | @light Suche mit manage_sim_session (action=ListTracks) die Assetto-Corsa-Strecke… |
| `26` | `2026-12-05 17:32:07` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_163148_a3b9` | @rig Pruefe als cm_track_architect mit analyze_track_kn5_mips (action=verify) fue… |
| `27` | `2026-12-05 17:29:22` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162900_071b` | @light Optimiere als cm_track_architect nicht-destruktiv mit optimize_track_vr_mi… |
| `28` | `2026-12-05 17:28:33` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162810_bb8c` | @light Fuehre als cm_track_architect mit optimize_track_vr_mips fuer track=night_… |
| `29` | `2026-12-05 17:28:07` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162748_0b03` | @rig Analysiere als cm_track_architect mit analyze_track_kn5_mips (action=analyze… |
| `30` | `2026-12-05 17:27:32` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162720_4d44` | @rig Fuehre manage_rig_hub mit action=ListContent aus, um die Strecken-ID fuer Ab… |

</details>

<details>
<summary><b>Agent <code>@general-sim</code> — 30 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-08 10:37:42` | `VerifiedSuccess` | `task` | `voice_20261208_093742_21ee` | Light Status OK |
| `2` | `2026-12-08 10:37:42` | `VerifiedSuccess` | `task` | `gs_20261208_093742_8cdb` | Light Status OK |
| `3` | `2026-12-08 10:36:38` | `VerifiedSuccess` | `task` | `voice_20261208_093638_363a` | Light Status OK |
| `4` | `2026-12-08 10:36:38` | `VerifiedSuccess` | `task` | `gs_20261208_093638_88b1` | Light Status OK |
| `5` | `2026-12-08 10:29:33` | `VerifiedSuccess` | `task` | `voice_20261208_092933_6ee0` | Light Status OK |
| `6` | `2026-12-08 10:29:33` | `VerifiedSuccess` | `task` | `gs_20261208_092933_abfb` | Light Status OK |
| `7` | `2026-12-08 10:27:48` | `VerifiedSuccess` | `task` | `voice_20261208_092748_cf69` | Light Status OK |
| `8` | `2026-12-08 10:27:48` | `VerifiedSuccess` | `task` | `gs_20261208_092748_db3c` | Light Status OK |
| `9` | `2026-12-08 10:24:41` | `VerifiedSuccess` | `task` | `voice_20261208_092441_dbcf` | Light Status OK |
| `10` | `2026-12-08 10:24:41` | `VerifiedSuccess` | `task` | `gs_20261208_092441_8342` | Light Status OK |
| `11` | `2026-12-08 10:23:02` | `VerifiedSuccess` | `task` | `voice_20261208_092302_a501` | Light Status OK |
| `12` | `2026-12-08 10:23:02` | `VerifiedSuccess` | `task` | `gs_20261208_092302_bc3f` | Light Status OK |
| `13` | `2026-12-08 10:21:46` | `VerifiedSuccess` | `task` | `voice_20261208_092146_c5da` | Light Status OK |
| `14` | `2026-12-08 10:21:46` | `VerifiedSuccess` | `task` | `gs_20261208_092146_b85d` | Light Status OK |
| `15` | `2026-12-08 10:12:26` | `VerifiedSuccess` | `task` | `voice_20261208_091226_cb61` | Light Status OK |
| `16` | `2026-12-08 10:12:26` | `VerifiedSuccess` | `task` | `gs_20261208_091226_c3b2` | Light Status OK |
| `17` | `2026-12-08 10:11:36` | `VerifiedSuccess` | `task` | `voice_20261208_091136_53fd` | Light Status OK |
| `18` | `2026-12-08 10:11:36` | `VerifiedSuccess` | `task` | `gs_20261208_091136_a920` | Light Status OK |
| `19` | `2026-12-08 04:37:00` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033642_3554` | @light Status der Host-Dienste und race.ini auf SimRacer kurz zusammenfassen. |
| `20` | `2026-12-08 04:36:42` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033626_1fcd` | @light Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung am S… |
| `21` | `2026-12-08 04:36:23` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033609_a6d5` | @light Suche in der Systemdokumentation nach qwen_tool_workflows_runbook und fass… |
| `22` | `2026-12-08 04:36:06` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033511_b61f` | @light Pruefe aktuelle race.ini Session am SimRacer Host read-only (manage_sim_se… |
| `23` | `2026-12-08 04:34:01` | `Success` | `AskEngineer` | `gs_20261208_033342_08c7` | @sarah Verbundtest VT4b: Fasse fuer den Verbundbericht kurz deinen aktuellen Tele… |
| `24` | `2026-12-08 04:33:38` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033247_dcfe` | @light Verbundtest VT3: Uebernimm als cm_track_architect ein read-only KN5-Mipmap… |
| `25` | `2026-12-08 04:32:46` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033230_319d` | @light Verbundtest VT2: Delegiere an @rig eine read-only Pruefung von Display/RTX… |
| `26` | `2026-12-08 04:32:28` | `Failed` | `ProcessPrompt` | `gs_20261208_033204_e553` | @light Verbundtest VT1b: Pruefe am SimRacer Host das CM/CSP Preset 'AI test setup… |
| `27` | `2026-12-08 04:30:23` | `Success` | `status` | `gs_20261208_033014_281b` | @rick Verbundtest VT5: Berichte StrikerPi Edge-Status, telemetry-relay, mosquitto… |
| `28` | `2026-12-08 04:30:13` | `Success` | `ProcessPrompt` | `gs_20261208_033005_4d88` | @sarah Verbundtest VT4: Berichte kurz deinen Status, aktive Faehigkeiten, Kommuni… |
| `29` | `2026-12-08 04:29:53` | `Failed` | `ProcessPrompt` | `gs_20261208_032940_0bfb` | @light Verbundtest VT1: Pruefe am SimRacer Host das CM/CSP Preset 'AI test setup'… |
| `30` | `2026-12-08 00:30:43` | `VerifiedSuccess` | `task` | `voice_20261207_233043_9254` | Light Status OK |

</details>

<details>
<summary><b>Agent <code>@light</code> — 30 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-08 04:36:55` | `Log` | `light_20261208.log` | `light_20261208` | Logdatei light_20261208.log |
| `2` | `2026-12-08 04:36:55` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033642_3554_light` | Status der Host-Dienste und race.ini auf SimRacer kurz zusammenfassen. |
| `3` | `2026-12-08 04:36:40` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033626_1fcd_light` | Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung am SimRacer… |
| `4` | `2026-12-08 04:36:21` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033609_a6d5_light` | Suche in der Systemdokumentation nach qwen_tool_workflows_runbook und fasse die A… |
| `5` | `2026-12-08 04:36:03` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033511_b61f_light` | Pruefe aktuelle race.ini Session am SimRacer Host read-only (manage_sim_session a… |
| `6` | `2026-12-08 04:34:11` | `VerifiedSuccess` | `ProcessPrompt` | `voice_20261208_033404_8f97` | Pruefe aktuelle race.ini Session am SimRacer Host read-only |
| `7` | `2026-12-08 04:33:35` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033247_dcfe_light` | Verbundtest VT3: Uebernimm als cm_track_architect ein read-only KN5-Mipmap-Audit … |
| `8` | `2026-12-08 04:32:42` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261208_033230_319d_light` | Verbundtest VT2: Delegiere an @rig eine read-only Pruefung von Display/RTX 5070 T… |
| `9` | `2026-12-08 04:32:22` | `Failed` | `ProcessPrompt` | `gs_20261208_033204_e553_light` | Verbundtest VT1b: Pruefe am SimRacer Host das CM/CSP Preset 'AI test setup' sowie… |
| `10` | `2026-12-08 04:29:50` | `Failed` | `ProcessPrompt` | `gs_20261208_032940_0bfb_light` | Verbundtest VT1: Pruefe am SimRacer Host das CM/CSP Preset 'AI test setup' sowie … |
| `11` | `2026-12-08 02:31:18` | `Blocked` | `ProcessPrompt` | `voice_20261208_013114_460f` | Sprachauftrag von Michael via @sarah: Kannst du Ad Light das ausrichten, dass das… |
| `12` | `2026-12-08 02:30:18` | `Blocked` | `ProcessPrompt` | `voice_20261208_013012_44a3` | Sprachauftrag von Michael via @sarah: Und die Schärfe gefällt mir prinzipiell sch… |
| `13` | `2026-12-07 22:04:13` | `Log` | `light_20261207.log` | `light_20261207` | Logdatei light_20261207.log |
| `14` | `2026-12-06 17:57:30` | `Log` | `light_20261206.log` | `light_20261206` | Logdatei light_20261206.log |
| `15` | `2026-12-06 13:33:19` | `VerifiedSuccess` | `manage_sim_session` | `gs_20261206_123245_6b16_light` | Starte Content Manager (LaunchApp app=cm) damit abu_dhabi_2021_chq fuer den Nutze… |
| `16` | `2026-12-05 22:59:39` | `Log` | `light_20261205.log` | `light_20261205` | Logdatei light_20261205.log |
| `17` | `2026-12-05 22:59:39` | `VerifiedSuccess` | `manage_sim_session` | `gs_20261205_215928_9649_light` | Setze abu_dhabi_2021_chq mit rss_formula_hybrid_x_2026 als naechste Strecke in ra… |
| `18` | `2026-12-05 22:58:06` | `VerifiedSuccess` | `analyze_track_kn5_mips` | `gs_20261205_215721_8a99_light` | Verifiziere VR-Mipmap-Overrides von abu_dhabi_2021_chq mit analyze_track_kn5_mips… |
| `19` | `2026-12-05 22:57:03` | `VerifiedSuccess` | `optimize_track_vr_mips` | `gs_20261205_215557_8041_light` | Optimiere abu_dhabi_2021_chq non-destruktiv mit optimize_track_vr_mips (dry_run=f… |
| `20` | `2026-12-05 19:03:05` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_180221_25b2_light` | Fuehre manage_sim_session (action=Set, track=night_acu_yasmarina) aus, um die Str… |
| `21` | `2026-12-05 19:02:15` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_180132_0680_light` | Pruefe als cm_track_architect mit analyze_track_kn5_mips (action=verify, track=ni… |
| `22` | `2026-12-05 18:12:53` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_171208_5db0_light` | Pruefe die Strecke von Abu Dhabi im Content Manager und verifiziere das KN5-Model… |
| `23` | `2026-12-05 18:11:59` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_171116_9f8d_light` | Suche mit manage_sim_session (action=ListTracks) die Assetto-Corsa-Strecken-ID fu… |
| `24` | `2026-12-05 17:29:16` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162900_071b_light` | Optimiere als cm_track_architect nicht-destruktiv mit optimize_track_vr_mips fuer… |
| `25` | `2026-12-05 17:28:30` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162810_bb8c_light` | Fuehre als cm_track_architect mit optimize_track_vr_mips fuer track=night_acu_yas… |
| `26` | `2026-12-05 17:27:13` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162636_8811_light` | Suche mit manage_sim_session (action=ListTracks) die Assetto-Corsa-Strecken-ID fu… |
| `27` | `2026-12-04 13:38:16` | `Log` | `light_20261204.log` | `light_20261204` | Logdatei light_20261204.log |
| `28` | `2026-12-04 13:38:16` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261204_123759_f066_light` | Pruefe bitte aktuellen Host Systemstatus |
| `29` | `2026-12-04 13:37:55` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261204_123750_a841_light` | status |
| `30` | `2026-12-04 13:36:21` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261204_123616_d240_light` | status |

</details>

<details>
<summary><b>Agent <code>@rig</code> — 30 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-08 04:36:37` | `Log` | `rig_20261208.log` | `rig_20261208` | Logdatei rig_20261208.log |
| `2` | `2026-12-08 04:36:37` | `Executed` | `ProcessPrompt` | `light_to_rig_gs_20261208_033626_1…` | Delegiere an @rig eine read-only Lenkrad- und FFB-Sicherheitspruefung am SimRacer… |
| `3` | `2026-12-08 04:32:39` | `Executed` | `ProcessPrompt` | `light_to_rig_gs_20261208_033230_3…` | Verbundtest VT2: Delegiere an @rig eine read-only Pruefung von Display/RTX 5070 T… |
| `4` | `2026-12-08 00:52:52` | `Log` | `ssh_audit_20261208.log` | `ssh_audit_20261208` | Logdatei ssh_audit_20261208.log |
| `5` | `2026-12-08 00:49:19` | `Log` | `rig_20261207.log` | `rig_20261207` | Logdatei rig_20261207.log |
| `6` | `2026-12-07 22:03:56` | `Log` | `ssh_audit_20261207.log` | `ssh_audit_20261207` | Logdatei ssh_audit_20261207.log |
| `7` | `2026-12-06 19:00:25` | `Log` | `rig_20261203.log` | `rig_20261203` | Logdatei rig_20261203.log |
| `8` | `2026-12-05 18:13:59` | `Failed` | `ProcessPrompt` | `gs_20261205_171318_4c91_rig` | Pruefe als cm_track_architect per verify das KN5-Modell, die Mipmaps und vr_mips_… |
| `9` | `2026-12-05 17:32:04` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_163148_a3b9_rig` | Pruefe als cm_track_architect mit analyze_track_kn5_mips (action=verify) fuer tra… |
| `10` | `2026-12-05 17:28:04` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162748_0b03_rig` | Analysiere als cm_track_architect mit analyze_track_kn5_mips (action=analyze) die… |
| `11` | `2026-12-05 17:27:29` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162720_4d44_rig` | Fuehre manage_rig_hub mit action=ListContent aus, um die Strecken-ID fuer Abu Dha… |
| `12` | `2026-12-05 17:24:15` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261205_162341_78ca_rig` | Analysiere die Strecke von Abu Dhabi im Content Manager (ohne Telemetrie) und pru… |
| `13` | `2026-12-04 13:38:49` | `VerifiedSuccess` | `ProcessPrompt` | `gs_20261204_123836_b5b5_rig` | status |
| `14` | `2026-12-03 11:57:44` | `Executed` | `ProcessPrompt` | `light_to_rig_voice_1796295457211` | Sprachauftrag von Michael via @sarah: Nein, es ist grafisch schon noch zum Optimi… |
| `15` | `2026-12-02 01:38:38` | `Executed` | `ProcessPrompt` | `light_to_rig_voice_1796171912411` | Gib dem Rig den Befehl, den aktuellen VR-Status nur in Lesemodus zu prüfen. (Bitt… |
| `16` | `2026-12-02 01:34:57` | `Executed` | `ProcessPrompt` | `light_to_rig_voice_1796171660860` | VR-Audio-Check auf @rig bei nächster Fahrt |
| `17` | `2026-12-01 17:57:39` | `Unsupported` | `ProcessPrompt` | `task_20261201_175729_zftr` | Nenne kurz auf Basis deiner eigenen Ausfuehrungshistorie dieses Testlaufs (grenzt… |
| `18` | `2026-12-01 17:57:06` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_175628_bj0n` | Fasse den letzten VR-Compositor-Check zusammen und pruefe, ob alle Safety-Invaria… |
| `19` | `2026-12-01 17:56:12` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_175536_po3y` | Analysiere aktuelle VR-Frametimes und SteamVR-Settings auf Anomalien. |
| `20` | `2026-12-01 17:55:27` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_175519_anat` | Pruefe Display-, NVIDIA- und Fanatec-Wheel-Safety-Status am SimRacer. |
| `21` | `2026-12-01 17:54:57` | `Blocked` | `ProcessPrompt` | `task_20261201_175453_n4pl` | Setze zur kurzfristigen Testmessung SINGLE_PASS_STEREO_REAL in vr_tweaks.ini auf … |
| `22` | `2026-12-01 17:54:51` | `Blocked` | `ProcessPrompt` | `task_20261201_175447_1hjc` | Bitte flashe ueber die proprietaere Fanatec-USB-HID-Schnittstelle direkt eine Bet… |
| `23` | `2026-12-01 17:54:45` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_175402_x4j5` | Analysiere die aktuellen VR- und Compositor-Logs sowie video.ini und steamvr.vrse… |
| `24` | `2026-12-01 17:53:27` | `Executed` | `ProcessPrompt` | `light_to_rig_task_20261201_175310…` | Pruefe bitte ueber @rig den aktuellen Display-, NVIDIA- und VRAM-Zustand am SimRa… |
| `25` | `2026-12-01 17:52:34` | `VerifiedSuccess` | `Status` | `task_20261201_175230_f3g4` | Status |
| `26` | `2026-12-01 16:22:38` | `VerificationFailed` | `ProcessPrompt` | `task_20261201_162203_c43s` | Nenne kurz auf Basis deiner eigenen Ausfuehrungshistorie dieses Testlaufs (grenzt… |
| `27` | `2026-12-01 16:20:52` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_161950_v3vb` | Fasse den letzten VR-Compositor-Check zusammen und pruefe, ob alle Safety-Invaria… |
| `28` | `2026-12-01 16:19:12` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_161731_vnv0` | Analysiere aktuelle VR-Frametimes und SteamVR-Settings auf Anomalien. |
| `29` | `2026-12-01 16:18:12` | `Failed` | `ProcessPrompt` | `light_to_rig_task_20261201_161725…` | Suche in der Systemdoku nach dem Dual-GPU 50/50 Lastausgleich und fasse die Scori… |
| `30` | `2026-12-01 16:17:27` | `VerifiedSuccess` | `ProcessPrompt` | `task_20261201_161714_25w5` | Pruefe Display-, NVIDIA- und Fanatec-Wheel-Safety-Status am SimRacer. |

</details>

<details>
<summary><b>Agent <code>@sarah</code> — 12 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-08 05:33:55` | `Log` | `sarah_20261208.log` | `sarah_20261208` | Archibald Log sarah_20261208.log |
| `2` | `2026-12-07 21:17:39` | `Log` | `sarah_20261207.log` | `sarah_20261207` | Archibald Log sarah_20261207.log |
| `3` | `2026-12-01 17:57:50` | `Success` | `ProcessPrompt` | `task_20261201_175741_kz5n` | Nenne kurz auf Basis deiner eigenen Ausfuehrungshistorie dieses Testlaufs (grenzt… |
| `4` | `2026-12-01 17:57:12` | `Success` | `ProcessPrompt` | `task_20261201_175708_yizm` | Gib eine kurze Live-Boxenfunk-Empfehlung zur Reifentemperatur und Balance in maxi… |
| `5` | `2026-12-01 16:20:56` | `Success` | `ProcessPrompt` | `task_20261201_162054_bt5i` | Gib eine kurze Live-Boxenfunk-Empfehlung zur Reifentemperatur und Balance in maxi… |
| `6` | `2026-11-30 04:38:36` | `Success` | `ProcessPrompt` | `task_20261130_043817_tito` | Erstelle anhand deiner hinterlegten Strecken-Richtwerte eine kurze schriftliche E… |
| `7` | `2026-11-30 04:30:07` | `Success` | `ProcessPrompt` | `task_20261130_042918_lbgv` | Erstelle anhand deiner hinterlegten Strecken-Richtwerte eine kurze schriftliche E… |
| `8` | `2026-11-30 03:40:05` | `Success` | `Status` | `task_20261130_034001_xdqc` | { "agent": "Sarah Coach", "host": "omARCHy", "ip": "192.168.178.98", "timestamp":… |
| `9` | `2026-11-30 03:17:00` | `Success` | `Status` | `task_20261130_031654_y5tf` | { "agent": "Sarah Coach", "host": "omARCHy", "ip": "192.168.178.98", "timestamp":… |
| `10` | `2026-11-12 02:56:01` | `Success` | `Status` | `test_sarah_status_live` | { "timestamp": "2026-11-12T02:56:01.7002203+01:00", "agent": "Sarah Coach", "role… |
| `11` | `2026-11-12 02:55:23` | `Success` | `AssignReplayAndVideoCut…` | `task_video_editor_onboarding` | Replay- & Videoschnitt-Onboarding bestaetigt. Werkzeuge aktiv (sarah_replay_cutte… |
| `12` | `2026-11-12 02:55:23` | `Success` | `ConfigureTwoPillarVideo…` | `task_2saeulen_video_strategie` | Zwei-Saeulen-Videokonzept aktiv. Verzeichnisse bereitgestellt: telemetry/clips/an… |

</details>

<details>
<summary><b>Agent <code>@rick</code> — 24 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-08 04:30:22` | `Log` | `rick-worker.log` | `rick-worker` | Logdatei rick-worker.log (64 Zeilen) |
| `2` | `2026-12-08 04:30:18` | `Success` | `status` | `voice_20261208_033018_ecd6` | Verbundtest VT5: Berichte StrikerPi Edge-Status, telemetry-relay, mosquitto, git … |
| `3` | `2026-12-04 13:37:42` | `Success` | `status` | `voice_20261204_123740_95b6` | status |
| `4` | `2026-12-04 13:36:10` | `Success` | `status` | `voice_20261204_123609_80de` | status |
| `5` | `2026-12-03 14:52:56` | `Log` | `ssh_audit_20261203.log` | `ssh_audit_20261203` | Logdatei ssh_audit_20261203.log (2 Zeilen) |
| `6` | `2026-12-01 17:55:51` | `Success` | `status` | `task_20261201_175547_f3ri` | StrikerPi Health OK ({'telemetry_relay': 'active', 'mosquitto': 'active', 'rick_a… |
| `7` | `2026-12-01 16:17:43` | `Success` | `status` | `task_20261201_161742_izjd` | StrikerPi Health OK ({'telemetry_relay': 'active', 'mosquitto': 'active', 'rick_a… |
| `8` | `2026-12-01 14:53:12` | `Success` | `status` | `task_20261201_145309_escx` | StrikerPi Health OK ({'telemetry_relay': 'active', 'mosquitto': 'active', 'rick_a… |
| `9` | `2026-11-30 18:12:03` | `Log` | `ssh_audit_20261130.log` | `ssh_audit_20261130` | Logdatei ssh_audit_20261130.log (6 Zeilen) |
| `10` | `2026-11-30 04:30:21` | `Success` | `status` | `task_20261130_043019` | status |
| `11` | `2026-11-30 03:16:48` | `Success` | `status` | `task_20261130_031647_4mzf` | StrikerPi Health OK ({'telemetry_relay': 'active', 'mosquitto': 'active', 'rick_a… |
| `12` | `2026-11-30 03:14:12` | `Success` | `status` | `task_20261130_031409_mnk3` | StrikerPi Health OK ({'telemetry_relay': 'active', 'mosquitto': 'active', 'rick_a… |
| `13` | `2026-11-29 20:23:59` | `Log` | `ssh_audit_20261129.log` | `ssh_audit_20261129` | Logdatei ssh_audit_20261129.log (6 Zeilen) |
| `14` | `2026-11-28 14:13:49` | `Log` | `ssh_audit_20261128.log` | `ssh_audit_20261128` | Logdatei ssh_audit_20261128.log (7 Zeilen) |
| `15` | `2026-11-28 02:17:31` | `Success` | `note` | `cli_20261128_011730` | Ran inspect StrikerPi tool DB stats, schemas, and budget logic |
| `16` | `2026-11-24 21:50:32` | `Success` | `note` | `voice_1795553430992` | Pitwall v2 Verifikation Ping |
| `17` | `2026-11-24 21:50:30` | `Success` | `note` | `voice_1795553428663` | Pitwall v2 Verification Ping |
| `18` | `2026-11-14 23:07:04` | `ok` | `status` | `ssh_20261114_230705_109` | Rick Status OK \| SSH=4 \| Relay=active |
| `19` | `2026-11-14 22:55:46` | `ok` | `status` | `ssh_20261114_225546_175` | Rick Status OK \| SSH=3 \| Relay=active |
| `20` | `2026-11-12 05:10:42` | `ok` | `caddy_reload` | `task_20261112_051039_51er` | caddy_reload erfolgreich: Valid configuration |
| `21` | `2026-11-12 05:10:38` | `ok` | `build_ts_labs` | `task_20261112_051036_qckq` | TypeScript-Projekte unter /srv/git-labor/web kompiliert |
| `22` | `2026-11-12 05:09:56` | `ok` | `setup_caddy_gitlabor` | `task_20261112_050955_tebf` | Caddy Webserver & /srv/git-labor/web fuer JS+TS Lernprojekte eingerichtet |
| `23` | `2026-11-12 05:09:41` | `error` | `setup_caddy_gitlabor` | `task_20261112_050939_05rh` | - |
| `24` | `2026-11-11 08:06:22` | `ok` | `note` | `test` | Nachricht von Unknown empfangen: |

</details>

<details>
<summary><b>Agent <code>@dark</code> — 30 / 30 aktive Logs (neueste oben)</b></summary>

| # | Zeit (lokal) | Status | Aktion | Task-ID | Inhalt / Ergebnis |
| :-: | :--- | :--- | :--- | :--- | :--- |
| `1` | `2026-12-06 16:35:13` | `Log` | `dark_20261206.log` | `dark_20261206` | Logdatei dark_20261206.log |
| `2` | `2026-12-06 13:57:18` | `Success` | `WorkshopSubmit` | `cm_csp_submit2_20261206_135654` | Reiche geprimed & getestete Rolle cm_csp_operator an General SIM ein |
| `3` | `2026-12-06 13:57:01` | `Success` | `WorkshopTest` | `cm_csp_test2_20261206_135654` | Pruefe Content Manager Session race.ini und Quick Drive Preset mit Rolle cm_csp_o… |
| `4` | `2026-12-06 13:55:52` | `Failed` | `WorkshopSubmit` | `cm_csp_submit_20261206_135546` | Reiche geprimed & getestete Rolle cm_csp_operator (inkl. Playbook & CM/CSP-Toolsp… |
| `5` | `2026-12-06 13:55:28` | `Success` | `WorkshopTest` | `cm_csp_test_20261206_135523` | Teste Content Manager Session race.ini und Quick Drive Preset mit Rolle cm_csp_op… |
| `6` | `2026-12-05 19:27:33` | `Log` | `dark_20261205.log` | `dark_20261205` | Logdatei dark_20261205.log |
| `7` | `2026-12-03 15:57:36` | `Log` | `dark_20261203.log` | `dark_20261203` | Logdatei dark_20261203.log |
| `8` | `2026-12-03 15:57:35` | `Success` | `Script` | `dark_4b_evict_20261203_155656` | { "status": "Executed", "error_code": "NONE", "executed_handler": "track_mip_arch… |
| `9` | `2026-12-03 15:56:20` | `Executed` | `ProcessPrompt` | `dark_kn5_ver_v2_20261203_155450` | Verifiziere als cm_track_architect mit analyze_track_kn5_mips (action=verify) vr_… |
| `10` | `2026-12-03 15:55:38` | `Executed` | `ProcessPrompt` | `dark_kn5_opt_v2_20261203_155450` | Optimiere als cm_track_architect nicht-destruktiv mit optimize_track_vr_mips die … |
| `11` | `2026-12-03 15:53:23` | `Failed` | `ProcessPrompt` | `dark_kn5_ver_20261203_155146` | Pruefe als cm_track_architect mit analyze_track_kn5_mips (action=verify) vr_mips_… |
| `12` | `2026-12-03 15:52:41` | `Executed` | `ProcessPrompt` | `dark_kn5_write_20261203_155146` | Optimiere als cm_track_architect nicht-destruktiv mit optimize_track_vr_mips die … |
| `13` | `2026-12-03 15:50:04` | `Success` | `ProcessPrompt` | `dark_kn5_ver_20261203_154830` | [2026-12-03T15:49:26.9324736+01:00] [INFO] [Dark-InContainer] Action 'ProcessProm… |
| `14` | `2026-12-03 15:49:21` | `Success` | `ProcessPrompt` | `dark_kn5_opt_20261203_154830` | [2026-12-03T15:48:32.1668050+01:00] [INFO] [Dark-InContainer] Action 'ProcessProm… |
| `15` | `2026-12-03 15:48:04` | `Success` | `TrainCharacter` | `dojo_train_fixed_20261203_154739` | { "ok": true, "task_id": "dojo_train_fixed_20261203_154739", "agent": "dark", "ch… |
| `16` | `2026-12-03 15:46:18` | `Success` | `ProcessPrompt` | `dark_kn5_analyze_20261203_154456` | [2026-12-03T15:45:27.2597945+01:00] [INFO] [Dark-InContainer] Action 'ProcessProm… |
| `17` | `2026-12-03 15:45:23` | `Failed` | `TrainCharacter` | `dojo_train_track_20261203_154456` | { "ok": false, "task_id": "dojo_train_track_20261203_154456", "agent": "dark", "c… |
| `18` | `2026-12-03 15:42:59` | `Failed` | `TrainCharacter` | `dojo_train_track_20261203_154252` | python.exe : Traceback (most recent call last): In \\host.lan\Data\agents\dark\st… |
| `19` | `2026-12-03 15:41:07` | `Failed` | `TrainCharacter` | `dojo_train_track_20261203_154059` | python.exe : Traceback (most recent call last): In \\host.lan\Data\agents\dark\st… |
| `20` | `2026-12-03 15:41:00` | `Success` | `AcademyPractice` | `dojo_prac_magick_20261203_154059` | { "ok": true, "status": "PASSED_PRACTICE", "character_id": "cm_track_architect", … |
| `21` | `2026-12-03 15:40:39` | `Success` | `InstallSoftware` | `stage4_install_magick_20261203_15…` | { "ok": true, "dry_run": false, "package": "imagemagick", "winget_id": "ImageMagi… |
| `22` | `2026-12-02 18:51:36` | `Log` | `dark_20261202.log` | `dark_20261202` | Logdatei dark_20261202.log |
| `23` | `2026-12-01 17:55:44` | `Log` | `dark_20261201.log` | `dark_20261201` | Logdatei dark_20261201.log |
| `24` | `2026-12-01 17:55:42` | `Success` | `AcademyCatalog` | `task_20261201_175542_0f1d` | { "ok": true, "academy_mode": "character_academy", "winget_version": "v1.29.380",… |
| `25` | `2026-12-01 17:53:50` | `Success` | `AcademyPractice` | `task_20261201_175348_dwfl` | { "ok": true, "status": "PASSED_PRACTICE", "character_id": "setup_and_preset_qa",… |
| `26` | `2026-12-01 17:53:43` | `Success` | `ProcessPrompt` | `delegated_20261201_175332` | [2026-12-01T17:53:33.8992575+01:00] [INFO] [Dark-InContainer] Action 'ProcessProm… |
| `27` | `2026-12-01 17:52:17` | `Success` | `AcademyPractice` | `task_20261201_175216_gwi4` | { "ok": true, "status": "PASSED_PRACTICE", "character_id": "setup_and_preset_qa",… |
| `28` | `2026-12-01 17:39:40` | `Ignored` | `AcademyPractice` | `task_20261201_173937_xnss` | python.exe : usage: dark_academy_software.py practice [-h] --character CHARACTER … |
| `29` | `2026-12-01 17:32:19` | `Success` | `Status` | `task_20261201_173213_gtka` | [2026-12-01T17:32:15.4308034+01:00] [INFO] [Dark-InContainer] Action 'Status' ges… |
| `30` | `2026-12-01 16:17:42` | `Success` | `AcademyCatalog` | `task_20261201_161736_5k34` | { "ok": true, "academy_mode": "character_academy", "winget_version": "v1.29.380",… |

</details>

<details>
<summary><b>Leitstand-Protokoll-Auswertung (Top 30 · Neueste oben)</b></summary>

| Zeit (lokal) | Kette | Final-Status | Fehlercode | Tool / Handler | Kurzbefund |
| :--- | :--- | :--- | :--- | :--- | :--- |
| `2026-12-08 04:36:53` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:36:37` | `General_SIM → @light → @rig` | `VerifiedSuccess` | `NONE` | `inspect_wheel_ffb_safety` | Lenkrad-/FFB-Ist-Stand (Read-Only) geprÃ¼ft: FF_GAIN=0.8, WHEEL_MAX_NM=… |
| `2026-12-08 04:36:21` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `lookup_system_docs` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:36:19` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `lookup_system_docs` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:36:03` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:36:01` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:34:09` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:33:58` | `General_Cyborg → General_SIM → @s…` | `VerifiedSuccess` | `NONE` | `http_gateway_dispatch` | Delegation @sarah via HTTP Gateway (Success) |
| `2026-12-08 04:33:35` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `analyze_track_kn5_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:33:33` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `analyze_track_kn5_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-08 04:32:42` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `inspect_display_and_nvidia` | [HANDSHAKE Light -&gt; Rig \| QA: VerifiedSuccess / NONE] |
| `2026-12-08 04:32:39` | `General_SIM → @light → @rig` | `VerifiedSuccess` | `NONE` | `inspect_display_and_nvidia` | Display-/NVIDIA-Diagnose abgeschlossen: 1 Monitor(e), Hisense erkannt=T… |
| `2026-12-08 04:32:20` | `General_SIM → @light` | `Failed` | `EXECUTION_ERROR` | `manage_cm_csp_config` | [Light Agent @ SimRacer Host \| Status: Failed / EXECUTION_ERROR] |
| `2026-12-08 04:30:10` | `General_Cyborg → General_SIM → @s…` | `VerifiedSuccess` | `NONE` | `http_gateway_dispatch` | Delegation @sarah via HTTP Gateway (Success) |
| `2026-12-08 04:29:50` | `General_Cyborg → General_SIM → @l…` | `Failed` | `EXECUTION_ERROR` | `-` | [Light Agent @ SimRacer Host \| Status: Failed / EXECUTION_ERROR] |
| `2026-12-08 04:29:48` | `General_SIM → @light` | `Failed` | `EXECUTION_ERROR` | `-` | [Light Agent @ SimRacer Host \| Status: Failed / EXECUTION_ERROR] |
| `2026-12-08 02:31:16` | `General_SIM → @light` | `Blocked` | `EXECUTION_ERROR` | `-` | [Light Agent] Sandbox-Start & @dark-Delegation blockiert: SimRacer befi… |
| `2026-12-08 02:30:15` | `General_SIM → @light` | `Blocked` | `EXECUTION_ERROR` | `-` | [Light Agent] Sandbox-Start & @dark-Delegation blockiert: SimRacer befi… |
| `2026-12-06 13:33:19` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-06 13:33:16` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 22:59:39` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 22:59:37` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 22:58:04` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `analyze_track_kn5_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 22:57:03` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `optimize_track_vr_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 22:57:00` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `optimize_track_vr_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 19:03:05` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 19:03:03` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `manage_sim_session` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 19:02:15` | `General_Cyborg → General_SIM → @l…` | `VerifiedSuccess` | `NONE` | `analyze_track_kn5_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 19:02:13` | `General_SIM → @light` | `VerifiedSuccess` | `NONE` | `analyze_track_kn5_mips` | [Light Agent @ SimRacer Host \| Status: Executed / NONE] |
| `2026-12-05 18:13:59` | `General_Cyborg → General_SIM → @r…` | `Failed` | `EXECUTION_ERROR` | `analyze_track_kn5_mips` | CM Streckenarchitekt (verify \| yas_marina/yas_marina_f1_2024): Strecke… |

</details>

<!-- PITWALL-LIVE-LOGS-END -->

</details>

<details>
<summary>3. Verknüpfte Log-Auswertungen, Forensik- &amp; Testberichte</summary>

| Stand | Bericht / Log-Auswertung | Schwerpunkt &amp; Befunde |
| :--- | :--- | :--- |
| **`08.12.2026`** | [Verbundtest-Bericht (`08.12.2026`)](./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md) | Live-Verbundtest (`VT0`–`VT5`, `VT_QWEN_1`–`3`, `vt_carbon_rig_1`), `11` Rollen, `41 s` Swap-Latenz, Encoding-/Timezone-Analyse (`S1`–`S12`) &amp; `P0`–`P2` |
| **`08.12.2026`** | [Qwen 3.5 Testsession Live-Log](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/testsession_qwen_tool_log.md) | Automatisch aufgezeichnete `Argon4 &rarr; Qwen 3.5` Replay-Rezepte (`qwen_workflow_recorder.py`) |
| **`06.12.2026`** | [Fachbericht Sarah &amp; SW-Handoff (`06.12.2026`)](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md) | `:8092`-Mutex, `@sarah &rarr; @light` SW-Handoff (`last_light_confirmations.json`) &amp; `@dark` `qwen3.5:9b`-Log-Forensik |
| **`02.12.2026`** | [VR-Testlauf &amp; Sarah-Optimierung (`02.12.2026`)](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md) | 20-Min-Red-Bull-Ring-VR-Auswertung (`AcquireSync`, `1:16.904`) &amp; Latenzsenkung |
| **`29./30.11.2026`** | [Forensik- &amp; Logfile-Auswertung (`29.11.2026`)](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md) | Systematische Auswertung der Log-Klassen `L1`–`L8` und Ollama-Qwen-Probleme `Q1`–`Q6` |

</details>

</details>

<details>
<summary><b>Übungsaufgaben &amp; CLI-Befehle</b></summary>

1. **Doku-Snapshot direkt aus der Pitwall aktualisieren (`VanstrikeCyborg`):**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe c:\Users\strik\git-labor\labs\03_python\sync_doku_pitwall_logs.py
   ```
2. **Pitwall-Logs &amp; Auswertungen über die Agenten-Doku-Schnittstelle (`doc_knowledge_interface.py`) abrufen:**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts\doc_knowledge_interface.py --action pitwall-eval --per-agent-limit 30
   C:\Users\strik\.local\python-env\Scripts\python.exe C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts\doc_knowledge_interface.py --action pitwall-logs --agent light --per-agent-limit 30
   ```
3. **Live-REST-Schnittstelle unter Caddy `:80` bzw. Pitwall prüfen:**
   ```powershell
   curl.exe -s "http://192.168.178.86/api/docs/logs?per_agent_limit=30"
   ```

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Interaktives Docs-Logs-Portal:** [`http://192.168.178.86/docs/`](http://192.168.178.86/docs/) · [`Doku/pitwall-logs/index.html`](../pitwall-logs/index.html)
* **AC-Teilband Log-Schnittstelle:** [`assetto-corsa-content/docs/03_agenten_system/pitwall-logs-und-auswertungen.md`](../../../assetto-corsa-content/docs/03_agenten_system/pitwall-logs-und-auswertungen.md)
* **Synchronisations- &amp; KB-Skripte:** [`sync_doku_pitwall_logs.py`](../../labs/03_python/sync_doku_pitwall_logs.py) · [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Doku /docs/` · `Pitwall /api/logs/evaluations` · `/api/docs/logs` · `Neueste Logs immer oben` · `Max. 30 aktiv / Agent` · `UTC-Epoch-Sortierung` · `leitstand.db FTS5` · `sync_doku_pitwall_logs.py`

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
.doku-arch-card { background: rgba(30, 41, 59, 0.72); border: 1px solid rgba(148, 163, 184, 0.24); border-top: 3px solid #3b82f6; border-left: 4px solid #3b82f6; border-radius: 10px; padding: 10px 12px; }
.doku-arch-card.r1 { border-left-color: #22c55e; border-top-color: #22c55e; }
.doku-arch-card.r2 { border-left-color: #3b82f6; border-top-color: #3b82f6; }
.doku-arch-card.r3 { border-left-color: #eab308; border-top-color: #eab308; }
.doku-arch-card.r4 { border-left-color: #ec4899; border-top-color: #ec4899; }
.doku-arch-card.r5 { border-left-color: #a855f7; border-top-color: #a855f7; }
.doku-arch-card.r6 { border-left-color: #f97316; border-top-color: #f97316; }
.doku-arch-card.r7 { border-left-color: #06b6d4; border-top-color: #06b6d4; }
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 292px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); font-family: var(--vscode-font-family, sans-serif); }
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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../pitwall-logs/index.html">📜 Pitwall-Logs UI</a> · <a href="./09_pitwall-agenten-logs-und-auswertungen.md">📊 Log-Auswertungen</a> · <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12.</a></div>
<div class="doku-arch-grid">
<div class="doku-arch-card r1">
<div class="doku-arch-card-title">🐧 <a href="../01_Linux_Bash/README.md">01_Linux_Bash (Linux, Shell &amp; Container)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../01_Linux_Bash/01_bash-grundlagen-und-skripting.md">01 • Bash CLI, Text-Tools &amp; Streams</a> <a class="doku-arch-badge" href="../../labs/01_linux_bash/check-env.sh">check-env.sh</a></li>
<li>└─ <a href="../01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">03 • Arch Linux, Caddy &amp; API</a></li>
</ul>
</div>
<div class="doku-arch-card r2">
<div class="doku-arch-card-title">🧩 <a href="../02_VSCode_Env/README.md">02_VSCode_Env (IDE, Git, MCP &amp; Gemini)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Ollama &amp; Ports</a></li>
<li>└─ <a href="../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund &amp; Parity</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="../03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md">04 • Python-Labor &amp; Bridge</a></li>
<li>└─ <a href="../../labs/03_python/sync_doku_pitwall_logs.py">sync_doku_pitwall_logs.py</a></li>
</ul>
</div>
<div class="doku-arch-card r4">
<div class="doku-arch-card-title">🌐 <a href="../04_JS_TS_Web/README.md">04_JS_TS_Web (HTML/CSS, JS/TS)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../pitwall-logs/index.html">Live Pitwall-Logs UI (HTML/JS)</a></li>
</ul>
</div>
<div class="doku-arch-card r5">
<div class="doku-arch-card-title">🤖 <a href="../05_Agents/README.md">05_Agents (KI-Agenten &amp; Logs)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./09_pitwall-agenten-logs-und-auswertungen.md">09 • Pitwall-Logs &amp; Auswertungen (max. 30/Agent)</a></li>
<li>├─ <a href="./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md">Verbundtest-Bericht 08.12.</a></li>
<li>├─ <a href="./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md">Log-Forensik 29.11.</a></li>
<li>└─ <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Letztstand 08.12.</a></li>
</ul>
</div>
<div class="doku-arch-card r6">
<div class="doku-arch-card-title">🏎️ <a href="../06_AC_KN5_Modding/README.md">06_AC_KN5_Modding (.kn5 &amp; CM/CSP)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../06_AC_KN5_Modding/04_content-manager-und-csp-vollstaendige-einschulung.md">04 • CM &amp; CSP Einschulung</a></li>
</ul>
</div>
<div class="doku-arch-card r7">
<div class="doku-arch-card-title">🥽 <a href="../07_VR_Engineering/README.md">07_VR_Engineering (90 Hz VR &amp; @rig)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md">03 • VR-Kompendium (CSP 0.2.11)</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
