> **Thema:** Tageschronik &amp; Systemänderungen (`02.12.2026`, Modul 5.16) — VR-Grafik-/SteamVR-Fix (`90 Hz`, `VSYNC=0`), `adb`-3s-Timeout, Cyborg-Failover (`.145` / `qwen3.5:4b`), Parakeet-STT, Stream-to-Queue `:8092`, echter `@light -> @rig` Voice-Dispatch &amp; vorbereitete `gemini-3.8-live`-Anbindung
> **Autor:** Michael Stürmer
> **Datum:** 02.12.2026 *(Verifizierter Live-Stand auf SimRacer, Archibald, VanstrikeCyborg &amp; StrikerPi um 01:39 CET)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Testlauf-Bericht 02.12.:** [📊 VR-Testlauf &amp; Sarah Voice](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md) · **VR-Checkliste:** [🥽 VR-Audio &amp; Boxenfunk Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Letztstand 02.12. (`90 Hz` VR-Fix, `adb` 3s, Cyborg `.145`, Parakeet STT, `:8092` Queue/Flush &amp; Gemini Live Ready)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)** *(aktuell)*
- **[Testlauf-Bericht 02.12. (Forensik `00:45–01:05`, Grafik-Fix, Voice-Tuning &amp; End-to-End `voice_1796171912411`)](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)**
- [Stand 01.12. (`@sarah` VAD-Freisprechen, Sprachmodus-Switch, VIVE-Audio-Split &amp; VR-Readiness)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)
- [Fachbericht 01.12. (`@sarah` 4B vs. Gemini, VR/AC/CM-SDKs, `@rig` Fanatec-Sperre &amp; VR-Readiness)](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)
- [Stand 30.11. (`T1`–`T7` PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2, 50/50 Dual-GPU &amp; `@dark` Academy)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die am `02.12.2026` produktiv ausgerollten Systemänderungen über **SimRacer**, **Archibald**, **Cyborg** und **StrikerPi** hinweg vollständig überblicken.
* Verstehen, wie die 5-Knoten-Failover-Kette sicherstellt, dass `@light` und `@rig` bei aktiver SimRacer-VR-Sperre (`--simulate-5070-lock` / `LIVE_RACE`) ohne RTX-5070-Ti-Last auf `192.168.178.145:11434` (`qwen3.5:4b`) laufen.
* Den exakten Leitstand-Ingest-Vertrag (`worker_status="Executed"`, `stage_a_passed=True`, `stage_b_passed=True`, `reported_via="sarah->@light"`) für verifizierte `SarahVoiceDispatch`- &amp; `SarahVoiceTurn`-Einträge kennen.
* Wissen, wie das vorbereitete `gemini-3.8-live`- und `gemini-3.8-flash-lite-tts`-Setup bei Bedarf opt-in getestet werden kann, ohne den Ollama-Standard zu überschreiben.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 SimRacer (`192.168.178.68`): VR-Grafik, SteamVR (`90 Hz`), ADB-3s-Guard &amp; Radio-Bridge (`:8092`)</summary>

* **`video.ini` &amp; `steamvr.vrsettings` korrigiert (`02.12.2026`):**
  * Backups unter `C:\ac-sandbox\backups\backup_20261202_vr_voice_fix\` (`manifest.json` + `.bak_20261202_v2`) erstellt.
  * `C:\Users\Mike\Documents\Assetto Corsa\cfg\video.ini`: `CAMERA/MODE=OPENVR`, `FULLSCREEN=0`, `VSYNC=0`, `TRIPLE_BUFFER/ENABLED=0`, `WIDTH=3840`, `HEIGHT=2160`, `REFRESH=60`, `INDEX=405`, `ANISOTROPIC=16`, `AASAMPLES=4`, `SHADOW_MAP_SIZE=1024`, `POST_PROCESS/FXAA=1`, `DOF=0`, `GLARE=2`, `QUALITY=4`, `CUBEMAP/FACES_PER_FRAME=2`.
  * `C:\Program Files (x86)\Steam\config\steamvr.vrsettings`: `driver_htc_business_streaming.displayFrequency=90`; Standby-Power-Einstellungen erhalten (`overrideWindowsPowerScheme=true`, `pauseCompositorOnStandby=false`, `powerOffOnExit=false`, `returnToWatchdogTimeout=0.0`, `turnOffScreensTimeout=600.0`).
  * **Invariante gewahrt:** `C:\Users\Mike\Documents\Assetto Corsa\cfg\extension\vr_tweaks.ini` (`SHA256=63D5577843B9AB55C5857E3F49470A83EAF3B58CABF2417DFCB53F2385D31378`) sowie alle Fanatec-/FFB-Dateien blieben unverändert.
* **ADB-Timeout-Härtung in [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1):**
  * Neue Funktion `Invoke-AdbWithTimeout` (`3000 ms` via `ProcessStartInfo`) + `Test-AndWakeViveHeadset`.
  * Verifiziert (`SHA256=043063A60E228ACEB00D3D883544AD9067D675EF38FA7C8088688A012B6953DE`, `0` Parse-Errors): Headsets mit USB-Standby werden in **`1.032 ms`** sauber aufgeweckt (`FA5AJ3N00071`: `Asleep -> Awake`).
* **Queue-Worker, Stale-Drop &amp; Barge-In in [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py):**
  * `PlayWorkerThread` entkoppelt `POST /speak` vollständig von synchroner `winmm_waveout_vive`-Wiedergabe.
  * Neuer Endpunkt **`POST /flush`** + automatischer Barge-In-Flush im `ViveMicVadThread` (nach `VAD_SILENCE_END_FRAMES=15` = **`600 ms`**) sowie `STALE_CHAT_DROP_SEC=18.0` und eindeutige Tempfiles pro WAV.
  * Live-Health-Check (`:8092/health`): `queue_worker: true`, `vad_silence_end_ms: 600`, `vive_speaker_detected: true` (`Device 3`), `vive_mic_detected: true` (`Device 0`), `POST /flush` &rarr; `{"ok": true, ...}`.

</details>

<details>
<summary>1.2 Cyborg Failover (`.145` / `qwen3.5:4b`) für `@light` &amp; `@rig` mit `0 %` SimRacer-GPU-Last</summary>

* **Priorisierung von `.145` vor `.172`:** Synchron angepasst in [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1), [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py), [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json) und StrikerPi `/opt/telemetry-relay/ollama_gpu_profiles.json` ([Mirror](../../../strikerpi-hub/telemetry-relay/ollama_gpu_profiles.json)).
* **Verifizierte Simulation &amp; Live-Ausführung:**
  * `ollama_router.py --agent light --simulate-5070-lock` (`2.160 ms`) &amp; `--agent rig --simulate-5070-lock` (`1.507 ms`) routen beide deterministisch auf `node: "cyborg"`, `url: "http://192.168.178.145:11434"`, `model: "qwen3.5:4b"`, `warm_hit: true`.
  * Live-Read-Only-Lauf von `agent_ollama_tool_runtime.py` (`--simulate-5070-lock`) sowie echter Voice-Dispatch (`voice_1796171912411`, `@rig` Tool `inspect_display_and_nvidia`) liefen komplett über `cyborg` (`qwen3.5:4b` warm mit `3.245.510.490 B` im VRAM), während SimRacer `http://127.0.0.1:11434/api/ps` leer (**`{"models":[]}`**) blieb.

</details>

<details>
<summary>1.3 Archibald (`192.168.178.98`): Parakeet-TDT-STT, Streaming-Voice, Targets &amp; echter Leitstand-Dispatch</summary>

* **STT-Wechsel auf Parakeet TDT (`voxtype`):**
  * Modell `parakeet-tdt-0.6b-v3-Q8_0.gguf` (`706 MB`) installiert; `~/.config/voxtype/config.toml` umgestellt (`engine = "parakeet"`, `model_type = "tdt"`, `threads = 6`).
  * Benchmark (`2` deutsche SimRacing-WAVs): `whisper small` `5,03–5,10 s` &rarr; **`parakeet` `1,20–1,22 s`** (`>4,2×` schneller); in `sarah_chat.transcribe_wav`: **`1,013 s`**.
* **Sprachpipeline &amp; Kontext-Fix in [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py), [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) &amp; [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py):**
  * **Tempfile- &amp; In-Process-TTS-Fix (`sarah_voice.py`):** `tempfile.mkstemp` statt `/tmp/sarah_radio.*`, Quote-Pausen entfernt, In-Process `edge_tts.Communicate` (`+18 %`), `flush_vr_bridge` + `channel`/`created_ts`/`flush_chat`.
  * **Streaming &amp; Kompakt-Kontext (`sarah_chat.py`):** `call_ollama_chat_streaming` (`stream=True`, `think=False`, `num_predict=180` in VR), `StreamingTtsSender` (satzweiser Parallelversand an `sarah_voice` / `:8092`), `format_turn_with_live_context` direkt im User-Turn, `MAX_VR_HISTORY_TURNS=4`, `MAX_VR_TTS_TOTAL_CHARS=380`, `vr_compact`-Priming-Kappung sowie STT-Homophon-Korrektur (`normalize_simracing_stt`: *„gib Leid“* &rarr; *„gib Light“*).
  * **Streckenprofil &amp; Kein-Halluzinations-Fallback:** `rss_formula_hybrid_x_2026__ks_red_bull_ring` in [`sarah_targets.json`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_targets.json) ergänzt; in `sarah_worker.py` stillen `Silverstone`-Fallback bei fehlendem Profil entfernt.
  * **Verbindliche `@light -> @rig` Übergabe &amp; Leitstand-Protokoll (`dispatch_to_pitwall_agent` + `log_voice_turn_to_leitstand`):**
    * Explizite Intent-Prüfung (`_has_explicit_dispatch_intent`) verhindert Fehl-Dispatches bei reinen Modell-/Statusfragen (`INTENT_FALSE=False`).
    * Bei explizitem Auftrag sendet `sarah_chat.py` an StrikerPi `POST /api/voice/dispatch` und protokolliert über `POST /api/leitstand/ingest` mit vollständigem QA-Vertrag (`worker_status="Executed"`, `stage_a_passed=True`, `stage_b_passed=True`, `reported_via="sarah->@light"`, `daemon=False` gegen `--once`-Threadabbruch).
* **Systemd-Services (`omarchy`):** `voxtype.service`, `sarah-agent.service`, `sarah-voice-daemon.service` und `sarah-pitwall-telemetry.service` neu gestartet &amp; alle `active`.

</details>

<details>
<summary>1.4 Gemini Live (`gemini-3.8-live`) &amp; Gemini TTS (`gemini-3.8-flash-lite-tts`) vorbereitet (Opt-in)</summary>

* **[`sarah_gemini_live.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_gemini_live.py) (neu):** Live-WebSocket-Anbindung über `google-genai 3.0.0` (`client.aio.live.connect` auf `gemini-3.8-live`) mit `Behavior.NON_BLOCKING`-Funktionsaufrufen (`get_live_telemetry`, `dispatch_light_optimization`), `:8092`-Audio-Ausgabe + Barge-In-Flush und Diagnosemodus `--check-ready`.
* **TTS- &amp; CLI-Integration:** `synthesize_gemini_tts` (`gemini-3.8-flash-lite-tts`, Voice `Kore`) in `sarah_voice.py` (`--engine gemini-tts`), `gemini-live`-Routing &amp; `/model gemini-live` in `sarah_chat.py` sowie `gemini-live|live` in [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh).
* **Bereitschaftsprüfung (`--check-ready`):** `ok: true`, `config_built: true`, `strikerpi_gemini_ready: true`, `vr_bridge_status: "online"`, `active_production_default: "ollama (Cyborg qwen3.5:4b)"`. Produktive Schaltweiche bleibt bewusst auf **`ollama` (`qwen3.5:4b`)**.

</details>

<details>
<summary>1.5 Gesamtverifikation (`01:38–01:39 CET`) &amp; Change-Freeze (§4 `AGENTS.md`)</summary>

| Prüfpunkt | Knoten | Ergebnis (`02.12.2026`) |
| :--- | :--- | :--- |
| **Syntax &amp; Parity** | `git-labor` / `simracer` / `omarchy` | `py_compile` (`0` Errors), `bash -n start_sarah_terminal.sh` (`0` Errors), alle Mirrors synchron |
| **Nicht-Dispatch-Antwort (`qwen3.5:4b`)** | Archibald &rarr; Cyborg `.145` | **`1,2 s`** LLM (`5,972 s` Wall), `INTENT_FALSE=False`, `leitstand.db` `rowid 427` (`VerifiedSuccess`) |
| **Live-E2E `vr_ptt` + Dispatch (`voice_1796171912411`)** | Archibald &rarr; StrikerPi &rarr; SimRacer `:8092` &rarr; Cyborg | `7,8 s` / **`TTFA 10,03 s`** (`11,483 s` Wall), VIVE Headset `[3]` (`winmm_waveout_vive`, `248.142 B`, `played_count: 1`), `leitstand.db` `rowid 428–430` alle **`VerifiedSuccess`** (`leitstand_confirmed=1`) |
| **GPU- &amp; Policy-Check** | SimRacer &amp; StrikerPi | `SIMRACER_OLLAMA_PS: {"models":[]}`, `active_backend: "ollama"`, `sarah_cyborg_gpu_allowed: true`, `gpu_background_allowed: false` |
| **Change-Freeze (§4 `AGENTS.md`)** | `git-labor` &amp; `assetto-corsa-content` | **0** §4-geschützte Konfigurationsdateien verändert |

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Verifikation ohne Eingriff wiederholen:** Starte `~/ac-pitwall/.venv/bin/python ~/ac-pitwall/sarah_chat.py --backend auto --input vr_ptt --once "Sarah, kurzer Systemcheck: Bitte gib an Light weiter, dass er mit Rig den aktuellen VR-Status nur lesend prueft."` und kontrolliere anschließend `:8092/health` (`played_count`) sowie `sqlite3 /opt/general-sim/data/leitstand.db`.
2. **Gemini Live Trockenprüfung:** Prüfe `~/ac-pitwall/.venv/bin/python ~/ac-pitwall/sarah_gemini_live.py --check-ready` und vergleiche den `active_production_default` gegen StrikerPi `/api/approvals/state`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Testlauf-Forensik &amp; Vorstände:** [BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md) · [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md) · [BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)
* **VR-Betrieb &amp; Indizes:** [02 • VR-Audio &amp; Boxenfunk-Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md) · [Rubrik 05 Agents](./README.md) · [Doku-Index](../README.md)
* **Betroffene Skripte:** [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_gemini_live.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_gemini_live.py) · [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_targets.json`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_targets.json) · [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh) · [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) · [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) · [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json) · [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`video.ini OPENVR / VSYNC=0` · `SteamVR 90 Hz` · `Invoke-AdbWithTimeout 3s` · `Cyborg .145 qwen3.5:4b` · `0% RTX 5070 Ti` · `Parakeet TDT 1,01 s` · `:8092 PlayWorkerThread + /flush` · `SarahVoiceDispatch VerifiedSuccess` · `sarah_gemini_live.py Ready` · `Change-Freeze gewahrt`

* **Merksatz 1:** Der Produktivpfad bleibt wie gewünscht auf lokalem **Ollama (`qwen3.5:4b` auf Cyborg `.145`)**, erreicht durch Parakeet-STT (`1,013 s`), kompaktes VR-Priming und Queue-Streaming auf `:8092` jedoch direkt nutzbare Boxenfunk-Antwortzeiten (`1,2 s` LLM).
* **Merksatz 2:** Jede per Sprache an `@light` / `@rig` übergebene Systemaufgabe läuft nun real über StrikerPi `/api/voice/dispatch` und erscheint mit `worker_status="Executed"`, `stage_a_passed=True`, `stage_b_passed=True` und `leitstand_confirmed=1` in `leitstand.db`.
* **Merksatz 3:** Die SimRacer-Grafikeinstellungen (`OPENVR`, `VSYNC=0`, `TRIPLE_BUFFER=0`, SteamVR `90 Hz`) beseitigen die Ursache der DXGI-Sync-Timeouts, während `sarah_gemini_live.py` (`--check-ready` `ok: true`) bereitsteht.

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
