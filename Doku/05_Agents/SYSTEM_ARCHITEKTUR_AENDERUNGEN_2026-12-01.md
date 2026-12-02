> **Thema:** System- & Architektur-Änderungen vom 01.12.2026 — Audit der VR-Audio-/Mikrofon-Schnittstelle (`@sarah` ↔ VIVE Focus Vision), direktes Zwei-Wege-Gespräch auf Archibald (`sarah_chat.py` + `Gemini-422`-Fix + deutsches `voxtype small`), **kontinuierlicher VAD-Freisprechmodus (`pitwall_vad`)**, **bidirektionaler Sprachmodus-Switch (`Pitwall :8080` ↔ `UDP :9996` ↔ `Archibald`)** & **Qwen-vs.-Gemini-Bewertung für `@sarah`**
> **Autor:** Michael Stürmer
> **Datum:** 01.12.2026 *(Verifizierter Live-Stand auf StrikerPi, SimRacer & Archibald)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Nachfolgestand 02.12.:** [📋 Systemänderungen 02.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [📊 Testlauf-Bericht 02.12.](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md) · **VR-Checkliste:** [🥽 VR-Audio &amp; Boxenfunk Checkliste](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- [Letztstand 02.12. (`90 Hz` VR-Fix, Cyborg `.145`, Parakeet STT, `:8092` Queue/Flush &amp; Gemini Live Ready)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)
- [Testlauf-Bericht 02.12. (VR-Testlauf `00:45–01:05`, Grafik-Fix, Voice-Tuning &amp; End-to-End `voice_1796171912411`)](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)
- 👉 **[Tagesstand 01.12. (`@sarah` VAD-Freisprechen, Sprachmodus-Switch, VIVE-Audio-Split &amp; VR-Readiness)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-01.md)** *(Basis für 02.12.)*
- **[Fachbericht 01.12. (`@sarah` 4B vs. Gemini, VR/AC/CM-SDKs, `@rig` Fanatec-Sperre &amp; Live-Readiness)](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)**
- [Stand 30.11. (`T1`–`T7` PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2, 50/50 Dual-GPU &amp; `@dark` Academy)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)
- [5-Knoten-Verbund, Topologie &amp; Archibald-Audio-Architektur](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
- [Stand 29.11. (`@dark`-Priming, Doku-API `/api/docs/*` &amp; Sandbox-Stufen)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Den technischen Ist-Stand der VR-Audio-Schnittstelle zwischen **`@sarah` (Archibald)** und der **HTC VIVE Focus Vision (SimRacer)** sauber trennen: fertiger TTS-Ausgangspfad (`:8092/speak`) vs. noch fehlender Watchdog-Autostart und fehlender Mikrofon-Rückkanal (`Microphone (VIVE Virtual Audio Device)`).
* Verstehen, warum im lokalen Vor-Ort-Betrieb an der Pitwall auf **Archibald** ein direkter Zwei-Wege-Dialog (`sarah_chat.py`) mit **kontinuierlicher Sprachaktivitätserkennung (`parecord` + Energie-VAD + `voxtype small` DE + Half-Duplex Echo-Guard)** ohne Push-to-Talk funktioniert.
* Nachvollziehen, wie der **bidirektionale Sprachmodus-Switch (`pitwall_vad` / `vr_ptt` / `text`)** zwischen **StrikerPi Pitwall UI (`:8080`)**, **UDP `:9996` (`sarah_telemetry_listener.py`)** und **`sarah_chat.py`** ohne Änderung an der §4-gesperrten `pitwall_control_policy.json` arbeitet.
* Anhand gemessener Grenztest- und Chat-Daten begründen können, wann für **`@sarah`** **Qwen (`qwen3.5:4b` / `9b`)** und wann **Gemini (`gemini-3.8-flash`)** die stärkere Wahl ist.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Audit der VR-Audio- &amp; Mikrofon-Schnittstelle (<code>@sarah</code> ↔ HTC VIVE Focus Vision)</summary>

Eine vollständige Prüfung über alle beteiligten Knoten (**SimRacer `192.168.178.68`**, **Archibald `192.168.178.98`**, **StrikerPi `192.168.178.86`**) ergab folgende klare Trennung zwischen Audio-Ausgang und Mikrofon-Rückkanal:

| Kanal | Richtung | Code-Stand | Live-Status (`01.12.`) | Konkrete Befunde &amp; offene Punkte |
| :--- | :--- | :--- | :--- | :--- |
| **Audio (Ausgang)** | `@sarah` (Archibald) &rarr; VIVE Headset (SimRacer) | Weitgehend fertig | **Offline** | Pipeline [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) (`RaceEngineerCoach`) &rarr; [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) (`edge-tts 7.3.1`, `de-DE-SeraphinaMultilingualNeural`) &rarr; `http://192.168.178.68:8092/speak` ([`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py)). Firewall-Regel `SimRacer VR Radio Bridge 8092 (LAN)` ist aktiv (`Enabled=True`, `192.168.178.98` in `ALLOWED_CLIENTS`). |
| **Mikrofon (Eingang)** | VIVE Headset (SimRacer) &rarr; `@sarah` (Archibald) | **Nicht implementiert** | **Fehlt komplett** | `GET :8092/health` meldet `vive_mic_detected` nur als Boolean. Am SimRacer fehlen Python-Audio-/STT-Pakete (`sounddevice`, `pyaudio`, `whisper`, `faster_whisper`, `vosk`, `webrtcvad` nicht installiert), Lenkrad-PTT-Listener und `PitwallVR`-Lua-App; auf Archibald lauschen nur `SSH :22` und `UDP :9996`. |
| **Windows-Endpunkte** | SimRacer Audio-Treiber | Vorhanden | **OK** | Sowohl `Lautsprecher (VIVE Virtual Audio Device)` als auch `Microphone (VIVE Virtual Audio Device)` stehen in `Get-PnpDevice -Class AudioEndpoint` auf `Status=OK`. |

#### 4 konkret identifizierte Lücken am Ausgangspfad (`:8092`)
1. **Fehlender Watchdog-Autostart in [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1):** Der Task `SimRacer-VR-Radio-Bridge` besitzt keinen `LogonTrigger` (zuletzt gelaufen `25.11.2026`), und der dokumentierte Watchdog-Start-/Stopp-Block für `acs`/`acs_x86` ist im aktuellen `rig-hub.ps1` nicht enthalten. Daher meldet `sarah_agent_status.json` aktuell `vr_radio_bridge.status: "offline"`.
2. **SteamVR-Audioprofil für VIVE Focus Vision (`steamvr.vrsettings`):** `playbackDeviceOverride_htc_rr_VIVE Focus Vision` ist derzeit leer; da `simracer_vr_radio_bridge.py` über `winmm_mci` immer auf dem aktuellen Windows-Standardgerät ausgibt, muss beim nächsten VR-Testlauf geprüft werden, ob SteamVR/VIVE Hub sauber auf das VIVE-Audiogerät umschaltet.
3. **Repo-Drift bei `simracer_vr_radio_bridge.py`:** Die lokale Repo-Datei (`9.629 B`) ist älter als die produktive SimRacer-Datei (`9.821 B`, die bereits `CREATE_NO_WINDOW` in `_probe_audio_devices()` enthält).
4. **Fehlerhafter Caller &amp; Mount-Lücke:** Auf dem SimRacer sendet `C:\ac-sandbox\shared\scripts\rig_wheel_safety_guard.py` Text ohne `audio_b64` an `:8092/speak` (`HTTP 400`); zudem ist `/mnt/ac-sandbox` auf Archibald derzeit nicht gemountet (`shared_mounted: false`), sodass Web-UI-Tasks aus `/api/voice/dispatch` im Browser-Mikrofon (ohnehin durch HTTP-LAN ohne HTTPS blockiert) Sarah dort aktuell nicht über SMB erreichen.

&rarr; *Die vollständige 4-Phasen-Prüfliste für den nächsten Test im VR-Rig liegt in [VR-Audio, Mikrofon-Checkliste &amp; `@sarah` Boxenfunk (`:8092`)](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md).*

</details>

<details>
<summary>1.2 Direkter Zwei-Wege-Kontakt auf Archibald: <code>sarah_chat.py</code>, Gemini-422-Fix &amp; deutsches <code>voxtype</code></summary>

Um direkt am Pitwall-Notebook **Archibald (`192.168.178.98`)** gemeinsam mit `@sarah` Konzepte (wie den späteren VR-Lenkrad-PTT-Rückkanal) durchsprechen zu können, wurden drei Bausteine umgesetzt und auf **SimRacer** sowie **Archibald** synchronisiert:

1. **Gemini-422-Bugfix in [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py#L713-L722):**
   - *Ursache:* `sarah_worker.py` schickte den JSON-Key `"prompt"` an StrikerPi `POST /api/llm/gemini`, während `GeminiProxyRequest` in [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) zwingend `"input"` erwartet (`HTTP 422 Unprocessable Content`).
   - *Fix:* Payload auf `"input"`, `"temperature": 0.2` und `"max_output_tokens": 2048` umgestellt.
2. **Interaktive Multi-Turn-Konsole [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) &amp; [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh):**
   - Python stdlib-only (kompatibel mit Python `3.14.8` auf Archibald), rollierende Gesprächshistorie über die letzten `12` Turns (`24` Nachrichten) sowie laufendes Markdown-Transkript unter `~/ac-pitwall/logs/sarah_chat_YYYYMMDD_HHMMSS.md`.
   - **Stale-Snapshot-Schutz:** `build_chat_system_prompt()` prüft Alter (`time.time() - pkt_t < 15.0`) und `status > 0` in `live_telemetry_snapshot.json`, sodass veraltete Replay-Snapshots (z. B. vom `30.11.`) sauber als `PITBOX / STANDBY` markiert und nicht fälschlich als aktive Fahrt interpretiert werden.
   - **Live-Befehle im Chat:** `/model qwen|gemini|auto`, `/mode pitwall|vr-ptt|text`, `/voice on|off`, `/recal`, `/status`, `/clear`, `/help`, `exit` (`chat`-Integration in `start_sarah_terminal.sh` mit Kurzformen wie `chat`, `chat gemini`, `chat vad`, `chat ptt`, `chat text`).
   - **TTS-Aufbereitung:** Entfernt Markdown-Syntax (`**`, `` ` ``, `#`, Links, Codeblöcke), teilt lange Antworten satzweise (`<= 450` Zeichen je Chunk, max. `1.400` Zeichen) und spricht über [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) (`de-DE-SeraphinaMultilingualNeural`).
3. **Deutsches Whisper-Modell für `voxtype` auf Archibald:**
   - Vorher stand `~/.config/voxtype/config.toml` (Backup: `.bak_20261201`) auf `model = "base.en"`, `language = "de"` und `translate = true` (übersetzte Deutsch ins Englische).
   - Per `voxtype setup --download --model small --activate` wurde `ggml-small.bin` (`487.601.967` Bytes / `465 MB`) installiert und unter `[whisper]` **`model = "small"`**, **`language = "de"`**, **`translate = false`** aktiviert (`voxtype.service: active`, `status: idle`).

</details>

<details>
<summary>1.3 Kontinuierlicher Freisprech-Modus (VAD) &amp; bidirektionaler Sprachmodus-Switch</summary>

Damit auf **Archibald** frei und ohne Drücken einer Push-to-Talk-Taste gesprochen werden kann — und gleichzeitig sauber zwischen Pitwall-Direktgespräch und VR-Betrieb am Rig gewechselt werden kann — verbindet eine gemeinsame Zustandssynchronisation das Pitwall-Web-UI (`:8080`) mit dem lokalen Chat-Prozess (`sarah_chat.py`):

```mermaid
flowchart LR
    UI["Pitwall UI (:8080)<br/>#sarahVoiceSwitchBar"] -->|"POST /api/sarah/voice-mode"| API["StrikerPi telemetry_relay.py<br/>sarah_voice_mode.json"]
    API -->|"UDP :9996 (voice_mode_*)"| LST["Archibald sarah_telemetry_listener.py<br/>TRUSTED_CMD_HOSTS inkl. .125"]
    LST -->|"atomarer Write"| FILE["~/ac-pitwall/sarah_voice_mode.json"]
    FILE <-->|"Live-Sync (0,4 s) / POST /api/sarah/voice-mode"| CHAT["Archibald sarah_chat.py"]
    CHAT -->|"pitwall_vad"| VAD["Freisprechen (parecord 40 ms + VAD + voxtype small)"]
    CHAT -->|"vr_ptt"| VR["Raummikro aus (vr_ptt_*.json Inbox -> :8092)"]
    CHAT -->|"text"| TXT["Raummikro aus (Tastatur / F9-Diktat)"]
```

#### 1. Die drei umschaltbaren Sprachmodi
| Modus (`mode`) | UI-Button / Chat-Befehl | Mikrofon-Verhalten | Audio-Ausgabe |
| :--- | :--- | :--- | :--- |
| **`pitwall_vad`** *(Standard)* | `🎙️ Pitwall Direkt (VAD)` / `/mode pitwall` | **Kontinuierliches Freisprechen:** `parecord` lauscht dauerhaft ohne Taste (`F9` nicht nötig); Chat-Befehle bleiben parallel tippbar. | Archibald-Lautsprecher (`local_audio=True`, `+` Bridge `auto`). |
| **`vr_ptt`** | `🏎️ VR Lenkrad-PTT` / `/mode vr-ptt` | **Raummikrofon aus:** Überwacht `vr_ptt_*.json` in der Sarah-Inbox (Schnittstelle für künftigen SimRacer-Lenkrad-Client). | Direkt ans Headset über `:8092` (`local_audio=False`, sobald Bridge online; sonst Fallback lokal). |
| **`text`** | `⌨️ Text / F9` / `/mode text` | **Raummikrofon aus:** Klassischer `Du > `-Prompt für Tastatur oder manuelles `F9`-Diktat. | Archibald-Lautsprecher (`local_audio=True`). |

#### 2. Technische Eckdaten der VAD-Pipeline (`VadListener` in `sarah_chat.py`)
* **PipeWire-Stream:** `parecord --raw --rate=16000 --channels=1 --format=s16le --latency-msec=40` mit gesetztem `XDG_RUNTIME_DIR=/run/user/<uid>` (`1.280` Bytes je `40 ms`-Frame).
* **Grundrausch-Kalibrierung &amp; Hysterese:** Beim ersten Start (bzw. `/recal`) erfasst `VadListener` `18` Frames (`~0,72 s`), ermittelt den Median-RMS `noise_floor` (geklemmt auf `[50, 1200]`) und berechnet `start_thresh = max(nf * 2.5, nf + 220, 300)` (plus `Peak >= 850`) sowie `cont_thresh = max(nf * 1.7, nf + 120, 200)`. Im Leerlauf wird `noise_floor` langsam nachgeführt (`alpha = 0.04`).
* **Segmentierung &amp; Stille-Schutz:** `8` Pre-Roll-Frames (`320 ms`), Sprachstart ab `3` aktiven Frames (`120 ms`), Sprachende nach `28` ruhigen Frames (`1,12 s`, Max-Dauer `25 s`); verwirft Klicks `< 7` aktive Frames (`< 280 ms`) oder Gesamt-Peak `< 1100`.
* **Half-Duplex Echo-Guard:** Vor jeder Sprachausgabe wird `parecord` hart gestoppt und erst nach Wiedergabeende plus `0,45 s` Nachhall-Cooldown neu gestartet, sodass Sarah sich niemals selbst transkribiert.
* **Transkriptions-Filter (`transcribe_wav`):** Führt `voxtype -q --threads 6 transcribe` aus (`~3,9 s` CPU), entfernt Statuszeilen (`Loading audio file:`, `Audio format:`, `Processing ...`) und blockt bekannte Whisper-Stille-Halluzinationen (`"Das war's."`, `"Vielen Dank."`, `[Musik]`, `< 2` alphanumerische Zeichen).

#### 3. StrikerPi-Backend &amp; Ethernet-UDP-Sync (`192.168.178.125`)
* **§4-konforme Zustandstrennung:** Der Sprachmodus liegt isoliert in `/opt/telemetry-relay/sarah_voice_mode.json` (und lokal auf Archibald unter `~/ac-pitwall/sarah_voice_mode.json`), sodass `pitwall_control_policy.json` (Change-Freeze) vollständig unberührt bleibt.
* **StrikerPi-API (`telemetry_relay.py`):** `GET /api/sarah/voice-mode` und `POST /api/sarah/voice-mode` (inkl. MQTT `simrig/sarah_voice_mode` und UDP-Broadcast `voice_mode_<mode>` an `ARCHIBALD_IP:9996`), UI-Leiste `#sarahVoiceSwitchBar` direkt unterhalb `#llmSwitchBar` im Tab `🛡️ Agenten`.
* **Live-Bugfix bei Inbetriebnahme (`TRUSTED_CMD_HOSTS`):** Im E2E-Test zeigte `journalctl --user -u sarah-pitwall-telemetry.service`, dass StrikerPi seine ausgehenden UDP-Pakete an `.98` über seine **Ethernet-Schnittstelle `end0` (`192.168.178.125`)** sendet und nicht über die WLAN-IP `.86`. Durch Ergänzung von `"192.168.178.125"` in `TRUSTED_CMD_HOSTS` von [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) funktionierte der Live-Switch sofort in unter `1 s`.

</details>

<details>
<summary>1.4 Qwen (Ollama) vs. Gemini 3.8 Flash für <code>@sarah</code> (Grenztest Phase 1–3b &amp; Live-Chat)</summary>

Beide Modell-Welten stehen `@sarah` sowohl im autonomen Worker (`sarah_worker.py`) als auch im interaktiven Gespräch (`sarah_chat.py` via `/model qwen` bzw. `/model gemini`) zur Verfügung. Die heutigen Grenztest-Läufe (**Phase 1–3b**) sowie die direkten E2E-Tests mit `sarah_chat.py` zeigen klare Stärken und Grenzen:

| Kriterium | Qwen (`qwen3.5:9b` SimRacer / `qwen3.5:4b` Cyborg) | Gemini (`gemini-3.8-flash` via StrikerPi) |
| :--- | :--- | :--- |
| **Betriebsart &amp; Autarkie** | **100 % lokal / offline** (`50/50`-Ausgleich; bei `LIVE_RACE` strikt `0 %` SimRacer-Last &rarr; Cyborg `4B`) | Cloud-API über StrikerPi-Proxy (`GEMINI_API_KEY`, Internet &amp; StrikerPi erforderlich) |
| **Latenz / Durchsatz** | Sehr schnell bei kurzem Boxenfunk (`5,00 s` `GT-06_3` auf `4B`; `5,2 s` im Live-Chat auf `4B`, `16,4 s` auf `9B`; gesamt über 23 Grenztest-Tasks **`354,45 s`**, `39 %` schneller als Gemini mit `580,78 s`) | Im kurzen Dialog sehr reaktionsschnell (**`2,7 s`** mit `sarah_chat.py` nach `422`-Fix); bei tiefen Thinking-Aufträgen im Grenztest langsamer (`31–101 s`) |
| **Priming-Budget (`priming_loader.py`)** | Kompakt gekürzt (`compact_4b <= 2.500` Zeichen, `medium_9b <= 4.000` Zeichen) | Volles `full_cloud`-Priming (`<= 8.000` Zeichen) |
| **Faktentreue &amp; Planung** | Gut für kurze Setup-/Funkansagen; **`qwen3.5:4b` neigt bei offenen Status-/Architekturfragen zu Halluzinationen** (`GT-07a_sarah` erfand laufende `acs.exe` + 5 Fake-Task-IDs; im Live-Chat übersetzte `4B` „flying laps“ als „drei Flüge“) | Deutlich ruhiger und präziser bei **Architektur-, Schnittstellen- und Rückkanal-Planung**; keine erfundenen Zustände im Chat-Check |
| **Lokale GPU-Belastung** | Nutzt SimRacer RTX 5070 Ti (nur im Idle) bzw. Cyborg RTX 5060 (`4B`) | **`0 %` lokale GPU-/VRAM-Last** auf beiden Rechnern |

**Praxis-Empfehlung:** Für gemeinsame **Architektur- und Rückkanal-Planung** am Archibald-Notebook **`chat gemini`** (bzw. `/model gemini`) nutzen; für schnellen, netzunabhängigen **Boxenfunk während der Fahrt** (automatisch auf Cyborg `4B` unter `LIVE_RACE`) bleibt **Qwen** optimal.

</details>

<details>
<summary>1.5 Verifikationsmatrix &amp; Change-Freeze-Hygiene (01.12.2026)</summary>

| Prüfpunkt | Knoten / Schnittstelle | Verifiziertes Ist-Ergebnis |
| :--- | :--- | :--- |
| **StrikerPi API, UI &amp; Tests** | `192.168.178.86:8080` | `telemetry-relay.service` `active`; `GET /api/sarah/voice-mode` `HTTP 200` (`mode: "pitwall_vad"`); `btnVoiceMode-pitwall_vad` im HTML vorhanden (`count=1`); StrikerPi Unit-Suite **`17/17 OK`** (`0.408 s`). |
| **Live-Switch StrikerPi &rarr; UDP &rarr; Archibald** | `:8080` &rarr; `:9996` &rarr; `.98` | `POST vr_ptt` &rarr; `sarah_voice_mode.json` auf Archibald `mode: "vr_ptt"`, `updated_by: "UDP:192.168.178.125"`; anschließendes `POST pitwall_vad` &rarr; sofort wieder `mode: "pitwall_vad"`. |
| **Multi-Turn-Chat (`qwen` &amp; `gemini`)** | Archibald `sarah_chat.py --once` | `qwen3.5:4b` (`5,2 s`), `qwen3.5:9b` (`16,4 s`) und `gemini-3.8-flash` (`2,7 s`, kein `422` mehr) alle `Exit 0` inkl. korrekter Standby-Erkennung (`live_telemetry_snapshot.json` vom `30.11.`). |
| **Deutsche VAD/STT- &amp; Stille-Filter-Prüfung** | Archibald `sarah_chat.py --test-vad-wav` | Synthetisierter deutscher Testsatz (`edge-tts` &rarr; `16 kHz` Mono WAV): `Exit 0`, `96` aktive Frames, `peak=20197`, sauberes Transkript ohne `voxtype`-Header. Stille-WAV (`0` Frames): `Exit 1` verworfen; Halluzinationsfilter (`"Das war's."`): `FILTER_UNIT_CHECK=OK`. |
| **Audio-Ausgang &amp; Systemdienste** | Archibald `omARCHy` | `edge-tts` (`17.856 B` MP3), PipeWire Speaker `0.70` / Mic `0.94`; `sarah-agent.service`, `sarah-pitwall-telemetry.service` und `voxtype.service` (`small`, `de`, `translate = false`) alle `active`; `sarah-pitwall` (`foot`, `PID 46822`) läuft auf Workspace 2. |
| **Change-Freeze (§4 `AGENTS.md`)** | Alle Repos | **0** §4-geschützte Dateien (`AGENTS.md`, `*.agent.md`, `*.instructions.md`, `SKILL.md`, `pitwall_control_policy.json`) verändert. |

</details>

<details>
<summary>1.6 Nachtrag (23:55 CET): VIVE-Audio-Split, Dauer-VIVE-Mikrofon-VAD, RTX-5070-Ti-Entladung &amp; SDK-Ablage</summary>

* **Getrennter Audio-Split (Spielsound auf Boxen / `@sarah` direkt auf VIVE Headset):**
  * [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) (`:8092`) gibt `16 kHz` Mono PCM-WAVs aus [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) (`ffmpeg`-Konvertierung, `timeout=60.0`) per Win32 `waveOutOpen` (`winmm_waveout_vive`) gezielt auf **`target_device_id: 3` (`Lautsprecher (VIVE Virtual Audi`)** aus, ohne das Windows-Standardgerät umzustellen; Payload-Limit auf `8 MiB` erhöht und `.145` (Cyborg WLAN) ergänzt.
  * [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) funkt Fahransagen (`RaceEngineerCoach`) exklusiv ans Headset (`--vr-bridge on --no-local`, Fallback lokal falls `:8092` offline).
* **Dauerhaft aktives VIVE-Mikrofon (ohne PTT) &amp; Pitwall-Umschalter:**
  * `ViveMicVadThread` in `simracer_vr_radio_bridge.py` liest im Modus `vr_ptt` dauerhaft Device `[0] Microphone (VIVE Virtual Audio` (`16 kHz` Mono, `8×40 ms` Ringpuffer, Energie-VAD + `0,7 s` Half-Duplex Echo-Guard) und schickt erkannte Sprache per SSH an [`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py) (`voxtype small` DE &rarr; `~/ac-pitwall/vr_inbox/vr_ptt_*.json`).
  * Auf Archibald läuft **`sarah-voice-daemon.service`** (`sarah_chat.py --headless --backend auto`) dauerhaft als Systemd-User-Unit und schaltet per Pitwall `#sarahVoiceSwitchBar` ([`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)) live zwischen **`🥽 VIVE Headset (Aktiv)` (`vr_ptt`)**, **`💻 Pitwall Laptop (VAD)` (`pitwall_vad`)** und `⌨️ Text / F9` (`text`) um (`3/3` StrikerPi-Unit-Tests `OK`).
* **RTX 5070 Ti VR-Entladung &amp; SDK-Organisation:**
  * Pitwall setzt `gpu_background_allowed: false` (`agents_paused: false`, `sarah_cyborg_gpu_allowed: true`), `qwen3.5:9b` auf SimRacer entladen (`SIMRACER_PS: []`, **`14.419 MiB` frei**), Cyborg `qwen3.5:4b` warm im VRAM (`16K`).
  * Offizielle SDKs für `@rig` &amp; `@light` unter `C:\ac-sandbox\shared\sdks\` (`SDK_CATALOG.json`, `README.md`, `csp_acc_lua_sdk` `7cf60f5`, `cm_actools` `e5e5c94`, `openvr_sdk` `0924064`, `openxr_sdk` `24a1f2b`, `uv`-`.venv` mit `openvr==2.12.1401` &amp; `pyopenxr==1.1.6301`, plus Inventar der nativen AC-/CM-/SteamVR-Pfade; **Fanatec SDK** explizit ausgeschlossen) — Details &amp; §4-Diff-Vorschau im [Fachbericht 01.12.](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md).

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — Live-Switch Pitwall &harr; Archibald prüfen:**
   Klicke in der Pitwall (`http://192.168.178.86:8080/`, Tab `🛡️ Agenten`) auf `🏎️ VR Lenkrad-PTT` und danach zurück auf `🎙️ Pitwall Direkt (VAD)`, und kontrolliere auf Archibald in `~/ac-pitwall/sarah_voice_mode.json`, dass beide Wechsel mit `UDP:192.168.178.125` ankommen.
2. **Aufgabe 2 — Freisprech-Chat mit Gemini auf Archibald starten:**
   Wechsle auf Archibald auf Workspace 2, starte `chat gemini` und teste eine kurze deutsche Rückfrage per Freisprechen (`Pitwall Direkt (VAD)`) inklusive automatischem Transkript unter `~/ac-pitwall/logs/sarah_chat_*.md`.
3. **Aufgabe 3 — VR-Radio-Bridge Trockencheck vor dem VR-Testlauf:**
   Starte auf dem SimRacer den Task `SimRacer-VR-Radio-Bridge`, prüfe `curl http://192.168.178.68:8092/health` von Archibald aus und sende über `sarah_voice.py --vr-bridge on "Funkcheck"` einen Testspruch ans Rig.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Nachfolgestand &amp; Testlauf-Bericht (`02.12.2026`):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md](./BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)
* **VR-Checkliste &amp; Fachbericht:** [02 • VR-Audio, Mikrofon-Checkliste &amp; `@sarah` Boxenfunk (`:8092`)](../07_VR_Engineering/02_vr-audio-und-sarah-boxenfunk-checkliste.md) · [BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md](./BERICHT_SARAH_4B_VR_AC_SDKS_UND_RIG_FANATEC_2026-12-01.md)
* **Vorherige Tageschronik &amp; Architektur:** [Letztstand 30.11.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) · [5-Knoten-Verbund &amp; Archibald-Audio](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md) · [Verbund &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)
* **Geänderte Skripte (`01.12.2026`):** [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`sarah_chat.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_chat.py) · [`sarah_telemetry_listener.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_telemetry_listener.py) · [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh) · [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py)
* **VR-Audio-Referenz:** [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) · [`ingest_vr_audio.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ingest_vr_audio.py) · [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`VR-Audio-Audit (:8092)` · `Watchdog-Lücke rig-hub.ps1` · `VR-Mikrofon-Rückkanal noch offen` · `sarah_worker.py Gemini-422-Fix` · `sarah_chat.py (Multi-Turn + Transkript)` · `voxtype small (de / translate=false)` · `Pitwall Direkt (VAD) ohne PTT` · `Half-Duplex Echo-Guard` · `Switch UI :8080 <-> UDP :9996 (192.168.178.125)` · `Qwen vs. Gemini 3.8 Flash` · `Change-Freeze gewahrt`

* **Merksatz 1:** Für den **VR-Boxenfunk am SimRacer** steht die TTS-Ausgabe bis auf den fehlenden Watchdog-Autostart in `rig-hub.ps1` (`:8092`), während der **VR-Mikrofon-Rückkanal (`Microphone (VIVE Virtual Audio Device)`)** noch komplett implementiert werden muss.
* **Merksatz 2:** Direkt an der Pitwall auf **Archibald** läuft mit **`sarah_chat.py`** + **`parecord` (VAD)** + **`voxtype small` (`de`)** ab sofort ein freihändiges Zwei-Wege-Gespräch ohne Push-to-Talk, das per **`#sarahVoiceSwitchBar` (`:8080`) &harr; `UDP :9996` (`192.168.178.125`)** jederzeit sauber gegen **`VR Lenkrad-PTT`** und **`Text / F9`** umgeschaltet werden kann.
* **Merksatz 3:** Nach dem `"input"`-Fix in `sarah_worker.py` ist **`gemini-3.8-flash`** mit **`2,7 s`** Dialoglatenz und `8K`-Priming ideal für gemeinsame Planungs- und Architekturgespräche, während **Qwen** (`4B`/`9B`) als schneller, offline-fähiger Boxenfunk im Rennbetrieb punktet.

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
