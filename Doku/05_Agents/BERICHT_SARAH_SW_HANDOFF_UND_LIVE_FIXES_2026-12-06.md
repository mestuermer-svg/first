> **Thema:** Sarah Coach (`@sarah`) Live-Fixes, Sprachmodul, `@light` SW-Handoff (`manage_sw_tasks`), § 4-Change-Freeze-Rollout & `@dark`-`qwen3.5:9b`-Forensik
> **Autor:** Michael Stürmer
> **Datum:** 06.12.2026 *(Abnahmedokumentation über `VanstrikeCyborg`, `SimRacer`, `Archibald` & `StrikerPi`)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Tagesstand:** [📋 System-Änderungen 06.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md) · **Vorherige Berichte:** [📊 VR-Testlauf 02.12.](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md) · [📊 Sarah 4B &amp; SDKs 01.12.](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)

**Verwandte Module (`05_Agents/`):**
- [04 • Priming, Memory &amp; Multi-Agent-Orchestrierung](./04_agenten-trainieren-primen-und-orchestrieren.md)
- [06 • Agentenverbund, Kommunikation &amp; Test-Suite T1–T7](./06_agentenverbund-kommunikation-und-testlaeufe.md)
- [07 • Charakterbereiche primen, erstellen &amp; verteilen](./07_charakterbereiche-primen-erstellen-und-verteilen.md)
- [08 • `@dark` Sandbox-Werkstatt, § 4 &amp; DB v5](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)
- 👉 **[Bericht 06.12. • Sarah Live-Fixes, `@light` SW-Handoff &amp; `qwen3.5:9b`-Forensik (dieser Bericht)](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md)** *(aktuell)*

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die Ursachen der produktiven Störungen bei **SimRacer `:8092` (`simracer_vr_radio_bridge.py`)**, **`ac_telemetry_sender.py` (`max_rpm` Offset `412`)** und den Archibald-Timeouts (`:8080` / `:8092`) technisch nachvollziehen.
* Den geschlossenen Software-Auftragskreis **`@sarah` &rarr; StrikerPi `/api/voice/dispatch` (`callback_agent="sarah"`) &rarr; `@light` (`manage_sw_tasks` / `light_sw_handler.py`) &rarr; `@dark` / `@rig` &rarr; Stage-A/B-QA &rarr; `confirm_*.json` &rarr; `last_light_confirmations.json`** verstehen.
* Nachvollziehen, wie die § 4-Change-Freeze-Dateien nach ausdrücklicher Nutzer-Freigabe konsistent aktualisiert und über StrikerPi mit **HMAC-Manifest v2** (`signed: true`) neu signiert wurden.
* Anhand von [`agenthost.log`](../../../AppData/Roaming/Code/logs/20261206T161825/agenthost.log) sauber unterscheiden können, wann ein VS-Code-Agent noch auf `Auto` lief und ab welchem Turn eindeutig `ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b` gegriffen hat.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Live-Bug-Diagnose &amp; Behebung (SimRacer `:8092`, `max_rpm`, Archibald-Timeouts &amp; Pitfile)</summary>

Bei der Cluster-Prüfung über `SimRacer`, `Archibald` und `StrikerPi` wurden vier operative Live-Fehler lokalisiert und behoben:

