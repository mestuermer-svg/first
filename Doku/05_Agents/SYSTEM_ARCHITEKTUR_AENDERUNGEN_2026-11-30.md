> **Thema:** System- & Architektur-Änderungen vom 30.11.2026 — P0-Härtung & Test-Suite `T1`–`T6`, SimRacer Host-4K-Replay (`@light`, `119,98 FPS`) bei warmem `qwen3.5:9b`, Watchdog-/Pitwall-Kalibrierung, P1-History-Deduplizierung (`489 → 230`), T2a-VR-Audit, Doku-Link-Cleanup, **2-Stufen-Modular-Priming (`priming_loader.py`)**, **HMAC-Manifest v2** & **50/50 Dual-GPU-Lastausgleich (`9B ↔ 4B`)**
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Verifizierter Live-Stand nach Host-, Sandbox-, Dual-GPU- & StrikerPi-Tests)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ Stand 29.11.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md) · **Change-Freeze Diff:** [🔒 §4 Diff-Vorschau 30.11.](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md) · [🎓 §4 Diff Dark Academy](./CHANGE_FREEZE_DIFF_VORSCHAU_DARK_ACADEMY_2026-11-30.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Letztstand 30.11. (T1–T6 PASS, Host-4K-Replay, 2-Stufen-Priming, HMAC v2 &amp; 50/50 Dual-GPU)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)** *(aktuell)*
- **[Change-Freeze Diff-Vorschau 30.11. (`AGENTS.md`, `*.agent.md`, `gemini-api.instructions.md`)](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md)** *(nach Freigabe umgesetzt)*
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)
- [Forensik- &amp; Logfile-Analyse 29.11. (`L1`–`L8`, `Q1`–`Q6`, `P0`–`P3`)](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)
- [Stand 29.11. (Sandbox Grafikstufen `step0`–`step3`, Doku-API &amp; Terminals)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Nachvollziehen, wie die P0-Härtung (inklusive UTF-8-Bridge-Ausgabe, einheitlichem `num_ctx=16384`, Integer-sicherem `keep_alive=-1` und `@light`-Status-Routing) alle sechs Verbund-Tests **`T1`–`T6` (`PASS`)** abgesichert hat.
* Den technischen Unterschied zwischen **Sandbox-CPU-WARP (`4,4 FPS`)** und **direktem SimRacer Host-4K-Replay via `@light` (`107,98–119,98 FPS`)** inklusive Session-1-Vordergrundfokus (`Priority = 4`), temporärer `video.ini` + `vr_tweaks.ini`-Umschaltung und SHA-256-verifiziertem Restore verstehen.
* Erklären, warum **`qwen3.5:9b` (`5.622 MiB` / `16K` Context) während Desktop-Replays gepinnt bleibt (`keep_alive=-1`)** — bei gleichzeitiger Sperre eines zweiten Großmodells wie `qwen2.5-coder:14b` auf derselben RTX 5070 Ti — und nur bei echtem **SteamVR / Live-Rennen** entladen wird.
* Den **P1-Dedup-Fix** in [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) (`489 → 230` Einträge), das forensische **T2a-VR-Audit** (`4` Fehlalarme vs. `3` echte Hebel) sowie die Trennung zwischen freiem Doku-Cleanup und **§4 Change-Freeze-Vorschau** sicher anwenden.
* Das **2-Stufen-Modular-Priming (`priming_loader.py`)**, die kryptografische Absicherung über **HMAC-Manifest v2 (`character_manifest.sha256.json`) + `LEITSTAND_API_TOKEN` + NTFS `(RX)` ACLs** sowie den **50/50 Dual-GPU-Lastausgleich (`SimRacer qwen3.5:9b` ↔ `Cyborg qwen3.5:4b`)** inklusive `LIVE_RACE`-Guardrail einsetzen und prüfen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 P0-Härtung &amp; Verbund-Test-Suite T1–T6 (alle PASS)</summary>

Vor dem Ausbau der Host-Replay-Funktionen wurden die aus [`ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md`](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md) stammenden P0-Blocker sowie vier live entdeckte Folgefehler geschlossen und durch **`T1`–`T6`** komplett als **`PASS`** bestätigt:

- **Korrigierte Live-Ursachen vor/während `T1`–`T6`:**
  1. **UTF-8-Bridge-Ausgabe (`agent_ollama_tool_runtime.py`):** `sys.stdout.reconfigure(encoding="utf-8", errors="replace")` verhindert Abstürze bei Umlauten unter Windows-CP1252.
  2. **Einheitliches `num_ctx=16384` (`rig_ollama_vr_analyzer.py`):** Vermeidet unnötige Modell-Neuladungen von `qwen3.5:9b` zwischen Tool-Calling und VR-Analyse (`T2a`: `24,3 s`, **`0` Modell-Reloads**).
  3. **`@light` Status-Routing (`start_light_terminal.ps1`):** Korrekte Zuordnung reiner `"status"`-Prompts führte bei `T4a` direkt zu **`VerifiedSuccess` in `1,15 s`** ohne hängende `.processing`-Dateien.
  4. **Integer-`keep_alive`-Schutz (`rig_ollama_vr_analyzer.py`, `ollama_router.py`):** Normierung von `"-1"` / `"0"` auf echte JSON-Integer verhindert `HTTP 400` in Ollama `/api/chat`.
- **Sandbox-WARP-Referenz `T6` (`AC_281126-072918_O_rss_gtm_bayer_i6_evo_fn_nurburgring_nordschleife_sprint_arena.acreplay`, `step0`):**
  - Auf 4 QEMU-vCPUs (`398,25 %` CPU-Last, `10,13 GiB` RAM) benötigt `fn_nurburgring` (`25 km`) rund `~150 s` Gesamtladezeit (`Sim::Sim: 88,8 s`); mit vollem Ladefenster lieferte `MeasureFps` sauber `status = 1`, **`4,4 FPS`** (`derived_kmh: 57.1`), `StopSession` räumte auf (`ACS_COUNT=0`).

</details>

<details>
<summary>1.2 SimRacer Host-4K-Replay via @light (119,98 FPS) vs. Sandbox WARP (4,4 FPS)</summary>

Um lange Mod-Replays nicht nur bei `4,4 FPS` in CPU-WARP, sondern nativ auf der **RTX 5070 Ti (`16.303 MiB`)** über den originalen **Content Manager** sichtbar und messbar zu machen, wurden [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) und [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) um dedizierte Host-Replay-Funktionen erweitert:

- **Neue Aktionen &amp; Parameter (`manage-simracer-session.ps1` &amp; `@light`):**
  - Aktionen: `LaunchReplay` (`LaunchHostReplay` / `PlayHostReplay`), `MeasureHostFps`, `StopReplay` (`StopHostReplay` / `StopHostSession`).
  - Parameter: `-DisplayMode Auto|Desktop|VR|Keep` und `-SampleSeconds`.
  - `@light`-Verifier-Schutz: Fehler in `Invoke-LightVerificationAndReport` behoben (`OrderedDictionary['Status']`-Zugriff, `$global:LASTEXITCODE = 0`, keine leeren `--prompt`-Argumente).
- **Warum das Replay zuerst im Hintergrund startete (und wie Session-1-Fokus greift):**
  - Windows Scheduled Tasks aus `Session 0` laufen standardmäßig mit Priorität `BelowNormal` und ohne UI-Fokus-Rechte in Desktop-`Session 1`.
  - Lösung über `Bring-HostWindowToForeground` (Win32 `ShowWindowAsync` / `SetWindowPos` / `SetForegroundWindow` via `Session-1`-Task mit `Priority = 4`): Beim Start lag `acs.exe` sofort als aktives Vordergrundfenster vor (`ForegroundResult`: `ok: true`, `foreground_pid: 66080` bzw. `720152`).
- **Automatische Screen-4K- + CSP-Umschaltung mit SHA-256-Restore (`-DisplayMode Desktop`):**
  - Vor dem Start werden `video.ini`, `race.ini` und `extension\vr_tweaks.ini` gesichert (`VideoBackupSaved: true`, `VrBackupSaved: true`).
  - Während des Desktop-Replays greifen temporär `video.ini` (`MODE=DEFAULT`, `WIDTH=3840`, `HEIGHT=2160`, `FULLSCREEN=1`, `ANISOTROPIC=16`, `SHADOW_MAP_SIZE=2048`, `FILTER=pure`) und `extension\vr_tweaks.ini` (`[BASIC] ENABLED=0`, `[VR_HUD] ENABLED=0`).
  - Bei `StopHostReplay` stellt `@light` alle drei Dateien automatisch wieder her und verifiziert den Byte-Zustand per SHA-256 (`VIDEO_SHA256_MATCH=TRUE`, `RACE_SHA256_MATCH=TRUE`, `VR_TWEAKS_SHA256_MATCH=TRUE`, `POST_ACS=0`, `POST_CM=0`).

| Kennzahl | Sandbox WARP (`T6`, 4 vCPUs) | SimRacer Host 4K + `qwen3.5:9b` warm |
| :--- | :--- | :--- |
| **Auflösung &amp; Render-Pfad** | `1920x1080`, `RenderScale=45%` (~`864x486`), D3D11 WARP | `3840x2160` (`MODE=DEFAULT`, `FILTER=pure`, `vr_tweaks.ini` `ENABLED=0`) |
| **Spawn / Ladezeit** | `~88,8 s` `Sim::Sim` / `~150 s` gesamt | **`2,2 s` Spawn** (`3,58 s` im ersten Parallel-Lauf) |
| **Gemessene Bildrate** | **`4,4 FPS`** (`derived_kmh: 57.1`) | **`119,98 FPS`** (`gfx_pkt_delta: 480`, `131,9 km/h`, `36 %` GPU, `53 °C`; vorheriger Parallel-Lauf `107,98–116,49 FPS`) |
| **VRAM (RTX 5070 Ti)** | – | `13.402 / 16.303 MiB` (`5.622 MiB` Ollama, **`2.901 MiB` frei**) |
| **Parallele Qwen-Antwort** | – | `1,76 s` (`1764 ms`) bei `11,9 ms` Load-Zeit während aktivem 4K-Replay (`warm_hit: true`) |

*Hinweis zu `-DisplayMode VR` vs. `Desktop`:* Soll ein Replay bewusst in der **VR-Brille (`OPENVR`)** angeschaut werden, genügt `display_mode = "VR"` (bzw. das Stichwort `VR` im Prompt). In diesem Modus belässt `@light` das VR-Profil aktiv und der Watchdog entlädt `qwen3.5:9b` gezielt, damit SteamVR die vollen 16 GB VRAM erhält.

</details>

<details>
<summary>1.3 Gepinntes qwen3.5:9b (keep_alive=-1), Watchdog-Replay-Trennung &amp; Pitwall-Kalibrierung</summary>

Während der Host-Replay-Tests zeigten sich zwei Pitwall-Fehlalarme (`Leerlauf / kein Modell im VRAM` sowie rote Warnmeldung `Hoher OS-VRAM-Bedarf — Entladen empfohlen`). Beide Ursachen sind nun behoben:

1. **Warum Pitwall „Leerlauf“ meldete &amp; `keep_alive=-1`:**
   - Durch den vorherigen `keep_alive`-Bug entlud Ollama Modelle vorzeitig bzw. Router und Watchdog sperrten die 5070 Ti bereits beim bloßen Öffnen des **Content Managers** oder bei einem **Desktop-Replay**.
   - Nun setzen [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json) und [`start-ollama-simracer.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/start-ollama-simracer.ps1) `OLLAMA_KEEP_ALIVE = "-1"`; `qwen3.5:9b` (`5.622 MiB` / `5,49 GiB`, `num_ctx=16384`) bleibt dauerhaft geladen (`expires_at: 2319-03-12...`).
   - *Speicher-Realität (kein paralleles 14B-Coder-Modell):* Im Leerlauf stehen laut Log ~`14,7 GiB` auf der RTX 5070 Ti zur Verfügung; beim 4K-Replay belegt der Verbund `13,4–13,56 GiB` von `16,3 GiB`. Ein gleichzeitiges zusätzliches Laden von `qwen2.5-coder:14b` neben `qwen3.5:9b` passt daher nicht in denselben VRAM und bleibt über Modellwechsel bzw. **Dual-GPU-Aufteilung (`RTX 5070 Ti` Hauptmodell + `Cyborg RTX 5060` leichte Agenten)** gelöst.
2. **Saubere Trennung zwischen Desktop-Replay und VR-/Live-Rennen:**
   - [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1) (`Test-HostReplayModeActive` im `Session-1`-Watchdog `PID 116836`) und [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) (`detect_live_race_processes()`) entladen/sperren die RTX 5070 Ti **nur** noch bei `vrserver`/`vrmonitor`/`vrcompositor` oder aktivem Nicht-Replay-Rennen. Bei offenem Content Manager oder `[REPLAY] ACTIVE=1` in `race.ini` ohne SteamVR protokolliert der Watchdog sauber: `Desktop-Replay ([REPLAY] ACTIVE=1) erkannt -> Ollama-VRAM bleibt geladen` (pausiert aber wie gewohnt Docker-Sandbox &amp; prüft Wheel-Safety).
3. **Kalibrierte Pitwall-Replay- &amp; VRAM-Erkennung ([`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)):**
   - `ac_status == 1` wird vor dem Geschwindigkeits-/RPM-Track-Check als `"replay"` eingestuft; `check_host_live_session()` wertet `:8090` / `race.ini` `[REPLAY] ACTIVE=1` aus.
   - `/api/ollama/gpus` setzt `os_level == "crit"` erst ab `os_pct >= 70,0 %` (oder `free_mib < 1500` bei `os_pct >= 30,0 %`) und empfiehlt im `warn`-Bereich (`os_pct >= 45,0 %`) ein Entladen (`unload_recommended`) erst ab `free_mib < 2000` oder `gpu_util_pct >= 55 %`.
   - **Live-Verifikation im 4K-Replay:** `simracer_locked_by_race = False`, `os_level = "warn"` (`OS-VRAM erhöht (App/Replay)` bei `47,7 %`), **`unload_recommended = False`** bei `2.901 MiB` freiem Rest-VRAM.

