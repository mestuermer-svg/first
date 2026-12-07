> **Thema:** Non-destruktives Track-Mipmapping für VR (PNG → POT DDS via `magick.exe`, `extension/vr_mips_*.zip`, `ext_config-vr-opt.ini`, `VR_CLIP_PLANES`) & Tool-Workflow für `@dark` (`ac-sandbox`) und `qwen3.5:9b` (`cm_track_architect`)
> **Autor:** Michael Stürmer
> **Datum:** 03.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (06 AC KN5 Modding)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 06 KN5](./README.md) · [🛠️ Praxis-Lab 06](../../labs/06_ac_kn5_modding/README.md) · **Vorheriges:** [⬅️ 01 • `.kn5`-Binärformat & Setup](./01_kn5-format-entwicklungsumgebung-und-setup.md) · **Nächstes:** [03 • `.kn5`-Konzept, Multi-Slots & CM-Integration ➡️](./03_kn5-konzept-track-slots-und-cm-integration.md)

**Verwandte Module:**
- [01 • `.kn5`-Binärformat, Entwicklungsumgebung & non-destruktives Modding](./01_kn5-format-entwicklungsumgebung-und-setup.md)
- 👉 **[02 • Track-Mipmapping, VR-Schärfe & Tool-Workflow (`@dark` / `qwen3.5:9b` / `cm_track_architect`)](./02_track-mipmapping-vr-opt-und-tool-workflow.md)** *(aktuell)*
- [03 • `.kn5`-Konzept, Track-Multi-Slots (`ksMultilayer`) & CM/CSP-Integration](./03_kn5-konzept-track-slots-und-cm-integration.md) · [`ext_config_track_vr_opt_template.ini`](../../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini)
- [VR 03 • VIVE Focus Vision, AC, CM & CSP v0.2.11 Kompendium](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md)
- [Agents 07 • Charakterbereiche primen, erstellen & verteilen](../05_Agents/07_charakterbereiche-primen-erstellen-und-verteilen.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Verstehen, warum **ungemippte PNGs (`mipmaps=1`)**, **non-POT DDS-Texturen**, fehlende anisotrope Filterung und zu weite Tiefenpuffer (`NEAR_PLANE=0.05`) auf AC-Strecken zu **Banden-Unschärfe** in engen Kurven und starkem **Brücken-/Schild-Flackern** in VR führen — und wie man sie **non-destruktiv ohne Neupacken der `.kn5`** behebt.
* Alle Werkzeuge von `track_mip_architect.py` (`analyze`, `optimize-mips`, `verify`), [`inspect_kn5.py`](../../labs/06_ac_kn5_modding/inspect_kn5.py) und Content-Manager ImageMagick (`magick.exe`) sicher parametrieren (inkl. POT-Lanczos, `DXT1` vs. `DXT5`, `-define dds:cluster-fit`-Sperre bei großen Texturen und Erhalt nativer `DX10/BC7`-Mips).
* Den vollständigen Ablauf für **Agent `@dark` (Sandbox `:ro`-Schranke + `ac-sandbox`)**, **`qwen3.5:9b`** (`agent_ollama_tool_runtime.py` + **Auto-Toolchange** aus General Sims **Werkzeugmagazin** `standby → active`), und die austauschbare Fachrolle **`cm_track_architect`** (**CM Streckenarchitekt** für `@light`, `@rig` & `@dark` mit General-Sim-Protokoll & Auto-Revert) anwenden können.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>2.1 Warum Strecken-Texturen in VR flackern oder matschen (Mipmaps, POT, Alpha &amp; 24-Bit-Z-Buffer)</summary>

Viele Community-Strecken-Updates (z. B. Saison-Overhauls wie Pyyer F1 2023 auf `monza/monza_f1_2023` in `billboards2023.kn5`) betten Sponsor-Brücken, Bremsschilder und Banden als **PNG** oder **DDS ohne Mipmap-Kette (`dwMipMapCount = 1`)** sowie **Nicht-Zweierpotenz-Maßen (non-POT, z. B. `1658×48`, `2048×651`, `1024×768`)** ein:

| Ursache | Effekt auf VIVE Focus Vision (`90 Hz`) | Technische Lösung (non-destruktiv) |
| :--- | :--- | :--- |
| **PNG in `.kn5` (`mipmaps=1`)** | In der Ferne flackern/shimmern dünne Linien, Schriftzüge & Brücken stark (`Mip 0` wird sub-pixelig gesampelt) | `magick.exe` → **POT-DDS** (`DXT1`/`DXT5`) mit vollständiger **Lanczos-Mip-Kette** bis `1×1` in `extension/vr_mips_*.zip` |
| **Non-POT-Texturen** | GPU/CSP kann Hardware-Mipmapping oder Block-Kompression schlecht filtern | Auf nächste Zweierpotenz (`1658×48` → `2048×64`, `2048×651` → `2048×512`) skalieren |
| **`ANISOTROPIC=0` / positives `TILT_MIP_BIAS`** | Schriftzüge an Banden in engen Kurven (flacher Betrachtungswinkel!) verschmieren extrem | `video.ini`: `ANISOTROPIC=16`; `graphics_adjustments.ini`: `TILT_MIP_BIAS=-0.5` bis `-1.25` |
| **Schmale Z-Offset-Overlays (`5–15 cm`)** | Koplanare Overlays (`Bridge*_2023`, `BillboardBackground`) flimmern durch 24-Bit-Tiefenpuffer-Präzision | `vr_tweaks.ini`: `[VR_CLIP_PLANES] NEAR_PLANE=0.25`, `FAR_PLANE=5000` (**~15×** höhere Nah-/Mitteldistanz-Präzision vs. `0.05..15000`) |
| **`DX10/BC7` bereits gemippt (`mips=12`)** | unnötiger Qualitätsverlust & Zeitverschwendung bei Repack | **Unbedingt unberührt lassen!** (`Section2023.*` bleibt native `BC7`) |

</details>

<details>
<summary>2.2 Non-destruktive CSP-Streckenarchitektur &amp; <code>magick.exe</code>-Regeln</summary>

Eine gesunde VR-Streckenoptimierung **verändert niemals eine `.kn5`-Datei**, sondern nutzt Content Manager / Custom Shaders Patch (`extension/`):

```mermaid
flowchart LR
    K["Original .kn5 (unverändert, SHA-256 gesichert)"] -->|"Read-Only Scan"| A["track_mip_architect.py analyze"]
    A -->|"PNG / mips=1 / non-POT"| M["magick.exe (Lanczos POT -> DXT1/DXT5)"]
    M --> Z["extension/vr_mips_&lt;tag&gt;.zip"]
    Z --> I["extension/ext_config-vr-opt.ini<br/>MATERIALS = texture:&lt;orig&gt;<br/>RESOURCE_FILE_0 = extension/vr_mips_*.zip::&lt;dds&gt;"]
    I --> MAIN["extension/ext_config.ini<br/>[INCLUDE: ext_config-vr-opt.ini] ACTIVE = 1"]
```

### Verbindliche `magick.exe`-Regeln (Praxi-Fallen aus Monza 2023 vermeiden!)
1. **Kein `cluster-fit=true` auf großen Texturen (`width × height > 1.500.000 px`):**
   - Auf `4096×1024` (`Fencemarkers*`) oder `1024×16384` hängt `-define dds:cluster-fit=true` über `60 s` pro Textur! Deshalb aktiviert `track_mip_architect.py` `cluster-fit` **nur** bei Texturen `<= 1.500.000 px`.
2. **Breite Schilder nicht versehentlich schrumpfen (`PodiumBase2023` / `Fencemarkers*`):**
   - Breite Panorama-Banden (`4096×1024`, `4096×256`) behalten ihre volle `4096`-Breite, sonst verschwimmt Bandenwerbung direkt vor dem Cockpit!
3. **`DXT1` vs. `DXT5` sauber wählen:**
   - Opaque Texturen ohne Alphakanal → **`DXT1`** (halbierter VRAM-Bedarf).
   - PNGs/DDS mit Alpha/Transparenz (`color_type` 4/6, `tRNS`, `DXT5`/`DXT3`) → **`DXT5`** (sonst schwarze Kästen um Logos/Zäune).
4. **CSP-`ext_config-vr-opt.ini` Warnungs- & Performance-Hygiene:**
   - `KsAlphaRef` auf Shader `ksPerPixel` entfernt (sonst CSP-Logwarnung pro Frame!).
   - Optional teure `camerafacing_?` 2D-Sprite-Zuschauer (`IS_RENDERABLE = 0`) und statische Jumbotron-Screens (`ksPerPixel` statt Live-Render-`DISPLAY_...`) VR-freundlich abschalten.

### Verifizierter Referenzfall: Monza 2023 (`monza/monza_f1_2023`)
* `extension/vr_mips_2023.zip`: `86` POT-Lanczos-`DXT1`/`DXT5`-DDS inkl. aller `19` vormals ungemippten `Bridge*_2023.png`, `Fencemarkers*` (`4096×1024`), `PodiumBase2023` (`4096×256`), `GroundT*`, `PitNames*` und `RolexClock*`.
* `21` native `Section2023.*` (`DX10/BC7`, `12` Mips) unverändert belassen; alle `.kn5`-Dateien bit-identisch.

</details>

<details>
<summary>2.3 Werkzeug-Nutzung für Agent <code>@dark</code> &amp; das Modul <code>qwen3.5:9b</code></summary>

Beide Spezialwerkzeuge für CM-Streckenarchitektur liegen zentral unter `C:\ac-sandbox\shared\scripts\track_mip_architect.py` (in `ac-sandbox` unter `\\host.lan\Data\scripts\track_mip_architect.py`) und sind als **Reservebank-Tools (`status: "standby"`)** im **Werkzeugmagazin** von `@light`, `@rig` und `@dark` registriert:

| Tool-Name (`toolbox.json`) | Klasse | Funktion & Typische Parameter |
| :--- | :--- | :--- |
| **`analyze_track_kn5_mips`** | `read_only` | `action="analyze"` oder `"verify"`, `track="monza/monza_f1_2023"`. Prüft `.kn5`-Header, PNG/`mips=1`/non-POT, native `BC7`, `vr_mips_*.zip` & `ext_config*.ini`. |
| **`optimize_track_vr_mips`** | `mutating` | `track="..."`, `zip_name="vr_mips_opt.zip"`, `include_pattern=""`, `dry_run=true\|false`. Erzeugt Backup, POT-DDS-Zip & `ext_config-vr-opt.ini`. |

### Spezifische Leitplanken für Agent `@dark` (`ac-win11-sandbox`)
* **`:ro`-Grenze absolut:** `@dark` **darf** `analyze_track_kn5_mips` (`analyze` / `verify`) lesend auf `\\host.lan\Data\Original_AC_Content\tracks\<track>` ausführen, um Host-Mods ohne Kopie zu auditieren.
* **Schreib-Gegenprobe nur in der Sandbox:** `optimize_track_vr_mips` bricht bei `@dark` mit **`COMPETENCY_MISSING` (Exit 3)** sofort ab, falls ein `:ro`-Pfad getroffen wird. `@dark` testet Optimierungen ausschließlich in `C:\AssettoCorsa\content\tracks\<track>\extension\` (nach `SyncCoreAssets`), startet danach optional CM/Session und prüft `ReadLogs` (`ERROR_FOUND=False`) — auf den Produktiv-Host deployt danach `@light`/`@rig`.

### Zusammenspiel mit `qwen3.5:9b` (`agent_ollama_tool_runtime.py`)
* **Token- & Tool-Budget:** Auf SimRacer (`RTX 5070 Ti`, `16 GB`) nutzt `qwen3.5:9b` max. **`20` aktive Tools** (`num_ctx=16384`), auf Cyborg (`4B`) max. **`12` aktive Tools** (`num_ctx=8192`). Damit aktive Standardkoffer klein bleiben, liegen Track-Architect-Tools im **Werkzeugmagazin (`standby`)**.
* **Auto-Toolchange (2 Wege):**
  1. **Rollen-Trigger (Pre-LLM):** Erkennt die Runtime über `--character cm_track_architect` **oder autonom** anhand des Prompts (`mipmap`, `kn5`, `streckenarchitekt`, `banden`, `bruecken`, `vr_mips`) den Bedarf für `cm_track_architect`, beantragt sie den Rollenwechsel über General Sim (`POST /api/leitstand/characters/request`) **und aktiviert automatisch benötigte `standby`-Werkzeuge** über `/api/leitstand/tools/request` (bei vollem Budget per Auto-Swap gegen ein entbehrliches aktives Tool). Nach Task-Ende greift `finally`: Tool-Status + Rolle werden zurückgerollt (`Auto-Revert`) und der Ephemeral-Speicher geleert (`Wipe`).
  2. **Qwen-Eskalation (Mid-Turn):** Falls `qwen3.5:9b` im Standardberuf ein fehlendes Magazin-Tool über `report_capability_gap` meldet, holt die Runtime es aus General Sims Werkzeugmagazin in `toolbox.json` (`activated_from_standby` / `swapped_from_standby`), sync-protokolliert es in `leitstand.db` (`tool_swap_audit`) und **ruft `qwen3.5:9b` einmalig gezielt mit dem neuen Schema erneut auf**, damit alle Argumente (`track`, `dry_run`, …) sauber aus dem Prompt extrahiert werden.

</details>

<details>
<summary>2.4 Autonomes Rollentauschen: Rolle <code>cm_track_architect</code> &amp; General-Sim-Protokoll</summary>

Das Profil [`cm_track_architect.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/cm_track_architect.json) samt Playbook [`skills/cm_track_architect.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/cm_track_architect.md) ist über `character_manifest.sha256.json` (**HMAC v2**) für genau diese Hosts freigegeben:

| Agent | Host-Knoten | Darf `cm_track_architect` laden? | Rolle im Ablauf |
| :--- | :--- | :--- | :--- |
| **`@light`** | `simracer` (`cyborg` Fallback) | **Ja** | Analysiert, verifiziert 2-Stufen-QA (`light_verifier.py`), koordiniert `@dark`/`@rig` & meldet an General Sim (`leitstand_confirmed`) |
| **`@rig`** | `simracer` | **Ja** | Führt Track-Mipmapping + `VR_CLIP_PLANES`-Rollout außerhalb `LIVE_RACE` auf dem SimRacer-Host durch |
| **`@dark`** | `sandbox` (`ac-sandbox`) | **Ja** | Auditiert `:ro`-Strecken, baut/testet Mip-Zips isoliert in `C:\AssettoCorsa` und validiert per `ReadLogs` |
| **`@sarah` / `@rick`** | `archibald` / `strikerpi` | **Nein (`host_incompatible_blocked`)** | Streng auf Pitwall/Edge begrenzt |

General Sim protokolliert in `/opt/general-sim/data/leitstand.db` drei verknüpfte Spuren:
1. **`character_swap_audit`:** Jeder autonome oder explizite Wechsel (`from_character_id` → `to_character_id`, `requested_capability`, `decision`, `reverted_at`, `wiped_at`).
2. **`tool_swap_audit`:** Jeder Werkzeugtausch im **Werkzeugmagazin** (`request_activate`, `auto_evict_swap`, `manual_swap`, `revert_standby`).
3. **`log_entries` (`leitstand_confirmed=1`):** Jeder von `@light` 2-Stufen-QA-geprüfte Abschluss inkl. realer `character_id`, `tool_used` und `executed_handler`.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Übung 1 — Read-Only KN5- & Mipmap-Analyse auf SimRacer:**
   ```powershell
   python C:\ac-sandbox\shared\scripts\track_mip_architect.py --action analyze --track monza/monza_f1_2023
   python C:\ac-sandbox\shared\scripts\track_mip_architect.py --action verify --track monza/monza_f1_2023
   ```
   Prüfe in der JSON-Ausgabe, wie viele `unmipped_png_count` vs. `native_mipped_bc7_count` erkannt wurden und ob alle Referenzen in `vr_mips_*.zip` gültig gemippt sind (`invalid_entries == []`).
2. **Übung 2 — `qwen3.5:9b` Autonomen Rollen- & Tooltausch live prüfen:**
   ```powershell
   python C:\ac-sandbox\shared\scripts\agent_ollama_tool_runtime.py --agent rig --prompt "Prüfe bitte die KN5 Texturen und Mipmaps der Strecke monza/monza_f1_2023 als Streckenarchitekt" --backend ollama
   ```
   Verifiziere im Output `character_id = "cm_track_architect"`, `character_swapped = true`, `ephemeral_wiped = true`, sowie auf StrikerPi `/api/leitstand/characters/audit` und `/api/leitstand/tools/audit` den protokollierten Auto-Revert.
3. **Übung 3 — `@dark` Sandbox Dry-Run gegen `:ro`-Sperre:**
   Starte in der Sandbox `optimize_track_vr_mips` einmal absichtlich mit Pfad auf `\\host.lan\Data\Original_AC_Content\tracks\monza` (`--allow-mutating`) und prüfe den Fail-Closed-Block (`COMPETENCY_MISSING`), danach `--dry-run` auf `C:\AssettoCorsa\content\tracks\monza`.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Vertiefung (Multi-Slot `ksMultilayer` & Abu Dhabi Praxis):** [`03_kn5-konzept-track-slots-und-cm-integration.md`](./03_kn5-konzept-track-slots-und-cm-integration.md) · [`ext_config_track_vr_opt_template.ini`](../../labs/06_ac_kn5_modding/templates/ext_config_track_vr_opt_template.ini)
* **Werkzeug-Skript:** [`track_mip_architect.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py) · **KN5-Inspektor:** [`inspect_kn5.py`](../../labs/06_ac_kn5_modding/inspect_kn5.py)
* **Rolle & Playbook:** [`cm_track_architect.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/cm_track_architect.json) · [`cm_track_architect.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/cm_track_architect.md)
* **VR-Kompendium & Monza-Referenz:** [03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md](../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md) · [`vr_vive_ac_cm_csp0211_reference.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/vr_vive_ac_cm_csp0211_reference.md)
* **Runtime & General Sim DB:** [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Non-Destructive ext_config-vr-opt.ini` · `vr_mips_*.zip POT Lanczos` · `DXT1 vs DXT5 Alpha` · `No cluster-fit >1.5 MP` · `Preserve Native BC7/DX10` · `VR_CLIP_PLANES 0.25..5000` · `CM Streckenarchitekt (@light/@rig/@dark)` · `Werkzeugmagazin Standby->Active` · `Auto-Revert & Audit DB`

- **Merksatz 1 (Qualität ohne Risiko):** `.kn5`-Dateien bleiben unangetastet; VR-Schärfe & Flimmerfreiheit kommen über gemippte POT-DDS in `extension/vr_mips_*.zip`, `[SHADER_REPLACEMENT_...]` in `ext_config-vr-opt.ini` und `VR_CLIP_PLANES NEAR_PLANE=0.25`.
- **Merksatz 2 (Magazin & Rolle sauber verzahnt):** Fachrollen (`cm_track_architect`) dürfen nur dort tauschen, wo `allowed_hosts` und `HMAC v2` passen; benötigte `standby`-Tools aus General Sims Werkzeugmagazin werden von `qwen3.5:9b` dynamisch aktiviert, genutzt, protokolliert (`tool_swap_audit`, `character_swap_audit`) und im `finally`-Block sofort zurückgerollt.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
