> **Thema:** System- & Architektur-Änderungen vom 29.11.2026 — Archibald Chromium API-Fix, Dual-GPU-NVMe-Umzug, Terminal-DECSTBM & 50-ms-Handshake, Sandbox UTF-8 & CM-Replay-Grafikstufen (`step0`–`step3`), Agenten-Doku-Schnittstelle (`/api/docs/*`) & NotebookLM-Audiobericht
> **Autor:** Michael Stürmer
> **Datum:** 29.11.2026 *(Stand nach Live-Tests auf SimRacer, Sandbox, Archibald & StrikerPi)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ Stand 28.11.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Letztstand 29.11. (Sandbox Grafikstufen, CM-Start, Doku-API & Dual-GPU/Terminal-Ausbau)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md)** *(aktuell)*
- 🎙️ **[NotebookLM Audio-Bericht 29.11.](./NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md)** *(flache Podcast-Quelle)*
- [Stand 28.11. (Labs 06/07, `.kn5`-Repair, VR-Logs & Workspace-Cleanup)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md)
- [Stand 27.11. (Host/Sandbox, Pitwall & Auto-Dual-GPU)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-27.md)
- [Stand 26.11. (Dual-GPU Ollama, Registry & SQLite Leitstand-DB)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md)
- [Stand 25.11. (Architektur v5, Toolbox & Pitwall v2.1)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-25.md)

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code & MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die vollständige System- und Infrastruktur-Härtung vom **29.11.2026** über alle 5 Netzwerkknoten (`VanstrikeCyborg`, `SimRacer`, `ac-win11-sandbox`, `Archibald`, `StrikerPi`) nachvollziehen.
* Verstehen, weshalb `ac-win11-sandbox` im CPU-Software-Rasterizer (`VirtIO GPU` / D3D11 WARP) läuft, warum Mod-Replays wie `rss_gtm_bayer_i6_evo` @ `fn_nurburgring` zwingend **Content Manager (`AppIdStarter`) + CSP Core (`general.ini ENABLED=1`)** benötigen und welche Grafikparameter **live im Betrieb (`IS_LIVE__`)** vs. nur mit **Neustart** übernommen werden.
* Die Funktionsweise der neuen **Agenten-Dokumentationsschnittstelle** (`build_docs_knowledge_index.py`, `doc_knowledge_interface.py`, `Search-AgentDocs.ps1`, Pitwall `/api/docs/*`, Tool `lookup_system_docs`) inklusive Kontext-Budget-Steuerung anwenden.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Archibald Chromium-Kiosk: API-Key-Meldung sauber unterdrückt</summary>

Auf `Archibald (192.168.178.98)` blendete `chromium 158.0.8127.88-2` beim Start der Pitwall-Kiosk-Oberfläche die Warnleiste *"Google API keys are missing. Some functionality of Chromium will be disabled."* ein, weil kein Dummy-Platzhalter im Prozess-Environment ankam.

- **Umgesetzte Lösung (ohne echten Google-API-Key):**
  - `~/.config/environment.d/chromium-pitwall.conf`
  - `~/.config/hypr/hyprland.lua` (`hl.env` vor `autostart` registriert)
  - `~/ac-pitwall/launch_pitwall.sh`
- Alle drei Stellen setzen konsistent:
  `GOOGLE_API_KEY=no`, `GOOGLE_DEFAULT_CLIENT_ID=no`, `GOOGLE_DEFAULT_CLIENT_SECRET=no`.
- **Live-Verifikation:** Im neugestarteten Kiosk-Prozess (`PID 69813`, Crashpad `PID 69824`) über `/proc/69824/environ` bestätigt; Warnbalken tritt nicht mehr auf.

</details>

<details>
<summary>1.2 Dual-GPU Ollama: NVMe-Umzug, OS-VRAM-Transparenz &amp; Symmetrie</summary>

Auf `SimRacer (192.168.178.68)` wurden alle Ollama-Modelle (`21,943 GB`) von `D:\OllamaModels` auf die schnellere NVMe-SSD `C:\OllamaModels` verlagert (`75,1 MB/s` Transferrate).

- **VRAM- &amp; Node-Transparenz (`telemetry_relay.py` &amp; `ollama_gpu_profiles.json`):**
  - Sowohl `SimRacer RTX 5070 Ti (16 GB)` als auch `VanstrikeCyborg RTX 5060 (8 GB)` melden nun symmetrisch OS-VRAM-Reservierungen (`os_reserved_mb`), freie Kapazität sowie `unload_recommended`.
