> **Thema:** VR-Audio- &amp; Mikrofon-Checkliste für `@sarah` (HTC VIVE Focus Vision &harr; SimRacer `:8092` &harr; Archibald) inkl. Pitwall-Schaltweichen (`Seiten-Modus`) &amp; STT-Pipeline
> **Autor:** Michael Stürmer
> **Datum:** 09.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (07 VR Engineering)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 07 VR](./README.md) · [🛠️ Praxis-Lab 07](../../labs/07_vr_engineering/README.md) · **Tagesstand 04.12.:** [📋 Systemänderungen 04.12.](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md) · [📋 Stand 02.12.](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [📊 Testlauf-Bericht 02.12.](../05_Agents/BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)

**Module in `07_VR_Engineering/`:**
- [01 • VR-Architektur, 90-Hz-Frametimes, Compositor-Diagnose &amp; Test-Workflow](./01_vr-architektur-frametimes-und-diagnose.md) · [`analyze_vr_compositor.py`](../../labs/07_vr_engineering/analyze_vr_compositor.py) · [`Check-VrInvariants.ps1`](../../labs/07_vr_engineering/Check-VrInvariants.ps1)
- 👉 **[02 • VR-Audio, Mikrofon-Checkliste &amp; `@sarah` Boxenfunk (`:8092`)](./02_vr-audio-und-sarah-boxenfunk-checkliste.md)** *(aktuell)*

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die Audio- und Mikrofonstrecke zwischen **`@sarah` (`Archibald`)**, **SimRacer (`192.168.178.68:8092`)** und **HTC VIVE Focus Vision** beim nächsten VR-Testlauf systematisch abprüfen.
* Zwischen **fertiger TTS-Ausgabe (`:8092/speak`)**, **fehlender Watchdog-Startautomatik (`rig-hub.ps1`)** und dem **noch auszulegenden VR-Mikrofon-Rückkanal (`Microphone (VIVE Virtual Audio Device)`)** eindeutig unterscheiden.
* Die nötigen Cockpit-Entscheidungen (Fanatec-Lenkrad-PTT, STT-Zielknoten, `steamvr.vrsettings`-Audio-Routing) sauber dokumentieren, bevor die Code-Umsetzung erfolgt.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Ausgangslage vor dem VR-Testlauf (Stand 01.12.2026)</summary>

```mermaid
flowchart LR
    SARAH["@sarah (Archibald)<br/>sarah_voice.py + RaceEngineerCoach + sarah-voice-daemon"] -->|"HTTP POST :8092/speak (16 kHz WAV b64)"| BR["simracer_vr_radio_bridge.py<br/>(Win32 waveOutOpen / waveInOpen)"]
    BR -->|"Direkte Device-ID [3] (Spielsound bleibt auf Boxen)"| HMD_SPK["Lautsprecher (VIVE Virtual Audio Device)"]
    HMD_MIC["Microphone (VIVE Virtual Audio Device)"] -->|"Dauer-VAD (Modus vr_ptt) + Echo-Guard via SSH"| INGEST["Archibald ingest_vr_audio.py<br/>(voxtype small DE -> vr_inbox/)"] --> SARAH
```

* **Audio-Ausgang (`@sarah` &rarr; VIVE Headset, getrennt vom Spielsound):** [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) (`:8092`) läuft live und spielt `16 kHz`-WAV-Streams aus [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) per Win32 `waveOutOpen` (`winmm_waveout_vive`) direkt auf Device `[3] Lautsprecher (VIVE Virtual Audio Device)`. Das Windows-Standard-Ausgabegerät bleibt unverändert, sodass der Spielsound über die Boxen läuft.
* **Mikrofon-Eingang (VIVE Headset &rarr; `@sarah`, dauerhaft aktiv ohne PTT):** Im Pitwall-Modus `vr_ptt` (`🥽 VIVE Headset`, Anzeige-Pill `🥽 VIVE Headset (Aktiv)`) öffnet `ViveMicVadThread` am SimRacer Device `Microphone (VIVE Virtual Audio Device)` (`16 kHz` Mono PCM, Half-Duplex Echo-Guard) und übergibt erkannte Sprache per SSH an [`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py) &rarr; `sarah-voice-daemon.service` ([`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) `--headless`).
* **Fundort der Pitwall-Schaltleiste (`#sarahVoiceSwitchBar` seit UI-Redesign `08.12.2026`):** Im standardmäßigen **`Seiten-Modus`** (`pagedMode: true`) liegen die Umschalter unter **`🛡️ Agenten` &rarr; `🤖 Agenten &amp; Status` &rarr; unten `2. Schaltweichen`** (`#agentsSubPage2`, direkt neben `🔀 KI-Schaltweiche:`): **`💻 Pitwall (VAD)`** (IdeaPad/Pitwall-Mikrofon), **`🥽 VIVE Headset`** und **`⌨️ Text / F9`** (plus `🖥️ Sarah-WS2`). *Alternativ:* Unter **`⚙️ Ansicht`** von **`📄 Seiten-Modus: AN`** auf **`📜 Scroll-Modus: AN`** umschalten, um alle Bereiche ohne Blättern untereinander zu sehen. (Der Dialog **`🎙️ Sprachchat`** in der Topbar steuert nur Text-/Browser-Dispatch an `/api/voice/dispatch` und enthält **keine** Mikrofon-Quellenwahl.)
* **Offen für den Live-Test im Headset:** (1) Watchdog-Autostart von `:8092` in [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1), (2) Prüfung dass SteamVR beim Start **kein** Windows-Standard-Audio-Override auf das Headset erzwingt (damit Spielsound auf den Boxen bleibt) sowie (3) Live-Grundrausch-Kalibrierung (`noise_floor`) sobald die Brille aktiv Audio streamt.