</details>

<details>
<summary>1.4 P1-Fix: agent_comm_history.jsonl-Deduplizierung (Befund L5)</summary>

In [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) wurde Befund **`L5`** behoben (`Backup: .bak_20261130_dedup`, lokal und SMB bit-identisch mit SHA-256 `8784AAA3570394BD6E042DE5135E637B1B1A01C56F145911F5884DE37E2FC9B9`):

- **Root Cause:** `Initialize-CommHistory` lud zuvor nur `-Tail 25` in `$seenCommKeys`. Bei jedem Terminal-Neustart wurden alle älteren Keys erneut angehängt; zusätzlich fehlte ein Pro-Verzeichnis-Key-Abgleich in `Write-CommHistoryRecord` sowie ein SMB-Read-Retry in `Update-AgentCommHistory`.
- **Umgesetzte Fixes:**
  1. `Read-AgentJsonSafe` (3 Versuche à `60 ms`) für rauschfreie Inbox-/Outbox-Lesevorgänge plus `.summary`-Fallback bei noch unvollständigem `.output`.
  2. `Get-BetterCommRecord` + `Deduplicate-CommRecordList` + `Compact-CommHistoryJsonl` (atomares `.tmp → Move-Item` inkl. einmaligem Backup `agent_comm_history.jsonl.bak_pre_dedup_20261130`) sowie `Get-DiskCommKeySet` pro Zielverzeichnis in `Write-CommHistoryRecord`.
  3. `Initialize-CommHistory` kompaktiert beide Pfade (`local` + `SMB`), registriert **alle** eindeutigen `comm_key`s in `$seenCommKeys` und zeigt weiterhin kompakt die letzten `25` Zeilen im Terminal.
- **Verifiziertes Ergebnis:**
  - SimRacer SMB: **`489 → 230` Zeilen** (`259` Duplikate entfernt, zweiter Lauf `Removed=0`).
  - Lokaler Spiegel: **`118 → 116` Zeilen** (`2` Duplikate entfernt, zweiter Lauf `Removed=0`).
  - Live-Restart auf SimRacer (`PID 582860`, Session 0): `POST_START_JSONL: TOTAL=230 VALID=230 UNIQUE=230 DUP=0`.

</details>

<details>
<summary>1.5 Forensische Prüfung des T2a-Live-Funds am SimRacer (4 Fehlalarme vs. 3 echte Hebel)</summary>