- **Worker-Routing (`ollama_router.py`, `sarah_worker.py`):**
  - `qwen3.5:4b` / `qwen3.5:9b` mit automatischem `gemma4`-Fallback; alle 6 `agent_llm_backends` stehen auf `inherit` (`active_node: "dual"`).

</details>

<details>
<summary>1.3 Agenten-Terminals: DECSTBM-Header, Auto-Start &amp; 50-ms-Handshakes</summary>

Alle Konsole-Wrapper (`start_{dark,light,rig,general}_terminal.ps1`, `agent_terminal_feedback.ps1`, `start_sarah_terminal.sh`, `start_rick_terminal.sh`, `general_sim_terminal.py` sowie `telemetry_relay.py`) wurden auf einheitliches Verhalten gehärtet:

- **Feste ASCII-Kopfzeilen (`DECSTBM`):** Scroll-Region schützt den Banner-Header bei beliebiger Fenstergröße; Umstellung auf einfache Anführungszeichen verhindert PowerShell-Escaping-Verlust.
- **Auto-Ensure (`POST /api/agents/ensure`):** Worker werden bei Bedarf automatisch interaktiv gestartet (`AgentTerminal_Dark` per `Start-ScheduledTask` sichtbar in `SessionId 1`, `PID 5732` statt unsichtbarem Session-0-Worker).
- **Atomarer 50-ms-Handshake (`Write-AgentJsonAtomic`, `Read-ClaimedAgentJson`, `Wait-AgentIdleOrQueueWakeup`):**
  - Verifizierte Burst- und Latenzwerte: `BURST_GENERAL=3/3` in `3150 ms` (`3/3` in History protokolliert), `FASTPROBE_GENERAL=933 ms`, `FAST_DARK=4831 ms`.
  - Hinweise zu `CYBORG_IPS`: Da `192.168.178.145` aus Sicht von StrikerPi `Host key verification failed` liefert, startet `@general` stabil über `SimRacer (192.168.178.68)`.

</details>

<details>
<summary>1.4 Docker-Sandbox (`@dark`): UTF-8-Fix gegen 1,6-GB-Blähung &amp; progressive Grafikstufen (`step0`–`step3`)</summary>

In der Windows-11-Sandbox (`ac-win11-sandbox`) traten drei zusammenhängende Grafik- und Startprobleme auf:

