> **Thema:** Testlauf-Bericht &amp; End-to-End-Auswertung (`00:45:12–01:05:16 CET`) — VR-Compositor-Synchronisation (`video.ini` / `steamvr.vrsettings`), ADB-Härtung, Cyborg-Failover für `@light`/`@rig`, Parakeet-STT-/Streaming-Voice-Optimierung (`@sarah`) und Gemini Live Readiness
> **Autor:** Michael Stürmer
> **Datum:** 02.12.2026 *(Verifizierter Live-Stand nach Fix &amp; End-to-End-Testlauf um 01:39 CET)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Tagesstand 02.12.:** [📋 Systemänderungen 02.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · **VR-Checkliste:** [🥽 VR-Audio &amp; Boxenfunk Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Testlauf-Bericht 02.12. (VR-Testlauf `00:45–01:05`, Grafik-Fix, Sarah Voice &amp; Gemini Live Readiness)](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)** *(aktuell)*
- [Letztstand 02.12. (VR-Grafik `90 Hz`, Cyborg-Failover, Parakeet STT, `:8092` Queue/Barge-In &amp; `sarah_gemini_live.py`)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)
- [Tagesstand 01.12. (`@sarah` VAD-Freisprechen, Sprachmodus-Switch, VIVE-Audio-Split &amp; VR-Readiness)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)
- [Fachbericht 01.12. (`@sarah` 4B vs. Gemini, VR/AC/CM-SDKs, `@rig` Fanatec-Sperre &amp; VR-Readiness)](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)
- [Stand 30.11. (`T1`–`T7` PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2, 50/50 Dual-GPU &amp; `@dark` Academy)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Alle Messwerte, Fehlerbilder und Ursachen des 20-minütigen VR-Testlaufs (`00:45:12–01:05:16 CET` mit `rss_formula_hybrid_x_2026` auf `ks_red_bull_ring`) nachvollziehen.
* Verstehen, weshalb `FULLSCREEN=1`, `VSYNC=1`, `TRIPLE_BUFFER=1` und `displayFrequency=120` in OpenVR DXGI-`AcquireSync`/`ReleaseSync`-Timeouts (`0x887a0001`) und `~59,6 FPS` inklusive Kurvenunschärfe auslösen.
* Nachvollziehen, wie die Sprachlatenz von `24–162 s` durch Parakeet-TDT-STT (`1,013 s`), Ollama-Streaming (`1,2 s`), Queue-Worker auf `:8092` und korrigierte Leitstand-Ingest-Payloads behoben wurde.
* Den Unterschied zwischen dem produktiv aktiven **Ollama-Setup (`qwen3.5:4b` auf Cyborg `.145`)** und der opt-in vorbereiteten **Gemini Live (`gemini-3.8-live`) &amp; TTS (`gemini-3.8-flash-lite-tts`)** Anbindung kennen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Auswertung des VR-Testlaufs (`00:45:12–01:05:16 CET` | 12 Runden Red Bull Ring)</summary>

* **Strecken- &amp; Fahrzeugprofil:** `rss_formula_hybrid_x_2026` auf `ks_red_bull_ring`, `12` absolvierte Runden im Live-VR-Betrieb mit sauberer Session-Beendigung (`Openvr shutdown -> CLEAN EXIT`, `0` AC-Abstürze).
* **Prozess- &amp; GPU-Isolationsbilanz auf dem SimRacer (`192.168.178.68`):**
  * `acs.exe` (`PID 40400`, `Priority=Normal`, ~`10.542 MB` Working Set).
  * `vr_tweaks.ini` (`C:\Users\Mike\Documents\Assetto Corsa\cfg\extension\vr_tweaks.ini`) blieb unangetastet mit `SHA256=63D5577843B9AB55C5857E3F49470A83EAF3B58CABF2417DFCB53F2385D31378`.
  * Ollama-Speicherbelegung auf der SimRacer RTX 5070 Ti: **`[]` (`0 %` Ollama-VRAM)**.
* **Rundenzeiten &amp; Fahrzeug-Telemetrie (`sarah_20261202.log`):**

| Kennzahl | Gemessener Wert | Kontext / Zeitstempel |
| :--- | :--- | :--- |
| **Gesamte Runden** | `12` Runden (`20 min`) | `00:45:12–01:05:16 CET` |
| **Beste Rundenzeit** | **`1:16.904`** (Runde 10) | Verbessert von `2:22.718` (R1) &rarr; `1:24.270` (R2) &rarr; `1:18.849` (R3) &rarr; `1:17.908` (R7) &rarr; `1:17.271` (R9) |
| **Höchstgeschwindigkeit** | `335,8 km/h` (Runde 9) | Red Bull Ring Vmax |
| **Reifentemperatur-Warnung** | **`103 °C`** hinten links (Runde 9 &amp; 11) | Durch `@sarah` Boxenfunk gemeldet |
| **Rundenverlauf (Auszug)** | R4 `1:24.240`, R5 `1:31.826`, R6 `1:23.001`, R8 `1:19.003`, R12 `1:19.481` | Kontinuierliche Telemetrie ohne Verbindungsabbruch |

</details>

<details>
<summary>1.2 VR-Compositor-Forensik &amp; behobene Kurvenunschärfe (`video.ini` &amp; `steamvr.vrsettings`)</summary>

* **Compositor-Befund (`vrcompositor.txt`):**
  * `71.628` Presents in `1.201 s` (~**`59,6 FPS`** statt `90 Hz`), `0 dropped`, `0 reprojected`.
  * `ApplicationTime`: `CPU 9,436 ms` / `GPU 9,669 ms` · `Compositor Time`: `CPU 0,655 ms` / `GPU 0,014 ms`.
  * Massive DXGI-Synchronisationsfehler: **`142× AcquireSync FAILED with WAIT_TIMEOUT`**, **`142× ReleaseSync FAILED with unknown hr 0x887a0001`**, **`9× WaitForAcquire timed out`**.
* **Root Cause der Kurvenunschärfe:** Content Manager / AC hatte `C:\Users\Mike\Documents\Assetto Corsa\cfg\video.ini` um `00:43:49` mit `FULLSCREEN=1`, `VSYNC=1`, `TRIPLE_BUFFER=1`, `REFRESH=120`, `GLARE=4`, `QUALITY=5` überschrieben, während gleichzeitig in `steamvr.vrsettings` unter `driver_htc_business_streaming` `displayFrequency=120` aktiv war. Das kollidierte mit dem `90 Hz`-OpenVR-Direct-Mode-Takt und schnürte die Bildrate auf `~60 FPS` ein.
* **Umgesetzte Grafik-Korrekturen (mit vorherigem Backup in `C:\ac-sandbox\backups\backup_20261202_vr_voice_fix\`):**

| Datei | Parameter vor Fix | Parameter nach Fix (`02.12.2026`) |
| :--- | :--- | :--- |
| **`video.ini`** (`VIDEO`/`POST_PROCESS`/`CUBEMAP`) | `FULLSCREEN=1`, `VSYNC=1`, `TRIPLE_BUFFER/ENABLED=1`, `REFRESH=120`, `GLARE=4`, `QUALITY=5` | `CAMERA/MODE=OPENVR`, `FULLSCREEN=0`, `VSYNC=0`, `TRIPLE_BUFFER/ENABLED=0`, `WIDTH=3840`, `HEIGHT=2160`, `REFRESH=60`, `INDEX=405`, `ANISOTROPIC=16`, `AASAMPLES=4`, `SHADOW_MAP_SIZE=1024`, `POST_PROCESS/FXAA=1`, `DOF=0`, `GLARE=2`, `QUALITY=4`, `CUBEMAP/FACES_PER_FRAME=2` |
| **`steamvr.vrsettings`** | `displayFrequency=120` | `driver_htc_business_streaming.displayFrequency=90` (`power` erhalten: `overrideWindowsPowerScheme=true`, `pauseCompositorOnStandby=false`, `powerOffOnExit=false`, `returnToWatchdogTimeout=0.0`, `turnOffScreensTimeout=600.0`) |
| **`manage-simracer-session.ps1`** | `adb` ohne Prozess-Timeout (konnte Session-Start blockieren) | `Invoke-AdbWithTimeout` (`3000 ms` via `ProcessStartInfo`) + `Test-AndWakeViveHeadset` (verifiziert: `1.032 ms`, Device `FA5AJ3N00071`, `Asleep -> Awake`, `SHA256=043063A6...`) |

</details>

<details>
<summary>1.3 Voice-Pipeline-Forensik (`24–162 s`) &amp; Maßnahmenpaket auf Archibald + SimRacer</summary>

* **Festgestellte Engpässe im Testlauf (`00:45–01:08 CET`):**
  1. **`voxtype` mit `whisper small`:** Kalte Transkriptionszeit von **`5,03–5,10 s`** pro Sprachclip.
  2. **`sarah_voice.py` Dateikollision &amp; Funk-Crash:** Feste Pfade `/tmp/sarah_radio.*` führten zu Kollisionen paralleler Worker-/Chat-Aufrufe (`2× Funk (Warn)`-Abstürze um `00:55:22` und `00:59:32`, sowie doppelter `1.426.254 B`-Broadcast um `00:55:35` &amp; `00:57:41`); dazu Zitatpausen in `format_hybrid_text`.
  3. **Synchron blockierende `:8092`-Bridge:** `POST /speak` in `simracer_vr_radio_bridge.py` blockierte auf `winmm` `waveOut` bis zum Wiedergabeende; kein `/flush`-Endpunkt bei Barge-In.
  4. **LLM-Kontext-Drift &amp; falscher Fallback:** Alte `Lap 5`-Antworten wurden aus dem Chatverlauf kopiert (`00:53:49–01:07:10`), `sarah_worker.py` fiel beim Fehlen eines Profils still auf `Silverstone` zurück, und `5.272` Zeichen System-Prompt verlangsamten `qwen3.5:4b`.
  5. **Schein-Delegation &amp; Ingest-Lücke:** `@sarah` kündigte Übergaben an `@light` verbal an ohne Task in `leitstand.db`; anschließend entdeckter `LeitstandIngestPayload`-Bug (`worker_status` fehlte &rarr; `status=Failed`) und `daemon=True`-Abbruch im `--once`-Modus.
* **Umgesetzte Optimierungen (bei aktivem Ollama `qwen3.5:4b` auf Cyborg):**

| Komponente | Verbesserung (`02.12.2026`) | Messwert nach Optimierung |
| :--- | :--- | :--- |
| **`voxtype` STT (Archibald)** | Umstieg auf **`parakeet-tdt-0.6b-v3-Q8_0.gguf`** (`706 MB`, `model_type = "tdt"`, `threads = 6`) + Homophon-Normalisierung (`normalize_simracing_stt`: z. B. *„gib Leid“* &rarr; *„gib Light“*) | Benchmark: **`1,20–1,22 s`** statt `5,03–5,10 s` (**&gt;4,2× schneller**); in `sarah_chat.transcribe_wav`: **`1,013 s`** |
| **`sarah_voice.py`** | Prozesssichere Tempfiles (`tempfile.mkstemp`), In-Process `edge_tts.Communicate` (`+18 %`), `flush_vr_bridge`, `channel`/`created_ts`-Metadaten | Keine `/tmp/sarah_radio.*`-Kollisionen mehr (`248.142 B` sauber zugestellt) |
| **`simracer_vr_radio_bridge.py`** | Entkoppelter `PlayWorkerThread` (nicht-blockierendes `POST /speak`), `POST /flush`, `STALE_CHAT_DROP_SEC=18.0`, `VAD_SILENCE_END_FRAMES=15` (`600 ms`), Barge-In-Flush | `queue_worker: true`, `vad_silence_end_ms: 600`, `POST /flush` &rarr; `ok: true` |
| **`sarah_chat.py` &amp; `sarah_worker.py`** | Streaming (`call_ollama_chat_streaming`, `stream=True`, `StreamingTtsSender`), Live-Snapshot direkt im User-Turn (`format_turn_with_live_context`), gekürztes VR-Priming, echter `/api/voice/dispatch`- &amp; `ingest`-Vertrag (`worker_status="Executed"`, `reported_via="sarah->@light"`, `daemon=False`), `sarah_targets.json` um Red Bull Ring ergänzt | Reine Modellabfrage auf Cyborg: **`1,2 s`** LLM (`5,97 s` Wall); E2E `vr_ptt`-Sprachausgabe + `:8092` + `@light`/`@rig`-Dispatch: `7,8 s` / **`TTFA 10,03 s`** (`11,483 s` Wall) |

</details>

<details>
<summary>1.4 Cyborg `qwen3.5:4b` Failover für `@light`/`@rig` &amp; Gemini Live Readiness</summary>

* **`@light` &amp; `@rig` Failover bei aktiver RTX-5070-Ti-Sperre:**
  * `192.168.178.145:11434` (`cyborg` WLAN) vor `.172` priorisiert in [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py), [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json) (+ StrikerPi `/opt/telemetry-relay/ollama_gpu_profiles.json`) und [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1).
  * Verifiziert per `--simulate-5070-lock` in `ollama_router.py` und `agent_ollama_tool_runtime.py`: Beide Agenten (`light` &amp; `rig`) wichen deterministisch auf `cyborg` (`http://192.168.178.145:11434`, `qwen3.5:4b`, `warm_hit: true`, `ephemeral_wiped: true`) aus; `http://127.0.0.1:11434/api/ps` auf SimRacer blieb **`[]`**.
* **Live-End-to-End-Kette `Sarah -> StrikerPi -> @light -> @rig -> Leitstand DB` (verifiziert):**
  * Prompt über `sarah_chat.py --backend auto --input vr_ptt --once` erzeugte Task **`voice_1796171912411`** (`248.142 B` auf VIVE-Headset `[3]` über `winmm_waveout_vive` abgespielt, `played_count: 1`, `last_error: ""`).
  * StrikerPi `leitstand.db` (`rowid 427–430`) protokolliert durchgehend **`VerifiedSuccess`** (`error_code = NONE`, **`leitstand_confirmed = 1`**) über alle Stufen (`SarahVoiceDispatch`, `@rig` `inspect_display_and_nvidia`, `SarahVoiceTurn`).
* **Vorbereitete Gemini-Live- &amp; TTS-Integration (Opt-in, Standard bleibt Ollama):**
  * Neu erstellt: [`sarah_gemini_live.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_gemini_live.py) (`google-genai 3.0.0`, `client.aio.live.connect` auf `gemini-3.8-live` mit `Behavior.NON_BLOCKING`-Tools `get_live_telemetry` und `dispatch_light_optimization`) sowie `--engine gemini-tts` (`gemini-3.8-flash-lite-tts`, Voice `Kore`) in [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) und `/model gemini-live` / `gemini-live`-Routing in `sarah_chat.py` &amp; [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh).
  * `sarah_gemini_live.py --check-ready` liefert `ok: true`, `config_built: true`, `sdk_version: "3.0.0"`, `strikerpi_gemini_ready: true`, `vr_bridge_status: "online"`, `active_production_default: "ollama (Cyborg qwen3.5:4b)"`.
  * StrikerPi `/api/approvals/state` bestätigt produktiv weiter: `active_backend: "ollama"`, `sarah_cyborg_gpu_allowed: true`, `gpu_background_allowed: false`, `gemini_ready: true`.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Parakeet-STT &amp; Dispatch-Erkennung testen:** Prüfe mit einer deutschen Audionotiz auf Archibald via `sarah_chat.py`, dass `voxtype` in ~`1,0–1,2 s` transkribiert und `normalize_simracing_stt` *„gib Leid an Rig“* verlässlich zu *„gib Light“* korrigiert.
2. **SimRacer GPU-Isolation im Live-Dispatch prüfen:** Sende per VR-PTT einen Lesecheck an `@light` / `@rig` und kontrolliere gleichzeitig auf dem SimRacer `Invoke-RestMethod http://127.0.0.1:11434/api/ps` (`models: []`) sowie auf Cyborg `:11434/api/ps` (`qwen3.5:4b` aktiv).
3. **Gemini Live Readiness verifizieren:** Führe `~/ac-pitwall/.venv/bin/python ~/ac-pitwall/sarah_gemini_live.py --check-ready` aus und prüfe `config_built: true` sowie `vr_bridge_status: "online"`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Tageschronik &amp; Vorbericht:** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md) · [BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)
* **VR-Checkliste &amp; Diagnose:** [02 • VR-Audio &amp; Boxenfunk-Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md) · [01 • VR-Architektur &amp; Frametimes](../07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md)
* **Aktualisierte Produktiv-Skripte:** [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_gemini_live.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_gemini_live.py) · [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_targets.json`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_targets.json) · [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) · [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) · [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`VR-Testlauf 00:45–01:05` · `Bestzeit 1:16.904` · `142× AcquireSync WAIT_TIMEOUT` · `video.ini OPENVR / VSYNC=0 / 90 Hz` · `ADB 3s-Timeout (1.032 ms)` · `Cyborg .145 qwen3.5:4b` · `0% RTX 5070 Ti Ollama` · `Parakeet TDT 1,01 s` · `:8092 Queue + /flush` · `VerifiedSuccess leitstand_confirmed=1` · `Gemini 3.8 Live Ready (Opt-in)`

* **Merksatz 1:** Die Kurvenunschärfe im VR-Testlauf (`59,6 FPS` &amp; `142× AcquireSync`) entstand durch VSync/Triple-Buffering (`video.ini`) plus `120 Hz` VIVE-Streaming-Takt gegen `90 Hz` Direct Mode und ist durch den fixierten `90 Hz`/`VSYNC=0`-Stand behoben.
* **Merksatz 2:** Dank Parakeet-TDT-STT (`1,013 s`), gekürztem VR-Priming und Stream-to-Queue-TTS sinkt die Boxenfunk-Antwortzeit von `24–162 s` auf `~1,2 s` LLM-Zeit (`11,5 s` inkl. echtem `@light -> @rig`-Dispatch &amp; Headset-Wiedergabe) bei garantierter `0 %` Ollama-Last auf dem SimRacer.
* **Merksatz 3:** `sarah_gemini_live.py` (`gemini-3.8-live`) und `--engine gemini-tts` sind technisch verifiziert und sofort abrufbar, während der Testbetrieb per Pitwall (`active_backend: "ollama"`) weiterhin gezielt auf lokalem `qwen3.5:4b` (Cyborg) verbleibt.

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