| Problem / Symptom | Root Cause | Umgesetzte Lösung | Datei |
| :--- | :--- | :--- | :--- |
| Doppelte VR-Funk-Logs &amp; doppelte VIVE-Mic-STT-Trigger (`PID 39376` &amp; `98652` seit `03.12.`) | `simracer_vr_radio_bridge.py` besaß keinen Single-Instance-Lock und nutzte `allow_reuse_address = True`; `/health` blockierte beim Audio-/Pitwall-Check | Win32-Mutex `Local\SimRacerVrRadioBridgeMutex`, `_ExclusiveThreadingHTTPServer`, `address_string()`-rDNS-Bypass, asynchroner Background-Refresh &amp; `fast_cached=True` in `/health`; Neustart als **einzelne Instanz (`PID 736952`)** | [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) |
| Bogus-Wert `"max_rpm": 3276835` in `live_telemetry_snapshot.json` | `ACTelemetryReader.read_static()` las `<i` an Byte-Offset `276` (mitten in `playerSurname` ab `+266`) statt nach `AcSharedStaticInfo` (`Pack = 4`) | Umstellung auf **`<i` an Offset `412`** (`len(buf) >= 416`, Plausibilität `0 < raw_max_rpm <= 30000`) plus plattformunabhängiger `ctypes.wintypes`-Guard für Linux-Tests | [`ac_telemetry_sender.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ac_telemetry_sender.py#L16-L187) |
| Flappendes `pitwall_unreachable_fail_closed` &amp; `vr_radio_bridge: offline` auf `Archibald` | Erste HTTP-Abrufe an `:8092/health` (`1.2s`) und `:8080/api/approvals/state` (`2.0s`) rissen knapp das Timeout; veraltetes `sarah_engineer.py` &amp; `ingest_vr_audio.py` auf `Archibald` | `fetch_pitwall_state()` (`2.5s` + Retry + `15.0s` Cache-Grace, weiterhin Fail-Closed bei >`15.0s`), `check_vr_radio_bridge()` (`2.0s` + Retry), Abgleich aller Python-Dateien auf `Archibald` | [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) |
| Hardcodierte COTA-Werte bei `sarah_pitfile_optimizer.py` | Feste COTA-Richtwerte/Texte wurden unabhängig von Strecke/Auto geschrieben | Dynamisches Profil-Lookup über `{car_name}__{track_name}` aus `sarah_targets.json` | [`sarah_pitfile_optimizer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_pitfile_optimizer.py) |

</details>

<details>
<summary>1.2 Sprachmodul (`sarah_voice.py`), Standby-Filter &amp; Renningenieur-Strategie</summary>

1. **Natürlicherer Boxenfunk in [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py):**
   - `DEFAULT_RATE` von `+8%`/`+18%` auf **`+5%`** beruhigt (`sarah_voice.py` &amp; `sarah_worker.py`), um mechanisches Übersprechen im Headset zu vermeiden.
   - `normalize_for_speech()` spricht **`km/h`** („Kilometer pro Stunde“), **`U/min`/`RPM`** („Umdrehungen“), **`PSI`** („P S I“), **`SW`** („Software“) und `@light`/`@rig`/`@sarah`/`@dark` ohne `@`-Zeichen sauber aus (`CSP Preset` bleibt für bestehende Filter unverändert).
   - `:8092/health`-Vorabprüfung auf `timeout=2.0` erweitert; neues `--engine auto` wählt `gemini-tts` sobald `GEMINI_API_KEY` gesetzt ist, und fällt ohne Key deterministisch auf `edge` (`de-DE-SeraphinaMultilingualNeural`) zurück.
2. **Strategisches F1-/AC-Wissen &amp; Standby-Rauschschutz in [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py):**
   - `_STT_NOISE_RE` und erweiterte Standby-Filterung blockieren unadressierte englische STT-Fragmente (`"Thank you very much"` etc.) im Standby (`silent`).
   - `build_qwen_engineer_prompt()` ergänzt Anti-Monotonie-Regeln (variierende Einstiege, keine ungefragten Telemetrie-Dumps im Standby), AC-Reifen-/Strategiephysik (Kalt-/Heißdruck-Delta ca. `+1,45 PSI` / `+0,1 bar`, Kerntemperaturfenster `<90 °C` vs. `94–108 °C` optimal vs. `>108 °C`, Brake-Bias/Diff/Aero-Kausalität, Sprit/Stint-Fenster) und SW-Delegation an `@light` unter Wahrung von `NUR ASSETTO CORSA / CONTENT MANAGER`.
   - `format_human_telemetry_block()` injiziert über `_load_recent_light_confirmations()` die letzten Bestätigungen aus `last_light_confirmations.json` direkt in Sarahs Kontext.

</details>

<details>
<summary>1.3 Geschlossener SW-Handoff: `@sarah` &rarr; `@light` (`manage_sw_tasks`) &rarr; `@dark`/`@rig` &rarr; `@sarah`</summary>

```mermaid
flowchart LR
  U["Fahrer / Boxenfunk"] -->|"SW-/Skript-/Sync-Auftrag"| S["@sarah (sarah_chat.py / sarah_worker.py)"]
  S -->|"[[DISPATCH:light|...]] + callback_agent=sarah"| P["StrikerPi :8080 /api/voice/dispatch"]
  P --> L["@light (agent_ollama_tool_runtime.py -> manage_sw_tasks)"]
  L --> H["light_sw_handler.py (inspect | verify-tests | sync-sarah | handoff-dark)"]
  H -->|"handoff-dark"| D["@dark Inbox (sw_light_*.json)"]
  H -->|"Stage A/B QA"| V["light_verifier.py (_verify_stage_a_real_state)"]
  V -->|"confirm_*.json (speak_confirmation=true)"| A["Archibald (sarah_telemetry_listener / sarah_chat)"]
  A -->|"last_light_confirmations.json + VR-TTS"| U
```

