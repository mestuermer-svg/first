> **Thema:** Kompendium für `@dark` &amp; `@light` — Vollständige VR-Settings-Referenz für HTC VIVE Focus Vision (`RRServer`), SteamVR (`2.19.6`), Assetto Corsa (`video.ini`), Content Manager (`0.8.2895`) &amp; Custom Shaders Patch (`v0.2.11`) inkl. Drift-Absicherung
> **Autor:** Michael Stürmer
> **Datum:** 08.12.2026 *(ergänzt nach Log-/Minidump-Forensik &amp; `AI test setup` VR-Optik-/Clipping-Fix)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (07 VR Engineering)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 07 VR](./README.md) · [🛠️ Praxis-Lab 07](../../labs/07_vr_engineering/README.md) · **Tagesstand 02.12.:** [📋 Systemänderungen 02.12.](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md) · [📊 Testlauf-Bericht 02.12.](../05_Agents/BERICHT_VR_TESTLAUF_UND_SARAH_OPTIMIERUNG_2026-12-02.md)

**Module in `07_VR_Engineering/`:**
- [01 • VR-Architektur, 90-Hz-Frametimes, Compositor-Diagnose &amp; Test-Workflow](./01_vr-architektur-frametimes-und-diagnose.md) · [`analyze_vr_compositor.py`](../../labs/07_vr_engineering/analyze_vr_compositor.py) · [`Check-VrInvariants.ps1`](../../labs/07_vr_engineering/Check-VrInvariants.ps1)
- [02 • VR-Audio, Mikrofon-Checkliste &amp; `@sarah` Boxenfunk (`:8092`)](./02_vr-audio-und-sarah-boxenfunk-checkliste.md)
- 👉 **[03 • VR-Settings-Kompendium: VIVE, SteamVR, AC, CM &amp; CSP v0.2.11 (`@dark` / `@light`)](./03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)** *(aktuell)*

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die vier gekoppelten Konfigurationsebenen am SimRacer (`VIVE Business Streaming RRServer` &rarr; `SteamVR` &rarr; `Assetto Corsa video.ini` / `Content Manager` &rarr; `CSP v0.2.11`) sauber auseinanderhalten und ihre gegenseitigen Wechselwirkungen kennen.
* Alle verifizierten Einstellungsoptionen und Konflikte (z. B. `FULLSCREEN=1` + `60 Hz`-Mirror-Deckel, `FSR` vs. `Single Pass Stereo`, `DXGI Flip Model` vs. VR, `extra_fx` Single-Screen-Bindung, `SINGLE_PASS_STEREO` / `USE_VRS` Black-Left-Eye-Schutzregel) präzise benennen können.
* Verstehen, warum `video.ini` über Content Manager (`pure NV_4k.cmpreset` + `StartAsync_Prepare`) und `acs.exe`-Exit-Flush driften kann und wie die 3-Schicht-Absicherung (`CM-Presets` + Golden Master + `rig-hub.ps1` `Invoke-VrVideoIniGuard` + `Check-VrInvariants.ps1`) ohne `attrib +R` schützt.
* Die verbindliche Rollentrennung zwischen `@dark` (Sandbox-Dry-Run auf `:ro`-Kopien) und `@light` (Host-Orchestrierung &amp; Preset-Sync) sicher anwenden.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Gesamtbild der VR-Pipeline &amp; Schichtarchitektur auf dem SimRacer</summary>

```mermaid
flowchart LR
    CM["Content Manager 0.8.2895<br/>Presets\Video Settings\*.cmpreset<br/>StartAsync_Prepare() + AppIdStarter"] -->|"schreibt/prüft vor Start"| VINI["AC video.ini &amp; oculus.ini<br/>+ extension\*.ini (CSP v0.2.11)"]
    VINI -->|"DX11 + OpenVR Texture"| SVR["SteamVR 2.19.6<br/>steamvr.vrsettings<br/>vrserver + vrcompositor (90 Hz)"]
    SVR -->|"driver_htc_business_streaming"| VIVE["VIVE Hub / RRServer<br/>serverSetting.setting + QualityPreset.json<br/>DisplayPort + USB Audio"]
    VIVE --> HMD["HTC VIVE Focus Vision<br/>90 Hz · 3072×3072 Empfehlung"]
    GUARD["rig-hub.ps1 Watchdog (3s)<br/>Invoke-VrVideoIniGuard"] -.->|"repariert Drift wenn<br/>MODE=OPENVR &amp; acs aus"| VINI
```

**Grundregel für `@dark` und `@light`:** Ein Fehler auf einer unteren Schicht (z. B. `FULLSCREEN=1` in `video.ini` oder `displayFrequency=120` in `steamvr.vrsettings`) schlägt als `AcquireSync FAILED with WAIT_TIMEOUT` / `0x887a0001` oder ~`60 FPS`-Deckelung bis in die Brille durch — selbst bei niedriger GPU-Last (`7,99 ms` GPU-Time).

</details>

<details>
<summary>1.2 HTC VIVE Hub / Business Streaming (<code>RRServer</code>) &amp; SteamVR (<code>steamvr.vrsettings</code>)</summary>