Die beim Live-Lauf `T2a` von `qwen3.5:9b` erzeugte Analyse ([`rig_vr_analysis_latest.md`](file://192.168.178.68/ac-sandbox/shared/telemetry/rig_vr_analysis_latest.md)) wurde zeilenweise direkt gegen die produktiven Konfigurationsdateien, `bcdedit` und SteamVR-/AC-/CSP-Logs auf dem SimRacer geprüft. Die laufenden **0-Drop-VR-Configs** blieben bewusst unverändert:

#### A) 5 Fehlinterpretationen / Überzeichnungen von `qwen3.5:9b` (keine realen Blocker)

| Behauptung in `rig_vr_analysis_latest.md` | Realer Befund am SimRacer (verifiziert) | Bewertung |
| :--- | :--- | :--- |
| **`steamvr.GpuSpeed_renderTargetScale = 1.5`** erzwinge Supersampling | `GpuSpeed` (`gpuSpeedHorsepower: 4130`) ist nur SteamVRs interner GPU-Benchmark-Schätzwert. Aktiv konfiguriert sind in `steamvr.vrsettings`: `"supersampleManualOverride": true`, **`"supersampleScale": 1`** und **`"steam.app.244210": { "resolutionScale": 100 }`** für `VIVE Focus Vision` (`htc_business_streaming`, `90 Hz`). | **Fehlalarm** |
| **`AcquireSync FAILED` x136+** verursache massive Drops / „kritisch instabil“ | `vrcompositor.txt` (`28.11. 07:22–07:29`) meldet `6` kurze Driver-Sync-Pausen (`351` suppressed bis `07:29:18`), aber SteamVRs Abschlussstatistik lautet **`48410 presents. 0 dropped. 0 reprojected`** (`L469–476`); `vrmonitor.txt` (`L201`): **`Total 142674 in 142674 frames`** (`0` Drops). | **Fehlalarm** |
| **`9050 MHz` GPU-Auslastung** | Verwechslung von `9050 MiB` VRAM mit einer angeblichen Taktfrequenz von `9050 MHz`. | **Fehlalarm** |
| **`DOF aktiv`** in `video.ini` | In `C:\Users\Mike\Documents\Assetto Corsa\cfg\video.ini` steht real `[POST_PROCESS] DOF=0` (`FILTER=pureVR`, `QUALITY=5`, `FXAA=1`). | **Fehlalarm** |
| **`bcdedit numproc=12` / `LOGICAL CPU DETECTED: 0`** | `bcdedit.exe /enum {current}` enthält **keinen** `numproc`-Eintrag; `Win32_ComputerSystem` / `Win32_Processor` melden **`12` physische Kerne / `24` logische Prozessoren** auf dem Ryzen 9 3900X. | **Fehlalarm** (Sandbox-/Kontext-Vermischung) |

*Zusatzcheck Invariante (`vr_tweaks.ini`):* Enthält `[SINGLE_PASS_STEREO] VRS_RATE=2` (reiner Raten-Parameter, ohne aktivierendes `ENABLED=1` / `USE_VRS=1`), `VR_HUD ENABLED=1`.

#### B) 3 real bestätigte Optimierungshebel (nach Nutzerfreigabe mit Backup angewendet)

Nach ausdrücklicher Nutzerfreigabe (`~02:46 CET`) wurden vorab alle 3 Dateien inkl. `manifest.json` nach `C:\Users\Mike\Documents\Assetto Corsa\cfg\backups_20261130_vr_t2a\` gesichert und anschließend gezielt angepasst (`vr_tweaks.ini` und `steamvr.vrsettings` blieben bit-identisch unverändert):

1. **`video.ini` (`[VIDEO]`):** `ANISOTROPIC=2` → **`ANISOTROPIC=16`** (`635 → 634` Bytes, `MODE=OPENVR`, `FILTER=pureVR`, `DOF=0`).
2. **`extension\grass_fx.ini` (`[BASIC]`):** `QUALITY=4` → **`QUALITY=3`** + **`SMOOTHER_BLENDING=1`** (`22 → 41` Bytes).
3. **`extension\graphics_adjustments.ini` (`[FSR]`):** `ACTIVE=1` (`QUALITY=0.883`, zuvor im `custom_shaders_patch.log L1823` mit `Failed to create UAV: FSR RT` auffällig) → **`ACTIVE=0`** (`2.856 → 2.854` Bytes).

</details>

<details>
<summary>1.6 Doku-Link-Cleanup &amp; Umsetzung der §4-Diff-Vorschau</summary>

- **Bereinigte Links (`66` Ziel-Ersetzungen über `5` Nicht-§4-Dateien):**
  - Triple-Slash-UNC (`file:///192.168.178.68/...`) in `HISENSE_TV_DISPLAY_OPTIMIERUNG_2026-11-25.md`, `SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-25.md` &amp; `...26.md` je nach Existenz im lokalen Repo in relative Pfadlinks (`../../../assetto-corsa-content/...`, `../../labs/...`, `../../../strikerpi-hub/...`) oder RFC-konforme `file://192.168.178.68/...`-URIs überführt.
  - Root-relative `(/ac-sandbox/...)` in `agenten-system-architektur-uebersicht.md` auf `(../../ac-sandbox/...)` korrigiert.
  - Relative `(/ai/sandboxes/...)` in `docs/02_docker_sandbox/docker.md` auf offizielle URLs `https://docs.docker.com/ai/sandboxes/...` umgestellt.
  - Gegenprüfung per Regex über alle `5` Dateien: **`0` Resttreffer**.
- **Umsetzung der §4-Diffs (`~02:45 CET`, nach ausdrücklicher Freigabe):** Alle `14` geschützten Dateien (`git-labor/AGENTS.md`, `.github/instructions/gemini-api.instructions.md`, `6× git-labor/.github/agents/*.agent.md`, `6× assetto-corsa-content/.github/agents/*.agent.md`) gemäß [`CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md`](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md) aktualisiert (`0` Mojibake- und `0` Legacy-Resttreffer verifiziert).

</details>

<details>
<summary>1.7 2-Stufen-Modular-Priming (<code>priming_loader.py</code>) &amp; On-Demand Skill-Playbooks</summary>

Bisherige harte Prefix-Abschnitte (`[:800]` / `[:1400]` / `[:2600]`) in [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) und [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) wurden durch den zustandslosen 2-Stufen-Loader [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) (`build_modular_priming`) ersetzt:

1. **Ebene 1 (`core_persona` — immer im Prompt):**
   - Kombiniert die aktive `AgentCharacter`-Rolle mit priorisierten Kern-Abschnitten (`Sicherheits-Invarianten`, `Verbindliche Isolation`, `Verbindlicher Change-Freeze`, `Anti-Halluzinations`, `Kernregeln`, `Mission`).
   - Durch modellangepasste Aufzählungs-Caps (`per_bullet_cap = 265` bei `compact_4b`, `280` bei `medium_9b`, `360` bei `full_cloud`) bleiben kritische Schutzregeln wie **`SINGLE_PASS_STEREO_REAL=0`**, **`USE_VRS=0`**, **`LIVE_RACE`** und **`Change-Freeze`** auch im kompakten `4B`-Budget ungekürzt erhalten.
2. **Ebene 2 (On-Demand Skill-Playbooks &amp; Profil-Sektionen):**
   - Prompt- und Capability-gewichtetes Scoring (`_score_candidate`, max. `3` Blöcke) lädt nur aufgabenrelevante Abschnitte aus `priming_profile.md` sowie dedizierte Markdown-Playbooks aus `ac-sandbox/shared/memories/characters/skills/` nach:
     - [`vr_frametime_diagnostics.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vr_frametime_diagnostics.md) (`1.203` Bytes, `17` Zeilen; Capabilities: `vr_telemetry`, `vr_optimization`, `display_diagnostics`, `rig_status`)
     - [`setup_preset_qa.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/setup_preset_qa.md) (`1.299` Bytes, `15` Zeilen; Capabilities: `setup_validation`, `preset_qa`, `sandbox_diagnostics`, `qa_verification`)

| Budget-Tier | Zielmodell / Hardware | `core_budget` | `skill_budget` | Gesamtrahmen |
| :--- | :--- | :--- | :--- | :--- |
| **`compact_4b`** | Cyborg RTX 5060 (`qwen3.5:4b` / `max_tools <= 12`) | `700` Zeichen | `1.800` Zeichen | `<= 2.500` Zeichen (+ Header) |
| **`medium_9b`** | SimRacer RTX 5070 Ti (`qwen3.5:9b`) | `1.000` Zeichen | `3.000` Zeichen | `<= 4.000` Zeichen (+ Header) |
| **`full_cloud`** | Gemini Cloud (`full_profile` / `hybrid_cloud_high`) | `1.400` Zeichen | `6.600` Zeichen | `<= 8.000` Zeichen (+ Header) |

- **Verifizierte Budget- &amp; Playbook-Messwerte auf SimRacer (Check `5.2`):**
  - `@rig` (`compact_4b`): `core=506/700`, `skill=1745/1800`, Playbook `["vr_frametime_diagnostics.md"]`, `SINGLE_PASS_STEREO_REAL=0` vorhanden, `manifest_verified=true`.
  - `@rig` (`medium_9b`): `core=989/1000`, `skill=2970/3000`, Playbooks `["vr_frametime_diagnostics.md", "setup_preset_qa.md"]`, `SINGLE_PASS_STEREO_REAL=0` vorhanden, `manifest_verified=true`.
  - `@light` (`compact_4b`): `core=678/700`, `skill=1672/1800`, Playbook `["setup_preset_qa.md"]`, `manifest_verified=true`.
  - `@light` (`medium_9b`): `core=961/1000`, `skill=2709/3000`, Playbook `["setup_preset_qa.md"]`, `manifest_verified=true`.
- **Live-Runtime-Lauf (`agent_ollama_tool_runtime.py --agent light --prompt "Pruefe den Status des SimRacer Hosts" --task-id systest_modular_live_20261130 --backend ollama`):**
  - Exit-Code `0`, `status="Executed"`, `tool_used="manage_sim_session"`, `ollama_node="simracer"`, `model="qwen3.5:9b"`, `priming_meta`: `budget_tier="medium_9b"`, `core_chars=973/1000`, `skill_chars=2906/3000`, `total_chars=3964`, `selected_skill_playbooks=["setup_preset_qa.md"]`, `manifest_verified=true`, `ephemeral_wiped=true` (`cleared_memory_keys=4`).

</details>

<details>
<summary>1.8 HMAC-Manifest v2 (<code>character_manifest.sha256.json</code>), Tamper-Schutz &amp; <code>LEITSTAND_API_TOKEN</code></summary>

Zur Absicherung von Berufsbildern, Priming-Profilen und Skill-Playbooks gegen Manipulation wurden [`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py), [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) und [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) auf das signierte **Manifest v2** umgestellt:

- **Signierter Umfang ([`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json)):**
  - **`version: 2`**, `signed: true`, `algorithm: "canonical-json-sha256"`, `hmac_prefix: "f0e5c7f3353c"` (HMAC-SHA256 über `LEITSTAND_API_TOKEN` — Token liegt ausschließlich als Umgebungsvariable vor, niemals in Dateien).
  - **`8` `AgentCharacter`-JSONs:** `edge_infra_guardian`, `leitstand_commander`, `pitwall_race_engineer`, `qa_orchestrator`, `sandbox_validator`, `setup_and_preset_qa`, `telemetry_diagnostics_specialist`, `vr_rig_specialist`.
  - **`8` `priming_files`** mit Zeilenende-normalisiertem (`\r\n → \n`) Markdown-SHA-256 (`compute_markdown_sha256`): `6× priming_profile.md` (`host/{general,light,rig,sarah,rick}/priming_profile.md`, `sandbox/priming_profile.md`) sowie `2× characters/skills/*.md`.
  - **StrikerPi HTTP-Endpunkt &amp; Auth:** `GET http://192.168.178.86:8080/api/leitstand/characters/manifest` liefert `HTTP 200` (`version: 2`, `signed: true`, `characters_count: 8`, `priming_files_count: 8`); schreibende POST-Endpunkte erfordern `LEITSTAND_API_TOKEN` (`HTTP 401` ohne Token).
- **Fail-Closed-Verifikation (`CharacterIntegrityError`, Check `5.3`):**
  - Alle `5` geprüften Manipulations- und Injektionsvektoren (`priming_profile_mutation_via_priming_loader`, `skill_mutation_via_priming_loader`, `rogue_skill_injection_via_priming_loader`, `skill_mutation_via_catalog`, `rogue_skill_injection_via_catalog`) wurden hart mit `CharacterIntegrityError` blockiert.
- **Change-Freeze, Dateirechte &amp; Unit-Tests:**
  - Change-Freeze-Guards in `agent_core_framework.py`, `antigravity_safety_policies.py`, `Send-SimAgentTask.ps1`, `rick_worker.py` und `agent_ollama_tool_runtime.py` schützen nun auch `priming_loader.py` sowie `memories/characters/skills/*`.
  - **SimRacer NTFS-Schreibschutz (`icacls`):** `skills\vr_frametime_diagnostics.md` und `core\priming_loader.py` verifiziert auf `Authentifizierte Benutzer:(RX)` / `Benutzer:(RX)` (`Administratoren:(F)`, `SYSTEM:(F)`); auf Archibald `chmod 444`.
  - **Unit-Suites &amp; Hygiene:** [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) **`17/17 PASS`** (`all_passed: true`), [`test_agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/test_agent_core_framework.py) **`12/12 OK`** (`0.057 s`), [`test_leitstand_db.py`](../../../strikerpi-hub/general-sim/test_leitstand_db.py) **`9/9 OK`** (`0.268 s`), `REAL_LEITSTAND_TOKEN_LEAKS=0` / `TOTAL_SECRET_LEAKS=0`.

</details>

<details>
<summary>1.9 Dual-GPU 50/50-Lastausgleich (SimRacer 9B ↔ Cyborg 4B) &amp; Live-Verifikation</summary>

[`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) und [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) verteilen Ollama-Inferenzaufträge im Normalbetrieb gleichmäßig **50/50** zwischen **SimRacer RTX 5070 Ti (`qwen3.5:9b`)** und **Cyborg RTX 5060 (`qwen3.5:4b`, `192.168.178.145:11434` WLAN / `.172` LAN)**, solange keine Hard-Guardrails greifen:

- **Ausgleichs-Mechanik (`ollama_balance_state.json` unter `shared/agents/general-SIM/logs/`):**
  - `ollama_router.py` bewertet beide erreichbaren Knoten per `dispatch_count + (gpu_util_pct / 250.0) + (0.0 if warm_hit else 0.15)` (Tie-Toleranz `<= 0.05`); `sarah_worker.py` nutzt `dispatch_count + (0.0 if warm_hit else 0.15)`.
  - Durch das geringe Neben-Gewicht (`gpu_util_pct / 250.0` + `0.15` Warm-Bias, gesamt `<= 0.40`) brechen Gleichstände zugunsten der kühleren bzw. bereits warmen GPU, während der persistierte `dispatch_count` ein striktes **`±1`-Gleichgewicht (`50/50`)** garantiert.
  - **Harte `LIVE_RACE`- &amp; Policy-Guardrails unverändert:** Bei aktivem SteamVR/Live-Rennen, `force_simracer_locked=True` oder `gpu_background_allowed=false` erhält die SimRacer RTX 5070 Ti **`0 %`** KI-Last; Router und `@sarah` weichen sofort auf **Cyborg `qwen3.5:4b`** (bzw. Gemini im `auto`-Modus) aus.
- **Verifizierte Testergebnisse (Stand `30.11.2026`):**
  - **Balance-Test (`5.1`, 6 Aufrufe `select_ollama_target(shared_root, agent="light")`):** **`3× simracer (qwen3.5:9b)` + `3× cyborg (qwen3.5:4b)`**; mit `force_simracer_locked=True` deterministisch `cyborg` (`qwen3.5:4b`).
  - **`@light` Status-Regression (`Send-SimAgentTask.ps1`):** `VerifiedSuccess`, `docker_sandbox_state: "stopped"` (`com.docker.service:Stopped`, `@dark` unberührt).
  - **`@sarah` Status-Regression (`archibald`, `sarah-agent.service: active`):** `Success`, `leitstand_confirmed=True`, `priming_loaded=true`, `gpu_route: cyborg_rtx5060` (`http://192.168.178.145:11434`, `qwen3.5:4b`, `warm_hit: true`, `"Dual-GPU 50/50 Ausgleich"`), `ollama_simracer: "online"`, `ollama_cyborg: "online"`.

</details>

<details>
<summary>1.10 <code>@dark</code> Sandbox-Charakter-Dojo &amp; Portable Pfad-Abstraktion (<code>path_abstraction.py</code>)</summary>

Zur Vorbereitung auf das nächste Hochfahren von `ac-win11-sandbox` kann **`@dark`** ab sofort alle freigegebenen `AgentCharacter`-Profile isoliert im Sandbox-Dojo laden, dual primen und sicher testen — kombiniert mit einer 3-stufigen Pfad-Abstraktion gegen Schnittstellenbrüche beim Wechsel zurück auf reale Hosts ([Handbuch 5.8, Abschnitt `1.6`](./07_charakterbereiche-primen-erstellen-und-verteilen.md)):

- **Portable Pfad-Abstraktion ([`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py)):**
  - `12` hostneutrale Tokens (`{{SHARED_ROOT}}`, `{{AC_ROOT}}`, `{{AC_DOCS}}`, `{{AC_CFG}}`, `{{AC_SETUPS}}`, `{{AC_LOGS}}`, `{{AC_REPLAYS}}`, `{{CHARACTERS_DIR}}`, `{{SKILLS_DIR}}`, `{{MEMORIES_DIR}}`, `{{SCRIPTS_DIR}}`, `{{PYTHON_EXE}}`) über `HOST_PATH_PROFILES` für alle `5` Knoten (`sandbox`, `simracer`, `cyborg`, `strikerpi`, `archibald`).
  - `priming_loader.py` prüft zuerst das HMAC-Manifest v2 gegen die Rohdatei auf Disk und löst `{{TOKEN}}` erst danach im Arbeitsspeicher über `resolve_logical_paths_in_text()` für `host_node` auf (`agent_ollama_tool_runtime.py`, `sarah_worker.py`, `dark_character_dojo.py`).
  - Promotion-Gate `abstract_host_paths_to_tokens()` + `lint_portable_paths()` wandelt Sandbox-/Host-Pfade (`C:\Users\Docker\...`, `\\host.lan\Data\...`, `C:\AssettoCorsa`) verlustfrei in `{{TOKEN}}` um (`remaining_warnings_count: 0`).
- **Sandbox-Dojo für `@dark` ([`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py), verdrahtet in `worker.ps1` &amp; `start_dark_terminal.ps1`):**
  - `character_model.py`, `agent_core_framework.py` und `leitstand_db.py` erlauben `@dark` auf `sandbox` via `allow_sandbox_dojo` das Laden aller **`8`** `approved`-Profile (`sandbox_training_mode: true`), während Produktiv-Agents (`@rick`, `@sarah`, `@light`, `@rig`) strikt an `allowed_hosts` gebunden bleiben (`host_incompatible_blocked`).
  - **Dual-Priming &amp; Ausführungs-Airgap:** `priming_loader.py` kombiniert `@dark`s `:ro`-Isolation in Ebene 1 mit dem Ziel-Priming (`target_character_priming_key`); host-exklusive Tools werden gegen `ollama_schema` + `check_safety_invariants()` als **`sandbox_simulated_dry_run`** (`PASSED_SIMULATION`) simuliert, gefolgt von Auto-Revert (`sandbox_validator`) &amp; `wipe_ephemeral_state()`.
  - **Verifizierte Dojo-Prüfungen (`30.11.2026`, Docker `com.docker.service:Stopped`):**
    - `dark_character_dojo.py list`: `8` Charaktere ladbar, `manifest_verified: true`.
    - `prime-preview` (`vr_rig_specialist`): `sandbox` → `\\host.lan\Data` / `C:\Users\Docker\...` vs. `simracer` → `C:\ac-sandbox\shared` / `C:\Users\Mike\...` (`951/1000` + `2513/3000`, `SINGLE_PASS_STEREO_REAL=0` + `:ro` erhalten).
    - `train` (`vr_rig_specialist`, `qwen3.5:4b` auf `cyborg`): `status: "PASSED_SIMULATION"`, `airgap_mode: "sandbox_simulated_dry_run"`, `chosen_tool: "analyze_vr_telemetry"`, `compact_4b` (`692/700` + `1773/1800`), Auto-Revert + `cleared_memory_keys: 7`.
    - StrikerPi `char-req --dry-run`: `@dark` → `character_assigned` (`sandbox_training_mode: true`), `@rick` → `host_incompatible_blocked`.
    - NTFS `(RX)` ACLs auf `path_abstraction.py` &amp; `dark_character_dojo.py` verifiziert; Change-Freeze-Policies **`17/17 PASS`**, Core Framework **`12/12 OK`**, `leitstand_db` **`9/9 OK`**, `TOTAL_SECRET_LEAKS=0`.

</details>

<details>
<summary>1.11 Verifizierter Autarker Testumlauf &amp; Runtime-Fixes (Ollama, <code>@rig</code>-QA &amp; <code>@sarah</code>)</summary>

Im anschließenden autarken End-to-End-Umlauf über [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) (strikter Verzicht auf direkte Runtime-/Ingest-Aufrufe; Docker/`@dark` weiter `Stopped`) traten drei reale Laufzeit-Bugs hervor, die gezielt per Diff-Freigabe geschlossen und im Gegen-Test nachgewiesen wurden:

- **Behobene Ursachen (`30.11.2026`, `~04:27–04:39 CET`):**
  1. **`host_node`-`NameError` in [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py):** `_execute_runtime_body(...)` fehlte der Parameter `host_node`, während `build_modular_priming(..., host_node=host_node, resolve_paths=True)` darauf zugriff (`host_node` lag nur lokal in `main()`). Dadurch brach der Erstlauf `task_20261130_041908_pmlu` direkt nach dem Routing (`ollama_balance_state` `04:19:12`) vor `POST /api/chat` ab (`Unsupported`). Fix: Parameter `host_node: str = ""` durchgereicht und Fallback `(host_node or (core.host_node ...))` ergänzt.
  2. **Direkt-QA bei `@rig` ([`start_rig_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/rig/start_rig_terminal.ps1)):** `Invoke-RigLightVerification -UseInboxHandshake $false` übergab ein leeres `--approval-id ""`, wodurch PowerShell/CreateProcess das Argument fallen ließ, `light_verifier.py` abbrach und `task_20261130_042852_v2sb` auf `Executed` (`leitstand_confirmed: 0`) blieb. Fix: `Write-RigOutboxResult -SkipCoordLog -OutputPathOverride`, dynamisches `@verArgs` ohne leere `--prompt`/`--approval-id`, `PYTHONUTF8=1`, `handoff_*.json`-Fallback sowie Zusammenführen von `VerifiedSuccess` + `verification` vor dem finalen Outbox-Write.
  3. **`@sarah` LLM-Timeout ([`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py)):** `/api/generate` ohne `think: False` lief beim Erstlauf `task_20261130_042918_lbgv` nach `45 s` ins Timeout (`Notiz/Prompt registriert`). Fix: `keep_alive`-Normierung plus `"think": False` &amp; `"options": {"temperature": 0.2, "num_ctx": 8192, "num_predict": 400}` (mit `HTTPError`-Retry ohne `think`).

| Autarker Durchlauf | Task-ID | Ollama / Balance | Werkzeug &amp; Ergebnis | QA / `leitstand_confirmed` |
| :--- | :--- | :--- | :--- | :--- |
| **`@light`** (Wissensabfrage) | `task_20261130_042803_4zdr` | `cyborg` (`qwen3.5:4b`, `2:2`) | `lookup_system_docs` (`8` Treffer lokal) | `VerifiedSuccess` / **`1`** |
| **`@light` → `@rig`** (Handshake) | `task_20261130_042828_0dgw` | `simracer` (`qwen3.5:9b`, `1,52 s`) | `inspect_display_and_nvidia` (`HISENSE`, RTX 5070 Ti `621.40`) + `ack_by_rig: true` | `VerifiedSuccess` / **`1`** |
| **`@rig` direkt** (Gegen-Test) | `task_20261130_043751_ntid` | `simracer` (`qwen3.5:9b`, `1,25 s`) | `inspect_wheel_ffb_safety` (`4.0 Nm`, Fanatec `True`, `ACTIVE_SESSION_HARD_LOCKED`) + `ack_by_light: true` | `VerifiedSuccess` / **`1`** |
| **`@sarah`** (Gegen-Test Archibald) | `task_20261130_043817_tito` | `simracer_rtx5070ti` (`qwen3.5:9b`, `14,29 s`, `sarah_balance` `1:1`) | Echte Coaching-Empfehlung aus `targets_summary` &amp; Priming (`Priming=True`, `0` Timeout) | `Success` / **`1`** (`VerifiedSuccess`) |
| **`@general` → `@rick`** (StrikerPi) | `task_20261130_043018_e4vk` → `task_20261130_043019` | deterministisch | `edge_relay_and_mqtt_status` (`telemetry_relay`, `mosquitto`, `rick_agent`, `sshd` `active`) | `Success` / **`1`** (`VerifiedSuccess`) |

- **Datenbank- &amp; Hygiene-Nachweis:** StrikerPi `leitstand.db` stieg von `294` (`33` bestätigt) auf **`312` `log_entries`** (**`41` bestätigt**), `ollama_balance_state.json` zählte sauber `50/50` (`simracer: 3 / cyborg: 3` vor Gegen-Test `@rig`), `0` hängende `*.processing`-Dateien, `com.docker.service: Stopped`.

</details>

<details>
<summary>1.12 <code>@dark</code> Live-Rollout in <code>ac-win11-sandbox</code> (HMAC v2, Dojo, Dual-GPU &amp; Leitstand-QA)</summary>

Nach dem Start von `ac-win11-sandbox` (`WIN-54U68T9T2FA`, `ssh ac-sandbox`) wurden die bisher nur auf Host/Repo vorhandenen Änderungen gezielt im Windows-11-Gast ausgerollt und live im laufenden Verbund verifiziert (`30.11.2026`, `~16:02–16:11 CET`), ohne §4-Change-Freeze-Dateien zu verändern:

- **Ausgerollte Gast-Anpassungen &amp; Nicht-§4-Pfad-Härtung:**
  1. **Machine-Umgebungsvariablen &amp; Token-ACL im Gast:** `SIM_SHARED_ROOT=\\host.lan\Data` und `PYTHONUTF8=1` auf `Machine`-Ebene gesetzt; `C:\ProgramData\SimRig\leitstand_api.token` (`65` Bytes) sicher übertragen und per sprachunabhängigen SIDs (`*S-1-5-18:(F)`, `*S-1-5-32-544:(F)`, `Docker:(R)`) verriegelt (`load_leitstand_token() == True`).
  2. **Gast-Pfad-Härtung (`\\host.lan\Data` + `OSError`-Schutz):** In [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) (`_resolve_cli_shared_root`, SHA-256 `5420921B...`) und [`leitstand_protocol.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/leitstand_protocol.py) (`resolve_shared_root`, SHA-256 `B25E6E89...`) `SIM_SHARED_ROOT`, `\\host.lan\Data` sowie `try/except OSError` ergänzt und bit-identisch auf SimRacer deployt (behebt `PermissionError: [WinError 5]` beim Fallback auf `\\192.168.178.68\ac-sandbox\shared` im Gast).
  3. **Gast-Spiegel `C:\Agent-Dark` &amp; Neustart:** Veraltete `29.11.`-Kopien (`runner.ps1`, `start_dark_terminal.ps1`, `worker.ps1`, `dark_character_dojo.py`) im Gast SHA-256-identisch mit `\\host.lan\Data\agents\dark\` abgeglichen (`dark_character_dojo.py` mit `Docker:(RX)`), `AgentTerminal_Dark` neu gestartet (`PID 9248`), `video.ini` geprüft (`1920x1080`, `MODE=DEFAULT`, `FULLSCREEN=0`).
- **Live-Verifikation im Gast (`Checks 5A–5E`, alle bestanden):**
  - **5A (HMAC v2, Priming &amp; Core-Suites):** `verify_character_catalog_integrity` im Gast lieferte `verified: true`, **`hmac_verified: true`**, `count: 8`; `build_modular_priming` (`compact_4b`, `sandbox`) ergab `400/700` Core-Zeichen + `1753/1800` Skill-Zeichen (`manifest_verified: true`, `:ro` &amp; `Change-Freeze` erhalten); `test_agent_core_framework.py` im Gast **`12/12 OK`** (`19.547 s`); `antigravity_safety_policies.py` lokal **`17/17 PASS`**.
  - **5B (`dark_character_dojo.py` im Gast):** `list` (`8` Profile, `manifest_verified: true`), `prime-preview` (`vr_rig_specialist`: `951/1000` + `2513/3000`, `SINGLE_PASS_STEREO_REAL=0`, `sandbox`-Pfade aufgelöst), `train` (`vr_rig_specialist` → `PASSED_SIMULATION` / `sandbox_simulated_dry_run` auf `cyborg qwen3.5:4b`; `setup_and_preset_qa` → `Executed` / `sandbox_native_executed` auf `simracer qwen3.5:9b`), jeweils inkl. Auto-Revert auf `sandbox_validator` und Wipe (`7` bzw. `6` Keys).
  - **5C (Dual-GPU 50/50 &amp; Tool-Runtime im Gast):** `ollama_router.py --agent dark` routete sauber `cyborg` (`5:5`, `qwen3.5:4b`) ↔ `simracer` (`6:5`, `qwen3.5:9b`) sowie `--simulate-5070-lock` deterministisch auf `cyborg` (`6:6`); `agent_ollama_tool_runtime.py --agent dark` meldete `Executed` (`get_sandbox_status`, `manifest_verified: true`, `ephemeral_wiped: true`).
  - **5D (Queue, `@light → @dark` QA &amp; StrikerPi DB):** Direkte Queue `dark_queue_20261130_160853` (`ListCharacters`) lief sauber auf `Success` (`8` Charaktere). Der Handshake `@light → @dark` (`light_dark_status_20261130_161012`, Prompt `"Status in der Sandbox pruefen"`) erreichte **`VerifiedSuccess`** (Stufe A + B `passed: true`, **`leitstand_confirmed: true`**). StrikerPi `leitstand.db` führt `@dark` wieder aktiv (`status: "ok"`, `last_seen_utc: "2026-11-30T15:10:19+00:00"`, gesamt **`324` `log_entries` / `44` bestätigt**); `char-req --agent dark --character vr_rig_specialist --host sandbox --dry-run` liefert `character_assigned` (`sandbox_training_mode: true`).
  - **5E &amp; §4-Hinweise (Change-Freeze gewahrt):** `DarkProcessing=0`, `LightProcessing=0`, `SIMRACER_SECRET_LEAKS=0`. Nebenbefund im Ersttest `light_dark_qa_20261130_160924`: `"Pruefe den Status in der Sandbox"` fiel in `runner.ps1` (`^(?i)status`) ehrlich auf `Unsupported` (`PROMPT_UNIDENTIFIED`), wobei `Resolve-DarkToolMetadata` im Hilfetext auf `InstallModContent` matchte; zudem tragen `memories/sandbox/toolbox.json` noch `29.11.`-Alttexte (`640x360`/Mojibake) — beides bleibt wegen §4 Change-Freeze bis zur separaten Diff-Freigabe unverändert.

</details>

<details>
<summary>1.13 Sandbox-Umbau zur Character Academy (<code>@dark</code>), AC-Autostart-Stopp &amp; Live-Charakteranzeige in Terminals</summary>

* **Autostart-Bereinigung bei Erhalt des Altbestands (`ac-win11-sandbox`):**
  * `C:\AssettoCorsa` (`77,2 GB`) und `docker-compose.yml` blieben gemäß Nutzerentscheidung unverändert erhalten.
  * In [`launch_guest_terminals.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/launch_guest_terminals.ps1) (`SHA256 66FCF507BC59`) wurden `Sandbox_Steam` und `RunCM_GUI` aus der Logon-Startkette entfernt sowie alte Tasks (`Sandbox_Steam`, `RunCM_GUI`, `AgentTerminal_Sarah`) abgemeldet; im Gast blieben `REMAINING_STEAM_CM_TASKS=0` und `RUNNING_STEAM_CM_PROCS=0`, während `AgentTerminal_Dark` (`PID 3400`) aktiv läuft und beim Start `dark_academy_software.py inventory` ausführt.
* **Character Academy Software- &amp; Ausbildungsmodul (`@dark`):**
  * Neu angelegt: [`dark_academy_software.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_academy_software.py) (Python 3.11 stdlib-only, `87B88EC4FF0B` auf SimRacer &amp; Gast `C:\Agent-Dark\`) mit 11-teiligem `ACADEMY_SOFTWARE_CATALOG` (`git`, `vscode`, `uv`, `node`, `python`, `7zip`, `sqlite`, `ffmpeg`, `jq`, `gh`, `blender`) sowie `inventory`, `catalog`, `install [--dry-run]`, `practice` (`C:\Users\Docker\AcademyLab\<character_id>`) und `draft-character` (`training_drafts/`, `approval_status: "pending"`, `{{SHARED_ROOT}}`-Token).
  * In [`start_dark_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_dark_terminal.ps1) und [`worker.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/worker.ps1) wurden die Aktionen `AcademyInventory`, `AcademyCatalog`, `AcademyInstall`, `AcademyPractice`, `AcademyDraftCharacter` sowie `/academy` ergänzt.
  * Live-Nachweise in `ac-sandbox`: `winget v1.29.380`, `installed_count=1` (`Python 3.11.9`), `missing_recommended=[git, vscode, uv, node, 7zip, sqlite, jq]`, `install --package git --dry-run` (`RC=0`), `practice` (`setup_and_preset_qa` mit `python` -> `PASSED_PRACTICE`), `AcademyInventory` Queue-Test (`academy_inv_1796052643` -> `status: Success`, `PROCESSING_COUNT=0`), `draft-character` (`python_git_specialist` -> `pending`, `DRAFT_EXIT=0`).
* **Live-Charakter- &amp; Fähigkeitenanzeige in allen erreichbaren Agenten-Terminals:**
  * Neu angelegt: [`agent_character_panel.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_character_panel.ps1) (`Get-AgentCharacterSnapshot` via UTF-8-`HttpWebRequest` gegen StrikerPi `:8080/api/leitstand/characters` mit Disk-Fallback + `academy_state.json`; `Render-AgentCharacterPanel` mit eigenem Beruf, `[STD]`/`[SWAP!]`/`[ACADEMY-TRAIN]`, Capabilities, Kurzprofil &amp; 6-Agenten-Matrix).
  * Ausgerollt in [`start_dark_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_dark_terminal.ps1), [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1), [`start_rig_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/rig/start_rig_terminal.ps1), [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1), [`labs/Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1), auf StrikerPi in [`general_sim_terminal.py`](../../../strikerpi-hub/general-sim/general_sim_terminal.py) &amp; [`start_rick_terminal.sh`](../../../strikerpi-hub/rick-agent/start_rick_terminal.sh) sowie im Nachgang (`1.14`) auf Archibald in [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh).
  * *(Archibald `@sarah` wurde nach Einschalten des Geräts in Abschnitt `1.14` vollständig nachgezogen — alle `5` Knoten aktuell.)*
* **§4 Change-Freeze-Freigabe, HMAC-v2-Re-Sign &amp; Verifikation (umgesetzt um ~16:43 CET):**
  * Nach ausdrücklicher Nutzerfreigabe wurden alle `5` §4-Zieldateien aktualisiert: [`git-labor/.github/agents/dark.agent.md`](../../.github/agents/dark.agent.md), [`assetto-corsa-content/.github/agents/dark.agent.md`](../../../assetto-corsa-content/.github/agents/dark.agent.md), [`priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/priming_profile.md) (`2026.11.30-v5`, `SHA256 9a87cee5...`), [`toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/toolbox.json) (`version`/`toolbox_version: 2026.11.30-v4`, `14` Tools inkl. `manage_academy_software`, `practice_character_skill`, `draft_character_profile`, `0` Mojibake &amp; `640x360` bereinigt, `SHA256 79a7a0ac...`) und [`sandbox_validator.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/sandbox_validator.json) (`Character Academy &amp; Sandbox-Spezialist`, `9` Capabilities, `14` `toolbox_tool_ids`, `SHA256 50250a15...`).
  * Auf StrikerPi wurde das HMAC-Manifest v2 per `leitstand_db.py char-manifest` neu signiert (`manifest_hmac_sha256: 43eb332736b4ffff5685e758f9afd4772193d362e7febbbd4b73aaf6dc64c879`, `signed: true`, `8+8`, `SHA256 6aacae81...`), `leitstand.db` per `init` aktualisiert, `/api/leitstand/characters` &amp; `/manifest` verifiziert sowie lokal und auf SimRacer mit erhaltenen NTFS-`(RX)`-ACLs bitgleich ausgerollt.
  * **Abschluss-Checks nach §4-Rollout:** `test_agent_core_framework.py` **`12/12 OK`** lokal (`0.089s`) **und** im Gast `ac-sandbox` (`13.574s`); [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) **`17/17 PASS`**; `Render-AgentCharacterPanel -CurrentAgent 'dark'` zeigt live `sandbox_validator (Character Academy &amp; Sandbox-Spezialist) [STD]`.
* **Autonome Standardsoftware-Installation auf `@dark` gestartet (`16:44 CET`):**
  * `8` geordnete Queue-Aufträge (`academy_install_20261130_01_git` bis `_07_vscode` via `InstallSoftware` für `git`, `uv`, `7zip`, `sqlite`, `jq`, `node`, `vscode` sowie `_08_inventory` via `AcademyInventory`) wurden atomar in `C:\ac-sandbox\shared\agents\dark\inbox\` eingereiht.
  * Bereits nach `10 s` arbeitete `AgentTerminal_Dark` (`PID 3400`, `Running`) aktiv an `academy_install_20261130_01_git.json.processing` mit `python` (`PID 10436`) und `winget` (`PID 6176`) im Gast — die Kette läuft vollständig autark auf SimRacer weiter, während `VanstrikeCyborg` heruntergefahren werden kann (`CHANGE_FREEZE_DIFF_VORSCHAU_DARK_ACADEMY_2026-11-30.md` vollständig nachgezogen).

</details>

<details>
<summary>1.14 Archibald-Rollout (<code>@sarah</code> Terminal &amp; Manifest v2) sowie Pitwall UI-Unterscheidung (Archibald vs. Browser)</summary>

* **Verifikation &amp; Nachrollout auf Archibald (`omARCHy`, `192.168.178.98`, `@sarah`):**
  * [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh) (`SHA256 0aef0e28...`, `chmod 755`, LF) wurde um `show_sarah_character_panel` (Abruf `192.168.178.86:8080/api/leitstand/characters`, eigener Beruf + 6-Agenten-Matrix + `academy_state.json`), den Befehl `chars`/`characters` sowie den eindeutigen Terminal-/Fenstertitel **`[HW-TERMINAL] ARCHIBALD // Sarah Pitwall-Coach (@sarah)`** (mit Bannerzeile `[HW-TERMINAL] ARCHIBALD // SARAH PITWALL-COACH (192.168.178.98)`) erweitert und auf Archibald sowie SimRacer synchronisiert.
  * Das neu signierte HMAC-Manifest v2 ([`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json), `SHA256 6aacae81...`) wurde bitgleich nach `/home/archibald/ac-pitwall/memories/characters/character_manifest.sha256.json` (`chmod 444`) übertragen.
  * **Live-Nachweise auf Archibald:** `bash -n start_sarah_terminal.sh` OK; `show_sarah_character_panel` renderte alle `6` Agenten in sauberem UTF-8; `priming_loader.build_modular_priming(..., "sarah", enforce_integrity=True, host_node="archibald")` lieferte **`manifest_verified: True`** (`core_chars: 994`); `sarah-agent.service` `active`.
* **Eindeutige Pitwall-Stationskennzeichnung (`telemetry_relay.py`, Verwechslungsschutz zu Browser-Tabs):**
  * In [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) (`SHA256 d8375255...`) wertet `GET /` (`dashboard(request: Request, station: str = Query(""))`) serverseitig `request.client.host` (inkl. `x-forwarded-for`) gegen `ARCHIBALD_IP` (`192.168.178.98`) aus (`PITWALL_STATION_CTX`), kombiniert mit clientseitiger `applyStationIdentity()`-Erkennung (`display-mode: standalone|fullscreen`, `document.fullscreenElement`, `?station=archibald|browser`) und hohem WCAG-Kontrast (`forced-colors: active`-Fallback, Icon + Text + Rahmen):
    * **Archibald Hardware-Pitwall (Workspace 1, Chromium `--app` Fullscreen):** Cyan-/Smaragd-Rahmen (`border: 2px solid #22d3ee`), Titel **`📟 ARCHIBALD Pitwall Hub v2 (192.168.178.98)`**, Brand **`ARCHIBALD // HW-PITWALL`** und Pill **`📟 ARCHIBALD HARDWARE-STATION · 192.168.178.98 (HW-TOUCH)`**.
    * **Regulärer Browser-Tab (z. B. Laptop `VanstrikeCyborg` oder normaler Browser-Tab):** Bernstein-Rahmen links (`#f59e0b`), Titel **`🌐 Browser-Pitwall // StrikerPi Hub v2`**, Brand **`STRIKERPI // BROWSER-PITWALL`** und Pill **`🌐 BROWSER-ANSICHT (Remote-Browser · &lt;IP&gt; · nicht Archibald)`** bzw. `Browser-Tab auf Archibald · nicht App-Pitwall`.
  * Nach `systemctl restart telemetry-relay.service` (`active`, `17` StrikerPi-Unittests `OK`) und Clean-Refresh beider Archibald-Fenster via `launch_pitwall.sh` bestätigte `hyprctl clients -j` auf Archibald live:
    * Workspace `1` (`chrome-192.168.178.86__-Default`, `fullscreen: 2`): `📟 ARCHIBALD Pitwall Hub v2 (192.168.178.98)` (`ARCHIBALD_WEB_CTX` `clientIp == archibaldIp == "192.168.178.98"`).
    * Workspace `2` (`sarah-pitwall` / `foot`, `PID 51401`): `[HW-TERMINAL] ARCHIBALD // Sarah Pitwall-Coach (@sarah)`.
    * Remote-Check ab `VanstrikeCyborg`: `CYBORG_WEB_CTX` `clientIp: "100.95.101.63"` (Browser-Modus bestätigt).

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — Host-4K-Replay (`Desktop` vs. `VR`) mit `@light` testen:**
   Starte ein Replay über `@light LaunchHostReplay` (Standard `Desktop`), kontrolliere im Pitwall `/api/ollama/gpus?refresh=1`, dass `qwen3.5:9b` im VRAM bleibt (`unload_recommended = false`) und verifiziere nach `StopHostReplay` die rückgesicherten SHA-256-Prüfsummen von `video.ini`, `race.ini` und `vr_tweaks.ini`.
2. **Aufgabe 2 — P1-Historien-Idempotenz prüfen:**
   Prüfe auf dem SimRacer-Share in `agent_comm_history.jsonl`, dass alle `comm_key`-Einträge eindeutig sind (`TOTAL == UNIQUE`) und nach einem Neustart von `start_general_terminal.ps1` keine Duplikate entstehen.
3. **Aufgabe 3 — Agenten-Doku-API testen:**
   Frage `http://192.168.178.86:8080/api/docs/search?q=LaunchHostReplay+keep_alive&limit=5` ab und lies den Abschnitt `1.2` gezielt über `/api/docs/read`.
4. **Aufgabe 4 — HMAC-Manifest v2 &amp; 50/50 Dual-GPU-Balance verifizieren:**
   Prüfe `GET http://192.168.178.86:8080/api/leitstand/characters/manifest` auf `version == 2` (`8` Characters + `8` Priming-/Skill-Dateien) und kontrolliere mit `ollama_router.py` (normal vs. `--simulate-5070-lock`), dass im Normalbetrieb `SimRacer 9B` und `Cyborg 4B` ausgewogen bedient werden, unter `LIVE_RACE` aber `100 %` auf `cyborg` (`qwen3.5:4b`) geschaltet wird.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Change-Freeze Diff-Vorschau (30.11.):** [CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md) · [CHANGE_FREEZE_DIFF_VORSCHAU_DARK_ACADEMY_2026-11-30.md](./CHANGE_FREEZE_DIFF_VORSCHAU_DARK_ACADEMY_2026-11-30.md)
* **Character Academy &amp; Live-Panel (`@dark`, `@sarah` &amp; Verbund):** [`dark_academy_software.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_academy_software.py) · [`agent_character_panel.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_character_panel.ps1) · [`launch_guest_terminals.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/launch_guest_terminals.ps1) · [`start_sarah_terminal.sh`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/start_sarah_terminal.sh) · [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) · [`general_sim_terminal.py`](../../../strikerpi-hub/general-sim/general_sim_terminal.py) · [`start_rick_terminal.sh`](../../../strikerpi-hub/rick-agent/start_rick_terminal.sh) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)
* **Verbund &amp; Testläufe (`T1`–`T7`):** [06_agentenverbund-kommunikation-und-testlaeufe.md](./06_agentenverbund-kommunikation-und-testlaeufe.md)
* **Charakter-Handbuch (Primen, Erstellen, Rollout &amp; Matrix):** [07_charakterbereiche-primen-erstellen-und-verteilen.md](./07_charakterbereiche-primen-erstellen-und-verteilen.md)
* **Priming &amp; Orchestrierung (Modul 5.4):** [04_agenten-trainieren-primen-und-orchestrieren.md](./04_agenten-trainieren-primen-und-orchestrieren.md)
* **Forensischer Bericht (29.11.):** [ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)
* **SimRacing-Praxisbetrieb:** [simracing-agenten-praxisbetrieb-und-workflows.md](../../../assetto-corsa-content/docs/03_agenten_system/simracing-agenten-praxisbetrieb-und-workflows.md)
* **Modular-Priming &amp; HMAC-Manifest v2:** [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) · [`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py) · [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) · [`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py) · [`test_agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/test_agent_core_framework.py) · [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) · [`vr_frametime_diagnostics.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vr_frametime_diagnostics.md) · [`setup_preset_qa.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/setup_preset_qa.md) · [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) · [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py)
* **Host-Replay &amp; Watchdog:** [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) · [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) · [`start_rig_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/rig/start_rig_terminal.ps1) · [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1)
* **P1-History, Router &amp; Pitwall-Worker:** [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) · [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`rig_ollama_vr_analyzer.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_ollama_vr_analyzer.py) · [`ollama_gpu_profiles.json`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_gpu_profiles.json)
* **StrikerPi Hub &amp; Leitstand:** [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) · [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`T1–T6 PASS` · `Host-4K-Replay 119,98 FPS` · `Session-1 Fokus (Prio 4)` · `keep_alive=-1` · `Desktop-Replay != VR-Lock` · `Pitwall VRAM Kalibrierung` · `SHA-256 Restore` · `P1 Dedup 489->230` · `T2a 0 Drops / 3 Hebel` · `66 Links bereinigt` · `2-Stufen-Priming` · `HMAC-Manifest v2 (8+8)` · `50/50 Dual-GPU (3:3)` · `NTFS (RX) + Change-Freeze` · `@dark Dojo + {{TOKEN}} Pfade` · `17/17 + 12/12 + 9/9 PASS` · `Autarker 5-Agenten-Umlauf (leitstand.db 312/41)` · `@dark Live-Rollout (leitstand.db 324/44)` · `@dark Character Academy (winget v1.29.380, AC-Autostart 0)` · `Live-Charakterpanel (alle 5 Knoten / [STD]/[SWAP!]/[ACADEMY-TRAIN])` · `§4 Dark Academy umgesetzt (HMAC 43eb3327, 12/12 Host+Gast)` · `Autarke 7-Tool-Queue aktiv` · `Archibald HW-Pitwall vs. Browser-Ansicht`

- **Merksatz 1:** Ein Desktop-4K-Replay mit dauerhaft geladenem `qwen3.5:9b` (`5.622 MiB`) läuft auf der RTX 5070 Ti bei **`108–120 FPS`** und **`1,76 s` Parallel-Inferenz** stabil (`2,9 GiB` frei) — entladen wird Ollama nur bei **SteamVR (`OPENVR`)** oder **Live-Rennen**.
- **Merksatz 2:** Gegen Session-0-Hintergrundstarts hilft ausschließlich explizite Session-1-Fokussierung (`Bring-HostWindowToForeground`, Priorität `4`), und KI-VR-Befunde müssen immer gegen echte Konfigurationsdateien sowie `vrcompositor`/`vrmonitor`-Abschlussstatistiken verifiziert werden (`0` Drops schlägt `AcquireSync`-Warnrauschen).
- **Merksatz 3:** Durch **2-Stufen-Modular-Priming (`priming_loader.py`)** + **HMAC-Manifest v2 (`8` Characters + `8` Priming-/Skill-Dateien)** passen harte Sicherheits-Invarianten (`SINGLE_PASS_STEREO_REAL=0`) selbst in `4B`-Prompts (`compact_4b`), während `ollama_router.py` und `sarah_worker.py` im Normalbetrieb **`50/50`** über SimRacer `9B` und Cyborg `4B` balancieren und unter `LIVE_RACE` hart auf `0 %` SimRacer-Last abriegeln.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Letztstand 30.11.</a></div>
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
<li>├─ <a href="../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T6</a></li>
<li>├─ <a href="../05_Agents/ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md">Forensik 29.11. (L1–L8 &amp; Q1–Q6)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Letztstand 30.11. (T1–T6, Host-4K &amp; Dedup)</a></li>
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
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
