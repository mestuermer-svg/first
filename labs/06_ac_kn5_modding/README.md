# Lab 06 – Assetto Corsa `.kn5` Modding, Multi-Slot-Analyse & Asset-Inspektion

Dieses Labor ergänzt die Dokumentation unter [`Doku/06_AC_KN5_Modding/`](../../Doku/06_AC_KN5_Modding/README.md) mit praxisfertigen Werkzeugen für die binäre Analyse, Multi-Slot-Materialprüfung und non-destruktive Erweiterung von **Fahrzeug- und Strecken-`.kn5`-Modellen**.

## Enthaltene Dateien

| Datei | Zweck |
|---|---|
| [`inspect_kn5.py`](./inspect_kn5.py) | Binärer `.kn5`-Inspektor (Header `sc6969`, eingebettete PNG/DDS-Dimensionen & Mipmaps, Material-/Sampler-Slots via `--material`) sowie Ordnerprüfer für Fahrzeuge (`--check-car-dir`) und Strecken (`--check-track-dir`, inkl. `models*.ini`, `ui_track.json`, lokalem `ext_config*.ini` / `vr_mips*.zip` & globalem CSP-`loaded`) |
| [`test_inspect_kn5.py`](./test_inspect_kn5.py) | Unit-Tests für Binär-Header, Multi-Slot-Parsing (`ksMultilayer`) und Track-Integritätscheck (`unittest`) |
| [`templates/ext_config_template.ini`](./templates/ext_config_template.ini) | Kommentarvorlage für non-destruktive Fahrzeug-CSP-Anpassungen (`extension/ext_config.ini`) |
| [`templates/ext_config_track_vr_opt_template.ini`](./templates/ext_config_track_vr_opt_template.ini) | Vorlage für non-destruktive Strecken-Mipmap-Overrides (`ext_config.ini` + `ext_config-vr-opt.ini` + `vr_mips_opt.zip` mit Multi-Slot-Beispiel `ksMultilayer`) |

## Schnellstart (Read-Only gegen SimRacer-Host)

Interpreter im Workspace: `uv` Python 3.12 (`python.exe`). Es werden keine Drittanbieter-Pakete benötigt.

### A) Fahrzeug-Check (`--check-car-dir` & `--file`)

```powershell
$py = "C:\Users\strik\AppData\Roaming\uv\python\cpython-3.12-windows-x86_64-none\python.exe"
$rb21Dir = "\\192.168.178.68\C$\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\cars\gp_2025_rb21"

# 1. Fahrzeugordner vollständig prüfen (collider.kn5, .kn5 Magic-Bytes, ui_car.json)
& $py .\inspect_kn5.py --check-car-dir $rb21Dir

# 2. Binärstruktur des Hauptmodells inspizieren (Texturen, Formate & Shader-Slots)
& $py .\inspect_kn5.py --file "$rb21Dir\gp_2025_rb21.kn5" --top 12

# 3. Maschinenlesbare JSON-Ausgabe für Automatisierung
& $py .\inspect_kn5.py --check-car-dir $rb21Dir --json
```

### B) Strecken- & Multi-Slot-Konzept lernen (`--check-track-dir` & `--material`)

Am Beispiel **Abu Dhabi / Yas Marina Night** (`night_acu_yasmarina`):

```powershell
$py = "C:\Users\strik\AppData\Roaming\uv\python\cpython-3.12-windows-x86_64-none\python.exe"
$yasDir = "\\192.168.178.68\C$\Program Files (x86)\Steam\steamapps\common\assettocorsa\content\tracks\night_acu_yasmarina"

# 1. Aktive vs. inaktive .kn5 (models_gp.ini), ui_track.json, CSP ext_config & vr_mips_opt.zip prüfen
& $py .\inspect_kn5.py --check-track-dir $yasDir

# 2. Exakte Shader-Sampler-Slots eines Materials (z. B. ksMultilayer "grass general") auslesen
& $py .\inspect_kn5.py --file "$yasDir\night_acu_yasmarina.kn5" --material "grass general"

# 3. Lab-Unit-Tests lokal ausführen
& $py .\test_inspect_kn5.py
```

### C) Weiterführende Host-Skripte (Assetto-Corsa-Workspace)

* **CM Streckenarchitekt (Analyse, `magick.exe`-Mipmapping & Verify):** [`track_mip_architect.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/track_mip_architect.py)
* **Session-Vorbereitung (`race.ini`) & Content-Manager-Start:** [`manage-simracer-session.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/manage-simracer-session.ps1)
* **Passendes Lernskript:** [`03_kn5-konzept-track-slots-und-cm-integration.md`](../../Doku/06_AC_KN5_Modding/03_kn5-konzept-track-slots-und-cm-integration.md)
