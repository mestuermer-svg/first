> **Thema:** Tageschronik &amp; Systemänderungen (`04.12.2026`, Modul 5.17) — `qwen3.5:4b` Kontext-Eindämmung, VS Code Whitelist (`10` Tools), verbindliche GPU-Profile (`RTX 5060` vs. `RTX 5070 Ti`), VR-Ausweichplan (`@sarah`-Aufträge), Pitwall `/api/ps`-Fallback, Live-Agentenbericht sowie **VR-ACS Sarah-Vorrang (`RTX 5060`) &amp; STT &rarr; `@light`/`@rig` &rarr; TTS-Rückkanal**
> **Autor:** Michael Stürmer
> **Datum:** 04.12.2026 *(Verifizierter Live-Stand auf VanstrikeCyborg, SimRacer, StrikerPi &amp; Archibald)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Live-Historie:** [📊 Live-Agentenbericht (04.12.)](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/AGENT_KOMMUNIKATION_HISTORIE.md) · **VR-Checkliste:** [🥽 VR-Audio &amp; Boxenfunk Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Letztstand 04.12. (`qwen3.5:4b` Tool-Budget, GPU-Settings `5060`/`5070 Ti`, Pitwall `/api/ps`-Fallback &amp; VR-Sarah-Vorrang + TTS-Rückkanal)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)** *(aktuell)*
- [Stand 02.12. (`90 Hz` VR-Fix, `adb` 3s, Cyborg `.145`, Parakeet STT, `:8092` Queue/Flush &amp; Gemini Live Ready)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)
- [Testlauf-Bericht 02.12. (Forensik `00:45–01:05`, Grafik-Fix, Voice-Tuning &amp; End-to-End `voice_1796171912411`)](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)
- [Stand 01.12. (`@sarah` VAD-Freisprechen, Sprachmodus-Switch, VIVE-Audio-Split &amp; VR-Readiness)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)
- [Stand 30.11. (`T1`–`T7` PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2, 50/50 Dual-GPU &amp; `@dark` Academy)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die Ursache der `qwen3.5:4b`-Überlastung (`151.557` Prompt-Tokens &rarr; `num_ctx=156672` &rarr; `25/33` GPU-Layern &amp; `exit status 1`) auf der **RTX 5060 Laptop GPU** und die Gegenmaßnahmen (`10`-Tool-Whitelist + Utility-Override-Bereinigung) nachvollziehen.
* Die verbindlich getrennten Betriebsprofile zwischen **`RTX 5060` (`8151 MiB`)** und **`RTX 5070 Ti` (`16303 MiB`)** inklusive des **VR-SimRacing-Ausweichplans** (Ausweichen auf die RTX 5060 mit `@sarah`-Aufträgen für Setup- und Grafikeinstellungen) sicher anwenden.
* Verstehen, weshalb die StrikerPi-Pitwall bei `/api/tags`-HTTP-`500` bzw. Timeouts falsch auf `Leerlauf` fiel und wie der `/api/ps`-Fallback samt Warm-VRAM-Anzeige in `telemetry_relay.py` funktioniert.
* Den am `04.12.2026` umgesetzten und live ausgerollten **VR-ACS-Sprachpfad** nachvollziehen: `@sarah`-Vorrang und Lease auf `RTX 5060` (`POST /api/sarah/cyborg-lease`), erweiterter STT-Settings-Dispatch (`DriverVoice_Sarah`) und asynchroner TTS-Rückkanal über `POST /api/voice/confirm` &rarr; `UDP :9996` &rarr; `vr_inbox/confirm_*.json`.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 VanstrikeCyborg (`RTX 5060`): `qwen3.5:4b`-Forensik, 10-Tool-Whitelist &amp; VS Code Bereinigung</summary>

* **Ausgangsfehler in `5-Ollama.log`, `server.log`, `renderer.log` &amp; `GitHub Copilot Chat.log`:**
  * Durch ~`95` ungefilterte VS-Code-Tools plus System-Instructions wuchs der Chat-Kontext in `5-Ollama.log` schrittweise von `59.871` über `103.445` und `131.969` auf **`151.557` Tokens** (`num_ctx`: `32768` &rarr; `64512` &rarr; ... &rarr; `136192` &rarr; **`156672`**).
  * In `AppData\Local\Ollama\server.log` fielen die GPU-Offload-Layer von **`33/33`** auf **`29/33`** bzw. **`25/33`** zurück (~`24 %` CPU-Offload), begleitet von wiederholten `llama-server`-Abbrüchen (`exit status 1` u. a. um `09:38:05`, `09:59:13`, `10:00:54`, `10:19:33`).
  * In `window1\renderer.log` scheiterten zusätzlich Tool-Aufrufe durch geratene Dateipfade (`copilot_readFile` auf `c:\Users\strik\.github\agents\light.agent.md` oder `general_sim.agent.md`), während `session-store.db` wiederholt `Error: no such column: turn_id` meldete (Tabelle `turns` nutzt `turn_index`).
  * In `GitHub Copilot Chat.log` schlugen `chat.utilityModel`- und `chat.utilitySmallModel`-Overrides sowohl mit Gruppen-Pfad (`No model matched ...`) als auch ohne Gruppe (`'ollama-models/qwen3.5:4b' matched 2 models; ignoring (override is ambiguous)`) fehl, weil `qwen3.5:4b` in `state.vscdb` doppelt registriert ist (localhost + `chatLanguageModels.json`).
* **Umgesetzte Behebungen (`04.12.2026`):**
  * **10-Tool-Whitelist in [`general.agent.md`](../../../.copilot/agents/general.agent.md#L1-L7):** `General Cyborg` auf `['read/readFile', 'edit/editFiles', 'edit/createFile', 'edit/createDirectory', 'search/listDirectory', 'search/fileSearch', 'search/textSearch', 'execute/runInTerminal', 'execute/getTerminalOutput', 'todo']` begrenzt *(wirkt in VS Code ab einem neuen Chat bzw. Fenster-Reload)*.
  * **Utility-Overrides bereinigt ([`settings.json`](../../../AppData/Roaming/Code/User/settings.json#L352-L361)):** Fehlerhafte/mehrdeutige `chat.utilityModel`- &amp; `chat.utilitySmallModel`-Zeilen entfernt, sodass `"chat.byokUtilityModelDefault": "mainAgent"` ohne Log-Warnung greift (`0` neue `ProductionEndpointProvider`-Warnungen nach `10:46:32`).
  * **Kein Riesendatei-Edit auf `4B`:** Große Logs wie [`AGENT_KOMMUNIKATION_HISTORIE.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/AGENT_KOMMUNIKATION_HISTORIE.md) werden kompakt über Skripte/API statt vollständiger Chat-Kontexte aktualisiert.

</details>

<details>
<summary>1.2 Verbindliche GPU-Betriebssettings (`RTX 5060` vs. `RTX 5070 Ti`) &amp; VR-SimRacing-Plan</summary>

Alle **`13`** Agenten-Definitionen ([`general.agent.md`](../../../.copilot/agents/general.agent.md#L80-L87) plus die `12` Workspace-`.agent.md`-Dateien in `git-labor` &amp; `assetto-corsa-content`) sowie [`ollama_gpu_profiles.json`](../../../strikerpi-hub/telemetry-relay/ollama_gpu_profiles.json#L70-L135) und der SimRacer-Mirror [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json#L70-L135) tragen ab `04.12.2026` verbindliche Pro-GPU-Grenzen (synchron auf **StrikerPi** `/opt/telemetry-relay/` &amp; **SimRacer** `C:\ac-sandbox\shared\scripts\` mit erhaltenem `keep_alive="-1"`):

| Parameter / Regel | `VanstrikeCyborg` — **RTX 5060 (`8151 MiB`)** | `SimRacer` — **RTX 5070 Ti (`16303 MiB`)** |
| :--- | :--- | :--- |
| **Primär- &amp; Ausweichmodelle** | `qwen3.5:4b`, `gemma4:e4b` | `qwen3.5:9b`, `gemma4:12b`, `qwen2.5-coder:14b` *(eigene Settings)* |
| **Aktives Tool-Budget** | **max. `8–12` Tools** (`MAX_LOCAL_TOOLS_CYBORG = 12`) | **`10–20` Tools** |
| **Kontext- &amp; Runtime-Caps** | Chat `num_ctx <= 32768`, Runtime-Cap `8192`, KV `q8_0`, Flash Attention `true`, `NUM_PARALLEL=1`, `thinking=false`, VS Code ohne GPU-UI | `recommended_num_ctx = 65536` (`qwen2.5-coder:14b`: `32768`), Runtime-Cap `16384`, `keep_alive="-1"` außerhalb VR |
| **VR-SimRacing- &amp; `@sarah`-Regel** | **Ausweich-GPU bei VR-SimRacing auf SimRacer:** Agenten weichen auf die RTX 5060 aus und nehmen dort **`@sarah`-Aufträge** für **Setup-Einstellungen** (Pitfiles/INI) oder **Grafikeinstellungen** (CSP-/Video-Presets) an. | **`0 %` Ollama-Last** &amp; sofortiges Entladen bei aktivem **VR-SimRacing** (`acs.exe` / `vrserver.exe`). |

</details>

<details>
<summary>1.3 Pitwall `/api/ps`-Fallback &amp; Warm-VRAM-Status (`telemetry_relay.py` + `5/5` Tests)</summary>

* **Ursache falscher `Leerlauf`-Meldungen:** In `AppData\Local\Ollama\server.log` antwortete Ollama auf der RTX 5060 während schwerer Inferenzen **`93`-mal** auf `GET /api/tags` mit **`HTTP 500`** nach `2,8–11,83 s` (z. B. `10:23:06 | 500 | 11.83s | 192.168.178.86`). Da `_probe_ollama_http()` in [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py#L5880-L5947) `/api/tags` mit `timeout=2.5` zuerst prüfte und bei Fehlern abbrach, ohne `/api/ps` abzufragen, meldete Pitwall `Offline` / `Leerlauf` — selbst wenn `/api/ps` `qwen3.5:4b` im VRAM hielt (`0–2 %` `nvidia-smi` SM-Last zwischen Token-Bursts).
* **Implementierter Fix (`telemetry_relay.py`):**
  * `_probe_ollama_http()` nutzt `httpx.Timeout(6.0, connect=1.0)`, fragt bei jedem erreichbaren Host **immer zusätzlich `/api/ps`** (`connect=1.0, read=2.5`) ab (Connect-Fehler überspringen tote IPs weiterhin direkt) und fällt bei HTTP-`500`/Timeout von `/api/tags` auf `ollama_tags_cache` (oder synthetisierte `ps`-Einträge) mit Rückgabe `"tags_busy:<err>"` zurück.
  * `_query_ollama_node()` ([`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py#L6119-L6132)) setzt `tags_busy` und `busy`.
  * Frontend `buildQuickGpuStatusHtml()` &amp; `renderOllamaGpus()` zeigen bei Verzögerung bzw. geladenem Modell mit `&le; 2 %` SM-Last `⚡ Inferenz aktiv (/api/tags verzögert)` bzw. `🧠 Warm im VRAM` an statt `Leerlauf`.
* **Verifikation &amp; Deployment:** Neuer Test `test_ollama_gpus_ps_fallback_when_tags_fail_or_timeout` in [`test_telemetry_relay_leitstand.py`](../../../strikerpi-hub/telemetry-relay/test_telemetry_relay_leitstand.py#L307-L410) bestanden (**`5/5` Tests** auf StrikerPi in `2.278 s`), Backups `.bak_20261204` angelegt, `telemetry-relay.service` neu gestartet (`active`), lokale Core-Suite **`14/14` Tests** (`0.117 s`) bestanden.

</details>

<details>
<summary>1.4 Live-Agentenbericht &amp; Datenbank-Audit (`leitstand.db`, `AGENT_KOMMUNIKATION_HISTORIE.md`)</summary>

* **Veröffentlichter Live-Bericht:** Direkt am Kopf von [`AGENT_KOMMUNIKATION_HISTORIE.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/AGENT_KOMMUNIKATION_HISTORIE.md#L1-L68) eingetragen (alle bestehenden Zeilen darunter erhalten).
* **Abgeglichene Live-Kennzahlen (`04.12.2026`):**
  * **Leitstand `/api/leitstand/protocol` &amp; `/opt/general-sim/data/leitstand.db`:** `10.452.992 Bytes` (WAL, `4` Migrationen, `9.597` `sync_runs`), `102` Läufe gesamt (`67` `VerifiedSuccess`, `22` Fehler, `1` offener Gap `light`/Monza, `23` archivierte Gaps), `55` Tool-Zuweisungen (`40` aktiv, `15` Standby).
  * **Festgestellte DB-/Status-Abweichungen:** (1) `agent_health_snapshots` führt bei `@light`, `@dark`, `@rig` weiterhin `active_character_id = "cm_track_architect"` (`rig`: `open_gaps_count: 9`), obwohl `agent_character_bindings` per `last_wipe_at` auf die Standardrollen zurückgesetzt ist (`general-sim`-Snapshot veraltet auf `2026-11-28`); (2) alle `55/55` Baseline-`agent_tool_assignments` tragen `approved_by_cyborg=0, approved_by_user=0`; (3) `3` Task-IDs sind doppelt in `log_entries` indiziert (`protocol` + `task`/`leitstand_ingest`); (4) [`agent_comm_history.jsonl`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/agent_comm_history.jsonl) (`116` Zeilen, `0` JSON-Fehler) endet am `2026-11-28`; (5) `Archibald` `--user`-Dienste (`sarah-agent`, `sarah-pitwall-telemetry`, `voxtype`) sind **`active`**, während `ac-sandbox` (`192.168.178.68:2222`) aktuell offline ist (`TcpTestSucceeded: False`).

</details>

<details>
<summary>1.5 VR-ACS-Betrieb (`04.12.2026`): Sarah-Vorrang auf `RTX 5060` &amp; STT &rarr; `@light`/`@rig` &rarr; TTS umgesetzt</summary>

Nach dem initialen Code-Audit wurden die drei erkannten VR-ACS-Lücken über [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py), [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py), [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py), [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py), [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py), [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) und [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) gezielt geschlossen, getestet und auf StrikerPi, SimRacer sowie Archibald ausgerollt:

| Anforderung (VR-ACS-Betrieb) | Status | Implementierte Architektur &amp; Verifikation |
| :--- | :---: | :--- |
| **1. `@sarah`-Vorrang für `qwen3.5:4b` auf `RTX 5060` (`VanstrikeCyborg`)** | ✅ **Umgesetzt** | StrikerPi verwaltet `sarah_vr_cyborg_priority: true` (+ Pitwall-Button `btnToggleSarahVrPriority` / `toggleSarahVrPriority()`) sowie `GET`/`POST /api/sarah/cyborg-lease`. `sarah_chat.py` (`_acquire_chat_cyborg_lease`) und `sarah_worker.py` (`acquire_sarah_cyborg_lease`, Voice-Priorität `prio=0` in `task_sort_key`) ziehen während `qwen3.5:4b`-Inferenz eine kurzlebige Exklusiv-Lease. `ollama_router.py` (`_probe_cyborg_node`, `_wait_for_sarah_cyborg_lease`) hebt im VR-ACS-Fall (`acs.exe` / `vrserver.exe` / `live_session.active`) für `@sarah` ein vorbestehendes `sarah_cyborg_gpu_allowed=false` auf und blockiert während aktiver Sarah-Lease nicht-`sarah`-Aufträge inkl. `general-cyborg`/`vscode`/`dark` (bzw. pausiert bis `<= 2,5 s`). `start_light_terminal.ps1` ergänzt ebenfalls `/api/ps`-Fallback und `sarah_vr_cyborg_priority`. |
| **2. STT-Fahreraufgaben für `@light` &amp; `@rig` (Grafik/CM/CSP/Setup)** | ✅ **Umgesetzt** | `_has_explicit_dispatch_intent()` (`sarah_chat.py`) und Regel 6 (`sarah_engineer.py`) um Grafik-/CM-/CSP-/Setup-/Pitfile-/Preset-/INI-/MSAA-/Supersampling-/SteamVR-/OpenVR-/VIVE-/FFB-/Video-Keywords plus Änderungsverben (`stell`, `änder`, `setz`, `aktivier`, `deaktivier`, `erhöh`, `senk`, `reduzier`, `schalt`, `lad`, `speicher`, `anpass`, `wechsel`, `dreh`, `fix`) erweitert; reine Status-/Messwertfragen bleiben dispatch-frei. `dispatch_to_pitwall_agent()` markiert `sender="SarahCoach"`, `callback_agent="sarah"`, `speak_confirmation=true`. `Test-LightDelegatedApproval` (`start_light_terminal.ps1`) gewährt `DriverVoice_Sarah` in `AUTO`/`DELEGATED` — mit striktem Schutz für Change-Freeze/`LOCKED` sowie Wheelbase-/Fanatec-/FFB-Sperren. |
| **3. Bestätigung nach Ausführung durch `@light`/`@rig` &rarr; `@sarah` &rarr; TTS** | ✅ **Umgesetzt** | Da `/mnt/ac-sandbox` auf Archibald nicht via SMB gemountet ist (`shared_mounted: false`), nutzt der Rückkanal HTTP + UDP: `start_light_terminal.ps1` (`Send-LightSarahVoiceConfirmation`) schreibt nach Task-/QA-Abschluss `telemetry\outbox\confirm_<task_id>.json` und postet an StrikerPi `POST /api/voice/confirm` (mit direktem UDP `:9996`-Fallback an `192.168.178.98`). StrikerPi pusht `sarah_task_confirm` via UDP `:9996` (und MQTT `simrig/voice/confirm`), `sarah_telemetry_listener.py` (`handle_sarah_task_confirm`) legt atomar in `vr_inbox/confirm_<task_id>.json` ab, und `sarah_chat.py` (`poll_voice_confirmations`, `_format_confirmation_speech`) liest per TTS (`StreamingTtsSender`) vor und protokolliert `SarahVoiceConfirmTTS` im Leitstand (`sarah_worker.py` ergänzt Fallback für `action="VoiceCallback"`). |

* **Verifikation nach dem finalen Build (`04.12.2026`):**
  * **StrikerPi:** `6/6` Tests (`test_telemetry_relay_leitstand.py` in `4.421 s` inkl. `test_sarah_vr_priority_lease_and_voice_confirm_udp_callback`), `telemetry-relay.service` **`active`**, Live-Smoke `/api/sarah/cyborg-lease` + `/api/voice/confirm` + `/api/ollama/gpus?refresh=1` OK.
  * **SimRacer &amp; Lokal:** `test_ollama_router_cyborg.py` (`3/3` auf SimRacer), `shared/scripts` (`15/15` lokal), `test_sarah_gates.py` (`7/7` auf SimRacer &amp; lokal inkl. STT-Settings-Filter &amp; UDP/TTS-Callback), `shared/agents/core` (`14/14` lokal) sowie PowerShell-Parsercheck für `start_light_terminal.ps1` (`2216` Zeilen) bestanden.
  * **Archibald:** `py_compile`, Live-Smoke (`_has_explicit_dispatch_intent` + `handle_sarah_task_confirm` -> `vr_inbox/confirm_smoke_1.json`) bestanden; alle `4` `--user`-Dienste (`sarah-pitwall-telemetry`, `sarah-agent`, `sarah-voice-daemon`, `voxtype`) **`active`**.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Pitwall `/api/ps`-Fallback im Test prüfen:** Führe auf dem StrikerPi `/opt/telemetry-relay/.venv/bin/python -m unittest discover -s /opt/telemetry-relay -p 'test_*.py' -v` aus und verifiziere `test_ollama_gpus_ps_fallback_when_tags_fail_or_timeout` sowie `systemctl is-active telemetry-relay.service`.
2. **GPU-Profile &amp; Agenten-Parity prüfen:** Vergleiche die Einträge unter `nodes.cyborg` und `nodes.simracer` in [`ollama_gpu_profiles.json`](../../../strikerpi-hub/telemetry-relay/ollama_gpu_profiles.json) mit dem Anhang in [`general.agent.md`](../../../.copilot/agents/general.agent.md#L80-L87) und prüfe `GET http://192.168.178.86:8080/api/ollama/gpus?refresh=1`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Live-Bericht &amp; Vorgängerstand:** [📊 AGENT_KOMMUNIKATION_HISTORIE.md](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/logs/AGENT_KOMMUNIKATION_HISTORIE.md) · [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [02 • VR-Audio &amp; Boxenfunk Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)
* **Geänderte Konfiguration &amp; Relay:** [`general.agent.md`](../../../.copilot/agents/general.agent.md) · [`settings.json`](../../../AppData/Roaming/Code/User/settings.json) · [`ollama_gpu_profiles.json`](../../../strikerpi-hub/telemetry-relay/ollama_gpu_profiles.json) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`test_telemetry_relay_leitstand.py`](../../../strikerpi-hub/telemetry-relay/test_telemetry_relay_leitstand.py)
* **VR-ACS-Sarah-Pfad &amp; Tests:** [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`test_ollama_router_cyborg.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/test_ollama_router_cyborg.py) · [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) · [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) · [`test_sarah_gates.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/test_sarah_gates.py) · [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`qwen3.5:4b Whitelist (10 Tools)` · `byokUtilityModelDefault: mainAgent` · `RTX 5060 <= 12 Tools / 32K` · `RTX 5070 Ti 10-20 Tools / 64K / 0% VR` · `VR -> 5060 + @sarah Setup/Grafik` · `Pitwall /api/ps-Fallback` · `Sarah-Lease /api/sarah/cyborg-lease` · `STT DriverVoice_Sarah` · `Callback /api/voice/confirm -> UDP :9996 -> TTS`

* **Merksatz 1:** Auf der 8-GB-RTX-5060 bleibt `qwen3.5:4b` nur mit harter Tool-Begrenzung (`8–12` Tools) und gedeckeltem Kontext (`num_ctx <= 32768`, Runtime `8192`) ohne CPU-Offload und `exit status 1` stabil.
* **Merksatz 2:** Dank `/api/ps`-Fallback und `ollama_tags_cache` verliert StrikerPi die aktive RTX-5060-Inferenz bei verzögertem `/api/tags` (HTTP `500`/Timeout) nicht mehr als vermeintlichen `Leerlauf`.
* **Merksatz 3:** Im VR-ACS-Betrieb gewährt `POST /api/sarah/cyborg-lease` (`sarah_vr_cyborg_priority=true`) `@sarah` jetzt Vorrang auf der `RTX 5060`, `_has_explicit_dispatch_intent()` + `DriverVoice_Sarah` übergeben Grafik-/CM-/CSP-/Setup-Befehle sicher an `@light`/`@rig`, und `POST /api/voice/confirm -> UDP :9996 -> vr_inbox/confirm_*.json` liefert die abschließende TTS-Bestätigung an den Fahrer.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md">Letztstand 04.12.</a></div>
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
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md">Stand 02.12. (90 Hz Fix, Parakeet &amp; Live-Ready)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md">Letztstand 04.12. (GPU-Profile, Whitelist, Pitwall &amp; VR-Check)</a></li>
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
<li>├─ <a href="../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md">02 • VR-Audio, Mikrofon &amp; Boxenfunk-Checkliste</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
