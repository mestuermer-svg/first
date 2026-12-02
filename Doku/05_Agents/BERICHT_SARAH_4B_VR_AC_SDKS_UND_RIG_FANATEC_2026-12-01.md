> **Thema:** Fachbericht &amp; Bereitschaftsprotokoll — Sarah (`@sarah`) auf Ollama `qwen3.5:4b` vs. Gemini, VR-/AC-/CM-/CSP-SDK-Inventar für `@rig` &amp; `@light`, Fanatec-/FFB-Sperre (§4 Change-Freeze Diff-Vorschau) und Live-Freigabe der VR-Testumgebung
> **Autor:** Michael Stürmer
> **Datum:** 01.12.2026 *(Verifizierter Live-Stand auf SimRacer, VanstrikeCyborg, StrikerPi &amp; Archibald um 23:36 CET)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Tagesstand 01.12.:** [📋 Systemänderungen 01.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md) · **VR-Checkliste:** [🥽 VR-Audio &amp; Boxenfunk Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Bericht 01.12. (`@sarah` 4B vs. Gemini, VR/AC/CM-SDKs, `@rig` Fanatec-Sperre &amp; VR-Readiness)](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)** *(aktuell)*
- [Letztstand 01.12. (`@sarah` VAD-Freisprechen, Sprachmodus-Switch, Gemini-422-Fix &amp; VR-Audio-Audit)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)
- [Stand 30.11. (`T1`–`T7` PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2, 50/50 Dual-GPU &amp; `@dark` Academy)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
- [Change-Freeze Diff-Vorschau 30.11. (`AGENTS.md`, `*.agent.md`, `gemini-api.instructions.md`)](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Fundiert bewerten, wann **`@sarah`** als Renningenieurin lokal mit **Ollama `qwen3.5:4b`** (Cyborg RTX 5060) optimal arbeitet und wann **`gemini-3.8-flash`** oder **`qwen3.5:9b`** (nur im Idle) die bessere Wahl sind.
* Die bereitgestellten offiziellen **Assetto-Corsa-, Content-Manager- (`AcTools`), CSP-Lua- (`acc-lua-sdk`), SteamVR/OpenVR- und OpenXR-SDKs** unter `C:\ac-sandbox\shared\sdks\` inklusive der isolierten `uv`-`.venv` sicher für **`@rig`** und **`@light`** nutzen (bei striktem Ausschluss eines Fanatec SDK).
* Den Unterschied zwischen der bereits **live aktiven technischen Schreibsperre** (`wheel_write_release.json` + `rig_wheel_safety_guard.py`) und der noch freizugebenden **§4 Change-Freeze-Erweiterung** für `@rig` (CM-Only &amp; kein Fanatec SDK) exakt nachvollziehen.
* Den verifizierten **Live-Bereitschaftsstatus aller 5 Knoten** vor dem manuellen Start der eigenen VR-Testsession prüfen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Sarah (<code>@sarah</code>) als Renningenieurin: Ollama <code>qwen3.5:4b</code> vs. <code>9b</code> vs. Gemini <code>3.8 Flash</code></summary>

**Kernaussage:** **`@sarah` läuft funktionell sauber auf Ollama `qwen3.5:4b`**, ohne dass von vornherein ein Zwang zu Gemini besteht. Der produktive Worker ([`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py)) und das 2-Stufen-Priming ([`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py)) sind bereits gezielt auf die 4B-Kompaktklasse ausgelegt:

* **Konfigurierte Modellpriorität ([`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py#L51-L53) &amp; [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json)):**
  * **Cyborg RTX 5060 Laptop (8 GB VRAM):** `qwen3.5:4b` (`3,47 GB` Modellgröße, `4.775 MiB` VRAM bei `32K`, hier im Warm-Up mit `16K` Context = `~3,44 GB`), Fallback `gemma4:e4b`.
  * **SimRacer RTX 5070 Ti (16 GB VRAM, nur im Idle/Engineering):** `qwen3.5:9b` (`6,43 GB` Modellgröße), Fallback `gemma4:12b`. **Während `LIVE_RACE` (`acs.exe` / `vrserver.exe`) strikt gesperrt (`0 %` Last).**
  * **Cloud-Proxy auf StrikerPi:** `gemini-3.8-flash` (`POST http://192.168.178.86:8080/api/llm/gemini`).
* **Wie `sarah_worker.py` auf `4B` stabil bleibt:**
  1. **Kompakt-Priming (`compact_4b`):** Layer-1-Kernregeln (`<= 700` Zeichen) plus bedarfsgesteuerte Skill-Abschnitte (`<= 1.800` Zeichen) sichern, dass Standby-Pflicht (`car == ''`), Anti-Halluzinationsregeln und VR-Sicherheitsgrenzen nie abgeschnitten werden (`sarah_worker.py` setzt für `4B` `max_tools = 12`).
  2. **Deterministische Vorberechnung in Python:** Reifendruck-Targets (`sarah_targets.json`), Pitfile-Optimierung (`sarah_pitfile_optimizer.py`) und Live-Snapshot-Daten (`live_telemetry_snapshot.json`) werden vorab per Python-Code exakt aufbereitet; `qwen3.5:4b` arbeitet bei `temperature: 0.2`, `think: False`, `num_ctx: 8192` und `num_predict: 400` über fokussierte JSON-/Textdaten.

| Kriterium | Ollama `qwen3.5:4b` (Cyborg RTX 5060) | Ollama `qwen3.5:9b` (SimRacer RTX 5070 Ti) | Gemini (`gemini-3.8-flash` via StrikerPi) |
| :--- | :--- | :--- | :--- |
| **Verfügbarkeit im `LIVE_RACE`** | **Voll verfügbar (`0 %` Last auf SimRacer)** | **Gesperrt** (VR &amp; `acs.exe` haben 100 % Priorität) | **Voll verfügbar** (Cloud-Inferenz) |
| **Priming-Budget** | `compact_4b` (`700 + 1.800` Zeichen) | `medium_9b` (`1.000 + 3.000` Zeichen) | `full_cloud` (`1.400 + 6.600` Zeichen) |
| **Gemessene Latenz (01.12.)** | `5,00 s` (`GT-06_3` Funk) · `5,2 s` (`sarah_chat.py`) | `16,4 s` (`sarah_chat.py`) | **`2,7 s`** (`sarah_chat.py` nach `422`-Fix) · `31–101 s` bei tiefen Thinking-Tasks |
| **Stärken** | Schneller, offline-fähiger Boxenfunk (1–2 Sätze), Reifendruck-/Temp-Deltas, lokale Datensouveränität, 0 € | Solide Post-Session- und Replay-Auswertung im Idle | Tiefes Multi-Stint-Reasoning, komplexe Setup-Wechselwirkungen, lange Telemetrie-Tabellen, Architektur-Planung |
| **Bekannte Grenzen** | Neigt bei offenen Architektur-/Statusfragen oder Englisch/Deutsch-Nuancen zu Fehlern (`GT-07a_sarah`-Halluzinationen; Übersetzungsfehler „flying laps“ &rarr; „drei Flüge“) | Im VR-Fahrbetrieb nicht nutzbar | Internet- und API-Key-Abhängigkeit, Cloud-Latenz bei komplexen Thinking-Läufen |

**Praxis-Empfehlung:** Pitwall-Schaltweiche auf **`auto`** (bzw. Standard **`ollama`** im Rennen) belassen: Im **Cockpit / `LIVE_RACE`** fährt `@sarah` kostenlos und latenzarm auf **`qwen3.5:4b` (Cyborg)**; für **tiefe Nachanalysen, komplexe Setup-Kompromisse oder lange Architektur-Gespräche** gezielt per `/model gemini` (`chat gemini`) oder Pitwall-Switch auf **`gemini-3.8-flash`** umschalten.

</details>

<details>
<summary>1.2 SDK-Inventar &amp; Ablage für <code>@rig</code> und <code>@light</code> (VR, AC, Content Manager &amp; CSP)</summary>

Alle offiziellen SDKs für **Assetto Corsa**, **Content Manager**, **Custom Shaders Patch (CSP)**, **SteamVR/OpenVR** und **Khronos OpenXR (inkl. HTC VIVE Focus Vision)** wurden auf dem SimRacer inventarisiert, unter **`C:\ac-sandbox\shared\sdks\`** organisiert und im Katalog **`SDK_CATALOG.json`** sowie **`README.md`** dokumentiert:

#### A) Neu bereitgestellte SDK-Repositories &amp; isolierte `uv`-Python-Umgebung (`C:\ac-sandbox\shared\sdks\`)
| Komponente | Pfad auf SimRacer | Verifizierter Stand | Relevanz für `@rig` &amp; `@light` |
| :--- | :--- | :--- | :--- |
| **CSP Lua SDK (`acc-lua-sdk`)** | `C:\ac-sandbox\shared\sdks\csp_acc_lua_sdk` | Commit `7cf60f5` (`2026-08-17`) | Offizielle CSP-Lua-Typings &amp; Bibliotheken (`ac.*`, `ui.*`, `physics.*`) für ImGui-Apps, Car-Displays &amp; Extensions (`@light` / `@rig`). |
| **CM &amp; AcTools (`gro-ove/actools`)** | `C:\ac-sandbox\shared\sdks\cm_actools` | Commit `e5e5c94` (`2026-06-17`) | .NET-Quellcode &amp; Parser-Bibliotheken hinter Content Manager (KN5-, INI-, Car-/Track- &amp; Preset-Strukturen). |
| **Valve OpenVR SDK** | `C:\ac-sandbox\shared\sdks\openvr_sdk` | Commit `0924064` (`2026-03-27`) | C++-Header/Referenz für `IVROverlay` (In-VR-HUD über AC) &amp; `IVRCompositor` (Echtzeit-Frametimes für `@rig`). |
| **Khronos OpenXR SDK** | `C:\ac-sandbox\shared\sdks\openxr_sdk` | Commit `24a1f2b` (`2026-10-16`) | Standard-Header, Loader-Specs &amp; Extension-Definitionen (Basis für VIVE Focus Vision Eye-/Hand-/Passthrough-APIs). |
| **Isolierte `uv`-`.venv`** | `C:\ac-sandbox\shared\sdks\.venv\Scripts\python.exe` | Python `3.11.9`, `openvr==2.12.1401`, `pyopenxr==1.1.6301`, `glfw==2.11.0`, `numpy==2.4.6`, `pyopengl==3.1.10` | Direkt importierbare Python-Bindings (`import openvr, xr` verifiziert). *Hinweis:* `pyopenxr` ist bewusst auf `1.1.6301` gepinnt, da neuere PyPI-Wheels (`1.1.6501` / `1.1.6302`) `XrApiLayer_python.dll` gegen Debug-CRTs (`MSVCP140D.dll`) linkten. |

#### B) Bereits nativ installierte System-SDKs &amp; Runtime-Schnittstellen auf dem SimRacer
* **Assetto Corsa Offizielles SDK:** `C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\sdk` (vorhanden: `dev\acRemoteServerUDP_Example`, `audio\ac_fmod_sdk_1_9`, `dev\car_pipeline_2.0rev`, `dev\ksSusEditor`, `dev\ksGearRatioEditor`, `dev\ksPreviewBuilder`, `dev\ksFontGenerator`, `editor\`) sowie **Windows Shared Memory** (`acpmf_physics`, `acpmf_graphics`, `acpmf_static`).
* **Content Manager &amp; AC-Konfigurationen:** `C:\Users\Mike\AppData\Local\AcTools Content Manager` und `C:\Users\Mike\Documents\Assetto Corsa\cfg`.
* **SteamVR / VIVE Focus Vision Runtime:** `C:\Program Files (x86)\Steam\steamapps\common\SteamVR\bin\win64\openvr_api.dll` &amp; `openxr_loader.dll` sowie `C:\Program Files\VIVE Hub`.
* **HTC VIVE Focus Vision SDK-Einordnung:**
  * **OpenVR (`pyopenvr` / C++):** Optimal für **Assetto Corsa Overlays (`IVROverlay`)** und präzise **Compositor-Frametime-Diagnose (`IVRCompositor`)** in `@rig`, da AC nativ auf OpenVR rendert.
  * **VIVE OpenXR SDK (`pyopenxr` / Khronos OpenXR + HTC-Extensions):** Ersetzt das veraltete **SRanipal SDK** für Hardware-Features wie **Eye-Tracking (`XR_EXT_eye_gaze_interaction`)**, **Hand-Tracking**, **Stereo-Farb-Passthrough (`XR_HTC_passthrough_configuration`)** und Auto-IPD.
  * **VIVE Wave SDK:** Nur für Android-Standalone auf dem Headset relevant (nicht für DisplayPort-PCVR nötig).
* **Explizit ausgeschlossen (`excluded_sdks`):** **Kein Fanatec SDK** — Fanatec-/FanaLab-/Wheelbase-Firmware-Zugriffe bleiben dauerhaft untersagt (siehe Abschnitt `1.3`).

</details>

<details>
<summary>1.3 Agent <code>@rig</code> Fanatec-/FFB-Sperre (CM-Only, kein Fanatec SDK &amp; §4 Change-Freeze Diff-Vorschau)</summary>

#### Live-Status der technischen Sperre (bereits aktiv auf dem SimRacer)
* [`wheel_write_release.json`](file://192.168.178.68/ac-sandbox/shared/agents/rig/wheel_write_release.json) steht aktuell auf **`manual_write_enabled: false`** (`last_reason: "EMERGENCY_REVOKE_PITWALL"`).
* [`rig_wheel_safety_guard.py`](file://192.168.178.68/ac-sandbox/shared/scripts/rig_wheel_safety_guard.py) erlaubt Schreibzugriffe ausschließlich für **`@rig`** und ausschließlich in Content-Manager-/AC-Dateien (`controls.ini`, `ff_post_process.ini`, `extension\ffb_tweaks.ini`) – und auch dort **nur**, wenn gleichzeitig (1) die manuelle Pitwall-Freigabe aktiv ist, (2) keine aktive Session läuft bzw. Stillstand bei `0 km/h` in der Boxengasse herrscht, (3) alle biomechanischen Anti-Kickback-Grenzen (`FF_GAIN <= 1.0`, `WHEEL_MAX_NM <= 8.0`, effektives Limit `6,5 Nm`, Max-Schritt `+20 %`) erfüllt sind und (4) ein gültiges Einmal-Fahrer-Token (`WFB-...`) bestätigt wurde.
* [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py#L1086-L1190) erzwingt diese Prüfung deterministisch vor jedem LLM-Aufruf (`0 %` GPU).

#### Noch ausstehende §4 Change-Freeze Diff-Vorschau (wartet auf ausdrückliche Nutzerfreigabe)
Um dieselbe Regel **verbindlich in allen §4-geschützten Agenten-, Priming-, Charakter-, Toolbox- und Policy-Dateien** festzuschreiben (inkl. ausdrücklichem Verbot eines **Fanatec SDK** sowie jeder Änderung ohne Freigabe im Content Manager), liegen folgende Änderungen zur Prüfung und Freigabe bereit:

##### Diff 1: [`git-labor/.github/agents/rig.agent.md`](../../.github/agents/rig.agent.md#L29-L32) &amp; [`assetto-corsa-content/.github/agents/rig.agent.md`](../../../assetto-corsa-content/.github/agents/rig.agent.md#L47-L50)
```diff
 ## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
 - **Change-Freeze:** Keine eigenständige Änderung von Agenten-, Regel-, Policy- oder Workspace-Dateien ohne ausdrückliche Nutzer-Freigabe.
 - **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `vr_rig_specialist` (`SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`, `LIVE_RACE` = `0 %` Ollama-Last auf RTX 5070 Ti; Desktop-Replay `[REPLAY] ACTIVE=1` behält Ollama geladen).
+- **Fanatec- & Force-Feedback-Sperre (CM-Only / Kein SDK):** `@rig` erhält **kein Fanatec SDK** und darf niemals direkt auf Fanatec-Treiber, FanaLab oder Wheelbase-Firmware zugreifen. Anpassungen an Fanatec-/Force-Feedback-Settings sind **ausschließlich** über Content-Manager-/AC-Einstellungen (`controls.ini`, `ff_post_process.ini`, `extension\ffb_tweaks.ini`) und **nur mit ausdrücklicher Freigabe** (`wheel_write_release.json` + Anti-Kickback + Fahrer-Token außerhalb aktiver Sessions) erlaubt.
```

##### Diff 2: [`priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.md#L37-L43) &amp; [`priming_profile.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.json#L41-L47) (`host/rig`)
```diff
 ## Sicherheits-Invarianten (Hardware, VR & :ro-Isolation)
 - HARTE VR- & LIVE_RACE-INVARIANTE: NIEMALS SINGLE_PASS_STEREO_REAL=1 oder USE_VRS=1 (zwingend SINGLE_PASS_STEREO_REAL=0, USE_VRS=0); bei acs.exe/vrserver.exe 0% Ollama-GPU & Sandbox pausiert.
+- HARTE FANATEC- & FFB-SPERRE (CM-ONLY, KEIN SDK): @rig erhaelt KEIN Fanatec SDK und greift NIEMALS direkt auf Fanatec-Treiber, FanaLab oder Wheelbase-Hardware zu (auch kein SDK-Ausbauvorschlag). Fanatec-/Force-Feedback-Settings duerfen AUSSCHLIESSLICH ueber Content-Manager-/AC-Einstellungen (controls.ini, ff_post_process.ini, extension\ffb_tweaks.ini) und NUR mit expliziter Freigabe (manuelle Pitwall-Freigabe wheel_write_release.json + Anti-Kickback + Fahrer-Token ausserhalb aktiver Sessions) geaendert werden.
```
*(In `priming_profile.json` analog in `safety_invariants` ergänzt; Versionssprung auf `2026.12.01-v3`.)*

##### Diff 3: [`vr_rig_specialist.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/vr_rig_specialist.json#L4) &amp; SimRacer `C:\ac-sandbox\shared\memories\host\rig\toolbox.json`
```diff
--- a/vr_rig_specialist.json
+++ b/vr_rig_specialist.json
-  "role_description": "Betreibt und optimiert SimRacer-Hostkonfigurationen, Display-/NVIDIA-Diagnose, HTC VIVE Focus Vision VR-Tweaks und Lenkrad-/FFB-Sicherheit außerhalb von LIVE_RACE.",
+  "role_description": "Betreibt und optimiert SimRacer-Hostkonfigurationen, Display-/NVIDIA-Diagnose, HTC VIVE Focus Vision VR-Tweaks sowie Content-Manager-gebundene Fanatec-/FFB-Sicherheit (kein Fanatec SDK, FFB-Änderungen nur mit expliziter Freigabe).",
```
In `host/rig/toolbox.json` (`operating_instructions` / `boundaries`):
```diff
+    "KEIN FANATEC SDK: @rig erhaelt kein Fanatec SDK und keinen direkten Zugriff auf Fanatec-Treiber/FanaLab/Wheelbase-Firmware; Fanatec-/FFB-Anpassungen sind ausschliesslich ueber Content-Manager-/AC-Dateien (controls.ini, ff_post_process.ini, extension\\ffb_tweaks.ini) und nur mit expliziter Freigabe erlaubt."
```

##### Diff 4: [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py#L220-L233) &amp; StrikerPi HMAC-Manifest v2
* Neuer Guard **`fanatec_sdk_write_guard`** (blockiert SDK-/FanaLab-/Wheelbase-Treiber-Aufrufe sowie direkte ungeprüfte Schreibzugriffe auf `controls.ini`, `ff_post_process.ini`, `ffb_tweaks.ini` und `fanatec.ini` außerhalb von `rig_wheel_safety_guard.py`) plus Unit-Test in `run_self_verification()`.
* Nach Freigabe zwingender Abschlusslauf auf StrikerPi: `leitstand_db.py char-manifest` zur **HMAC-SHA256-Neusignierung** von [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) sowie bitgleicher Rollout auf SimRacer (mit Erhalt der NTFS-`(RX)`-ACLs).

</details>

<details>
<summary>1.4 VR-Session-Bereitschaftsprotokoll, VIVE Audio-Split &amp; Dauer-Freisprechen (01.12.2026)</summary>

Alle Knoten, Agenten, Audio-Kanäle und SDKs wurden für den eigenständigen Start der VR-Testsession konfiguriert und live verifiziert. **Content Manager, Assetto Corsa (`acs.exe`) und SteamVR (`vrserver.exe`) bleiben wie gewünscht ungestartet.**

#### A) Getrennter Audio-Split &amp; dauerhafte Freisprechleitung (ohne Push-to-Talk)
* **Ton-Trennung (Spielsound auf Boxen / Sarah im VIVE Headset):** [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) (`:8092`) adressiert über Win32 `winmm.dll` (`waveOutOpen`, Backend `winmm_waveout_vive`) gezielt **`target_device_id: 3` (`Lautsprecher (VIVE Virtual Audi`)**, ohne das Windows-Standard-Ausgabegerät umzuschalten. [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) wandelt TTS-MP3s per `ffmpeg` in `16 kHz` Mono PCM-WAV (`timeout=60.0`), und [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) sendet Fahrfunk (`RaceEngineerCoach`) exklusiv ans Headset (`--vr-bridge on --no-local`, Fallback lokal nur falls `:8092` offline).
* **Dauerhaft aktives VIVE-Mikrofon (ohne PTT) &amp; Pitwall-Umschalter:** In `simracer_vr_radio_bridge.py` überwacht `ViveMicVadThread` (Device `[0] Microphone (VIVE Virtual Audio`, `16 kHz` Mono, `8×40 ms` Ringpuffer, Energie-VAD + `0,7 s` Half-Duplex Echo-Guard) im Modus `vr_ptt` dauerhaft das Headset-Mikrofon und leitet Sprache per SSH an [`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py) (`voxtype small` DE &rarr; `~/ac-pitwall/vr_inbox/vr_ptt_*.json`). Auf Archibald verarbeitet der neue Hintergrunddienst **`sarah-voice-daemon.service`** (`sarah_chat.py --headless --backend auto`) je nach Pitwall-Schaltleiste `#sarahVoiceSwitchBar` in [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) nahtlos:
  * **`🥽 VIVE Headset (Aktiv)` (`vr_ptt`, aktuell aktiv):** VIVE-Mikrofon-VAD am SimRacer aktiv + Sprachausgabe exklusiv ins VIVE Headset (`local_audio=False`).
  * **`💻 Pitwall Laptop (VAD)` (`pitwall_vad`):** VIVE-Mic-Capture am SimRacer automatisch gestoppt + Archibald-Raummikrofon (`parecord`) &amp; Laptop-Lautsprecher aktiv.
  * **`⌨️ Text / F9` (`text`):** Beide Mikrofone aus.

#### B) Live-Statusmatrix aller Komponenten
| Komponente / Knoten | Geprüfter Live-Status | Verifizierte Messwerte &amp; Details |
| :--- | :--- | :--- |
| **SimRacer RTX 5070 Ti** (`192.168.178.68`) | **100 % frei für VR** | Treiber **`621.47`**, **`Disp.A: Enabled`** (`HISENSE`), `qwen3.5:9b` ausgeladen (`SIMRACER_PS: []`), **`1.577 MiB` belegt / `14.419 MiB` frei** (von `16.303 MiB`), `com.docker.service` `Stopped` |
| **Cyborg `qwen3.5:4b`** (`127.0.0.1`) | **Warm im VRAM** | `context_length: 16384`, `3,20 GiB` (`3.438.448.474` B) — versorgt `@sarah` im `LIVE_RACE` bei `0 %` SimRacer-Last |
| **SimRacer Agenten &amp; Dienste** | **Aktiv** | `AgentTerminal_Light`, `AgentTerminal_Rig`, `Ollama-Server-SimRacer`, `SimRacer-Focus-Watchdog`, `SimRacer-Lobby-Stream`, `SimRacer-Telemetry-Sender`, `SimRacer-VR-Radio-Bridge` alle `Running` |
| **VR Radio Bridge (`:8092`)** | **Online (`Audio-Split`)** | `target_device_id: 3` (`winmm_waveout_vive`), `vive_mic_vad.voice_mode: "vr_ptt"`, `capturing: true` (`mic_device_id: 0`); `8 MiB` Payload-Limit |
| **Fanatec / FFB-Schreibsperre** | **Verriegelt** | `wheel_write_release.json`: `manual_write_enabled: false` (`EMERGENCY_REVOKE_PITWALL`) |
| **StrikerPi Pitwall (`192.168.178.86`)** | **Entpausiert &amp; 5070-Lock** | `agents_paused: false`, `gpu_background_allowed: false`, `sarah_cyborg_gpu_allowed: true`, `mode: "DELEGATED"`, `llm_backend: "ollama"`; `telemetry-relay`, `mosquitto`, `rick-agent` `active`; `3/3` Unit-Tests `OK` |
| **Archibald Pitwall (`192.168.178.98`)** | **Aktiv** | `sarah-agent.service`, `sarah-voice-daemon.service` &amp; `sarah-pitwall-telemetry.service` `active`; aktueller Sprachmodus `vr_ptt` (`🥽 VIVE Headset (Aktiv)`) |
| **SDK-Ablage (`@rig` &amp; `@light`)** | **Bereit** | `C:\ac-sandbox\shared\sdks\` (`SDK_CATALOG.json`, `README.md`, 4 Repos + `.venv` mit `openvr==2.12.1401` &amp; `pyopenxr==1.1.6301`) |

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — `vr_ptt` &amp; VR-Audio im Cockpit gegenprüfen:**
   Schalte vor dem Aufsetzen in der Pitwall (`http://192.168.178.86:8080/`) auf **`🏎️ VR Lenkrad-PTT`** und prüfe gemäß [VR-Audio-Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md), ob SteamVR das Windows-Standardgerät auf `Lautsprecher (VIVE Virtual Audio Device)` umschaltet und Sarahs Funk über `:8092` im Headset ankommt.
2. **Aufgabe 2 — `LIVE_RACE`-GPU-Schutz unter `acs.exe`/`vrserver.exe` verifizieren:**
   Kontrolliere während der VR-Runde über StrikerPi (`/api/ollama/gpus`) oder per SSH (`nvidia-smi` / `curl http://192.168.178.68:11434/api/ps`), dass `SimRacer-Focus-Watchdog` `qwen3.5:9b` sauber entlädt und `@sarah` exklusiv auf Cyborg `qwen3.5:4b` läuft.
3. **Aufgabe 3 — SDK-Umgebung für `@rig` &amp; `@light` testen:**
   Starte auf dem SimRacer nach dem Testlauf `C:\ac-sandbox\shared\sdks\.venv\Scripts\python.exe -c "import openvr, xr; print(openvr.__version__, xr.__version__)"` und prüfe, ob `SDK_CATALOG.json` alle erwarteten Pfade meldet.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **SDK-Ablage auf SimRacer:** [`C:\ac-sandbox\shared\sdks\SDK_CATALOG.json`](file://192.168.178.68/ac-sandbox/shared/sdks/SDK_CATALOG.json) · [`C:\ac-sandbox\shared\sdks\README.md`](file://192.168.178.68/ac-sandbox/shared/sdks/README.md)
* **VR-Checkliste &amp; Tageschronik (01.12.2026):** [02 • VR-Audio, Mikrofon-Checkliste &amp; `@sarah` Boxenfunk (`:8092`)](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md) · [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)
* **Betroffene §4 Change-Freeze-Dateien (Diff-Vorschau in `1.3`):** [`git-labor/.github/agents/rig.agent.md`](../../.github/agents/rig.agent.md) · [`assetto-corsa-content/.github/agents/rig.agent.md`](../../../assetto-corsa-content/.github/agents/rig.agent.md) · [`priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.md) · [`priming_profile.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.json) · [`vr_rig_specialist.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/vr_rig_specialist.json) · [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) · [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json)
* **Technische FFB-Sperre &amp; Sarah-Audio-Split:** [`rig_wheel_safety_guard.py`](file://192.168.178.68/ac-sandbox/shared/scripts/rig_wheel_safety_guard.py) · [`wheel_write_release.json`](file://192.168.178.68/ac-sandbox/shared/agents/rig/wheel_write_release.json) · [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) · [`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py) · [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py)
* **Externe SDK-Quellen:** [ac-custom-shaders-patch/acc-lua-sdk](https://github.com/ac-custom-shaders-patch/acc-lua-sdk) · [gro-ove/actools](https://github.com/gro-ove/actools) · [ValveSoftware/openvr](https://github.com/ValveSoftware/openvr) · [KhronosGroup/OpenXR-SDK](https://github.com/KhronosGroup/OpenXR-SDK)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Sarah auf qwen3.5:4b funktionsfähig` · `Gemini 3.8 Flash optional (auto)` · `C:\ac-sandbox\shared\sdks` · `acc-lua-sdk (7cf60f5)` · `cm_actools (e5e5c94)` · `OpenVR (0924064) + pyopenvr 2.12.1401` · `OpenXR (24a1f2b) + pyopenxr 1.1.6301` · `AC SDK + Shared Memory` · `Kein Fanatec SDK` · `CM-Only + Freigabe-Gate` · `§4 Change-Freeze Diff-Vorschau` · `VR-Readiness Grün (23:36 CET)`

* **Merksatz 1:** **`@sarah`** läuft im Live-Cockpit zuverlässig auf **`qwen3.5:4b`** (Cyborg RTX 5060, `0 %` Last auf SimRacer) und nutzt **`gemini-3.8-flash`** gezielt als Cloud-Eskalation für tiefe Analysen und komplexe Architektur-/Setup-Planung.
* **Merksatz 2:** Unter **`C:\ac-sandbox\shared\sdks\`** stehen für **`@rig`** und **`@light`** alle relevanten offiziellen **CSP-, CM/AcTools-, OpenVR- und OpenXR-SDKs** inklusive isolierter `uv`-`.venv` (`openvr 2.12.1401` &amp; `pyopenxr 1.1.6301`) bereit — während ein **Fanatec SDK** explizit ausgeschlossen bleibt.
* **Merksatz 3:** Die technische **FFB-Sperre (`wheel_write_release.json = false`)** schützt das Lenkrad bereits im Live-Betrieb; die verbindliche Verankerung der **CM-Only- &amp; Kein-SDK-Regel** in den geschützten `@rig`-Config-Dateien liegt als prüfbare **§4-Diff-Vorschau** vor und wartet auf Freigabe.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md">Letztstand 01.12.</a></div>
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
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Stand 30.11. (Priming, HMAC v2 &amp; Academy)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md">Letztstand 01.12. (VAD, Switch &amp; VR-Audio)</a></li>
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