* **Explizite Intent- &amp; Frage-Schranke ([`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py#L1178-L1240)):** `_has_explicit_dispatch_intent()` erkennt explizite Delegationen und SW-/Test-/Patch-/Sync-Anforderungen, blockiert aber über `pure_info_question` weiterhin reine Informationsfragen (z. B. *„Wie funktioniert das Python-Skript?“*, *„Welche Software-Tests laufen im Repo?“*). Reine Software-Tasks erzwingen über `_HW_OR_SIM_AREA_RE` kein `@rig`-Tag im Prompt.
* **Handler [`light_sw_handler.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_sw_handler.py):**
  * `inspect` &amp; `verify-tests`: Read-Only (`is_readonly_sw_task = True`, kein `--allow-mutating` nötig), prüft Syntax per `py_compile`, Bestätigungshistorie und führt `unittest` aus.
  * `sync-sarah`: Erfordert `--allow-mutating`; erlaubt ausschließlich die explizite Non-Freeze-Allowlist (`ALLOWED_NON_FREEZE_TELEMETRY_FILES`) und blockiert jede § 4-Datei (`FORBIDDEN_FREEZE_PATTERNS`) hart mit `CHANGE_FREEZE_VIOLATION`.
  * `handoff-dark`: Schreibt strukturierten Task nach `shared/agents/dark/inbox/sw_light_*.json` inklusive `"callback_agent": "sarah"` und `freeze_approval_required`.
* **Runtime &amp; Verifier:** [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) integriert `manage_sw_tasks` inkl. heuristischem Fallback; [`light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py#L324-L350) prüft `light_sw_handler` / `manage_sw_tasks` in Stage A auf `exit_code == 0`, fehlenden Fehlerstatus und nicht-leere `after`/`summary`-Felder.

</details>

<details>
<summary>1.4 Umgesetzte § 4-Change-Freeze-Diffs &amp; HMAC-Manifest-Neusignierung</summary>

Nach ausdrücklicher Nutzer-Freigabe (`06.12.2026`) wurden die folgenden geschützten Dateien (§ 4) aktualisiert und anschließend über StrikerPi neu signiert:

| Gruppe | Geänderte / angelegte Dateien | Inhalt der Änderung |
| :--- | :--- | :--- |
| **Agenten-Profile (`*.agent.md`)** | [git-labor `sarah.agent.md`](../../.github/agents/sarah.agent.md) · [AC-Repo `sarah.agent.md`](../../../assetto-corsa-content/.github/agents/sarah.agent.md) · [git-labor `light.agent.md`](../../.github/agents/light.agent.md) · [AC-Repo `light.agent.md`](../../../assetto-corsa-content/.github/agents/light.agent.md) | Live-Telemetrie, natürliches Sprachmodul (`+5%`/`auto`), F1-/AC-Strategie sowie geschlossener SW-Handoff (`@sarah` &rarr; `@light` `manage_sw_tasks` &rarr; `@dark`/`@rig` &rarr; `confirm_*.json`) verankert |
| **Charaktere &amp; Skill-Playbooks** | [`pitwall_race_engineer.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/pitwall_race_engineer.json) · [`skills/pitwall_race_engineer.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/pitwall_race_engineer.md) · [`qa_orchestrator.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/qa_orchestrator.json) | Capability `sw_handoff_to_light` + Tool `delegate_sw_to_light` (`pitwall_race_engineer`) sowie `sw_task_orchestration` + `manage_sw_tasks` (`qa_orchestrator`) ergänzt |
| **Priming &amp; Toolboxes** | [`sarah/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/sarah/priming_profile.md) · [`sarah/priming_profile.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/sarah/priming_profile.json) · [`light/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/light/toolbox.json) · [`sarah/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/sarah/toolbox.json) | Version `2026.12.06-v2` / `2026.12.06-swhandoff`; `@light` bei `10` aktiven (+`2` Standby) Tools, `@sarah` bei `5` aktiven Tools; `compact_4b`-Priming-Budget (`core <= 700`, `skill <= 1800`) gewahrt |
| **HMAC-v2-Signatur &amp; Schutz** | [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) | Auf StrikerPi über `python3 /opt/general-sim/leitstand_db.py char-manifest` neu signiert (`"signed": true`, `manifest_hmac_sha256: 687d8eb299bcd7934ae61031e986cf8fffedf8edb5d5042e2f03b6ec0d080b33`), nach `SimRacer` &amp; `Archibald` (`0444`) synchronisiert |

</details>

<details>
<summary>1.5 Forensik: VS-Code-Lauf von `@dark` (`qwen3.5:9b` vs. `Auto` in `agenthost.log`)</summary>

* **Chat-Kopie allein:** Der in den Chat eingefügte Text von Agent Dark enthält keine explizite Modell-ID.
* **Eindeutiger Nachweis in [`agenthost.log`](../../../AppData/Roaming/Code/logs/20261206T161825/agenthost.log):**
  1. Um `16:45:12.009` (Zeilen `191–192`) listete Copilot zunächst `0` Modelle (`[Copilot] No models listed; offering Auto`), bevor um `16:45:13.010` (Zeile `198`) die `22` BYOK-Modelle über `http://127.0.0.1:62622/v/gemini` verdrahtet wurden. **Turn 1 (`16:45:16.005`, Zeile `228` — `"prüfe Agent Sarah coach..."`)** lief daher noch auf **`Auto`** (daher stammte der untere `Task completed`-Block der Kopie).
  2. Ab **Turn 2 bis einschließlich Turn 7 (`16:50:12`–`17:04:43`, Zeilen `277, 292, 321, 336, 360, 377`)** schaltete jeder Turn explizit um auf:
     `Changing model to: ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b`.
  3. Insbesondere **Turn 7 (`17:04:43`, `"1"`)** mit den drei fehlgeschlagenen PowerShell-Aufrufen gegen `Archibald` (`17:05:01`–`17:05:27`, Zeilen `386–399`) wurde nachweislich mit **`qwen3.5:9b` (Ollama auf SimRacer RTX 5070 Ti)** ausgeführt — **nicht** mit Gemini.

</details>

<details>
<summary>1.6 Verifizierte Gesamt-Tests, Live-Status &amp; `@dark`-Sandbox-Prüfung (`06.12.2026`)</summary>

| Knoten | Geprüfte Komponente / Suite | Gemessenes Ergebnis (nach letztem Edit) |
| :--- | :--- | :--- |
| **`VanstrikeCyborg`** | [`test_sarah_gates.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/test_sarah_gates.py) · [`test_telemetry.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/test_telemetry.py) · [`test_agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/test_agent_ollama_tool_runtime.py) · [`test_agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/test_agent_core_framework.py) | `14` Tests `OK` (`0.070s`) · Telemetry `OK` · `12` Tests `OK` (`6.233s`) · `15` Tests `OK` (`0.161s`), alle `rc=0` |
| **`SimRacer` (`192.168.178.68`)** | VR-Bridge (`:8092`) · Telemetry-Sender · Runtime &amp; Core Tests | Single PID `736952` (`:8092/health` `261,7 ms`, `speaker=True`, `mic=True`), Telemetry PID `682264`, `12` Tests `OK` (`46.191s`) &amp; `15` Tests `OK` (`0.280s`) |
| **`Archibald` (`192.168.178.98`)** | `sarah-{pitwall-telemetry,agent,voice-daemon}.service` · `:8092/health` · `sarah_agent_status.json` · Venv-Tests | Alle `3` Dienste `active`, `:8092/health` `200` in `195.0 ms`, `vr_radio_bridge: online`, `[Sarah Gate -> AKTIV \| active_ac_cm_session]` ohne Fail-Closed-Flapping, `14` Tests `OK` (`0.011s`) + Telemetry `OK` |
| **`StrikerPi` (`192.168.178.86`)** | `Send-SimAgentTask.ps1 -QueryStatus` &amp; `leitstand.db` | `Pitwall Global-Gate: [FREIGEGEBEN]`, `MQTT=online`, `SARAH -> status=ok \| char=pitwall_race_engineer`; `tools_catalog` enthält `sarah:delegate_sw_to_light` &amp; `light:manage_sw_tasks` |
| **`@dark` &amp; `ac-win11-sandbox`** | `dark/inbox`, `dark/workshop`, `role_workshop_requests`, `log_entries` | `dark/inbox` leer (`0`), aktive Workshop-Ordner leer (`0`), beide Workshop-Rollen (`cm_csp_operator`, `vivehub_vr_expert`) auf `status: "activated"`, letzter `@dark`-Submit `13:57:18` (`Success`) — **keine laufende Arbeit in der Sandbox** |

</details>

</details>

---

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **SW-Handoff im Sandbox-/Read-Only-Modus testen:** Starte `python C:\ac-sandbox\shared\scripts\light_sw_handler.py --action inspect` sowie `--action sync-sarah --files AGENTS.md --allow-mutating` und prüfe den `CHANGE_FREEZE_VIOLATION`-Schutz.
2. **VR-Bridge-Latenz &amp; Einmal-Mutex kontrollieren:** Rufe von `Archibald` `http://192.168.178.68:8092/health` ab (`< 250 ms`) und bestätige auf `SimRacer`, dass exakt eine `simracer_vr_radio_bridge.py`-Instanz aktiv ist.
3. **Rückmeldekette im Sprachfunk prüfen:** Stelle bei aktiver AC-/CM-Session eine explizite SW-Prüffrage an `@sarah` und verifiziere anschließend `last_light_confirmations.json` unter `~/ac-pitwall/`.

</details>

---

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Rubrik &amp; Tagesberichte:** [📂 Rubrik 05 Agents](./README.md) · [📋 System-Änderungen 06.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md) · [🛠️ 08 • `@dark` Sandbox-Werkstatt &amp; DB v5](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)
* **Telemetry, Voice &amp; Bridge:** [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) · [`ac_telemetry_sender.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ac_telemetry_sender.py) · [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) · [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) · [`sarah_pitfile_optimizer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_pitfile_optimizer.py)
* **`@light` SW-Handoff &amp; QA:** [`light_sw_handler.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_sw_handler.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py) · [`test_sarah_gates.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/test_sarah_gates.py) · [`test_agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/test_agent_ollama_tool_runtime.py)
* **§ 4-Freeze &amp; Manifest:** [`sarah.agent.md` (`git-labor`)](../../.github/agents/sarah.agent.md) · [`light.agent.md` (`git-labor`)](../../.github/agents/light.agent.md) · [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) · [`agenthost.log`](../../../AppData/Roaming/Code/logs/20261206T161825/agenthost.log)

</details>

---

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Sarah Coach (@sarah)` · `:8092 Single-Instance Mutex` · `max_rpm Offset 412` · `sarah_voice.py (+5% / auto)` · `manage_sw_tasks (@light)` · `light_sw_handler.py` · `last_light_confirmations.json` · `HMAC Manifest v2` · `@dark qwen3.5:9b (Turns 2–7)`

* **Merksatz 1:** Doppelte HTTP-/Audio-Daemons am Cockpit werden durch Win32-Mutex + `allow_reuse_address=False` auf Windows verlässlich verhindert, und asynchrone `/health`-Caches verhindern Timeout-Kaskaden zwischen `Archibald`, `SimRacer` und `StrikerPi`.
* **Merksatz 2:** Der SW-Auftragskreis zwischen `@sarah` und `@light` bleibt über `manage_sw_tasks` strikt non-destructive gegen § 4-Dateien, validiert über `light_verifier.py` Stage A/B und spiegelt jede Bestätigung zurück in Sprachfunk und Engineer-Kontext.
* **Merksatz 3:** Im VS-Code-Agenthost-Log entscheidet der Registrierungszeitpunkt der BYOK-Provider: Vor verdrahteten Modellen läuft Turn 1 auf `Auto`, ab Turn 2 eindeutig auf `qwen3.5:9b` (`SimRacer RTX 5070 Ti`).

</details>

---
*Hinweis zur Organisation:* `Doku-Navigation` und `Kernkonzepte` starten aufgeklappt (`<details open>`); alle Subklappbereiche und die übrigen Abschnitte bleiben standardmäßig eingeklappt und sind um `2` Tabulatorsprünge eingerückt. Aktualisierungsstand: **06.12.2026**.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md">Letztstand 06.12.</a></div>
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
<li>├─ <a href="../05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md">08 • @dark Sandbox-Examples, §4 &amp; DB v5</a></li>
<li>├─ <a href="../05_Agents/BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md">Bericht 06.12. (Sarah Fixes, SW-Handoff &amp; Qwen-9B)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md">Letztstand 06.12. (Agent-Fenster &amp; 7 globale Dispatcher)</a></li>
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