Auf dem SimRacer (`192.168.178.68`) steuert **VIVE Business Streaming** (`C:\Program Files\VIVE Hub\VIVE Business Streaming\RRServer\RRServer.exe`) die Übertragung zur **HTC VIVE Focus Vision** über `driver_htc_business_streaming` an SteamVR (`2.19.6`).

**A. VIVE Konfigurationsdateien (`C:\ProgramData\HTC\ViveSoftware\ViveRR\RRServer\`):**

| Datei | Zentrale Felder (`FOCUS VISION`) | Bedeutung &amp; verifizierte Werte |
| :--- | :--- | :--- |
| `serverSetting.setting` | `FS`, `SW` / `SH`, `BR`, `EHQ`, `FTST`, `DPSFPS`, `CL` | `FS=90` (Hz-Takt), `SW=3072` &times; `SH=3072` (an SteamVR empfohlene Render-Basis), `BR=100000000` (`100 Mbps`), `EHQ=true`, `FTST=true`, `DPSFPS=90`, `QP=7` (Ultra-Profil). |
| `QualityPreset.json` | `PS`, `RX`/`RY`, `BR`, `CP`, `RS`, `OF` | Qualitätsstufen für `FOCUS VISION`: `PS=0` (`2048×2048`, `CP=1`), `PS=1` (`1728×1728`, `CP=2`), `PS=2` (`1536×1536`, `CP=3`), `PS=7` (`3072×3072`, `CP=1`, `100 Mbps`). |
| `FC.json` | `CP 0..3`, `LW`/`LH`/`RW`/`RH`, `RSP` | Foveated-Compression-Parameter pro Qualitätsstufe (`CP=0`: `RSP=1.0`, `CP=1`: `0.25`, `CP=2`: `0.35`, `CP=3`: `0.5`). |
| `HmdList.json` | `DeviceName: "FOCUS VISION"` | Controller- &amp; RenderModel-Mapping (`vive_focus3_controller`). |

**B. SteamVR (`C:\Program Files (x86)\Steam\config\steamvr.vrsettings`):**

| Sektion / Schlüssel | Verifizierter Sollwert | Wirkung &amp; Fallstrick |
| :--- | :--- | :--- |
| `driver_htc_business_streaming.displayFrequency` | `90` | **Muss `90` sein** (bei `120` kollidiert der Takt mit 90-Hz-Direct-Mode &rarr; DXGI-Timeouts / `~59,6 FPS`). |
| `steam.app.244210` (`Assetto Corsa`) | `resolutionScale=130`, `disableAsync=false`, `motionSmoothingOverride=2`, `worldScale=1` | `100 %` liefert bei `supersampleScale=1` nur `2366×2366`; `130 %` (`~2700×2700`) schärft Kanten spürbar. `motionSmoothingOverride=2` (AUS) verhindert Reprojektions-Wobble in Kurven. |
| `steamvr` | `supersampleManualOverride=true`, `supersampleScale=1`, `allowDisplayLockedMode=true`, `allowSupersampleFiltering=true`, `showMirrorView=false` | `gpuSpeedRenderTargetScale=1.5` (RTX 5070 Ti `4101` Horsepower) würde ohne `supersampleManualOverride=true` automatisch hochskalieren! |
| `audio` | `enablePlaybackDeviceOverride_*` auf `false` prüfen, `viveHDMIGain=false` | Windows-Standard bleibt auf Boxen (`Realtek`), während `@sarah` über `:8092` direkt `Lautsprecher (VIVE Virtual Audio Device)` anspricht. |
| `power` | `overrideWindowsPowerScheme=true`, `pauseCompositorOnStandby=false`, `powerOffOnExit=false`, `returnToWatchdogTimeout=0`, `turnOffScreensTimeout=600` | Verhindert Compositor-Schlafpausen oder vorschnelles Abschalten der Displays in Boxenpausen. |

</details>

<details>
<summary>1.3 Assetto Corsa Basis-Grafik (<code>video.ini</code> &amp; <code>oculus.ini</code>)</summary>

`C:\Users\Mike\Documents\Assetto Corsa\cfg\video.ini` steuert bei AC im Modus `OPENVR` **sowohl** das Desktop-Mirror-Fenster **als auch** die internen VR-Render-, Schatten-, Anti-Aliasing- und Post-Processing-Parameter (wird beim Schließen von `acs.exe` zurückgeschrieben).

| Sektion &amp; Key | VR-Soll (Golden) | Desktop vs. VR Wirkung |
| :--- | :--- | :--- |
| `[CAMERA] MODE` | `OPENVR` | Aktiviert SteamVR-Ausgabe (`DEFAULT` für Desktop-Replay / Sandbox). |
| `[VIDEO] FULLSCREEN` | `0` | **Kritisch:** `FULLSCREEN=1` bindet `acs.exe` an den `60 Hz`-4K-Monitor-Swapchain &rarr; deckelt selbst mit `VSYNC=0` den VR-Takt auf `~60 FPS`! |
| `[VIDEO] VSYNC` | `0` | `VSYNC=1` kollidiert mit OpenVR-Direct-Mode &rarr; `142× AcquireSync WAIT_TIMEOUT`. |
| `[TRIPLE_BUFFER] ENABLED` | `0` | Erhöht Frame-Queue-Latenz und Sync-Timeouts in VR; muss explizit `0` (oder abwesend) sein. |
| `[VIDEO] WIDTH`, `HEIGHT`, `REFRESH`, `INDEX` | `3840`, `2160`, `60`, `655` | Desktop-Mirror-Fenster &amp; DXGI-Modusindex (`655` = aktueller HISENSE-Modus in `log.txt`; vorher `405`). `FPS_CAP_MS=0`. |
| `[VIDEO] AASAMPLES`, `ANISOTROPIC`, `SHADOW_MAP_SIZE` | `4`, `16`, `1024` | `4×` MSAA + `16×` AF für Distanzschärfe gegen Kurvenflimmern; `SHADOW_MAP_SIZE <= 1024` spart GPU-Zeit (`7,99 ms`). |
| `[POST_PROCESS] ENABLED`, `FILTER`, `DOF`, `FXAA`, `GLARE`, `QUALITY`, `HEAT_SHIMMER`, `RAYS_OF_GOD` | `1`, `pureVR`, `0`, `1`, `2`, `4`, `0`, `0` | `pureVR` liefert VR-Luminanz; `DOF=0` &amp; `HEAT_SHIMMER=0` vermeiden Unschärfe; `GLARE <= 2` &amp; `QUALITY <= 4` halten das `11,11 ms`-Budget. `FXAA=1` wird für CSP `Graphics Adjustments` / `FSR` benötigt. |
| `[EFFECTS] MOTION_BLUR`, `RENDER_SMOKE_IN_MIRROR`, `SMOKE` | `0`, `0`, `2` | `MOTION_BLUR=0` gegen Übelkeit/Schmieren; `RENDER_SMOKE_IN_MIRROR=0` halbiert Partikelkosten. |
| `[MIRROR] HQ`, `SIZE` | `0`, `1024` | Niedrige Spiegel-Qualität reicht in VR und schützt die `90 Hz`-Frametime. |
| `[CUBEMAP] FACES_PER_FRAME`, `SIZE`, `FARPLANE` | `2`, `512`, `2400` | `2` Flächen/Frame statt `6` vermeidet zyklische GPU-Spikes. |
| `oculus.ini` | `AUTOSELECT_RIFT_AUDIO_DEVICE=0`, `PIXEL_PER_DISPLAY=1`, `MIRROR_TEXTURE/ENABLED=0` | `PIXEL_PER_DISPLAY=1` lässt Skalierung sauber bei SteamVR (`resolutionScale`) statt doppeltem Multiplier. |

</details>

<details>
<summary>1.4 Content Manager (<code>0.8.2895</code>): Presets, Start-Helfer &amp; Schutz gegen <code>video.ini</code>-Drift</summary>

**Wie Content Manager vor und nach einem Rennen eingreift (`Main Log_*.log`):**
1. **`Presets\Video Settings\*.cmpreset`:** JSON-Container mit `VideoData` (`video.ini`), `GraphicsData` (`dxgi` [DX11]-Block) und `OculusData` (`oculus.ini`). Auf SimRacer sind `pure NV_4k.cmpreset` und `VR_90Hz_Golden.cmpreset` synchron auf den `90 Hz`-VR-Stand gebracht.
2. **`[GameWrapper:177] StartAsync_Prepare(): Trying to fix resolution just in case…`:** Korrigiert vor jedem Start `INDEX` / `REFRESH` in `video.ini`, falls der hinterlegte Display-Modusindex nicht zum aktiven Monitor passt.
3. **`ModeSpecificPresetsHelper` / `WeatherSpecificVideoSettingsHelper`:** Erlauben pro Modus/Wetter eigene Presets (auf SimRacer aktiv: `Custom presets active: False`).
4. **`TemporaryFileReplacement` &amp; `AppIdStarter`:** Sichert/ersetzt z. B. `controls.ini` (`controls.ini_backup_cm_carspec`) für Car-Specific Controls (`500°`, `0.88` scale) und startet `acs.exe` über `AppIdStarter` (vermeidet den `libcef.DLL`-OOM-Absturz `0x4000001f` des 32-Bit-Originallaunchers bei `337` Fahrzeugen).

**Warum `video.ini` am `02.12.2026` gedriftet war (Forensik):**
- Nicht *Presets-Per-Mode* war schuld (`False`), sondern ein beim `01:23`-Fix offen gebliebenes CM (`00:44:23–03:25:24`), das veraltete Preset `pure NV_4k.cmpreset` (gespeichert um `20:33:36.443`, `598 B` mit `FULLSCREEN=1`, `GLARE=4`, `QUALITY=5`, `SHADOW_MAP_SIZE=512`), CMs Auflösungsprüfung vor dem Start sowie der `acs.exe`-Exit-Flush um `21:13:03`.

**Warum kein `attrib +R` (Read-Only) genutzt wird, sondern eine 3-Schicht-Absicherung:**
- Ein hartes Read-Only-Attribut löst bei CM (`StartAsync_Prepare`) und `manage-simracer-session.ps1` (Host-4K-Replay) `UnauthorizedAccessException` aus.
- **3-Schicht-Lösung:**
  1. Synchronisierte CM-Presets (`pure NV_4k.cmpreset` + `VR_90Hz_Golden.cmpreset`).
  2. Golden Master `C:\ac-sandbox\shared\config\video_vr_90hz_golden.ini` (lokal &amp; SimRacer gespiegelt).
  3. Selbstheilender Guard `Invoke-VrVideoIniGuard` in [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1) (im 3-s-Watchdog &amp; als `-Action GuardVideoIni`): prüft bei gestopptem `acs.exe`, inaktivem Host-Replay und `CAMERA/MODE=OPENVR` harte VR-Invarianten (`FULLSCREEN=0`, `VSYNC=0`, `TRIPLE_BUFFER/ENABLED=0` sofern gesetzt, `DOF=0`, `MOTION_BLUR=0`), erzwingt `ANISOTROPIC >= 8` (`16` gegen Banden-Unschärfe) und deckelt `SHADOW_MAP_SIZE <= 2048`, `GLARE <= 3`, `QUALITY <= 4`, ohne User-Presets unnötig zu überschreiben. Ergänzt durch `Invoke-VrRadioBridgeGuard` (`20 s`-Cooldown) + `AtLogOn`-Trigger für Port `:8092`.

</details>

<details>
<summary>1.5 Custom Shaders Patch (<code>CSP v0.2.11 b3465</code>): Alle VR- &amp; Grafik-Stellhebel</summary>

Quelle: Installierte CSP-Spezifikation (`C:\Program Files (x86)\Steam\steamapps\common\assettocorsa\extension\config\*.ini`) gegen aktive SimRacer-User-INIs (`Documents\Assetto Corsa\cfg\extension\*.ini`).

| CSP-Modul | Zentrale Optionen (`v0.2.11`) | Verhalten, Nebenwirkungen &amp; SimRacer-Regel |
| :--- | :--- | :--- |
| **`vr_tweaks.ini`** (`Mode tweaks: VR`) | `[SINGLE_PASS_STEREO]`: `ENABLED`, `USE_SINGLE_POSTPROCESSING_PASS`, `USE_VRS`, `VRS_RATE`, `VRS_AREA`; `[MASKING_STENCIL]`: `ENABLED`, `NORMALIZE_STENCIL` | **Halbes-Bild-Schutz:** Frühere Presets mit `FSR/ACTIVE=1` umgingen SPS still (*„Not available with FSR“*). Bei `FSR/ACTIVE=0` darf auf RTX 5070 Ti + `Pure` + VIVE Focus Vision (`7000×3500`-Target) **`SINGLE_PASS_STEREO/ENABLED=0`** laufen (Dual-Pass benötigt laut `vrcompositor.txt` nur `~5 ms` GPU / `~4,4 ms` CPU bei `0` Drops). Zudem explizit `USE_SINGLE_POSTPROCESSING_PASS=0`, `USE_VRS=0`, `MASKING_STENCIL/ENABLED=0`, `NORMALIZE_STENCIL=0` und `VR_HUD/NO_POSTPROCESSING=0` setzen. |
| **`vr_tweaks.ini`** (OpenVR/HUD/Mirror) | `[MASKING_STENCIL]`, `[OPENVR_TWEAKS]` (`SUBMIT_FIRST=1`, `OPENCOMPOSITE_COMPATIBLE`), `[VR_MIRRORING]`, `[VR_HUD]` (`ENABLED=1`, `BASE_OFFSET=-200, 0, 0`, `MOVE_WITH_HEADSET`, `RENDER_MODE`), `[EXTRA_TWEAKS]` (`EXTRA_EYES_MARGIN_MM`, `EXTRA_DITHERING`, `AUDIO_STEREO_FIX`) | `vr_tweaks.ini` bleibt auf SimRacer unverändert (`VRS_RATE=2`, `VR_HUD/ENABLED=1`, `CONTROLLERS_INTEGRATION` `0`). |
| **`graphics_adjustments.ini`** | `[BASIC] FORCE_FXAA=1`; `[RENDER_SCALE] SCALE`; `[FSR] ACTIVE`, `OLD_IMPLEMENTATION` (`0`/`1`), `QUALITY` (`0.883`/`0.75`/`0.667`/`0.5`) bzw. `QUALITY2` (`0.87`/`0.77`/`0.67`/`0.59`/`0.5`), `SHARPEN`/`SHARPEN2`, `ADJUST_MIP_BIAS`; `[LODS]` &amp; `[VISIBLE_CARS]` (`MIRROR=1,3,7,12`); `[VR_CLIP_PLANES]` (`0.05..15000`); `[ANTIALIASING_MSAA]` (`CUSTOM_RESOLVE`); `[ANTIALIASING]` (`MODE`: `YEBIS`/`CMAA`/`FXAA3`/`SMAA`, `FFXCAS_PASS=1`) | `RENDER_SCALE` ist **inkompatibel mit `FULLSCREEN=1`**. `FSR` erfordert AC-Neustart und schließt Single Pass Stereo aus; auf SimRacer lief `FSR ACTIVE=1` (`QUALITY=0.883`), was trotz `7,99 ms` GPU-Reserve Schärfe in Kurven kosten kann (`FFXCAS_PASS=1` schärft gegen VR-Linsen-Weichzeichnung). `VISIBLE_CARS/MIRROR` schützt CPU/GPU im Rückspiegel. |
| **`dxgi_tweaks.ini`** | `[COMMON]` (`DPI_AWARE`, `MAXIMUM_LATENCY`, `TRUE_BORDERLESS`, `BACKGROUND_PAUSE`, `ACCELERATED_EXIT`), `[BASIC]` (`ENABLED=1`, `ALLOW_TEARING=1`), `[HDR]` | **DXGI Flip Model funktioniert nicht bei `FULLSCREEN=1`**; im VR-Modus deaktiviert CSP das Modul komplett (`Extension DXGI Tweaks disabled: not available in VR mode`). |
| **`extra_fx.ini`** | `[BASIC] ENABLED`, `ALLOW_IN_TRIPLE`; `[TAA]`; `[SSLR] TRACING_QUALITY3` (`0..4`, `STEPS_SIMPLE`, `STEPS_HIZ`); `[ASSAO]` / `[HBAO]` / `[SSAO]`; `[SS_LIGHTING]` | **CSP-Hinweis:** *„only works for single screen without VR, with post-processing enabled“* — daher in VR deaktiviert lassen (`BASIC/ENABLED=0`). |
| **`grass_fx.ini`** | `[BASIC] QUALITY` (`0` Very low .. `4` Very high), `SKIP_LOADING_OLD_MESHES=1`; `[RENDERING] SMOOTHER_BLENDING`, `CAST_SHADOWS`, `EXTRAFX_PASS` | `QUALITY <= 4` (Empfehlung bei Shimmering: `QUALITY=3`, `SMOOTHER_BLENDING=1` nur wenn GPU-Budget frei). |
| **`smart_mirror.ini`** | `[PERFORMANCE] COMPACT_FORMAT=1`, `SKIP_FRAMES` (`0..3`); `[CUSTOM_RENDER_DISTANCE]`; `[REAL_MIRRORS] ENABLED`, `ALTER_FOV` (`0..3`), `VR_STEREO`, `VR_LOCK`, `RENDER_PER_FRAME` (`0..3`) | `SKIP_FRAMES` hat in CSP den Hinweis *„might not work that well in VR“*. `REAL_MIRRORS` mit `RENDER_PER_FRAME=1` statt `0` senkt GPU-Last bei mehreren Spiegeln. |
| **`reflections_fx.ini`** &amp; **`weather_fx.ini`** | `MAIN_CUBEMAP/USE_64BPP_2=0`, `LOCAL_CUBEMAPS_CARS2/TRACKS2`, `REFRACTING_HEADLIGHTS2/CACHE`; `weather_fx`: `IMPLEMENTATION=pure`, `CONTROLLER=pureCtrl static`, `PP_TWEAKS/FULL_RESOLUTION=1`, `USE_COMPATIBLE_SKY_SHADER` | `USE_64BPP_2=0` &amp; `CUBEMAP/FACES_PER_FRAME=2` verhindern VR-Frametime-Spitzen; `USE_COMPATIBLE_SKY_SHADER=0` kann auf neueren GPUs ~2 % FPS bringen. |
| **`particles_fx.ini`** &amp; **`general.ini`** | `SMOKE/ENABLED=0`, `SPARKS/ENABLED=0`, `MARBLES_2/ENABLED=0`, `AC_PARTICLES/LIT_PARTICLES=0`; `general.ini`: `OPTIMIZATIONS_CPU` (`FLATTEN_NODES=1`, `HYPERTHREADING_FIX=1`), `OPTIMIZATIONS_GPU` (`DEDUPLICATE_MESHES=1`, `QUERY_BASED_MAPPING=1`, `UPGRADE_TEXTURES=1`), `FPS_LIMIT_TWEAKS/USE_ADJUSTED_FRAME_TIME=1` | Deaktivierte Luxus-Partikel (`SMOKE`/`SPARKS`/`MARBLES_2`) stabilisieren das `11,11 ms`-Budget in Zweikämpfen und Kurven. |

</details>

<details>
<summary>1.6 Verbindliche Arbeitsregeln für <code>@dark</code> &amp; <code>@light</code></summary>

* **`@dark` (Windows-11-Sandbox `ac-win11-sandbox`):**
  * Prüft alle `video.ini`- und CSP-Parameteränderungen zuerst im Dry-Run gegen `:ro`-Kopien (`Original_AC_Settings:ro`, `Original_AC_Content:ro`) auf `1920×1080` (`CAMERA/MODE=DEFAULT`) und validiert Logs (`ReadLogs`, `> 6 s` Check gegen `0xc0000374`) sowie Syntax.
  * Darf niemals behaupten, ein Sandbox-Lauf beweise `90 Hz`-VR-Frametimes (VIVE/SteamVR existiert nur am Host).
* **`@light` (Nativer SimRacer-Host Orchestrator):**
  * Hält bei laufendem `acs.exe` oder `vrserver.exe` (`LIVE_RACE`) strikt `0 %` Ollama-Last auf der RTX 5070 Ti (`OLLAMA_KEEP_ALIVE=0`, Failover auf `cyborg .145`) und lässt `ac-win11-sandbox` durch `rig-hub.ps1` pausiert.
  * Nutzt für Drift-Prüfung/Reparatur `rig-hub.ps1 -Action GuardVideoIni` bzw. `Check-VrInvariants.ps1` (`FAIL=0`), **setzt niemals `attrib +R` auf `video.ini`** und synchronisiert `AI test setup.cmpreset` / `AI test setup.ini` sowie `VR_90Hz_Golden.cmpreset`.
  * Respektiert bei Host-Replays (`manage-simracer-session.ps1`), dass `backup_state.json` / `MODE=DEFAULT` den Guard sauber pausiert und nach Replay-Ende per Hash-Restore zum Golden-Zustand zurückkehrt.

</details>

<details>
<summary>1.7 Forensik &amp; Härtung vom 03.12.2026: Start-Crashs, Schärfe-Analyse (`AI test setup`), `@sarah` Headset &amp; Monza 2023</summary>

1. **Warum AC mehrfach 9–10 VR-Startversuche brauchte (`22:58–23:18`):**
   * **Minidump `acs.exe.87164.dmp` (`0xc0000005`):** Crash in `NvCamera64.dll+0x6f3b54` &rarr; `NvMessageBus.dll` während DX11-Init. Fix: `HKCU:\Software\NVIDIA Corporation\Ansel` `IPCenabled=0`, `FreestyleEnabled=False`.
   * **Minidumps `acs.exe.{90248,95196,93264,82452,74716}.dmp` (`0xc0000374` Heap Corruption):** Absturz in `dwrite.dll+0xda592a` &rarr; `nvwgf2umx.dll` durch nebenläufiges `UPGRADE_TEXTURES=1` / `BC7_CACHE=1`, `DX_DEVICE_PRIORITY=7` und `DXGI_TWEAKS TRIPLE_BUFFERING=1`. Fix in `AI test setup.ini`: `UPGRADE_TEXTURES=0`, `BC7_CACHE=0`, `DX_DEVICE_PRIORITY=0`, `DXGI_TWEAKS/ENABLED=0`, `GRACEFUL_START=5`.
   * **HMD-Standby/`installed.log=-1` Loop:** Kurzes SteamVR-Standby während Init löste CM-Neuextraktionen aus.
2. **Warum die Schärfe nur auf der Rennlinie lag (+ Bandenflimmern &amp; Kurven-Wackler):**
   * **CSP `USE_VRS=1` (Default bei `SINGLE_PASS_STEREO`):** Renderte nur das zentrale `0.3×0.3`-Feld voll und drückte seitliche Banden (`&gt;0.5`) auf `1/16`-Shading (`X1_4X4`).
   * **VIVE `RRServer` `CP=1` (`FC.json`):** Periphere Kompressions-Stufe `RSP=0.25` (im VIVE Hub ausschalten: Foveated Rendering/Compression = AUS).
   * **`ANISOTROPIC=0` + `FSR=0.883` + `TILT_MIP_BIAS=-2.5` + SteamVR `100 %` (`2366²`):** Unter-native Renderbasis kombiniert mit 0× AF und `-2.5`-LOD-Bias auf Alpha-Test-Leitplanken (`FFXCAS_PASS=1`, `CMAA ULTRA` `CMAA_EXTRA_SHARP=1`, `ANISOTROPIC=16`, `FSR=0`, `TILT_MIP_BIAS=-0.5`, SteamVR `130 %` beheben das).
   * **`Neck FX` in VR (`TRACK_FOLLOWING_MULT=0.33`, `STEERING_MULT=0.33`) + SteamVR Motion Smoothing:** Künstliches Look-to-Apex-Drehen und Reprojektion erzeugen Wackler in Kurven &rarr; `NECK/BASIC` &amp; `SCRIPT` (`ENABLED=0`, `ENABLED_IN_VR=0`) und `motionSmoothingOverride=2`.
3. **`@sarah` Headset-Routing (`:8092`):** `Invoke-VrRadioBridgeGuard` + `AtLogOn`-Trigger halten `:8092` online; `sarah_worker.py` (`read_sarah_voice_mode`) und `sarah_chat.py` (`_resolve_tts_routing`) erzwingen bei `vr_ptt` `--no-local` ohne stillen IdeaPad-Fallback.
4. **Monza 2023 (`monza_f1_2023` by Pyyer):** Nicht-destruktiv über `extension/vr_mips_2023.zip` (`48` POT-skalierte DDS mit `9..12` Hardware-Mipmaps gegen `mips=1`-Bandenflimmern) + `ext_config-vr-opt.ini` (schaltet Pyyers `30 Hz` 13-Kamera-3D-Renderpass `[DISPLAY_...] MODE=CAMERA` und `people.kn5` ab; `.kn5`-Dateien bleiben unberührt).

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Invarianten-Check ausführen:** Prüfe mit [`Check-VrInvariants.ps1`](../../labs/07_vr_engineering/Check-VrInvariants.ps1) alle VR-Regeln gegen `C:\Users\Mike\Documents\Assetto Corsa\cfg` (`Ergebnis: OK=23 | WARN=0 | FAIL=0`).
2. **Self-Healing verifizieren:** Rufe `rig-hub.ps1 -Action GuardVideoIni` auf SimRacer auf und prüfe, dass `status` = `ok` bzw. bei absichtlicher Abweichung `repaired` inklusive `[VideoGuard]`-Eintrag in `rig_YYYYMMDD.log` erscheint.
3. **Wissensabruf testen (`@dark` / `@light`):** Suche per `doc_knowledge_interface.py --action search --query "CSP 0.2.11 Single Pass Stereo FSR VIVE"` und lade gezielt Abschnitt `1.5`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Verwandte VR-Module:** [01 • VR-Architektur, Frametimes &amp; Diagnose](./01_vr-architektur-frametimes-und-diagnose.md) · [02 • VR-Audio &amp; Boxenfunk-Checkliste](./02_vr-audio-und-sarah-boxenfunk-checkliste.md) · [`labs/07_vr_engineering/README.md`](../../labs/07_vr_engineering/README.md)
* **Wissensbasis-Mirror für Agenten:** [`vr_vive_ac_cm_csp0211_reference.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/vr_vive_ac_cm_csp0211_reference.md) · [`rig_dark_optimization_core.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/rig_dark_optimization_core.md)
* **Skripte &amp; Golden Master:** [`rig-hub.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig-hub.ps1) (`Invoke-VrVideoIniGuard`) · [`Check-VrInvariants.ps1`](../../labs/07_vr_engineering/Check-VrInvariants.ps1) · [`video_vr_90hz_golden.ini`](../../../assetto-corsa-content/ac-sandbox/shared/config/video_vr_90hz_golden.ini)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`VIVE RRServer 90 Hz / 3072×3072` · `SteamVR displayFrequency=90` · `video.ini FULLSCREEN=0 / VSYNC=0 / TRIPLE_BUFFER=0` · `CM StartAsync_Prepare & pure NV_4k.cmpreset` · `CSP v0.2.11 b3465` · `FSR vs. Single Pass Stereo` · `No-Black-Left-Eye Invariante` · `rig-hub.ps1 Invoke-VrVideoIniGuard (ohne +R)` · `Check-VrInvariants OK=18`

