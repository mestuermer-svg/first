> **Thema:** Das `.kn5`-Konzept im Detail — Binärschichten, Multi-`.kn5`-Layouts (`models_*.ini`), Multi-Slot-Shader (`ksMultilayer`), Content-Manager-/CSP-Integration & Praxisfall Abu Dhabi (`night_acu_yasmarina`)
> **Autor:** Michael Stürmer
> **Datum:** 05.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (06 AC KN5 Modding)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 06 KN5](./README.md) · [🛠️ Praxis-Lab 06](../../labs/06_ac_kn5_modding/README.md) · **Vorheriges:** [⬅️ 02 • Track-Mipmapping & Tool-Workflow](./02_track-mipmapping-vr-opt-und-tool-workflow.md) · **Nächstes:** [➡️ 04 • CM &amp; CSP Einschulung (`@light`)](./04_content-manager-und-csp-vollstaendige-einschulung.md)

**Module in `06_AC_KN5_Modding/`:**
- [01 • `.kn5`-Binärformat, Entwicklungsumgebung & non-destruktives Modding](./01_kn5-format-entwicklungsumgebung-und-setup.md) · `inspect_kn5.py` · `ext_config_template.ini`
- [02 • Track-Mipmapping, VR-Schärfe & Tool-Workflow (`@dark` / `qwen3.5:9b` / `cm_track_architect`)](./02_track-mipmapping-vr-opt-und-tool-workflow.md) · `track_mip_architect.py`
- 👉 **[03 • `.kn5`-Konzept, Track-Multi-Slots (`ksMultilayer`) & CM/CSP-Integration](./03_kn5-konzept-track-slots-und-cm-integration.md)** *(aktuell)* · [`ext_config_track_vr_opt_template.ini`](../../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini)
- [04 • Vollständige CM- &amp; CSP-Einschulung für `@light` (`cm_csp_operator`)](./04_content-manager-und-csp-vollstaendige-einschulung.md) · `cm_csp_manager.py`

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code & MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md) · [🌐 08 Heimnetz & VPN](../08_Heimnetzwerk_VPN/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die **4 Binärschichten** einer `.kn5`-Datei (`Header` $\rightarrow$ `Textur-Pool` $\rightarrow$ `Materialien mit Properties & Sampler-Slots` $\rightarrow$ `Node-Baum`) vollständig verstehen und mit [`inspect_kn5.py`](../../labs/06_ac_kn5_modding/inspect_kn5.py) auslesen können.
* Verstehen, wie sich **Fahrzeug-`.kn5`** (`<car>.kn5` + LODs + `collider.kn5` + `lods.ini`) von **Multi-`.kn5`-Strecken** unterscheiden, bei denen `models_<layout>.ini` festlegt, welche `.kn5`-Dateien überhaupt geladen werden.
* Die **Shader-Sampler-Slots** (insbesondere `ksMultilayer` mit `txDiffuse`, `txMask`, `txDetailR/G/B/A`) sicher von simplen `ksPerPixel`-Materialien abgrenzen, sodass CSP-Overrides (`ext_config-vr-opt.ini` + `vr_mips_opt.zip`) niemals falsche Slots überschreiben.
* Den kompletten **Content-Manager-/CSP-Ladeweg** nachvollziehen: additive CSP-Ebenen (`loaded/<track>.ini` + lokale `extension/ext_config.ini`), Metadaten-Auflösung (`ui_track.json`), Session-Vorbereitung in `race.ini`, Quick-Drive-`.cmpreset` und `@light`-Dispatch.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>3.1 Das <code>.kn5</code>-Konzept Schritt für Schritt: 4 Binärschichten &amp; Laufzeit-Override</summary>

Eine Assetto-Corsa-`.kn5`-Datei ist ein **self-contained Binärcontainer** (Little-Endian), den Kunos `ksEditor` aus 3D-Geometrie (`.fbx`) und Bilddateien erzeugt. Alle Texturen liegen bereits **eingebettet** im Container — AC sucht zur Laufzeit also **nicht** im Betriebssystem nach losen `.png`/`.dds`-Dateien neben der `.kn5`, außer der **Custom Shaders Patch (CSP)** fängt den Material-Slot per `extension/ext_config.ini` zur Ladezeit ab.

### Aufbau der 4 Binärschichten in der `.kn5`

| Schicht | Binäre Felder (Little-Endian) | Bedeutung für Modding &amp; Performance | Auslesbar mit |
| :--- | :--- | :--- | :--- |
| **1. Header** | Magic `sc6969` (`6 B`) + `version` (`int32`, meist `5` oder `6`) + optional `extra_header` (`int32` bei `version > 5`) | Identifiziert gültige `.kn5`; kaputte oder `0-B`-Dateien lösen beim AC-Start sofortigen Crash aus. | `--check-car-dir` / `--check-track-dir` |
| **2. Textur-Pool** | `tex_count` (`int32`), dann je Eintrag: `active` (`int32`), `name` (`len + UTF-8`), `length` (`int32`), `payload` (`PNG` `\x89PNG` oder `DDS ` inkl. `DX10`/BC7) | Jede Textur steckt direkt als Binary-Blob im Container. Auflösung (`WxH`), Zweierpotenz (`POT`) und `dwMipMapCount` entscheiden über VR-Flackern und VRAM. | `--file ... --top N` |
| **3. Materialien** | `mat_count` (`int32`), dann je Material: `name`, `shader`, `blend_mode` (`u8`), `alpha_tested` (`u8`), `depth_mode` (`int32` bei `v >= 5`), `Properties` (Name + **`40 Bytes`**: `float + vec2 + vec3 + vec4`), `Texture-Mappings` (**`(sampler_name, slot_idx, mapped_tex)`**) | Hier sitzt die „Verdrahtung“: Welcher Shader (`ksPerPixel`, `ksMultilayer`, `ksGrass`, `ksTree`) nutzt welchen `sampler_name` (`txDiffuse`, `txMask`, `txDetailA`, ...) mit welcher Textur aus Schicht 2? | `--file ... --material <name>` |
| **4. Node-Baum** | Hierarchie aus Nodes (`Transform` `4×4`-Matrix, `Dummy`-Hilfspunkte wie `WHEEL_LF`, `PIT_0`, Mesh-Vertices/UVs + `material_id`-Index) | Verweist per `material_id` nur indirekt auf Schicht 3; Geometrie-Tausch erfordert `Blender -> FBX -> ksEditor`, während Schicht 2/3 komplett **non-destruktiv** über CSP ersetzt werden können. | Kunos `ksEditor` / CM Custom Showroom |

```mermaid
flowchart LR
    subgraph KN5["Binärcontainer (.kn5, read-only / SHA-256 unverändert)"]
        direction TB
        N["4. Node-Baum<br/>Meshes + material_id + Dummies"] -->|"referenziert Index"| M["3. Material-Tabelle<br/>Shader + 40B-Properties<br/>+ Sampler-Slots (slot_idx)"]
        M -->|"Standard-Bindung"| T["2. Textur-Pool<br/>eingebettete PNG / DDS"]
    end
    subgraph CSP["Non-destruktives CSP-Override (extension/)"]
        direction TB
        INI["ext_config.ini<br/>[INCLUDE: ext_config-vr-opt.ini]"] --> R["[SHADER_REPLACEMENT_...]<br/>MATERIALS = ...<br/>RESOURCE_k = sampler_name"]
        R -->|"RESOURCE_FILE_k"| ZIP["vr_mips_opt.zip::<dds><br/>(POT Lanczos DXT5/DXT1, 11 Mips)"]
    end
    CSP -.->|"überschreibt gezielt Shader-Slots zur Ladezeit"| M
```

</details>

<details>
<summary>3.2 Multi-<code>.kn5</code>-Strecken vs. Fahrzeuge: Warum <code>models_&lt;layout&gt;.ini</code> entscheidet</summary>

Ein häufiger Denkfehler beim Einstieg lautet: *„AC lädt einfach alle `.kn5`-Dateien im Streckenordner.“* **Falsch.** Zwischen Fahrzeugen und Strecken gibt es zwei unterschiedliche Multi-File-Mechanismen:

* **Fahrzeugordner (`content/cars/<car_id>/`):**
  - Eine Haupt-`.kn5` (`<car_id>.kn5`, LOD A) + Distanzstufen (`*_lod_b.kn5`, `*_lod_c.kn5`, gesteuert über `data/lods.ini`) + **`collider.kn5`** für die Physik + `ui/ui_car.json`.
* **Streckenordner (`content/tracks/<track_id>/`):**
  - Große Strecken teilen Szene, Gebäude, Flutlichter und Saisondeko oft auf **mehrere `.kn5`-Dateien** auf. Entscheidend dafür, was Assetto Corsa und Content Manager tatsächlich laden, ist ausschließlich die zum Layout passende **`models_<layout>.ini`** (bzw. `models.ini` bei Einzel-Layout)!

### Verifizierter Praxisfall: Abu Dhabi Night (`night_acu_yasmarina`, Layout `gp`)

Im Streckenordner auf `SimRacer` liegen **6 `.kn5`-Dateien** — aktiv geladen durch `models_gp.ini` sind aber nur **3**:

| Datei im Ordner | Rolle in `models_gp.ini` | Größe | Texturen | Materialien | Mip-Kandidaten |
| :--- | :--- | :---: | :---: | :---: | :---: |
| **`1.kn5`** | `[MODEL_0]` (**AKTIV**) | `32,88 MB` | `13` | `12` | `0` |
| **`light.kn5`** | `[MODEL_1]` (**AKTIV**) | `33,38 MB` | `9` | `12` | `0` |
| **`night_acu_yasmarina.kn5`** | `[MODEL_2]` (**AKTIV**, `v5`) | `274,84 MB` | `198` | `197` | **`3`** |
| `2.kn5` | *(nicht in `models_gp.ini`)* (**INAKTIV**) | `29,70 MB` | `12` | `11` | `0` |
| `3.kn5` | *(nicht in `models_gp.ini`)* (**INAKTIV**) | `25,65 MB` | `13` | `12` | `0` |
| `4.kn5` | *(nicht in `models_gp.ini`)* (**INAKTIV**) | `21,21 MB` | `7` | `6` | `0` |

* **Wichtige Prüfregel:** Alle `252` Texturen über die 6 `.kn5`-Dateien verteilen sich ohne `camerafacing`-2D-Sprites (`camerafacing=0`) und ohne `BC7`-Texturen (`0`). Auch die `16` Alpha-Test-Materialien (`ksGrass`, `ksTree` `tree_val.dds` mit `ksAlphaRef=0.3`, `ksPerPixelAT`) sowie große Streckentexturen (`tyres_add1.dds`, `tarmac-sha.dds`) waren bereits POT & gemippt — genau **3** Texturen in `night_acu_yasmarina.kn5` waren noch optimierungsbedürftig.
* **SHA-256-Invariante:** Alle 6 `.kn5`-Dateien bleiben während Analyse, Zip-Bau, INI-Fix und Verifikation **auf das Bit identisch**.

</details>

<details>
<summary>3.3 Shader-Slots vs. <code>txDiffuse</code>-Falle: <code>ksMultilayer</code> am Material <code>grass general</code></summary>

Die wichtigste praktische Lektion für das `.kn5`-Konzept stammt direkt aus dem Praxisfall `night_acu_yasmarina` vom `05.12.2026`: **Eine Textur darf im CSP-Override niemals blind auf `RESOURCE_0 = txDiffuse` gesetzt werden!**

### Direkte Binär-Inspektion mit `inspect_kn5.py --material "grass general"`

```text
Material-Filter 'grass general' (1 Treffer):
  * grass general | shader=ksMultilayer blend=0 alpha=False props=12
      slot[0] txDiffuse      -> terrain_d.dds (DXT5 1024x1024 mips=1 POT)
      slot[1] txMask         -> terrain_mask.dds (DXT5 1024x1024 mips=1 POT)
      slot[2] txDetailR      -> terrain_detail1.dds (DXT5 1024x1024 mips=5 POT)
      slot[3] txDetailG      -> terrain_detail2.dds (DXT5 1024x1024 mips=5 POT)
      slot[4] txDetailB      -> terrain_detail3.dds (DXT5 1024x1024 mips=5 POT)
      slot[5] txDetailA      -> terrain_detail4.dds (DXT5 768x768 mips=1 non-POT)
```

### Warum `RESOURCE_0 = txDiffuse` bei `ksMultilayer` fatal war (und wie der Multi-Slot-Fix aussieht)

Bei `ksMultilayer` (ACs Standard-Terrain-Shader für Gras, Sand und Auslaufzonen) mischen RGBA-Kanäle der Splat-Maske (`txMask`) vier Kachel-Detailtexturen (`txDetailR`, `txDetailG`, `txDetailB`, `txDetailA`) über die Grundfarbe (`txDiffuse`):

| Textur im `vr_mips_opt.zip` (`1024×1024`, `DXT5`, `11` Mips) | Falscher Pauschal-Override (`txDiffuse`) | Korrekter Multi-Slot-Override (aktiv auf `SimRacer`) |
| :--- | :--- | :--- |
| **`terrain_d.dds`** | `RESOURCE_0 = txDiffuse` *(zunächst ok)* | `RESOURCE_0 = txDiffuse` |
| **`terrain_mask.dds`** *(RGBA-Steuermaske!)* | **`RESOURCE_0 = txDiffuse`** $\rightarrow$ überschreibt Grundfarbe mit der Splat-Maske; `txMask` bleibt ungemippt (`mipmaps=1`)! | **`RESOURCE_1 = txMask`** |
| **`terrain_detail4.dds`** *(ehem. `768×768` non-POT)* | **`RESOURCE_0 = txDiffuse`** $\rightarrow$ überschreibt Grundfarbe erneut; `txDetailA` bleibt `768×768` non-POT! | **`RESOURCE_2 = txDetailA`** |
| `terrain_detail1..3.dds` | *(unberührt)* | *(bereits `1024×1024` POT mit `5` Mips — unverändert belassen!)* |

So sieht der geprüfte Multi-Slot-Block in `extension/ext_config-vr-opt.ini` aus (verallgemeinert als Vorlage in [`ext_config_track_vr_opt_template.ini`](../../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini)):

```ini
[SHADER_REPLACEMENT_...]
ACTIVE = 1
DESCRIPTION = VR Mipmap Override for grass general (txDiffuse, txMask, txDetailA)
MATERIALS = grass general
SHADER = ksMultilayer
RESOURCE_0 = txDiffuse
RESOURCE_FILE_0 = extension/vr_mips_opt.zip::terrain_d.dds
RESOURCE_1 = txMask
RESOURCE_FILE_1 = extension/vr_mips_opt.zip::terrain_mask.dds
RESOURCE_2 = txDetailA
RESOURCE_FILE_2 = extension/vr_mips_opt.zip::terrain_detail4.dds
```

> **SPS-Analogie:** `RESOURCE_0 = txDiffuse` für alle Texturen ist wie das dreifache Überschreiben desselben Ausgangsworts (`AW0`) mit Sollwert, Maskenwort und Detailfaktor — man muss stattdessen exakt auf die in der `.kn5` verdrahteten **Sampler-Eingänge** (`txDiffuse`, `txMask`, `txDetailA`) parametrieren.

</details>

<details>
<summary>3.4 Content-Manager- &amp; CSP-Integrationskette: <code>loaded</code> vs. lokal, <code>ui_track.json</code>, <code>race.ini</code> &amp; <code>.cmpreset</code></summary>

Damit eine Strecke in Assetto Corsa, Custom Shaders Patch (CSP) und Content Manager sauber zusammenspielt, greifen **vier Konfigurationsebenen** ineinander:

1. **Globale CSP-Track-Config (`assettocorsa\extension\config\tracks\loaded\<track_id>.ini`):**
   - Von CM/CSP heruntergeladene Basis-Config der Strecke (bei `night_acu_yasmarina`: `8.758 B` / Flutlichter &amp; `NIGHT_SMOOTH`-Emissives plus `vao-patches\night_acu_yasmarina.vao-patch`).
   - Diese Datei wird für lokale VR-Mipmaps **nicht** editiert, da CSP sie additiv zusammen mit der streckenlokalen `extension/ext_config.ini` auswertet.
2. **Streckenlokale VR-Erweiterung (`content\tracks\<track_id>\extension\`):**
   - `ext_config.ini` bindet mit `[INCLUDE: ext_config-vr-opt.ini]` + `ACTIVE = 1` die lokalen Textur-Overrides aus `vr_mips_opt.zip` ein.
   - `track_mip_architect.py --action verify` (`analyze_track_kn5_mips`) prüft `.kn5`-Integrität, `dwMipMapCount > 1`, POT-Abmessungen im Zip und ob jede `RESOURCE_FILE_*`-Referenz in `ext_config-vr-opt.ini` real im Zip steckt.
3. **Ordner-ID vs. UI-Metadaten (`ui\<layout>\ui_track.json`):**
   - Auf der Platte heißt der Ordner oft technisch (z. B. `night_acu_yasmarina`), während Content Manager die menschenlesbaren Felder aus `ui\gp\ui_track.json` anzeigt:
     - `"name": "Yas Marina Grand Prix Circuit Night"`
     - `"city": "Abu Dhabi"`, `"country": "United Arab Emirates"`
     - `"tags": ["circuit", "acu", "Yas Marina"]`, `"length": "5.554m"`, `"pitboxes": "28"`, `"run": "anti-clockwise"`
   - Deshalb durchsuchen jetzt sowohl [`track_mip_architect.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py) (`resolve_track_paths` / `_resolve_track_by_metadata`) als auch [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) (`ListTracks` / `Resolve-AcContentItem`) nicht nur Ordnernamen, sondern auch `ui_track.json` (so löst `"Abu Dhabi"` direkt auf `night_acu_yasmarina` auf).
4. **Nächste Session vorbereiten &amp; in Content Manager laden (`race.ini` &amp; `.cmpreset`):**
   - **AC-Session-Datei (`Documents\Assetto Corsa\cfg\race.ini`):** `@light` setzt über `manage_sim_session (Set)` unter `[RACE]` gezielt `TRACK=night_acu_yasmarina` und `CONFIG_TRACK=gp` (unter Erhalt von `MODEL=rss_formula_hybrid_x_2026` und `SKIN=01_gsi_rss_black_27`).
   - **CM Quick-Drive-Preset (`AppData\Local\AcTools Content Manager\Presets\Quick Drive\F1 Yas Marina Night VR.cmpreset`):** JSON-Preset mit `"TrackId": "night_acu_yasmarina/gp"`, `"CarId": "rss_formula_hybrid_x_2026"`, `"CarSkinId": "01_gsi_rss_black_27"`, `"Time": 75600` (`21:00 Uhr`), `"Temperature": 28.0`, `"WeatherId": "3_clear"`.
   - **Start &amp; Preset-Laden auf dem Desktop-Host:** [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) `-Action LaunchApp -App cm` startet `Content Manager.exe` in Session 1 (`ScheduledTaskSession1`); anschließend übergibt der registrierte `acmanager.cmpreset`-Handler das Preset direkt an die laufende CM-Instanz (`ArgumentsHandler:206` im CM `Main Log_*.log`).
   - *Wichtige Tool-Abgrenzung `@light`:* Über Ollama-Tool-Calls (`agent_ollama_tool_runtime.py`) exponiert `manage_sim_session` aktuell `set|get|listcars|listtracks` (nicht `LaunchApp`) — deshalb übernimmt `@light` die CM/CSP-Verifikation und `race.ini`, während `LaunchApp -App cm` direkt über `@light`s signiertes Session-Skript läuft.

</details>

<details>
<summary>3.5 Tool- &amp; Qualitätshärtung vom 05.12.2026 (7 umgesetzte Fixes)</summary>

Beim ersten ungestützten Abu-Dhabi-Durchlauf wurden am `05.12.2026` sieben Schwachstellen in Skripten und QA identifiziert, per Patch behoben, per Unit-Tests (`47/47` lokal + `22/22` &amp; `8/8` StrikerPi) und Live-Dispatches (`@light` + `@rig`) verifiziert:

| Komponente | Vorheriges Problem | Behobener Stand (`05.12.2026`) |
| :--- | :--- | :--- |
| [`track_mip_architect.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py) | Hardcodiertes `RESOURCE_0 = txDiffuse`; Suche nur nach Ordnernamen | `_scan_kn5_material_texture_slots()` + `_build_vr_opt_ini_lines()` schreiben reale Slots (`txDiffuse`, `txMask`, `txDetailA`, ...); `_resolve_track_by_metadata()` durchsucht `ui/*/ui_track.json` |
| [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) | `ListTracks` kappte nach `30` Ordnern ohne UI-Felder (Index `44` unsichtbar) | Durchsucht `ui_track.json` (`name`, `city`, `country`, `tags`) und erhöht Anzeigelimit auf `80` inkl. `TrackDetails` |
| [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) | Stiller Fallback auf `monza/monza_f1_2023`; knappe `8s`/`6s` Tool-Swap-Timeouts | `MISSING_TRACK` statt Monza-Fallback, `ui_track.json`-Auflösung, `25s` Request-/Revert-Timeouts + Disk-Fallback |
| [`light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py) | `lookup_system_docs` bei Analyse-/Aktionsprompts als `VerifiedSuccess` gewertet | Blockiert Doku-Ausweichläufe gezielt mit `VerificationFailed` (`TOOL_MISMATCH`) |
| [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) | Charakterwechsel zu `cm_track_architect` verdrängte `manage_sim_session` | Erhält Basis-/Discovery-Tools innerhalb des aktiven Modell-Budgets |
| [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1) | Host-`.kn5`/CM-Prompts ohne `vr` landeten im schreibgeschützten `@dark` | Leitet Host-AC/CM-`.kn5`/Mipmap-Prompts sauber an `@light` (sofern nicht `vr` an `@rig` routet) |
| [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) | `reverted=True` stempelte pauschal auf Task-Ebene | Stempelt `reverted_at` gezielt auf das zurückgerollte `activated_tool` derselben `task_id` |

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Übung 1 — Multi-`.kn5`-Layout &amp; CSP-Bindungen auf Abu Dhabi prüfen:**
   Führe in `labs/06_ac_kn5_modding/` den erweiterten Track-Check gegen den SimRacer-Host aus und erkläre, warum `2.kn5`–`4.kn5` als `INAKTIV` markiert werden:
   ```powershell
   $py = "C:\Users\strik\AppData\Roaming\uv\python\cpython-3.12-windows-x86_64-none\python.exe"
   $yas = "\\192.168.178.68\C$\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\tracks\night_acu_yasmarina"
   & $py .\inspect_kn5.py --check-track-dir $yas
   ```
2. **Übung 2 — Shader-Sampler-Slots an einem `ksMultilayer`-Material live auslesen:**
   Untersuche `night_acu_yasmarina.kn5` mit `--material "grass general"` und gleiche alle 6 Slots (`slot[0]` bis `slot[5]`) mit `extension\ext_config-vr-opt.ini` ab:
   ```powershell
   & $py .\inspect_kn5.py --file "$yas\night_acu_yasmarina.kn5" --material "grass general"
   ```
3. **Übung 3 — Lab-Unit-Tests &amp; Template-Übertragung:**
   Führe `test_inspect_kn5.py` lokal aus und erstelle für eine beliebige zweite Strecke (`monza/monza_f1_2023` oder Sandbox-Teststrecke) per `--check-track-dir` und [`ext_config_track_vr_opt_template.ini`](../../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini) eine mentale Zuordnung von Material-Shader $\rightarrow$ `RESOURCE_k`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Vorherige &amp; folgende Module:** [01 • `.kn5`-Binärformat & Setup](./01_kn5-format-entwicklungsumgebung-und-setup.md) · [02 • Track-Mipmapping & Tool-Workflow](./02_track-mipmapping-vr-opt-und-tool-workflow.md) · [04 • CM &amp; CSP Einschulung (`@light` / `cm_csp_operator`)](./04_content-manager-und-csp-vollstaendige-einschulung.md)
* **Praxis-Lab 06:** [`labs/06_ac_kn5_modding/README.md`](../../labs/06_ac_kn5_modding/README.md) · [`inspect_kn5.py`](../../labs/06_ac_kn5_modding/inspect_kn5.py) · [`test_inspect_kn5.py`](../../labs/06_ac_kn5_modding/test_inspect_kn5.py) · [`ext_config_track_vr_opt_template.ini`](../../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini)
* **Produktiv-Toolchain (`assetto-corsa-content`):** [`track_mip_architect.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py) · [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1) · [`vr_vive_ac_cm_csp0211_reference.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/vr_vive_ac_cm_csp0211_reference.md)
* **Custom Shaders Patch Track-Configs:** [github.com/ac-custom-shaders-patch/acc-extension-config/wiki](https://github.com/ac-custom-shaders-patch/acc-extension-config/wiki)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`4 Binärschichten (sc6969 -> Texturen -> Materialien -> Nodes)` · `models_<layout>.ini steuert aktive .kn5` · `ksMultilayer Slots (txDiffuse/txMask/txDetailR/G/B/A)` · `Niemals blind RESOURCE_0 = txDiffuse` · `Additives CSP (loaded/*.ini + lokale ext_config.ini)` · `ui_track.json vs Track-ID` · `race.ini + Quick-Drive .cmpreset`

- **Merksatz 1 (Architektur):** Eine `.kn5` verdrahtet Meshes über `material_id` $\rightarrow$ Shader/Sampler-Slot $\rightarrow$ eingebetteten PNG/DDS-Pool; bei Strecken bestimmt erst **`models_<layout>.ini`**, welche `.kn5`-Dateien des Ordners überhaupt geladen werden.
- **Merksatz 2 (Multi-Slot statt Pauschal-Override):** Vor jedem CSP-`[SHADER_REPLACEMENT_...]` mit `inspect_kn5.py --material` prüfen, auf welchem Sampler-Slot (`txDiffuse`, `txMask`, `txDetailA`, ...) die Textur wirklich sitzt — sonst überschreibt eine Splat-Maske die Grundfarbe.
- **Merksatz 3 (Saubere CM-Übergabe):** Optimierte Mipmaps liegen additiv in `extension/vr_mips_opt.zip` + `ext_config-vr-opt.ini`, während `manage_sim_session (Set)` in `race.ini` und ein passendes `.cmpreset` den Content Manager sofort fahrbereit vorladen.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt. Aktualisierungsstand: **05.12.2026**.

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
<div class="doku-arch-card-title">🏎️ <a href="./README.md">06_AC_KN5_Modding (.kn5 &amp; Toolchain)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./01_kn5-format-entwicklungsumgebung-und-setup.md">01 • .kn5-Format, ext_config &amp; Sandbox-Gate</a> <a class="doku-arch-badge" href="../../labs/06_ac_kn5_modding/inspect_kn5.py">inspect_kn5.py</a></li>
<li>├─ <a href="./02_track-mipmapping-vr-opt-und-tool-workflow.md">02 • Track-Mipmapping, VR &amp; cm_track_architect</a></li>
<li>└─ <a href="./03_kn5-konzept-track-slots-und-cm-integration.md">03 • .kn5-Konzept, Multi-Slots &amp; CM-Integration</a> <a class="doku-arch-badge" href="../../labs/06_ac_kn5_modding/README.md">Lab 06</a></li>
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
