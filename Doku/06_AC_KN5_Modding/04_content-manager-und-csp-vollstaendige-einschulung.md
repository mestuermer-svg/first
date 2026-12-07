> **Thema:** Vollständige Einschulung für `@light` (`cm_csp_operator`) in **Content Manager (`0.8.2895.40668`)** &amp; **Custom Shaders Patch (`v0.2.11` Build `3465`)** — Architektur, Preset-/INI-Schichten, alle Funktionsmodule, sichere SimRacer-Steuerung &amp; Pitwall-Freigabe-Matrix
> **Autor:** Michael Stürmer
> **Datum:** 06.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (06 AC KN5 Modding)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 06 KN5](./README.md) · [🛠️ Praxis-Lab 06](../../labs/06_ac_kn5_modding/README.md) · **Vorheriges:** [⬅️ 03 • `.kn5`-Konzept &amp; CM-Integration](./03_kn5-konzept-track-slots-und-cm-integration.md) · **VR-Kompendium:** [🥽 03 • VR, CM &amp; CSP v0.2.11](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)

**Module in `06_AC_KN5_Modding/`:**
- [01 • `.kn5`-Binärformat, Entwicklungsumgebung &amp; non-destruktives Modding](./01_kn5-format-entwicklungsumgebung-und-setup.md) · `inspect_kn5.py` · `ext_config_template.ini`
- [02 • Track-Mipmapping, VR-Schärfe &amp; Tool-Workflow (`@dark` / `cm_track_architect`)](./02_track-mipmapping-vr-opt-und-tool-workflow.md) · `track_mip_architect.py`
- [03 • `.kn5`-Konzept, Track-Multi-Slots (`ksMultilayer`) &amp; CM/CSP-Integration](./03_kn5-konzept-track-slots-und-cm-integration.md) · `ext_config_track_vr_opt_template.ini`
- 👉 **[04 • Vollständige CM- &amp; CSP-Einschulung für `@light` (`cm_csp_operator`)](./04_content-manager-und-csp-vollstaendige-einschulung.md)** *(aktuell)*

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🌐 08 Heimnetz &amp; VPN](../08_Heimnetzwerk_VPN/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die vollständige **Datei-, Preset- und Laufzeitarchitektur des Content Managers (`0.8.2895.40668`)** auf `SimRacer` (`192.168.178.68`) beherrschen — inklusive binärer Datenablagen (`Values.data`), URI-Scheme (`acmanager://`), Preset-JSONs (`.cmpreset`), `race.ini` und Start-/Exit-Mechanismen (`AppIdStarter`, `StartAsync_Prepare`).
* Die **5-Schichten-Kaskade des Custom Shaders Patch (`v0.2.11` Build `3465`)** präzise verstehen: System-Defaults $\rightarrow$ User-INIs $\rightarrow$ globale `loaded\`-Track-/Car-Configs + `.vao-patch` $\rightarrow$ lokale additive `extension\ext_config.ini` + `[INCLUDE]` $\rightarrow$ CM Shader-Presets.
* Alle praxisrelevanten **CSP-Module (`general`, `dxgi_tweaks`, `graphics_adjustments`, `vr_tweaks`, `extra_fx`, `weather_fx`, `lighting_fx`, `reflections_fx`, `grass_fx`, `rain_fx`, `smart_mirror`, `particles_fx`, `neck`, `gui`)** sicher parametrieren, Hot-Reload vs. AC-Neustart unterscheiden und verbotene/gesperrte Einstellungen erkennen.
* Die verbindliche **Pitwall-Freigabe- &amp; Rollenmatrix (`@light` `cm_csp_operator` vs. `@rig` vs. `@dark`)** fehlerfrei einhalten: Was `@light` auf Nutzerauftrag hin im CM &amp; CSP selbstständig ausführen darf vs. was bei `LIVE_RACE`, Wheel/FFB (`ffb_tweaks.ini`/`controls.ini`) und Change-Freeze (`AGENTS.md §4`) strikt gesperrt ist.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>4.1 Content Manager (`0.8.2895.40668`): Architektur, Dateibaum &amp; binäre Stolperfallen</summary>

Auf `SimRacer` (`192.168.178.68`) ersetzt **`Content Manager.exe`** (`C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\Content Manager.exe`, `Version 0.8.2895.40668`) den 32-Bit-Originallauncher `AssettoCorsa.exe` vollständig. Bei aktuell `335` installierten Fahrzeugen (Stand `Main Log_261206_133539.log`) stürzt `AssettoCorsa.exe` im Embedded Chromium (`libcef.DLL`, `0x4000001f`) reproduzierbar mit Out-of-Memory ab; Content Manager nutzt stattdessen **`AppIdStarter`**.

### Verifizierte Dateipfade &amp; Datenklassen auf `SimRacer`

| Bereich | Pfad auf `SimRacer` | Format / Besonderheit | Regel für `@light` |
| :--- | :--- | :--- | :--- |
| **CM Executable &amp; URI** | `...\assettocorsa\Content Manager.exe`<br/>`HKCU:\Software\Classes\acmanager\shell\open\command` | `acmanager://` + direkter Datei-Aufruf für `.cmpreset` / `.zip` | **Immer** über `manage-simracer-session.ps1` / `cm_csp_manager.py` in **Windows Session 1** (`ScheduledTaskSession1`) starten (sonst unsichtbar in Session 0!). |
| **Binäre CM-Datenbanken** | `AppData\Local\AcTools Content Manager\Values.data`, `Cache.data`, `Authentication.data`, `Data (User)\` | Komprimiertes LZF-/Binärformat | **NIEMALS direkt editieren!** Enthält CM-App-State (letztes Fenster, ausgewählte Quick-Drive-GUI-Werte, Install-Queue); Änderungen erfolgen über `.cmpreset`, `race.ini` oder CM UI. |
| **CM Logs** | `AppData\Local\AcTools Content Manager\Logs\Main Log_YYMMDD_HHMMSS.log` | Klartext-Diagnose (`CarsManager`, `ArgumentsHandler`, `GameWrapper`, `AcError`) | Pflichtquelle für Nachweise: zeigt geladene `.cmpreset`-Übergaben, fehlende `ui_car.json`, fehlende Wheel-Placeholders &amp; Start-Reihenfolge. |
| **CM Plugins** | `AppData\Local\AcTools Content Manager\Plugins\` (`7Zip`, `Bc7Tool`, `CefSharp-114.2.120-x86`, `FbxConverter`, `Fmod`, `ImageMontage`, `Magick-7.0.4-x86`, `NativeLibs`, `VLC`) | Hilfswerkzeuge des CM | Read-Only nutzen (`Magick` / `Bc7Tool` / `7Zip` existieren bereits für Textur- &amp; Archiv-Workflows). |
| **CM User Presets** | `AppData\Local\AcTools Content Manager\Presets\` | `.cmpreset` (JSON) und `.ini` (CSP) | Lesbar, kopierbar, erstellbar &amp; per Backup (`.bak_*`) sicher schreibbar (`Quick Drive`, `Video Settings`, `Custom Shaders Patch Presets`, `Race Grids`, `Track States`, `Assists`, `Audio Settings`, `In-Game Apps`, `Custom Previews`). |
| **AC Core Configs** | `C:\Users\Mike\Documents\Assetto Corsa\cfg\race.ini`, `video.ini`, `oculus.ini`, `audio.ini`, `gameplay.ini`, `assists.ini`, `replay.ini`, `ppfilters` | Standard-INI | `race.ini` steuert die nächste Session (`[RACE]` `MODEL`, `SKIN`, `TRACK`, `CONFIG_TRACK`); `video.ini` unterliegt der VR-3-Schicht-Absicherung (ohne `attrib +R`!). |
| **Docker-Watchdog-Kopplung** | `rig-hub.ps1` Watchdog (`3s`-Takt) | Pausiert `ac-win11-sandbox` (`@dark`), solange `Content Manager.exe` läuft | Bei Silent-Start (`-WindowStyle Minimized` / `-Minimized`) dem User &amp; `@general-sim` explizit melden, wenn `@dark` pausiert wird. |

> [!CAUTION]
> **Die `Values.data`-Regel:** Eine laufende CM-Instanz hält UI-Auswahlen in Arbeitsspeicher/`Values.data`. Um eine neue Strecke/Fahrzeug-Kombination sichtbar in den offenen Content Manager zu laden, genügt `race.ini` allein oft nicht — zusätzlich ein **Quick-Drive-`.cmpreset`** erzeugen und über `Content Manager.exe "<preset>.cmpreset"` (`ArgumentsHandler`) übergeben.

</details>

<details>
<summary>4.2 Content Manager Bedien- &amp; Automations-Domänen (Drive, Content, Settings, Custom Showroom)</summary>

Content Manager gliedert alle Assetto-Corsa-Aufgaben in vier operative Bereiche, die `@light` als `cm_csp_operator` sauber auseinanderhält:

### 1. Drive (Quick Drive, Race Grid, Track States, Online &amp; Replays)

- **Quick-Drive-Preset (`Presets\Quick Drive\*.cmpreset`):** UTF-8-JSON-Datei mit direkten Laufzeitfeldern:
  ```json
  {
    "CarId": "rss_formula_hybrid_x_2026",
    "CarSkinId": "01_gsi_rss_black_27",
    "TrackId": "abu_dhabi_2021_chq",
    "Time": 75600,
    "TimeMultiplier": 1.0,
    "Temperature": 26.0,
    "WeatherId": "3_clear",
    "TrackProperties": {"Preset": "Green", "SessionStart": 95, "SessionTransfer": 80}
  }
  ```
  - **Track-Layout-Notation in CM:** Bei Multi-Layout-Strecken schreibt CM `"<track_id>/<layout_id>"` (z. B. `"night_acu_yasmarina/gp"`), in `race.ini` dagegen getrennt `TRACK=<track_id>` und `CONFIG_TRACK=<layout_id>`.
  - **Uhrzeit (`Time`):** Sekunden seit Mitternacht (`21:00 Uhr = 75600`, `18:30 Uhr = 66600`, `12:00 Uhr = 43200`). CSP-Flutlichter (`CONDITION=NIGHT_SMOOTH`) zünden erst sauber ab Dämmerung/Nacht (`>= 68400`).
- **Session-Orchestrierung (`manage-simracer-session.ps1`):**
  - `Get` / `Set` (`race.ini`: Car, Track, ConfigTrack, Skin)
  - `ListCars` / `ListTracks` (inkl. Metadaten-Suche in `ui/*/ui_track.json`: `name`, `city`, `country`, `tags`)
  - `LaunchApp` / `StopApp` (`cm`, `steam`, `steamvr`, `steam+cm`, `all`)
  - `LaunchVrSession` (prüft `SINGLE_PASS_STEREO_REAL=0` &amp; `USE_VRS=0`, aktiviert goldenen VR-Stand, startet SteamVR + Session)
  - `LaunchReplay` / `StopReplay` (`Desktop`/`VR`/`Auto` inkl. temporärer `OPENVR -> DEFAULT` Umschaltung mit Hash-Restore!)
  - `MeasureHostFps`, `CleanHungSession`, `HandoffToSandbox` (`host_ro_direct` an `@dark`)

### 2. Content (Cars, Tracks, Custom Showroom, Mods &amp; Showrooms)

- **Strecken (`content/tracks/<track_id>/`):**
  - Metadaten: `ui/ui_track.json` oder `ui/<layout>/ui_track.json` (`name`, `city`, `country`, `tags`, `geotags`, `length`, `pitboxes`, `run`) — fehlendes `city`/`country` oder leere Tags verhindern CM-Filter und richtige `Sol/Pure`-Sonnenposition!
  - Multi-`.kn5`: `models.ini` bzw. `models_<layout>.ini` bestimmt exakt, welche `.kn5`-Container geladen werden.
- **Fahrzeuge (`content/cars/<car_id>/`):**
  - Haupt-`.kn5`, `lods.ini`, `collider.kn5`, `skins/<skin_id>/`, `ui/ui_car.json`, `data.acd` (Physik — niemals für Online/Replays verändern!).
- **Custom Showroom &amp; Previews:** Nutzt separate Render-/Beleuchtungs-Presets (`Presets\Custom Showroom\`, `Presets\Custom Previews\`), unabhängig von `acs.exe`.
- **Replays:** Liegen in `Documents\Assetto Corsa\replay\` sowie temporär in `replay\temp\` als `.acreplay` (oft `> 100 MB`); nach Stints beide Pfade scannen!

### 3. Settings (Assetto Corsa vs. Custom Shaders Patch vs. Content Manager)

- `Settings -> Assetto Corsa -> Video`: Schreibt `Documents\Assetto Corsa\cfg\video.ini` &amp; `oculus.ini` sowie `Presets\Video Settings\*.cmpreset`.
  - **SimRacer-Regeln:** Synchronisierte VR-Presets (`VR_90Hz_Golden.cmpreset`, `pure NV_4k.cmpreset`, `Pure_238_VR_FocusVision_Preset.cmpreset`) niemals unkontrolliert mit `FULLSCREEN=1`, `VSYNC=1` oder `TRIPLE_BUFFER=1` überschreiben (`rig-hub.ps1 Invoke-VrVideoIniGuard` überwacht im 3-s-Takt).
- `Settings -> Content Manager`: Auto-Update, `Drive -> Use Content Manager launcher / AppIdStarter` (immer aktiv lassen!), Presets-Per-Mode (`ModeSpecificPresetsHelper`), Backup-Verhalten.

</details>

<details>
<summary>4.3 Custom Shaders Patch (`v0.2.11 b3465`): Die 5-Schichten-Kaskade im Detail</summary>

Auf `SimRacer` läuft **CSP `v0.2.11` Build `3465`** (`extension\config\data_manifest.ini`: `SHADERS_PATCH=0.2.11`, `SHADERS_PATCH_BUILD=3465`, Features: `CSP_TEST_ONLINE=1`, `CONDITIONS_24H=1`, `CONDITIONS_SPECIFIC_DATE=1`, `DYNAMIC_SHADOWS_RESOLUTION=1`).

```mermaid
flowchart TB
    L1["1. System-Defaults (READ-ONLY)<br/>assettocorsa\extension\config\*.ini (54 Dateien)"] -->|"überschrieben durch"| L2["2. User-Konfiguration &amp; Presets<br/>Documents\...\cfg\extension\*.ini (43 Dateien)<br/>Presets\Custom Shaders Patch Presets\*.ini"]
    L2 -->|"Strecken-/Car-Basis"| L3["3. Globale Loaded-Configs &amp; VAO<br/>assettocorsa\extension\config\tracks\loaded\&lt;track&gt;.ini<br/>+ extension\vao-patches\&lt;track&gt;.vao-patch"]
    L3 -->|"ADDITIV kombiniert!"| L4["4. Lokale Content-Extension<br/>content\tracks\&lt;track&gt;\extension\ext_config.ini<br/>+ [INCLUDE: ext_config-vr-opt.ini / ext_config-lights.ini]<br/>+ vr_mips_opt.zip"]
    L4 --> L5["5. Finale Laufzeit in acs.exe<br/>Hot-Reload (nur Teilmodule) vs. AC-Neustart"]
```

### Entscheidende Praxisregeln zur Kaskade

1. **System-Defaults (`assettocorsa\extension\config\*.ini`) sind die Spezifikation, niemals Bearbeitungsziel:** Sie definieren alle gültigen `[SECTION]`-Namen, Keys, Wertebereiche und Kommentare (z. B. `[SINGLE_PASS_STEREO]`, `[FSR]`, `[LIGHT_0]`). User-Änderungen gehören ausschließlich in `Documents\Assetto Corsa\cfg\extension\*.ini`.
2. **Additives Track-Loading (`loaded\` + lokale `ext_config.ini`):** CSP lädt zuerst `extension\config\tracks\loaded\<track_id>.ini` (plus passende `.vao-patch`-Datei) und anschließend **zusätzlich** `content\tracks\<track_id>\extension\ext_config.ini`.
   - Deshalb **VR-Mipmaps &amp; lokale Zusatzlichter** bevorzugt modular via `[INCLUDE: ext_config-vr-opt.ini]` / `[INCLUDE: ext_config-lights.ini]` einbinden — so bleibt die globale `loaded\`-Config sauber für Upstream-Updates.
   - Ausnahme: Wenn eine heruntergeladene `loaded\<track_id>.ini` fehlerhafte Flutlicht-Bedingungen (`CONDITION`) oder verbotene Material-Overrides enthält, werden die gezielten Korrekturen mit `.bak_*`-Sicherung dokumentiert.
3. **Hot-Reload vs. AC-Neustart:**
   - **Live ohne Neustart (`Hot-Reload`):** Farb-/Kontrast-/Exposure-Tweaks in `graphics_adjustments.ini`, bestimmte `lighting_fx`-Parameter in der CSP-App im Spiel.
   - **Zwingend AC-Neustart (`acs.exe`):** `video.ini`, `vr_tweaks.ini` (`SINGLE_PASS_STEREO`, `VRS`), `graphics_adjustments.ini` (`FSR`, `RENDER_SCALE`), `dxgi_tweaks.ini`, `extra_fx.ini`, `general.ini`, sowie neue/geänderte `vr_mips_opt.zip`-Texturen in `ext_config.ini`.

</details>

<details>
<summary>4.4 CSP-Modul-Referenz (v0.2.11): Alle Funktionsgruppen, Safe-Defaults &amp; Konflikte</summary>

| Funktionsgruppe | CSP-INI-Module (`cfg\extension\`) | Zentrale Parameter &amp; SimRacer-Verhalten | Sicherheits- / VR-Regel |
| :--- | :--- | :--- | :--- |
| **Basis, CPU/GPU &amp; DXGI** | `general.ini`, `dxgi_tweaks.ini`, `small_tweaks.ini`, `new_behaviour.ini`, `new_modes.ini` | `OPTIMIZATIONS_CPU` (`FLATTEN_NODES=1`, `HYPERTHREADING_FIX=1`), `OPTIMIZATIONS_GPU` (`DEDUPLICATE_MESHES=1`, `QUERY_BASED_MAPPING=1`, **`UPGRADE_TEXTURES=0`**, **`BC7_CACHE=0`**, **`DX_DEVICE_PRIORITY=0`**, **`GRACEFUL_START=5`**) | `UPGRADE_TEXTURES=1` / `BC7_CACHE=1` + `DXGI_TWEAKS/ENABLED=1` verursachten auf `SimRacer` `0xc0000374` Heap Corruption beim AC-Start! `dxgi_tweaks` muss in VR auf `ENABLED=0` stehen. |
| **Grafik, AA, Upscaling &amp; VR** | `vr_tweaks.ini`, `graphics_adjustments.ini`, `extra_fx.ini`, `smart_mirror.ini`, `smart_shadows.ini`, `colorful_shadowing.ini`, `yebisest.ini` | `vr_tweaks`: `[SINGLE_PASS_STEREO]` **`ENABLED=0`**, **`USE_VRS=0`**, `USE_SINGLE_POSTPROCESSING_PASS=0`, `[MASKING_STENCIL] ENABLED=0`.<br/>`graphics_adjustments`: `FSR ACTIVE=0`, `ANTIALIASING/MODE=DISABLED`, `FFXCAS_PASS=1`, `TILT_MIP_BIAS=-1.25`, `VR_CLIP_PLANES NEAR_PLANE=0.25 / FAR_PLANE=5000`. | **Harte Invariante:** `SINGLE_PASS_STEREO_REAL=0` &amp; `USE_VRS=0` (verhindert Black-Left-Eye &amp; Seitenunschärfe auf HTC VIVE Focus Vision). `extra_fx.ini` ist Single-Screen-only &rarr; in VR `ENABLED=0`! |
| **Wetter, Himmel, Licht &amp; Reflexion** | `weather_fx.ini`, `lighting_fx.ini`, `reflections_fx.ini`, `brakedisc_fx.ini`, `car_instruments.ini` | `weather_fx`: `IMPLEMENTATION=pure`, `CONTROLLER=pureCtrl static` (`extension\weather\pure` / `Pure LCS`).<br/>`lighting_fx`: Track-Flutlichter (`[LIGHT_0..]`, `SPOTLIGHT`, `COLOR`, `RANGE`, `DIFFUSE_CONCENTRATION`, `FADE_AT`, `CONDITION=NIGHT_SMOOTH`), `EMISSIVE_*`.<br/>`reflections_fx`: `USE_64BPP_2=0`. | Bei Nachtrennen auf Strecken wie `night_acu_yasmarina` &amp; `abu_dhabi_2021_chq` immer prüfen: `lighting_fx.ini` aktiv (`ACTIVE=1`), `NIGHT_SMOOTH` korrekt gebunden und `CUBEMAP/FACES_PER_FRAME=2` für stabile `11,11 ms` VR-Budget. |
| **Strecke, Gras, Regen &amp; Partikel** | `track_adjustments.ini`, `grass_fx.ini`, `rain_fx.ini`, `surfaces_fx.ini`, `particles_fx.ini`, `skidmarks_fx.ini`, `tyres_fx.ini`, `windscreen_fx.ini`, `fake_shadows_fx.ini`, `shadowed_wheels.ini` | `grass_fx`: `QUALITY <= 3` in VR; `particles_fx`: `SMOKE/ENABLED=0`, `SPARKS/ENABLED=0`, `MARBLES_2/ENABLED=0` im VR-Profil; `ext_config.ini` je Strecke mit `[SHADER_REPLACEMENT_...]` + präzisen Sampler-Slots (`txDiffuse`, `txMask`, `txDetailA`). | Vor jedem `[SHADER_REPLACEMENT_...]` zuerst mit `inspect_kn5.py` / `track_mip_architect.py` die `.kn5`-Sampler-Slots prüfen — **niemals** pauschal `RESOURCE_0 = txDiffuse` setzen! Originale `.kn5` bleiben unverändert. |
| **Kamera, UI, Audio &amp; Input** | `gui.ini`, `taskbar.ini`, `neck.ini`, `chaser_camera.ini`, `freer_camera.ini`, `walking_out.ini`, `nice_screenshots.ini`, `chat_shortcuts.ini`, `lua_tools.ini`, `mumble_plugin.ini`, `joypad_assist.ini`, `gamepad_fx.ini`, `g27_lights.ini`, **`ffb_tweaks.ini`** | `neck.ini`: `ENABLED=0`, `ENABLED_IN_VR=0` in VR (kein Kurven-Wackeln).<br/>`gui.ini` / `taskbar.ini`: In-Game-App-Positionen &amp; VR-HUD. | **`ffb_tweaks.ini` ist für `@light` STRIKT GESPERRT!** Nur `@rig` darf nach manueller Pitwall-Freigabe (`wheel_write_release.json`) außerhalb aktiver Sessions Wheel-/FFB-Dateien anfassen. |
| **Pure (`Pure 2.38` Gamma/LCS &amp; PureConfig)** | `extension\config-ext\Pure\pure_root_config.ini`, `pure_config.ini`, `pure_config_<track>.ini`, `scriptsettings\*_ScriptSettings.ini`, `wfx_impl\pure__settings.ini`, `Pure LCS__settings.ini`, `wfx_controller\pureCtrl__settings.ini` | `pure_root_config`: `config.track_specific_loading=true`.<br/>`pure_config*.ini`: `csp_lights.bounce=1`, `clouds_render.method=1` (Flat/VR-stabil statt `2`=3D).<br/>`fix_settings.lua`: `WATCH_FOR_CHANGES=1`, `USE_PROPER_IBL=1`, `CUBEMAP_FOR_FOCUSED_CAR=0`, `ANTIALIASING/MODE != FXAA3`. | **Pure-Script- &amp; VR-Schutz:** Keine `.lua`-Dateien unter `extension\weather\pure\` ueberschreiben! Beachte: PPFilter wie `pureVR.ini` / `pureVR.lua` koennen `csp_lights.bounce` relativ skalieren; Track-Overrides (`pure_config_<track>.ini`) ueberstimmen globale Defaults! |

</details>

<details>
<summary>4.5 `@light` Berechtigungs-, Sicherheits- &amp; Freigabe-Matrix (`cm_csp_operator`)</summary>

Damit `@light` im Auftrag des Nutzers voll handlungsfähig in **Content Manager &amp; Custom Shaders Patch** arbeitet und trotzdem jede Hardware-/Sandbox-/Change-Freeze-Schranke einhält, gilt diese klare **Pitwall-Freigabe-Matrix (`mode: "DELEGATED"`, Kategorien `session_presets` &amp; `content_sync` = `"LIGHT_AUTO"`)**:

| Auftragsart / Programmteil | Darf `@light` auf Nutzerauftrag? | Werkzeug / Pfad | Zwingende Schutzschranke (`No-Go`) |
| :--- | :---: | :--- | :--- |
| **CM starten / stoppen (Session 1, minimiert/sichtbar)** | **JA** *(wenn `LIVE_RACE` aus)* | `manage_sim_session` (`LaunchApp`/`StopApp -App cm`), `manage_cm_csp_config` (`launch-cm` / `stop-cm`) | Bei laufendem `acs.exe`/`vrserver.exe` beachten (`LIVE_RACE`); melden, wenn CM die Sandbox `@dark` pausiert. |
| **Session, Auto, Layout, Skin, Quick-Drive `.cmpreset` setzen &amp; laden** | **JA** | `manage_sim_session` (`Set`, `ListCars`, `ListTracks`, `Get`), `cm_csp_manager.py` (`preset`, `read-config`) | Niemals `Values.data` direkt patchen; vor Preset-Übernahme `.bak_*` anlegen; bei `LaunchVrSession` Preconditions prüfen. |
| **CSP Module &amp; Track-Configs lesen, prüfen &amp; konfigurieren (`lighting_fx`, `weather_fx`, `graphics_adjustments`, `general`, `grass_fx`, `ext_config*.ini`)** | **JA** *(ohne Wheel-/SPS-Verstöße)* | `manage_cm_csp_config` (`cm_csp_manager.py`: `inspect`, `read-config`, `set-csp`, `validate`), `track_mip_architect.py` | **Verboten:** `SINGLE_PASS_STEREO_REAL=1`, `USE_VRS=1`, `UPGRADE_TEXTURES=1`, `BC7_CACHE=1`, Ändern von `assettocorsa\extension\config\*` System-Defaults oder originären `.kn5`! |
| **Pure (`Pure 2.38` Gamma/LCS, `pure_config*.ini`, `pure_root_config.ini`, `wfx_impl`, `scriptsettings`)** | **JA** *(Config-INIs mit `.bak_*`, keine `.lua`)* | `manage_cm_csp_config` (`--module pure_config` / `pure_root_config` / `pure_lcs` / `pure_ctrl` / `pure_vr` / `pure_track:<id>` / `--track <id>`) | `clouds_render.method` nur `0..2` (`1` VR-Ziel); `csp_lights.bounce` `[0..5]`; CSP-Voraussetzungen (`fix_settings.lua`) pruefen; `.lua` unverändert! |
| **Track-Mipmapping &amp; `.kn5`-Slot-Analyse (VR-Opt)** | **JA** *(Host oder Sandbox-Kopie)* | `analyze_track_kn5_mips`, `optimize_track_vr_mips` | `.kn5`-SHA-256 unverändert; Multi-Slot-Treue (`ksMultilayer`). |
| **Host-Replay / FPS-Messung / Handoff an `@dark`** | **JA** | `manage_sim_session` (`LaunchReplay`, `StopReplay`, `MeasureHostFps`, `HandoffToSandbox`) | `asset_source_mode='host_ro_direct'`; `:ro`-Mounts unantastbar. |
| **Force Feedback / Wheelbase (`ffb_tweaks.ini`, `controls.ini`, `ff_post_process.ini`, `.lut`, Fanatec)** | **NEIN (GESPERRT)** | Eskalation / Delegation ausschließlich an **`@rig`** | `AGENTS` Wheel-Safety-Lock + `wheel_write_release.json` + keine aktive Session! |
| **SteamVR / VIVE `RRServer` / NVDRS / HAGS / `bcdedit`** | **NEIN (GESPERRT)** | Delegation an **`@rig`** (`delegate_to_rig`) | Host-Treiber-/Hardware-Hoheit bei `@rig`. |
| **Agenten-Core, Policies, Priming, `toolbox.json`** | **NEIN (Change-Freeze)** | `AGENTS.md §4` + `@dark` Workshop $\rightarrow$ Dual-Gate | Niemals ohne Diff-Preview + explizite Nutzer-/Cyborg-Freigabe ändern! |

### Verbindlicher 5-Schritte-Arbeitsablauf für `@light` als `cm_csp_operator`

1. **Pre-Flight (`LIVE_RACE` &amp; Backup-Check):** Prüfe vor mutierenden Eingriffen, ob `acs.exe` oder `vrserver.exe` aktiv ist (`0 %` GPU-Vorrang). Sichere jede betroffene `.ini` oder `.cmpreset` automatisch mit Zeitstempel-Backup (`.bak_YYYYMMDD_HHMMSS`).
2. **Schichten &amp; Invarianten prüfen:** Lies Soll/Ist über `cm_csp_manager.py inspect/read-config` (Defaults + User-Override + Track `loaded` + lokale `ext_config.ini`).
3. **Gezielt konfigurieren (`--dry-run` vor kritischen Änderungen):** Schreibe nur in autorisierte Zielpfade (`Documents\...\cfg\`, `Quick Drive\`, `extension\ext_config*.ini`) — niemals in `Values.data`, System-Defaults, `.kn5` oder `ffb_tweaks.ini`.
4. **CM synchronisieren &amp; validieren:** Starte oder übergebe `.cmpreset` an `Content Manager.exe` in Session 1 (auf Nutzerauftrag lautlos/minimiert), prüfe `Main Log_*.log` (`ArgumentsHandler` / Preset geladen) und führe `cm_csp_manager.py validate` aus.
5. **2-Stufen-QA &amp; Leitstand-Protokoll:** Verifiziere über `light_verifier.py` (`Stage A` Real-State + `Stage B` Clean-Path) und melde per `export_leitstand_protocol` an `@general-sim`.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Ist-Aufnahme mit `cm_csp_manager.py` (Read-Only):** Führe `inspect` und `validate` gegen `SimRacer` aus und prüfe, welche CSP-Version (`data_manifest.ini`), wie viele Presets (`Quick Drive`, `Video Settings`, `Custom Shaders Patch Presets`) und welche `vr_tweaks.ini`-Invarianten aktiv sind.
2. **Kaskaden-Diagnose an einer Nachtstrecke (`abu_dhabi_2021_chq` / `night_acu_yasmarina`):** Lies sowohl die globale `extension\config\tracks\loaded\<track>.ini` als auch die lokale `content\tracks\<track>\extension\ext_config.ini` und benenne, welche Keys jeweils Vorrang haben.
3. **Rollen- &amp; Workshop-Probe (`@dark`):** Übergebe die Rolle `cm_csp_operator` (`working\cm_csp_operator.json` + `skills\cm_csp_operator.md`) in der Windows-11-Sandbox an `dark_character_dojo.py workshop-test` und prüfe Portabilitäts-Lint (`0` Warnungen), `4B`-Skill-Budget (`<= 1.800` B) und Tool-Auswahl.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Vorheriges Modul &amp; VR-Kompendium:** [03 • `.kn5`-Konzept &amp; CM-Integration](./03_kn5-konzept-track-slots-und-cm-integration.md) · [03 • VR-Settings: VIVE, AC, CM &amp; CSP v0.2.11](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)
* **Rollen &amp; Priming-System:** [07 • Charakterbereiche primen, erstellen &amp; verteilen](../05_Agents/07_charakterbereiche-primen-erstellen-und-verteilen.md) · [`HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md)
* **Steuer-Skripte &amp; Wissensindex:** [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) · [`cm_csp_manager.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/cm_csp_manager.py) · [`track_mip_architect.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py) · [`build_docs_knowledge_index.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/build_docs_knowledge_index.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`CM 0.8.2895.40668` · `AppIdStarter statt AssettoCorsa.exe` · `Values.data (Binär, nicht manuell editieren!)` · `.cmpreset JSON + race.ini` · `CSP v0.2.11 b3465 (5-Schichten-Kaskade)` · `Hot-Reload vs. AC-Neustart` · `SINGLE_PASS_STEREO_REAL=0 & USE_VRS=0` · `UPGRADE_TEXTURES=0 & BC7_CACHE=0` · `ffb_tweaks.ini NUR @rig` · `cm_csp_operator (@light)`

- **Merksatz 1 (CM-Steuerung ohne UI-Bruch):** `Values.data` niemals anfassen; nächste Session deterministisch über `race.ini` + Quick-Drive-`.cmpreset` setzen und das Preset in Windows Session 1 direkt an `Content Manager.exe` übergeben.
- **Merksatz 2 (CSP-Kaskade &amp; VR-Invarianten):** System-Defaults (`extension\config\*.ini`) sind Read-Only; tracklokale Tweaks (`ext_config.ini` + `[INCLUDE]`) wirken additiv zu `loaded\*.ini`, während `vr_tweaks.ini` (`SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`) und `general.ini` (`UPGRADE_TEXTURES=0`, `BC7_CACHE=0`) harte Sicherheitsgrenzen bilden.
- **Merksatz 3 (Saubere Auftrags-Delegation):** Unter `mode="DELEGATED"` (`LIGHT_AUTO`) darf `@light` CM &amp; nicht-Hardware-CSP-Module auf Nutzerauftrag ausführen; Wheel/FFB (`@rig`), Hardware/SteamVR (`@rig`) und Agenten-Core-Dateien (`AGENTS.md §4` / Dual-Gate) bleiben streng getrennt.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist im Lern-Workspace `git-labor` abgelegt und über `docs_knowledge` direkt per `lookup_system_docs` (`doc_knowledge_interface.py`) für `@light`, `@dark`, `@rig` und `@general-sim` abrufbar. Aktualisierungsstand: **06.12.2026**.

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
.doku-arch-card.r8 { border-left-color: #14b8a6; border-top-color: #14b8a6; }
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 320px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #93c5fd; }
details.doku-minimap[open] { width: min(920px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; border-radius: 14px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 13px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.92)); border-bottom: 1px solid rgba(148, 163, 184, 0.24); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap > summary .minimap-toggle::after { content: "+"; font-size: 1.05em; opacity: 0.85; padding: 0 4px; }
details.doku-minimap[open] > summary .minimap-toggle::after { content: "−"; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 4px; padding: 6px 10px 8px 10px; font-size: 0.7em; color: #cbd5e1; justify-content: space-between; flex-wrap: nowrap; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { display: inline-flex; align-items: center; gap: 3px; background: rgba(30, 41, 59, 0.92); padding: 2px 6px; border-radius: 999px; border: 1px solid rgba(148, 163, 184, 0.26); }
details.doku-minimap .dot { width: 6px; height: 6px; border-radius: 50%; display: inline-block; }
details.doku-minimap .dot.r1 { background: #22c55e; }
details.doku-minimap .dot.r2 { background: #3b82f6; }
details.doku-minimap .dot.r3 { background: #eab308; }
details.doku-minimap .dot.r4 { background: #ec4899; }
details.doku-minimap .dot.r5 { background: #a855f7; }
details.doku-minimap .dot.r6 { background: #f97316; }
details.doku-minimap .dot.r7 { background: #06b6d4; }
details.doku-minimap .dot.r8 { background: #14b8a6; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (8 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span><span><i class="dot r8"></i>VPN</span></div>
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
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md">Letztstand 04.12. (GPU-Profile, Whitelist &amp; VR-Check)</a></li>
</ul>
</div>
<div class="doku-arch-card r6">
<div class="doku-arch-card-title">🏎️ <a href="./README.md">06_AC_KN5_Modding (.kn5 &amp; CM/CSP)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./01_kn5-format-entwicklungsumgebung-und-setup.md">01 • .kn5-Format, ext_config &amp; Sandbox-Gate</a> <a class="doku-arch-badge" href="../../labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></li>
<li>├─ <a href="./02_track-mipmapping-vr-opt-und-tool-workflow.md">02 • Track-Mipmapping, VR &amp; cm_track_architect</a></li>
<li>├─ <a href="./03_kn5-konzept-track-slots-und-cm-integration.md">03 • .kn5-Konzept, Multi-Slots &amp; CM-Integration</a> <a class="doku-arch-badge" href="../../labs/06_ac_kn5_modding/README.md">Lab 06</a></li>
<li>└─ <a href="./04_content-manager-und-csp-vollstaendige-einschulung.md">04 • CM &amp; CSP Einschulung (@light Operator)</a></li>
</ul>
</div>
<div class="doku-arch-card r7">
<div class="doku-arch-card-title">🥽 <a href="../07_VR_Engineering/README.md">07_VR_Engineering (90 Hz VR &amp; @rig)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md">01 • VR-Architektur, Frametimes &amp; Compositor</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/analyze_vr_compositor.py">analyze_vr_compositor.py</a></li>
<li>├─ <a href="../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md">03 • VR-Settings: VIVE, AC, CM &amp; CSP v0.2.11</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="../08_Heimnetzwerk_VPN/README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