</details>

<details>
<summary>1.2 Phase 1 — Vor dem Aufsetzen (Trockencheck bis zur Schnittstelle — umgesetzt)</summary>

- [x] **VR-Radio-Bridge (`:8092`) auf dem SimRacer gestartet:** Scheduled Task `SimRacer-VR-Radio-Bridge` läuft (`status: "online"`, `target_device_id: 3`, `vive_speaker_detected: true`, `vive_mic_detected: true`).
- [x] **Direkte VIVE-Headset-Ausgabe &amp; `16 kHz`-WAV-Split verifiziert:** `sarah_voice.py --vr-bridge on --no-local` meldete `ok=True backend=winmm_waveout_vive` ohne Umschalten des Windows-Standardgeräts.
- [x] **Sarah-Dienste &amp; Voice-Daemon auf Archibald aktiv:** `sarah-agent.service`, `sarah-voice-daemon.service` (`--headless`) und `sarah-pitwall-telemetry.service` sind `active`; `ingest_vr_audio.py` + `qwen3.5:4b` (Cyborg, RTX 5070 Ti entladen mit `14.419 MiB` frei) + Rückantwort an `:8092` (`winmm_waveout_vive`) live getestet.
- [ ] **Optional SMB-Mount auf Archibald prüfen:** Entscheiden, ob `/mnt/ac-sandbox` auf Archibald wieder gemountet werden soll (aktuell `shared_mounted: false`, für Pitwall-Web-Dispatches über `/api/voice/dispatch` in [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py); der VIVE-Sprachrückkanal nutzt stattdessen direkt SSH + `~/ac-pitwall/vr_inbox/`).

</details>

<details>
<summary>1.3 Phase 2 — Im VR-Betrieb (VIVE Focus Vision + SteamVR + Assetto Corsa)</summary>