1. **OutOfMemory durch ANSI-Encoding-Fehler in `runner.ps1`:** `Set-IniSectionKey` / `Remove-IniSectionKey` schrieben `graphics_adjustments.ini` mit PowerShell-Standardencoding um und erzeugten durch Mojibake-Schleifen eine **1,6-GB-Datei** (`OutOfMemoryException`). Ersetzt durch `Set-IniFileSections` auf Basis von `[System.Text.UTF8Encoding]::new($false)` (`UTF-8` ohne BOM) + bereinigtem Backup (`backup_pre_sandbox_gfx_20261129`, Resultat `3158` Bytes). Außerdem prüft `bootstrap-guest.ps1` beim `[1/4]` `diskpart`-Schritt sauber `< 150 GB` (`SANDBOX_C_GB=159,75`, `SKIP_150_COND=True`).
2. **CPU-WARP-Diagnose (`VirtIO GPU` ohne GPU-Passthrough):** `acs.exe` rechnet in der Sandbox rein auf **Microsoft D3D11 WARP** über 4 QEMU-vCPUs (Host-Prozessauslastung bis `395–418 %` Container-CPU). Ursprüngliches `1280x720` (`RenderScale=55 %`) + `SW_MAXIMIZE` (`1056x594`) + `SHADOW_MAP_SIZE=0` (von CSP still auf `2048` Pixel mit `splits=3` angehoben) lieferte nur **`0,66 FPS`** (`4` Frames in `6,03 s`) bei `128,3 s` Ladezeit.
3. **Warum `CSP=0` &amp; direkter `acs.exe`-Start fehlschlugen:**
   - Tests mit `general.ini [BASIC] ENABLED=0` und direktem `acs.exe`-Start ohne `Content Manager` führten beim BMW-Nordschleife-Replay (`rss_gtm_bayer_i6_evo` @ `fn_nurburgring`) zu **`0,0 FPS` und „Keine Rückmeldung“ nach über 5 Minuten Ladezeit**, weil Car und Strecke CSP-Erweiterungen (`Replay.lua`, `ext_config.ini`) sowie den `NEW_KN5_LOADER` voraussetzen und `Content Manager` wesentliche Pre-Launch-Schritte (`PatchBaseDataUpdater`, `CarRaceTextures`, `AppIdStarter` aus `C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\`) übernimmt.
   - Ebenso blockierte das pauschale Deaktivieren von CSP-Basis-UI/Behaviour-Modulen (`gui.ini`, `taskbar.ini`, `small_tweaks.ini`, `new_behaviour.ini`) den Grid-Build (`BUILDING GRID FOR PERFORMANCE`). Erst der gezielte Mittelweg — **Start über Content Manager (`AppIdStarter`) + aktives CSP Core (`general.ini ENABLED=1`, `NEW_KN5_LOADER=1`) + `gui.ini=1`/`taskbar.ini=1` + `SHADOW_MAP_SIZE=-1` (loggt real `Changing shadow resolution: 0, splits=3`) + `-NoMaximize` (`SW_RESTORE=9`) + Deaktivieren schwerer Grafik-FX (`smart_shadows`, `weather_fx`, `extra_fx`, `grass_fx`, `reflections_fx`, `lighting_fx`, `particles_fx`, `rain_fx`, `smart_mirror`, `tyres_fx`, `brakedisc_fx`, `windscreen_fx`, `surfaces_fx`, `shadowed_wheels`, `fake_shadows_fx`, `colorful_shadowing`, `vr_tweaks`, `nice_screenshots`, `skidmarks_fx`)** — reduzierte die Ladezeit (`Sim::Sim`) von **`128,3 s` auf `30,4 s`** (`4,2x` schneller) und steigerte die Live-Replay-Bildrate in `step0` (im Anschluss von `runner.ps1` `Get-SandboxGraphicsTierSpecs` als **`1920x1080` Borderless mit `RenderScale 0.45..1.00`** vereinheitlicht; erste `640x360`-Benchmarks maßen **`2,69 FPS`** bzw. `14` Frames in `5,2 s` — **`4,1x`** gegenüber `0,66 FPS`, physische Grenze des 4-vCPU-WARP-Software-Rasterizers ohne GPU-Passthrough).

**Aktuelle abgestufte Grafikleiter (`runner.ps1` -> `Get-SandboxGraphicsTierSpecs`):**

| Stufe / Alias | Auflösung &amp; Render-Scale | CSP Core &amp; Schatten | Deaktivierte / Aktive FX | Zweck |
| :--- | :--- | :--- | :--- | :--- |
| **`step0`** (`sandbox_stream`) | `1920x1080` Borderless, `NoMaximize`, `SCALE=0.45` (~`864x486`) | `ENABLED=1`, `SHADOW_MAP_SIZE=-1` (`0` px) | Schwere FX=`0`, `WORLD_DETAIL=0`, `AASAMPLES=0`, `ANISOTROPIC=0`, `GuiTweaks=1` | Maximal flüssige CPU-WARP-Baseline |
| **`step1`** | `1920x1080` Borderless, `NoMaximize`, `SCALE=0.60` (~`1152x648`) | `ENABLED=1`, `SHADOW_MAP_SIZE=-1` (`0` px) | Schwere FX=`0`, `WORLD_DETAIL=1`, `AASAMPLES=0`, `MIP_LOD_BIAS=1`, `GuiTweaks=1` | Größeres/schärferes Bild bei minimaler Renderlast |
| **`step2`** | `1920x1080` Borderless, `NoMaximize`, `SCALE=0.75` (~`1440x810`) | `ENABLED=1`, `SHADOW_MAP_SIZE=512` | `WORLD_DETAIL=1`, `ANISOTROPIC=2`, `SkidFx=1`, `GuiTweaks=1` | Moderate Schärfe &amp; Basisschatten |
| **`step3`** | `1920x1080` Borderless, `NoMaximize`, `SCALE=1.00` (Nativ) | `ENABLED=1`, `SHADOW_MAP_SIZE=1024` | `WORLD_DETAIL=2`, `ANISOTROPIC=4`, `LightFx=1`, `SkidFx=1`, `GuiTweaks=1` | Maximale Sandbox-Vorschauqualität |

</details>

<details>
<summary>1.5 Live-Befunde: Hot-Reload ohne Neustart &amp; Telemetriedaten im Replay</summary>

Alle Angaben wurden direkt über Python Shared-Memory (`Local\acpmf_graphics`, `Local\acpmf_physics`, `Local\acpmf_static`) in `Session 1` sowie über `custom_shaders_patch.log` verifiziert:

1. **Welche Grafikeinstellungen greifen live OHNE `acs.exe`-Neustart?**
   - **Live hot-reload-fähig (`IS_LIVE__` bei `CSP ENABLED=1`):** Änderungen in `Documents\Assetto Corsa\cfg\extension\graphics_adjustments.ini` wie `[RENDER_SCALE] SCALE` (`0.55` -> `0.25` oder `0.50` -> `0.25`), `[LODS] CARS_DISTANCE_MULT` / `TRACK_DISTANCE_MULT`, `[VISIBLE_CARS]` und `[SHADER_REPLACEMENTS]` werden **binnen ~1–2 s ohne Neustart** übernommen (`custom_shaders_patch.log`: `Reloading only: Graphics Adjustments`, `Resize buffers: 320x180 -> 160x90`, `Creating render target`).
   - **Erfordern zwingend einen `acs.exe`-Neustart (`LaunchSession`):** Kunos `video.ini` (`WIDTH`, `HEIGHT`, `FULLSCREEN`, `SHADOW_MAP_SIZE`, `WORLD_DETAIL`, `POST_PROCESS`, `CUBEMAP`, `MIRROR`), `extension\general.ini [BASIC] ENABLED`, `[FSR]` sowie `TREES_DISTANCE_MULT` (`requires restart`).
2. **Auf welche Telemetriedaten hat man während eines Replays Zugriff?**
   - **`acpmf_static`:** Vollständig befüllt (`smVersion: 1.7`, `acVersion: 1.16.4`, `carModel: rss_gtm_bayer_i6_evo`, `track: fn_nurburgring`, `numberOfCars: 1`).
   - **`acpmf_graphics`:** Aktiv mit `status = 1` (`AC_REPLAY`), `packetId` (zählt gerenderte Frames -> Basis für `runner.ps1 -Action MeasureFps`), `currentTime`, `iCurrentTime` (ms), `distanceTraveled` (m) und `replayTimeMultiplier` (`1.0`). Geschwindigkeiten lassen sich per Δdistance / Δt näherungsweise ableiten; `carCoordinates` blieben in diesem Replay `[0, 0, 0]`.
   - **`acpmf_physics`:** Bleibt im AC-Replay-Modus **genullt (`packetId: 0`, `gas: 0`, `brake: 0`, `gear: 0`, `rpm: 0`, `speedKmh: 0`)**, da während der Wiedergabe einer `.acreplay`-Datei keine Echtzeit-Physikschleife läuft.

</details>

<details>
<summary>1.6 Wissensvermittlung an `@dark` (`priming_profile.md` &amp; `toolbox.json`)</summary>

Ohne Verletzung des `AGENTS.md` §4 Change-Freeze (`dark.agent.md` blieb unberührt) wurden die operativen Runtime-Dateien für `@dark` aktualisiert:

- **`ac-sandbox/shared/memories/sandbox/priming_profile.md` (`2026.11.29-v3`):** Kompakter Primer in den ersten 800 Zeichen (damit Ollama `qwen3.5` mit kurzem System-Budget ihn immer sieht) zu `step0`–`step3`, `NoMaximize`, Content-Manager-Startpflicht für Mod-Replays, Hot-Reload vs. Restart sowie `MeasureFps`.
- **`ac-sandbox/shared/agents/dark/runner.ps1` &amp; `start_dark_terminal.ps1`:** Neue Aktion `-Action MeasureFps` (`Measure-SandboxReplayFps`), parametrisiertes `Optimize-SandboxVideoAndCsp -Tier`, CM-Replay-Launch (`RunCM_Replay` mit Steam-Root-Pfad) sowie `Bring-ProcessWindowToForeground -NoMaximize`.
- **Toolboxes (`sandbox` &amp; alle 5 `host/*` auf SimRacer):** `apply_sandbox_preset` akzeptiert `step0`–`step3`; `lookup_system_docs` ergänzt (`sandbox`: `11/12` Tools, `light`: `8`, `rig`: `9`, `general`: `4`, `sarah`: `4`, `rick`: `3` — alle innerhalb des Cyborg-Budgets `<= 12`).

</details>

<details>
<summary>1.7 Neue Agenten-Dokumentationsschnittstelle (`Doku-Schnittstelle` &amp; `/api/docs/*`)</summary>

Damit alle lokalen Ollama- und Gemini-Agenten (`32K`/`64K` bzw. `8K–16K` Runtime-Kontext) Systemwissen jederzeit selbständig und kontextschonend nachladen können, existiert nun eine dreistufige Schnittstelle (`index` -> `search` -> `read`):

1. **Indexer (`ac-sandbox/shared/scripts/build_docs_knowledge_index.py`):** Indiziert `git-labor/Doku/`, `git-labor/README.md`, `assetto-corsa-content/docs/`, `ac-sandbox/shared/memories/` &amp; `agents/README.md`, `strikerpi-hub/README.md` &amp; `BIBLIOTHEKS_ORGANISATION_LEITFADEN.md`, entfernt `DOKU-MINIMAP`/`DOKU-SUBNAV`-HTML/CSS und zerlegt Kapitel in handliche Abschnitte (`max. 3400 Zeichen`) -> `docs_index.json` + `docs_sections.json`.
2. **CLI &amp; PowerShell (`doc_knowledge_interface.py`, `Search-AgentDocs.ps1`):** Läuft sowohl offline über `\\host.lan\Data\docs_knowledge` / lokal als auch per HTTP-Fallback gegen StrikerPi `:8080`.
3. **StrikerPi Pitwall REST-API &amp; Leitstand-CLI (`telemetry_relay.py`, `general_sim_terminal.py`):**
   - `GET /api/docs/index?category=...&amp;limit=...`
   - `GET /api/docs/search?q=...&amp;category=...&amp;limit=...`
   - `GET /api/docs/read?doc=...&amp;section=...&amp;max_chars=...`
   - Im `general-sim>`-Terminal direkt nutzbar via `docs index`, `docs search <begriff>` und `docs read <doc> [section]`.
4. **Ollama-Runtime-Tool (`lookup_system_docs` in `agent_ollama_tool_runtime.py`):** Jeder Agent mit aktiviertem `lookup_system_docs` kann Doku-Abschnitte direkt per Tool-Call (`index`/`search`/`read`) oder heuristischem Fallback nachladen (`test_doc_knowledge_interface.py`: `3/3 OK`).

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — Grafikstufen-Test &amp; Hot-Reload nachvollziehen:**
   Prüfe in der Sandbox mittels `runner.ps1 -Action ApplyPreset -Target step1` und anschließendem `LaunchSession`, wie `video.ini` &amp; `MeasureFps` reagieren, und teste bei laufendem Replay eine Live-Änderung von `graphics_adjustments.ini` (`RENDER_SCALE`) im `custom_shaders_patch.log`.
2. **Aufgabe 2 — Doku-Schnittstelle über API &amp; Python-CLI testen:**
   Frage die neue Schnittstelle über `python doc_knowledge_interface.py --action search --query "Hot-Reload step0"` oder per `curl "http://192.168.178.86:8080/api/docs/search?q=step0"` ab und lade den Abschnitt `1.5` gezielt mit `--action read` nach.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* [`NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md`](./NOTEBOOKLM_AUDIO_BERICHT_2026-11-29.md) *(Flacher Audiobericht für NotebookLM)*
* [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md`](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md) · [`05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md`](../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
* [`PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md`](./PITWALL_STEUERUNG_UND_FUNKTIONSREFERENZ_NOTEBOOKLM.md)
* [`ac-sandbox/shared/agents/README.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/README.md) · [`strikerpi-hub/README.md`](../../../strikerpi-hub/README.md)
* [`build_docs_knowledge_index.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py) · [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Chromium API-Key=no` · `NVMe C:\OllamaModels` · `DECSTBM Terminals` · `50-ms-Handshake` · `UTF-8 INI ohne BOM` · `CM + CSP Core Pflicht` · `step0..step3 WARP` · `Hot-Reload graphics_adjustments.ini` · `Replay physics=0` · `/api/docs/* + lookup_system_docs`

- **Merksatz 1:** Mod-Replays in `ac-win11-sandbox` müssen zwingend über **Content Manager (`AppIdStarter`) mit aktivem CSP Core (`general.ini ENABLED=1`)** gestartet werden; `1920x1080` Borderless mit `RenderScale=0.45`, `Shadows=-1`, `gui.ini=1`, `-NoMaximize` und das Abschalten schwerer Grafik-FX verhindern Standbilder bei minimaler CPU-WARP-Last.
- **Merksatz 2:** Die zweistufige Doku-Schnittstelle (`docs_index.json` + `/api/docs/*` + `lookup_system_docs`) hält kleine lokale Ollama-Kontexte schlank und macht trotzdem die gesamte Systemdoku jederzeit exakt nachladbar.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md">Letztstand 29.11.</a></div>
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
<li>├─ <a href="../05_Agents/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">06 • Multi-Workspace Netzwerk &amp; 7-Rollen-Verbund</a></li>
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md">Stand 28.11. (Labs 06/07, Cleanup &amp; KN5-Fix)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md">Letztstand 29.11. (Sandbox step0–3, Doku-API &amp; Terminals)</a></li>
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