* **Merksatz 1:** `FULLSCREEN=1` in `video.ini` zwingt AC selbst bei `VSYNC=0` auf den `60 Hz`-4K-Monitor-Takt; `FULLSCREEN=0` + `VSYNC=0` + `TRIPLE_BUFFER/ENABLED=0` sind Pflicht für echte `90 FPS`.
* **Merksatz 2:** Kein `attrib +R` auf `video.ini` — stattdessen halten synchronisierte CM-Presets (`pure NV_4k.cmpreset`, `VR_90Hz_Golden.cmpreset`), der Golden Master und der `3 s`-Watchdog-Guard (`Invoke-VrVideoIniGuard`) die Konfiguration ohne Schreibkonflikte stabil.
* **Merksatz 3:** CSP `v0.2.11` trennt strikt zwischen VR-kompatiblen Tweaks (`FFXCAS_PASS=1`, `VISIBLE_CARS/MIRROR`, `VR_CLIP_PLANES`) und Single-Screen-Modulen (`extra_fx`, `DXGI Flip Model`) sowie inkompatiblen Kombinationen (`FSR` vs. `Single Pass Stereo`).

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.

### Nachtrag 2026-12-03 (V2: Banden-Schärfe, Brücken-Flackern Monza 2023 & NVIDIA NVDRS)

