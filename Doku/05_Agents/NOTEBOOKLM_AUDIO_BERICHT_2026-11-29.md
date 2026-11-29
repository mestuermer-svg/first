# Systembericht & Audio-Zusammenfassung (29.11.2026) – Archibald Chromium-Fix, Terminal-Härtung, Sandbox-Grafikstufen (`step0`–`step3`), Hot-Reload & Agenten-Doku-Schnittstelle

> **Zweck dieses Dokuments:** Kompakte, flache Gesamtdarstellung für **Gemini NotebookLM (Audio Overview / Podcast-Zusammenfassung)** über alle am **29.11.2026** analysierten Ursachen, Messergebnisse und umgesetzten Architekturänderungen über alle fünf Knoten (`VanstrikeCyborg`, `SimRacer`, `ac-win11-sandbox`, `Archibald` und `StrikerPi`).

---

## 1. Archibald Chromium-Kiosk: API-Key-Warnung sauber beseitigt

Auf dem Pitwall-Client `Archibald (192.168.178.98)` meldete Chromium (`158.0.8127.88-2`) beim Kiosk-Start dauerhaft *"Google API keys are missing. Some functionality of Chromium will be disabled."* Ursache war, dass die Unterdrückungsvariablen nicht im Start-Environment des Kiosk-Prozesses ankamen.

- **Umsetzung ohne echten API-Schlüssel:** In `~/.config/environment.d/chromium-pitwall.conf`, in `~/.config/hypr/hyprland.lua` (`hl.env` vor `autostart`) sowie in `~/ac-pitwall/launch_pitwall.sh` wurden `GOOGLE_API_KEY=no`, `GOOGLE_DEFAULT_CLIENT_ID=no` und `GOOGLE_DEFAULT_CLIENT_SECRET=no` konsistent hinterlegt.
- **Ergebnis:** Nach Neustart von Chromium (`PID 69813`, Crashpad `PID 69824`) über `/proc/69824/environ` bestätigt; Kiosk läuft warnfrei.

---

## 2. Dual-GPU Ollama: NVMe-Umzug, OS-VRAM-Transparenz & Parity

- **NVMe-Migration auf SimRacer:** `21,943 GB` Ollama-Modelle wurden mit `75,1 MB/s` von `D:\OllamaModels` auf `C:\OllamaModels` (NVMe) verschoben, um Kaltstart- und Swap-Latenzen zu minimieren.
- **Symmetrische Telemetrie (`telemetry_relay.py`, `ollama_gpu_profiles.json`):** Sowohl die `RTX 5070 Ti (16 GB)` auf `SimRacer` als auch die `RTX 5060 (8 GB)` auf `VanstrikeCyborg` melden nun OS-VRAM-Reservierungen (`os_reserved_mb`) und `unload_recommended`.
- **Worker-Routing (`ollama_router.py`, `sarah_worker.py`):** Läuft stabil mit `qwen3.5:4b` / `qwen3.5:9b` und `gemma4`-Fallback; alle 6 `agent_llm_backends` stehen im Pitwall-Betrieb auf `inherit` (`active_node: "dual"`).

---

## 3. Agenten-Terminals: Feste ASCII-Header (`DECSTBM`), Auto-Ensure & 50-ms-Handshakes

- **Saubere Konsolen über alle Plattformen:** `agent_terminal_feedback.ps1`, `start_{dark,light,rig,general}_terminal.ps1`, `start_sarah_terminal.sh`, `start_rick_terminal.sh` und `general_sim_terminal.py` erhielten `DECSTBM`-Scroll-Regionen zur Fixierung der ASCII-Banner sowie einfache PowerShell-Anführungszeichen gegen Zeichenverlust.
- **Sichtbare Session-1-Ausführung & Auto-Ensure:** Über `POST /api/agents/ensure` werden schlafende Worker automatisch geweckt; in der Docker-Sandbox wurde `AgentTerminal_Dark` gezielt vom versteckten Session-0-Worker (`PID 9636`) in die interaktive Desktop-Session (`SessionId 1`, `PID 5732`) überführt.
- **Atomarer 50-ms-Handshake:** Durch `Write-AgentJsonAtomic`, `Read-ClaimedAgentJson` und `Wait-AgentIdleOrQueueWakeup` reduzierten sich die Poll-Latenzen massiv (`BURST_GENERAL=3/3` in `3150 ms` inkl. `3/3` History-Protokollierung, `FASTPROBE_GENERAL=933 ms`, `FAST_DARK=4831 ms`). StrikerPi weicht bei `CYBORG_IPS` (`192.168.178.145` mit `Host key verification failed`) sauber für `@general` auf `SimRacer` aus.