- [ ] **Windows-Standard-Audio bei aktivem SteamVR kontrollieren:** Da Sarah jetzt direkt über Device-ID `[3] Lautsprecher (VIVE Virtual Audio Device)` ausgibt, **muss Windows-Standard-Audio auf den Boxen bleiben**, damit AC-Motorensound auf den Boxen und Sarah im Headset liegt. Falls SteamVR das Standardgerät automatisch auf VIVE umbiegt, in SteamVR Audio-Einstellungen auf „Nicht ändern“ bzw. Boxen festlegen.
- [ ] **Boxenfunk &amp; offene VIVE-Mikrofon-Leitung im Headset testen:** Im aktiven Pitwall-Modus **`🥽 VIVE Headset (Aktiv)`** (`vr_ptt`) mit Sarah sprechen &rarr; prüft ob `noise_floor` im `GET :8092/health` (`vive_mic_vad`) kalibriert wird, ob die Lautstärke im Headset zum Boxensound passt und ob keine Motor-/Lüfter-Fehltrigger auftreten.
- [ ] **Pitwall-Umschalter testen:** In der Pitwall (`:8080` bzw. `/pitwall/`) unter **`🛡️ Agenten` &rarr; `🤖 Agenten &amp; Status` &rarr; `2. Schaltweichen`** kurz zwischen **`💻 Pitwall (VAD)`** (`pitwall_vad` / IdeaPad-Anzeige `💻 Pitwall Laptop (VAD)`) und **`🥽 VIVE Headset`** (`vr_ptt` / `🥽 VIVE Headset (Aktiv)`) wechseln &rarr; prüft den Umschaltpfad `/api/sarah/voice-mode` &harr; UDP `:9996` &harr; SimRacer `:8092`.
- [ ] **Live-Telemetrie-Coaching prüfen:** Kurz aus der Box rollen (`speed > 25 km/h`) &rarr; löst `RaceEngineerCoach` ([`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py)) das automatische Pit-Out-Briefing exklusiv ins Headset (`--vr-bridge on --no-local`) aus?
- [ ] **`LIVE_RACE`-Guardrail gegenchecken:** Bleibt die RTX 5070 Ti bei `0 %` Ollama-Last (`gpu_background_allowed: false`, `qwen3.5:9b` bereits entladen) und routet `@sarah` sauber auf Cyborg (`qwen3.5:4b`)?

</details>

<details>
<summary>1.4 Phase 3 — Mikrofon-Check &amp; Feintuning am Cockpit</summary>

- [ ] **VIVE-Mikrofon unter realem Cockpit-Pegel prüfen:** Nach Start von SteamVR in `http://192.168.178.68:8092/health` unter `vive_mic_vad` kontrollieren, dass `noise_floor` kalibriert ist (`!= null`) und klare Sätze ohne Abschneiden ankommen.
- [ ] **Entscheidung Dauer-VAD vs. späteres Lenkrad-PTT:** Beobachten, ob die Energie-VAD (`start_thresh = max(nf * 2.6, nf + 260, 350)`) gegen Rig-Lüfter und Lautsprechersound sauber trennt oder ob bei hohem Pegel zusätzlich eine Fanatec-Lenkrad-PTT-Taste gewünscht wird.
- [x] **STT-Backend festgelegt:** Läuft lokal via Whisper (`voxtype small` DE) auf **Archibald** ([`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py)), sodass der SimRacer `0 %` GPU- und kaum CPU-Last trägt.

</details>

<details>
<summary>1.5 Phase 4 — Code-Stand &amp; verbleibende Restpunkte</summary>

- [x] **Direkte VIVE-Headset-Ausgabe + Open-Mic VIVE VAD (`simracer_vr_radio_bridge.py`):** Implementiert (`winmm_waveout_vive` auf Device-ID `[3]`, `ViveMicVadThread` auf Device-ID `[0]` mit `0,7 s` Echo-Guard, `8 MiB` Payload-Limit, `.145` in `ALLOWED_CLIENTS`) und zwischen Repo &amp; SimRacer synchronisiert.
- [x] **Headless Voice-Daemon &amp; Ingest (`sarah_voice.py`, `sarah_worker.py`, `sarah_chat.py`, `ingest_vr_audio.py`):** Auf Archibald ausgerollt (`sarah-voice-daemon.service` aktiv); Pitwall-UI-Schalter auf `💻 Pitwall Laptop (VAD)` vs. `🥽 VIVE Headset (Aktiv)` aktualisiert (`telemetry_relay.py`).
- [x] **Testlauf-Optimierung (`02.12.2026` — Queue-Worker `:8092`, Parakeet STT &amp; VR-Grafik-Fix):** `PlayWorkerThread` + `POST /flush` + `600 ms` Barge-In (`simracer_vr_radio_bridge.py`), `parakeet-tdt-0.6b-v3` (`1,013 s` STT), Streaming-TTS + echte `@light -> @rig` Leitstand-Übergabe (`voice_1796171912411`, `VerifiedSuccess`), `video.ini` (`OPENVR`, `VSYNC=0`) &amp; SteamVR `90 Hz`, `Invoke-AdbWithTimeout` (`3s`) sowie `sarah_gemini_live.py --check-ready` (`ok: true`, Opt-in neben aktivem Cyborg `qwen3.5:4b`).
- [x] **Sprachmodul-, `qwen3.5:4b`- &amp; Renningenieur-Upgrade (`03.12.2026`):** Fahrergeführter Standardmodus `on_demand` + `silent`-Erlaubnis (`sarah_engineer.py`, `sarah_engineer_prefs.json`), intelligente Fahrzeug-/Streckennamen (`ac_name_resolver.py`, `ac_display_names.json`), ruhige `24 kHz`-Aussprache ohne Uhrzeit-/Punkt-Bugs (`sarah_voice.py`), schärfere VIVE-Mic-VAD &amp; Rauschfilter (`simracer_vr_radio_bridge.py`, `ingest_vr_audio.py`) sowie Anti-Halluzinations-Sampling für Ollama `qwen3.5:4b` (`sarah_chat.py`, `sarah_worker.py`).
- [x] **GPU-Betriebsprofile, VR-Ausweichplan &amp; Pitwall `/api/ps`-Fallback (`04.12.2026`):** Verbindliche GPU-Profile für `RTX 5060` (`8–12` Tools, `num_ctx <= 32768`, Runtime `8192`) vs. `RTX 5070 Ti` (`10–20` Tools, `65536`, `0 %` im VR-Betrieb) in [`ollama_gpu_profiles.json`](../../../strikerpi-hub/telemetry-relay/ollama_gpu_profiles.json) &amp; allen `13` `.agent.md`-Dateien hinterlegt — inkl. Ausweichen auf `RTX 5060` bei VR-SimRacing für `@sarah`-Aufträge zu Setup- &amp; Grafikeinstellungen sowie `/api/ps`-Fallback in [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) (`5/5` Tests).
- [x] **Sarah-Vorrang auf `RTX 5060` (`qwen3.5:4b`) im VR-ACS-Betrieb (`04.12.2026`):** StrikerPi `POST /api/sarah/cyborg-lease` + `sarah_vr_cyborg_priority: true` (`telemetry_relay.py`), `_probe_cyborg_node` / `_wait_for_sarah_cyborg_lease` (`ollama_router.py`), `_acquire_chat_cyborg_lease` (`sarah_chat.py`), `acquire_sarah_cyborg_lease` (`sarah_worker.py`, `prio=0` für Voice/VR) sowie `/api/ps`-Fallback (`start_light_terminal.ps1`) umgesetzt und ausgerollt (`3/3` Cyborg-Router-Tests, `6/6` StrikerPi-Tests).
- [x] **STT-Dispatch-Keywords &amp; asynchroner TTS-Rückkanal `@light/@rig -> @sarah` (`04.12.2026`):** [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) (`_has_explicit_dispatch_intent`) &amp; [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) erkennen jetzt `csp`, `setup`, `pitfile`, `preset`, `ini`, `auflös*`, `msaa`, `supersampl*`, `ffb`, `video` samt Änderungsverben (`DriverVoice_Sarah` in [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) mit Freeze-/Fanatec-Schutz). Nach Task-/QA-Abschluss sendet `Send-LightSarahVoiceConfirmation` über `POST /api/voice/confirm` (+ direkten UDP `:9996`-Fallback) an [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) &rarr; `vr_inbox/confirm_*.json` &rarr; `poll_voice_confirmations()` TTS (`7/7` `test_sarah_gates.py`).
- [x] **Gemini `3.8 Flash` Standard, `4 Carbon` Diagnose-Switch &amp; hörbare Fehlerwarnung (`08.12.2026`):** Behoben nach Stummschaltung durch abgekündigtes `gemini-4-argon` (`404`/`502`). Pitwall &amp; [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) / [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) / [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) nutzen `gemini-3.8-flash` im Live-Boxenfunk und schalten bei Analyse-/Diagnosefragen automatisch auf `gemini-4-carbon` um (inkl. Voice-Befehl *„Wechsel auf Carbon“* / *„Zurück auf 3.8 Flash“* / *„Auto-Switch für Analyse“*, Slash `/model flash|carbon|auto-switch` sowie `write_log()` + `30 s`-gedrosseltem TTS-Fehleralert; verifiziert `16/16` `test_sarah_gates.py`, Details in [Incident 03](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)).
- [x] **Gemini &rarr; `qwen3.5:4b` Parallel-Workflows &amp; automatischer Qwen-Audit-Report (`08.12.2026`):** [`sarah_qwen_workflow_monitor.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_qwen_workflow_monitor.py) protokolliert bei jedem Gemini-Lauf asynchron `think=False`-Rezepte für `qwen3.5:4b` (`~/ac-pitwall/memories/qwen_4b_workflows.md`, ohne parallele Qwen-Gegenprüfung). Im Qwen-Betrieb (`qwen3.5:4b` / `qwen3.5:9b`) auditiert `@sarah` Workflows, Tools, Dispatches und Latenz-/GPU-Engpässe automatisch (`~/ac-pitwall/memories/sarah_qwen_workflow_report.md`, abrufbar über `/qwen-report` oder per Stimme *„Qwen-Bericht“*).
- [x] **VIVE-Mic Mixer-Auto-Pegel, Audio-Conditioning, 2-Stufen-STT &amp; Wake-Word-/Live-Daten-Fix (`09.12.2026`):**
  * [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) (auf `SimRacer` `:8092` aktiv, `vive_speaker_detected: true`, `vive_mic_detected: true`): WinMM Mixer-Prüfung `_ensure_vive_mic_unmuted_full()` entstummt das VIVE-Mikrofon automatisch und hebt den Pegel auf `&ge; 97 %`; `_condition_pcm_for_stt()` entfernt DC-Offset/`&lt;85 Hz`-Brummen und normalisiert leise VR-Sprache (`max. 12x` bis Ziel-RMS `3200` / Peak `22000`); kalibrierte VIVE-Mic-VAD-Schwellen (`noise_floor &ge; 50.0`, `start_thresh = max(nf * 2.35, nf + 165.0, 240.0)`, `cont_thresh = max(nf * 1.65, nf + 100.0, 160.0)`, `start_peak_min = max(520, int(nf * 4.5))`, `PRE_ROLL=10`, `SILENCE_END=18` &rarr; `720 ms`, `MIN_ACTIVE=5`, `MIN_PEAK=650`) erfassen auch kurze Einzelwörter.
  * [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) &amp; [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) (auf `Archibald` deployt, `sarah-voice-daemon.service` &amp; `sarah-agent.service` `active`): `condition_pcm_for_stt()` / `_prepare_stt_wav()`, **2-Stufen-STT** (`transcribe_wav()` mit schnellem `parakeet`-Pfad + automatischem `whisper --language de --threads 4 --initial-prompt SIMRACING_WHISPER_PROMPT`-Rescue via `_needs_whisper_de_rescue()`), Homophon-Korrekturen (`normalize_simracing_stt()`: *Zawa/Zaba/Zara/Sahra/Saara/Serah* &rarr; `Sarah`, *Reifendok* &rarr; `Reifendruck`, *Live Daten* &rarr; `Live-Daten`, *Asseto Cosa* &rarr; `Assetto Corsa`) sowie erweitertes `_WAKE_RE`, `_RACING_INTENT_RE` und `is_vr_mic_noise()` (`test_sarah_gates.py`: **`20/20 OK`**).
- [ ] **Watchdog-Autostart wiederherstellen:** In [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1) den automatischen Start von `SimRacer-VR-Radio-Bridge` ergänzen (aktuell per Scheduled Task manuell/vorab gestartet).
- [ ] **`rig_wheel_safety_guard.py` fixen:** Auf dem SimRacer (`C:\ac-sandbox\shared\scripts\rig_wheel_safety_guard.py`) den `:8092/speak`-Aufruf auf gültiges Audio-Payload (oder `sarah_voice.py`) umstellen, da die Bridge ohne `audio_b64` `HTTP 400` liefert.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Trocken-Healthcheck auf `:8092`:** Starte `SimRacer-VR-Radio-Bridge` auf dem SimRacer und prüfe von Archibald mit `curl -s http://192.168.178.68:8092/health | jq .` die Felder `vive_speaker_detected` und `vive_mic_detected`.
2. **Switch-Test für VR-/IdeaPad-Modus in der Pitwall:** Öffne `🛡️ Agenten` &rarr; `🤖 Agenten &amp; Status` &rarr; **`2. Schaltweichen`** (oder aktiviere unter `⚙️ Ansicht` den **`📜 Scroll-Modus: AN`**), schalte auf **`🥽 VIVE Headset`** (`vr_ptt`), prüfe `GET http://192.168.178.86:8080/api/sarah/voice-mode` sowie `curl -s http://192.168.178.68:8092/health | jq .vive_mic_vad` und stelle anschließend zurück auf **`💻 Pitwall (VAD)`** (`pitwall_vad`).

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Verwandte VR-Doku &amp; Fixes:** [01 • VR-Architektur, Frametimes &amp; Diagnose](./01_vr-architektur-frametimes-und-diagnose.md) · [`labs/07_vr_engineering/README.md`](../../labs/07_vr_engineering/README.md) · [`Check-VrInvariants.ps1`](../../labs/07_vr_engineering/Check-VrInvariants.ps1) · [Incident 03 (`@sarah` Gemini `404` &amp; `Flash`/`Carbon`-Switch)](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)
* **Systemänderungen &amp; Testlauf-Berichte (`01.–04.12.2026`):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md) · [BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md](../05_Agents/BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md) · [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md](../05_Agents/BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md) · [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md) · [5-Knoten-Verbund &amp; Archibald-Audio](../05_Agents/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
* **Skripte:** [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) · [`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py) · [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) · [`sarah_qwen_workflow_monitor.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_qwen_workflow_monitor.py) · [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) · [`sarah_gemini_live.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_gemini_live.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`VIVE Focus Vision Audio` · `Bridge :8092` · `winmm_waveout_vive` · `WinMM Auto-Unmute` · `85Hz Highpass + Gain` · `2-Stufen STT (Parakeet + Whisper DE Rescue)` · `Pitwall 2. Schaltweichen (💻 Pitwall VAD / 🥽 VIVE Headset / ⌨️ Text F9)` · `Seiten-Modus vs. Scroll-Modus` · `Sarah-Lease /api/sarah/cyborg-lease` · `STT DriverVoice_Sarah` · `Callback /api/voice/confirm -> UDP :9996 -> TTS` · `vr_ptt_*.json` · `LIVE_RACE 0% GPU`

* **Merksatz 1:** Ohne `SimRacer-VR-Radio-Bridge` auf Port `:8092` bleibt `@sarah` im VR-Headset stumm, und ohne Windows-Standard-Audio auf den Boxen statt dem VIVE-Gerät vermischt sich Spielsound mit dem Boxenfunk.
* **Merksatz 2:** Im VR-ACS-Betrieb sichert `POST /api/sarah/cyborg-lease` den RTX-5060-Vorrang für `@sarah`, während `DriverVoice_Sarah` (`@light`/`@rig`) und `POST /api/voice/confirm -> UDP :9996` nach Ausführung automatisch per TTS Rückmeldung geben.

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
<li>├─ <a href="../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md">02 • VR-Audio, Mikrofon &amp; Boxenfunk-Checkliste</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