Die Forensik des `11:46–11:58`-Monza-2023-Stints (`pid 44308`) zeigte drei Hauptursachen für unscharfe Banden-Schriftzüge in engen Kurven und starkes Distanz-Flackern der Pyyer-Brücken-Overlays:

1. **Globaler NVIDIA-Treiber-Filter (`Base Profile` → geerbt auf `Assetto Corsa`):** `Enable FXAA = 1`, `MFAA = 1`, `Triple Buffering = 1` und `Texture filtering - Quality = Quality (0)` weichzeichneten feine Banden-Schriften über das gesamte Bild hinweg und verursachten temporale Kurven-Unschärfe. Lösung per NVDRS-Profil-Override nur für `Assetto Corsa` (`Backup`: `C:\ac-sandbox\backups\nvdrs_backup_20261203.txt`): `FXAA=0`, `MFAA=0`, `Triple Buffering=0`, `Texture Filtering Quality = High Quality (-10 / 0xFFFFFFF6)`.
2. **Dual-Pass-GPU-Limit & CSP Post-AA (`AI test setup` + `video.ini`):** Bei `SteamVR 130 %` (`3500×3500` pro Auge) erreichte `vrcompositor.txt` `GPU 10.220 ms` / `CPU 9.478 ms` mit `442` `WAIT_TIMEOUT`-Presents. Zusätzlich glättete `CMAA ULTRA` schräge Schriftzüge über `4x MSAA` hinweg und `TILT_MIP_BIAS=-0.5` war zu konservativ. Gefixt auf `MODE=DISABLED` + `FFXCAS_PASS=1` (`0.68`), `TILT_MIP_BIAS=-1.25`, `SHADOW_MAP_SIZE=1024`, `POST_PROCESS/QUALITY=2`.
3. **Monza 2023 Brücken-Overlays (`monza_f1_2023\extension\`) & 24-Bit-Z-Buffer:**
   - Alle `19` neuen `Bridge*_2023.png` in `billboards2023.kn5` lagen ungemippt als PNG (`mips=1`) vor, und `Fencemarkers*` (`2304×1024`) waren in v1 auf `2048×1024` herunterskaliert. `vr_mips_2023.zip` v2 (`86` Lanczos-POT-DDS mit vollen Mipmaps) hebt `Fencemarkers*` auf `4096×1024` und versorgt alle Brücken, `PitNames*`, `GroundT*`, `Podium*` und `RolexClock*` verlustfrei mit Mip-Ketten (`21` native `Section2023.*` `DX10/BC7 mips=12` unverändert belassen).
   - Gleichzeitig überlagern `Bridge01..06` ihre `BillboardBackground`-Träger mit `15 cm` (`Bridge08c/d` vs. `monza.kn5/bridge_base002` sogar `0.7–4.8 mm` an Kanten, `15–21 cm` Frontfläche). Bei `VR_CLIP_PLANES NEAR_PLANE=0.05 / FAR_PLANE=15000` (`300.000:1`) beträgt die Z-Auflösung bei `400–500 m` ~`19 cm` → starkes Distanz-Z-Fighting. **`NEAR_PLANE=0.25 / FAR_PLANE=5000`** verbessert die Tiefenauflösung um Faktor ~`15×` auf ~`1.2–1.5 cm` ohne Cockpit-Clipping.
   - Da sämtliche Optimierungen über `extension\ext_config-vr-opt.ini` + `vr_mips_2023.zip` im Originalordner `monza\monza_f1_2023\extension\` greifen, bleiben alle `.kn5`-Dateien unverändert und im Content Manager muss **keine** separate Strecke installiert/ausgewählt werden.

### Nachtrag 2026-12-08 (`AI test setup`: 15-cm-Früh-Clipping, `dx11.ini` `MIP_LOD_BIAS=0` &amp; `CMAA`/`FSR`)

Nach Prüfung der CM-Presets (`Video Settings\AI test setup.cmpreset` &amp; `Custom Shaders Patch Presets\AI test setup.ini`) sowie der nativen Live-Configs auf `SimRacer` (`192.168.178.68`) wurden zwei Verifikationskorrekturen durchgeführt (Backups `*.bak_20261208_vrfix2`):

1. **15-cm-Früh-Clipping nahe der VR-Brille (`NEAR_PLANE`):** In `graphics_adjustments.ini` und `AI test setup.ini` lag `[GRAPHICS_ADJUSTMENTS:VR_CLIP_PLANES] NEAR_PLANE=0.22` (`22 cm`), wodurch das eigene Fahrzeug vor Erreichen der Brillenposition beschnitten wurde. Herabsetzen auf **`NEAR_PLANE=0.06`** (`FAR_PLANE=4500`) beseitigt das Früh-Clipping im Cockpitbereich.
2. **VR-Glitzern &amp; Überschärfung (`dx11.ini` + `graphics_adjustments.ini` + `video.ini`):**
   * `dx11.ini`: `MIP_LOD_BIAS: -1.0 -> 0`, `SKYBOX_REFLECTION_GAIN: 1.15 -> 1.0`.
   * `graphics_adjustments.ini` / `AI test setup.ini`: `ANTIALIASING MODE: YEBIS -> CMAA`, `CMAA_EXTRA_SHARP: 1 -> 0`, `FFXCAS_PASS: 1 -> 0`, `FSR OLD_IMPLEMENTATION=1 / QUALITY=0.883 / SHARPEN=0.15`, `TILT_MIP_BIAS=-0.75`.
   * `video.ini` / `AI test setup.cmpreset`: `AASAMPLES: 2 -> 4`, `GLARE: 3 -> 2`, `DOF=0`, `FULLSCREEN=0`, `VSYNC=0`, `TRIPLE_BUFFER/ENABLED=0` (konvergiert mit `Invoke-VrVideoIniGuard`, `rig_20261208.log` ohne Drift nach Anwendung).
3. **Unverändert &amp; Abgrenzung (`vr_tweaks.ini` vs. Tracker-Rig):** `VR_HUD/BASE_OFFSET=-200, 0, 0` (Preset-Standard) und `USE_VRS=0` blieben erhalten (`SINGLE_PASS_STEREO_REAL` bleibt aus/`0`). Das physische Mixed-Reality-/Passthrough-Alignment zwischen VIVE-Tracker und 3D-Fahrzeugmodell liegt außerhalb der CM-Presets (u. a. in `src/vr_rig.lua`). Siehe auch [Incident 02 (`08.12.2026`)](../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md).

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
<li>├─ <a href="../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md">03 • VR-Settings: VIVE, AC, CM &amp; CSP v0.2.11</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