---

## 4. Docker-Sandbox: UTF-8-INI-Rettung, CM-Startpflicht & progressive Grafikleiter (`step0`–`step3`)

Bei der Analyse der trägen BMW-Nordschleife-Wiedergabe (`rss_gtm_bayer_i6_evo` @ `fn_nurburgring`) in `ac-win11-sandbox` zeigten sich vier zentrale technische Zusammenhänge:

1. **UTF-8 ohne BOM heilt 1,6-GB-Speicherfehler (`OutOfMemoryException`):** Die ältere `Set-IniSectionKey`-Funktion in `runner.ps1` verdoppelte durch falsche Zeichenkodierung schrittweise Einträge in `graphics_adjustments.ini` bis auf `1,6 GB`. Die Umstellung auf eine batchfähige `Set-IniFileSections`-Funktion mit `[System.Text.UTF8Encoding]::new($false)` und Wiederherstellung von `backup_pre_sandbox_gfx_20261129` reduzierte die Datei wieder sauber auf `3158` Bytes. Zusätzlich prüft `bootstrap-guest.ps1` beim `[1/4]`-Speichercheck vorab `(< 150 GB)` (`SANDBOX_C_GB=159,75` -> sauber übersprungen).
2. **Flaschenhals CPU-WARP & versteckter Schatten-Fallback:** Da `ac-win11-sandbox` über QEMU `-device virtio-vga` ohne GPU-Passthrough läuft (`AdapterRAM=0`), rendert D3D11 per **Microsoft WARP** komplett auf 4 CPU-Kernen (`387–418 %` Container-CPU). In der Ursprungsfassung lief das Fenster per `SW_MAXIMIZE` vergrößert, Content Manager fraß parallel Hintergrund-CPU und `SHADOW_MAP_SIZE=0` veranlasste CSP intern zu `Changing shadow resolution: 2048, splits=3` — Ergebnis waren nur **`0,66 FPS`** (`4` Frames in `6,03 s`) bei `128,3 s` Ladezeit (`Sim::Sim`).
3. **Wichtige Gegenprobe: Warum Content Manager & CSP Core für Mod-Replays Pflicht sind:** Der Test mit deaktiviertem CSP (`general.ini ENABLED=0`) und direktem `acs.exe`-Start ohne `Content Manager` lief bei der BMW-Nordschleife-Mod in ein **Standbild („Keine Rückmeldung“, `0,0 FPS` nach >5 Min Ladezeit)**, da sowohl der RSS-Bayer-GT3 (`Replay.lua`, `ext_config.ini`) als auch `fn_nurburgring` zwingend den CSP `NEW_KN5_LOADER` sowie Content-Manager-Prelaunch (`PatchBaseDataUpdater`, `CarRaceTextures`, `AppIdStarter` aus dem Steam-Installationsverzeichnis) brauchen. Ebenso verzögerte das blinde Abschalten von CSP-UI-Modulen (`gui.ini`, `taskbar.ini`, `small_tweaks.ini`, `new_behaviour.ini`) den Grid-Build (`197 s` bei `BUILDING GRID FOR PERFORMANCE`). Mit **CM-Replay-Start + CSP Core (`ENABLED=1`) + `SHADOW_MAP_SIZE=-1` (loggt `0` px Schatten) + `-NoMaximize` (`640x360`, `SCALE=0.45`) + deaktivierten schweren Grafik-FX** sank `Sim::Sim` (`PID 2180`) von **`128,3 s` auf `30,4 s`** (`4,2x` schneller), Content Manager sank in den Leerlauf (`48,5 MB`) und die Bildrate stieg um Faktor **`4,1x` auf `2,69 FPS`** (`14` Frames in `5,2 s` — physikalisches Limit der 4-Kern-CPU-Software-Emulation unter WARP ohne GPU-Passthrough).
4. **Abgestufte Grafikleiter (`step0` bis `step3`) & Wissensvermittlung an `@dark`:** `runner.ps1` (`Resolve-SandboxGraphicsTier`, `Get-SandboxGraphicsTierSpecs`), `start_dark_terminal.ps1`, `priming_profile.md` (`2026.11.29-v3`) und `toolbox.json` implementieren nun vier definierte Stufen (`step0` `640x360` -> `step1` `800x450` -> `step2` `960x540` mit `512`-Schatten -> `step3` `1280x720` mit `1024`-Schatten) plus die neue Live-Messaktion **`MeasureFps`**.

---

## 5. Verifizierte Live-Regeln: Hot-Reload im Betrieb & Telemetriedaten beim Replay

- **Hot-Reload ohne Neustart vs. Neustart-Pflicht:**
  - **Greifen live ohne `acs.exe`-Neustart (`IS_LIVE__` bei `CSP=1`):** Änderungen in `Documents\Assetto Corsa\cfg\extension\graphics_adjustments.ini` — insbesondere `[RENDER_SCALE] SCALE` (`320x180 -> 160x90` direkt in `custom_shaders_patch.log`: `Reloading only: Graphics Adjustments`, `Resize buffers`), `[LODS] CARS_DISTANCE_MULT` / `TRACK_DISTANCE_MULT`, `[VISIBLE_CARS]` und `[SHADER_REPLACEMENTS]`.
  - **Erfordern einen `acs.exe`-Neustart (`LaunchSession`):** Klassische `video.ini`-Einträge (`WIDTH`, `HEIGHT`, `FULLSCREEN`, `SHADOW_MAP_SIZE`, `WORLD_DETAIL`, `POST_PROCESS`, `CUBEMAP`, `MIRROR`), `extension\general.ini [BASIC] ENABLED`, `[FSR]` sowie `TREES_DISTANCE_MULT`.
- **Telemetriedaten bei einem Replay (empfangen in Session 1 über Shared Memory):**
  - `acpmf_static` ist vollständig verfügbar (`carModel`, `track`, `acVersion`).
  - `acpmf_graphics` liefert `status = 1` (`AC_REPLAY`), `packetId` (Frame-Zähler für `MeasureFps`), `currentTime`, `iCurrentTime` und `distanceTraveled`.
  - `acpmf_physics` (Gas, Bremse, Drehzahl, Gang, Reifendruck, Speed) bleibt im AC-Replay-Modus **vollständig auf `0`** (`packetId: 0`), da Assetto Corsa beim Replay nur die aufgezeichnete Pose statt der Live-Physik berechnet.

---

## 6. Agenten-Dokumentationsschnittstelle (`Doku-Schnittstelle`)

Da lokale `qwen3.5`-Agenten (`4b`/`9b`) nur kompakte System-Prompts (`800–1400` Zeichen Priming-Auszug im `8K–16K`-Kontext) verarbeiten können, wurde eine dreistufige On-Demand-Schnittstelle aufgebaut:

- **Zentraler Wissens-Index (`build_docs_knowledge_index.py`):** Indiziert alle Markdown-Dateien aus `git-labor/Doku/`, `git-labor/README.md`, `assetto-corsa-content/docs/`, `shared/memories/` &amp; `agents/README.md` sowie `strikerpi-hub/`, entfernt `DOKU-MINIMAP`/`DOKU-SUBNAV`-HTML-Boilerplate und zerlegt sie in nachladbare Abschnitte (`docs_index.json` + `docs_sections.json`).
- **Einheitliche Werkzeuge auf allen Knoten:**
  - CLI &amp; PowerShell: `doc_knowledge_interface.py` + `Search-AgentDocs.ps1` (`index`, `search`, `read`, lokal über Share oder via Pitwall HTTP).
  - **StrikerPi Pitwall REST-API (`telemetry_relay.py`):** `GET /api/docs/index`, `GET /api/docs/search`, `GET /api/docs/read`.
  - **`general-sim>`-Terminal (`general_sim_terminal.py`):** Direkte Befehle `docs index`, `docs search <begriff>`, `docs read <doc> [section]`.
  - **Ollama-Runtime (`agent_ollama_tool_runtime.py`):** Neues aktives Tool `lookup_system_docs` in sämtlichen 6 Agenten-Toolboxes (`dark`, `light`, `rig`, `general`, `sarah`, `rick` — durchgängig innerhalb des `<= 12`-Tool-Budgets, verifiziert durch `test_doc_knowledge_interface.py`).

---

## 7. Aktualisierte Dokumentation &amp; Change-Freeze-Integrität

Neben diesem Audiobericht wurden `SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md`, die Rubrik-Übersichten (`Doku/README.md`, `Doku/05_Agents/README.md`, `DOKU-MINIMAP`), die Multi-Workspace- und Pitwall-Referenzen sowie die Sandbox-Agenten- und StrikerPi-Dokumentation vollständig nachgezogen — unter strikter Einhaltung des `AGENTS.md` §4 Change-Freeze (keinerlei Änderung an `AGENTS.md`, `*.agent.md`, `approval_policy.json` oder `pitwall_control_policy.json`).
