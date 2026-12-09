> **Thema:** Troubleshooting & Fix — SimRacer BSOD `0x0000007E` (`FrameViewKM_x64.sys`), 10-Sekunden-`FvKMDSvc`-Ladeschleife & NVIDIA App / Treiber `621.47`
> **Autor:** Michael Stürmer
> **Datum:** 07.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (09 Troubleshootings &amp; Fixes)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 09 Troubleshootings &amp; Fixes](./README.md)

**Module in `09_Troubleshootings_und_Fixes/`:**
- 👉 **[01 • SimRacer BSOD `0x7E`, `FrameViewKM_x64.sys` &amp; 10s-`FvKMDSvc`-Ladeschleife](./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md)** *(aktuell)*
- [02 • VR-Glitzern, 15-cm-Clipping &amp; `@light` Sandbox-Fehlrouting (`08.12.2026`)](./02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md)
- [03 • `@sarah` stumm im VR-Funk (`gemini-4-argon` `404`/`502`) &amp; `3.8 Flash` / `4 Carbon` Switch (`08.12.2026`)](./03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md) · [🌐 08 Heimnetzwerk &amp; VPN](../08_Heimnetzwerk_VPN/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Windows-Minidumps (`PAGEDU64` / BugCheck `0x1000007E`) und Event-Log-Signaturen (`Event ID 6008` vs. realer Crash-Zeitstempel, `Kernel-Power ID 41`, `SCM ID 7045`) präzise auseinanderhalten.
* Den Zusammenhang zwischen User-Mode-Container-Restarts (`FvContainer.exe`, `SystemDataCollectorPlugin.log`, Messagebus-Dateistau) und Kernel-Mode-Tear-Down-Races (`_purecall` in `FrameViewKM_x64.sys`) nachvollziehen.
* Eine reproduzierbare Bereinigungs-, Neuinstallations- und Verifikationskette für das **NVIDIA FrameView SDK**, die **NVIDIA App** und den **WHQL-Grafiktreiber** ohne Verlust bestehender VR-/Display-Profile anwenden.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Incident-Steckbrief &amp; Systemkontext (`SIMRACER`, 07.12.2026)</summary>

Am **07.12.2026 um `22:01:59.567` (CET)** stürzte der Host `SIMRACER` (`192.168.178.68`) im Leerlauf nach einer regulär beendeten VR-/Assetto-Corsa-Sitzung mit einem Kernel-BugCheck ab (`SYSTEM_THREAD_EXCEPTION_NOT_HANDLED`).

| Merkmal | Verifizierter Befund |
| :--- | :--- |
| **Zielsystem** | `SIMRACER` (`192.168.178.68`), `24` logische CPUs |
| **Betriebssystem** | `Microsoft Windows 11 Pro 10.0.26300` (`ntoskrnl.exe` `10.0.26100.10068`) |
| **GPU &amp; Treiber** | `NVIDIA GeForce RTX 5070 Ti`, Treiber `621.47` (vBIOS `98.03.58.00.4f`) |
| **BugCheck-Code** | `0x1000007e` (`0x0000007e`, `SYSTEM_THREAD_EXCEPTION_NOT_HANDLED`) |
| **Minidump-Datei** | `C:\WINDOWS\Minidumps\120726-10500-01.dmp` (`6447976` Bytes, erstellt `22:03:37`) |
| **Absturzmodul** | `FrameViewKM_x64.sys` (Basis `0xfffff80170c20000`, Größe `0x9000`) |
| **Unmittelbare Exception** | `0xffffffffc0000002` (`STATUS_NOT_IMPLEMENTED`) via `nt!_purecall` -> `nt!ExRaiseStatus` |

> [!IMPORTANT]
> **Warum das Event-Log zunächst eine falsche Uhrzeit meldete:** `EventLog ID 6008` nach dem Reboot nannte `21:39:50` (*„Das System wurde zuvor am ?07.?12.?2026 um 21:39:50 unerwartet heruntergefahren“*). Windows leitet diesen Wert aus dem periodisch geschriebenen `LastAliveStamp` unter `HKLM\SOFTWARE\Microsoft\Windows\CurrentVersion\Reliability` (`DirtyShutdown = 1`, `0x0badbad0`) ab. Der tatsächliche Kernel-Absturz erfolgte laut Minidump-Header (`0x0fa8`) exakt um **`22:01:59.567179+01:00`** (`21:01:59.567179 UTC`).

</details>

<details>
<summary>1.2 Rekonstruierte Zeitleiste (`2026-12-02` bis `2026-12-07`)</summary>

| Zeitstempel (CET) | Quelle / Event | Bedeutung für die Ursache |
| :--- | :--- | :--- |
| **`2026-12-02 20:48:51`** | `SCM ID=7024` (`%%4294967293`) | Beendigungsfehler beim `NVIDIA FrameView SDK service` vor einem Shutdown |
| **`2026-12-02 20:49:45`** | System-Reboot | Startphase nach fehlerhaftem Service-Stopp |
| **`2026-12-02 20:49:57`** | Erster `SCM ID=7045` (`FvKMDSvc`) | Beginn der **10-Sekunden-Neuinstallationsschleife** (`71` Events am 02.12.) |
| **`2026-12-04` – `2026-12-06`** | `SCM ID=7045` (`FvKMDSvc`) | Massive Dauerschleife: `1399` (04.12.), `7245` (05.12.), `9026` (06.12.) |
| **`2026-12-07 19:57:37`** | `App Error ID=1000` (`ConverterFWTool.exe`) | Benutzer-Exception `0xe0434352` (unabhängig vom BSOD) |
| **`2026-12-07 20:17:29` / `20:19:22`** | Letzte Schreibzugriffe (`log.txt`, `vrserver.txt`) | Assetto Corsa &amp; SteamVR ca. `1 h 40 min` vor dem Crash regulär beendet |
| **`2026-12-07 21:15:49`** | `App Error ID=1000` (`powershell.exe`) | Stack Overflow `0xc00000fd` im User-Mode (unabhängig vom BSOD) |
| **`2026-12-07 21:39:50`** | Letzter geschriebener `LastAliveStamp` | Später durch `EventLog ID=6008` nach dem Reboot gemeldet |
| **`2026-12-07 22:01:21`** | Letzter `SCM ID=7045` (`FvKMDSvc`) | Event Nr. `8193` am `07.12.` (`25934` Events seit `02.12.`) kurz vor Crash |
| **`2026-12-07 22:01:59.567`** | `120726-10500-01.dmp` (`PAGEDU64`) | **Kernel-BSOD `0x0000007E`** in `FrameViewKM_x64.sys + 0x1540` |
| **`2026-12-07 22:03:29`–`22:03:40`** | Boot, `volmgr 162`, `KP 41`, `WER 1001`, `6008` | Automatischer Reboot, Minidump geschrieben (`22:03:37`) |
| **`2026-12-07 22:03:56`** | `App Error ID=1000` (`MSI_TraceFPS.exe`) | Folgefehler `1.0.0.5` (`0xc0000409`, 2×) direkt nach Reboot |
| **`2026-12-07 22:15`** | `docker ps` | `dockerDesktopLinuxEngine`-Pipe noch offline; `ac-win11-sandbox` gestoppt |

</details>

<details>
<summary>1.3 Forensik im Minidump &amp; Fehlerkette (`MessageBus` → `10s-Loop` → `_purecall`)</summary>

**SPS-Analogie (Zyklus- &amp; Zeigerfehler):** Wie ein falsch synchronisierter Kommunikations-Baustein in einem Weckalarm (`OB35`), bei dem ein laufender Thread auf ein bereits abgebautes Schnittstellen-Objekt zugreift, während der Container den Treiber zyklisch alle `10 s` neu lädt und entlädt.

```mermaid
flowchart TD
    BUS["21438 alte MessageBus_*.log* Dateien seit 07/2025<br/>+ defekter Messagebus-Status nach 02.12."] --> SDC["SystemDataCollectorPlugin.log:<br/>SDCMessageBusWrapper::SendSystemData<br/>Messagebus interface not initialized"]
    SDC --> LOOP["FvContainer / FvContainer.System<br/>stürzen ab &amp; starten alle ~10 s neu"]
    LOOP --> EXTRACT["FrameViewKMDServiceContainerPlugin_x64.dll<br/>entpackt FrameViewKM_x64.sys (29248 B, Signatur 2021)<br/>nach C:\WINDOWS\system32\VRFCAT-Plugins\FrameViewKM_x64.sys"]
    EXTRACT --> SCM["25934× SCM Event ID 7045 (FvKMDSvc)<br/>50/50 UnloadedDrivers-Slots = FrameViewKM_x64.sys"]
    SCM --> RACE["Teardown-/Unload-Race in Worker-Thread<br/>FrameViewKM_x64.sys + 0x1540 (KeDelayExecutionThread)"]
    RACE --> PURE["Virtueller Call [rdi] bei +0x1567 (Ret +0x156d)<br/>trifft ntoskrnl.exe + 0x66039e (nt!_purecall + 0xe)"]
    PURE --> BSOD["nt!ExRaiseStatus(0xc0000002 / STATUS_NOT_IMPLEMENTED)<br/>ntoskrnl.exe + 0x34893f -> BSOD 0x0000007E"]
```

**Beweiskette aus `120726-10500-01.dmp` (`Page[35]` / `Page[36]`, `VA 0xffff990cb7131000`) &amp; Treiberbinärdatei:**

1. **Stack- &amp; Exception-Befund:**
   - `BugCheck Parameters`: `P1 = 0xffffffffc0000002` (`STATUS_NOT_IMPLEMENTED`), `P2 = 0xfffff801e254893f` (`ntoskrnl.exe + 0x34893f` = `ExRaiseStatus + 0x4f`), `P3 = 0xffff990cb7131610`, `P4 = 0xffff990cb71316b0`.
   - In `Page[36]` rief die Worker-Schleife bei `FrameViewKM_x64.sys + 0x1540` (mit `KeDelayExecutionThread`) über `__guard_dispatch_icall_fptr` (`+0x1567`, Rücksprungadresse `+0x156d`) eine virtuelle Methode `[rdi]` auf einem bereits ungültigen/unvollständig abgebauten Objekt auf. Dadurch sprang die CPU in `ntoskrnl.exe + 0x66039e` (`nt!_purecall + 0xe`), was sofort `ExRaiseStatus(0xc0000002)` und einen unbehandelten System-Thread-Crash auslöste.
2. **Eindeutiger Nachweis der Ladeschleife im Kernel-Dump:**
   - In der `UnloadedDrivers`-Tabelle des Minidumps belegte **`FrameViewKM_x64.sys` alle `50/50` Einträge** (`0xfffff801708d0000` bis `0xfffff80170c1e000`).
3. **Veraltete eingebettete Binärdatei vs. aktuelles SDK:**
   - Die aus dem Plugin extrahierte Datei `C:\WINDOWS\system32\VRFCAT-Plugins\FrameViewKM_x64.sys` ist `29248` Bytes groß, trägt einen PE-Zeitstempel vom `2020-03-27 07:03:38 UTC`, besitzt ein abgelaufenes Zertifikat (`Not After: 10.07.2021`) und den SHA256-Hash `A50C4EE36B58968C0AE21002BA5AD18B01485AAD73B8705A1A6FD4C1486C3C67`.
   - Im selben FrameViewSDK-Verzeichnis existiert zusätzlich `FrameViewSDK\bin\FrameViewKMD.sys` (`22640` Bytes, gültig signiert bis `07/30/2028`), wird vom Container-Plugin jedoch nicht für `FvKMDSvc` herangezogen.

</details>

<details>
<summary>1.4 Angewandte Lösung &amp; Bereinigungsschritte (`2026-12-07 23:11`–`23:17`)</summary>

Die Behebung trennte sauber zwischen **vollständigem Abbau des korrupten FrameView-Zustands** (inkl. `21438` Messagebus-Leichen) und **profil-erhaltender Neuinstallation**.

1. **Dienste &amp; hängenden Kernel-Treiber sauber stoppen und deregistrieren:**
   ```powershell
   sc.exe config FvSvc start= disabled
   Stop-Service FvSvc, NvContainerLocalSystem -Force -ErrorAction SilentlyContinue
   Get-Process FvContainer*, nvrla*, PresentMon* -ErrorAction SilentlyContinue | Stop-Process -Force
   sc.exe stop FvKMDSvc
   sc.exe delete FvKMDSvc   # Ausgabe: [SC] DeleteService ERFOLG
   ```
2. **Offizielle NVI2-Deinstallation von `FrameViewSdk` ausführen (`ExitCode = 0`):**
   ```powershell
   Start-Process -Wait -PassThru -FilePath "C:\WINDOWS\SysWOW64\RunDll32.EXE" `
     -ArgumentList '"C:\Program Files\NVIDIA Corporation\Installer2\InstallerCore\NVI2.DLL",UninstallPackage FrameViewSdk -silent'
   ```
3. **Altlasten &amp; Messagebus-Dateistau (`21438` Dateien seit `07/16/2025`) entfernen:**
   - `C:\WINDOWS\system32\VRFCAT-Plugins\FrameViewKM_x64.sys` gelöscht
   - `C:\Program Files\NVIDIA Corporation\FrameViewSDK` gelöscht
   - `C:\Users\Mike\AppData\Local\NVIDIA Corporation\FrameViewSDK` gelöscht
   - `C:\ProgramData\NVIDIA Corporation\FrameViewSDK\Messagebus` geleert (`21438` Dateien entfernt)
4. **NVIDIA App &amp; aktuelles FrameView SDK sauber neu installieren (`ExitCode = 0`):**
   - Signierten offiziellen Installer `https://us.download.nvidia.com/nvapp/client/11.0.9.585/x64/NVIDIA_app_v11.0.9.585_x64.exe` (`184718176` Bytes, `Sig=Valid`) heruntergeladen, silent mit `-s -noreboot -noeula` installiert und die Setup-Datei anschließend aus `C:\Windows\Temp\` gelöscht.
   - Ergebnis: `NVIDIA App 11.0.9.585` sowie `NVIDIA FrameView SDK 1.9.12728.38614306` (`InstallDate: 20261207`) neu aufgesetzt.
5. **WHQL-Grafiktreiber `621.47` im In-Place-Refresh auffrischen (`ExitCode = 0`):**
   - Prüfung ergab `621.47 WHQL` (Release `01.12.2026`) als aktuellsten verfügbaren Treiber.
   - Um alle **VR- und Display-Profile** zu erhalten, erfolgte ein In-Place-Refresh über das signierte lokale OTA-Paket ohne `/clean`:
     ```powershell
     Start-Process -Wait -PassThru `
       -FilePath "C:\ProgramData\NVIDIA Corporation\NVIDIA app\UpdateFramework\ota-artifacts\grd\post-processing\26984121e3760106f8222cf55677956d\setup.exe" `
       -ArgumentList "-s -noreboot -noeula"
     # Sig=Valid, Version=2.1002.474.0, nvlddmkm.sys=102285544 Bytes
     ```
6. **`FvSvc` reaktivieren &amp; Langzeitstabilität prüfen (`23:16:35`–`23:17:29`):**
   - Nach Start von `FvSvc` wurde über `40 s` geprüft, ob die 10-Sekunden-Schleife (normalerweise ~4 Ereignisse in 40 s) beendet ist.

</details>

<details>
<summary>1.5 Verifikationsergebnis &amp; Präventions-Strategie (`23:17:29`)</summary>

**Abschlussmessung auf `SIMRACER` am `07.12.2026 um 23:17:29`:**

| Prüfpunkt | Vor Fix | Nach Fix (`23:17:29`) |
| :--- | :--- | :--- |
| **`SCM ID=7045` (`FvKMDSvc`)** | `25934` Events (`~1` pro `10 s`) | **`0` neue Events** seit `23:16:35` |
| **`Messagebus`-Dateien** | `21438` Dateien seit `07/2025` | **`17` Dateien** (sauber initialisiert) |
| **`SystemDataCollectorPlugin.log`** | Dauerfehler `Messagebus interface not initialized` | **`0 Bytes`** (fehlerfrei) |
| **Dienste (`Running`)** | Periodische Abbrüche (`7024`) | `FvSvc`, `FvKMDSvc`, `NvContainerLocalSystem`, `NVDisplay.ContainerLocalSystem` stabil `Running` |
| **Prozesse (stabil seit `23:16:24`)** | Ständiger 10-s-Neustart | `FvContainer` (`4632`), `FvContainer.System` (`27956`), `nvrla` (`25504`), `PresentMon_x64` (`17512`) |
| **`nvidia-smi` / Reboot-Status** | `PendingFileRename` / Post-Crash | `NVIDIA GeForce RTX 5070 Ti, 621.47`, keine offenen NVIDIA-`PendingFileRenameOperations` |
| **Parallel laufende Dienste** | — | `ollama` (`qwen3.5:9b`, `qwen2.5-coder:14b`, `gemma4:12b`) &amp; `pythonw`-Agenten ungestört |

> [!TIP]
> **Präventiver Not-Aus-Schalter für zukünftige Loops:** Da `FrameViewKMDServiceContainerPlugin_x64.dll` beim Start von `FvSvc` weiterhin das eingebettete `FrameViewKM_x64.sys` nach `VRFCAT-Plugins\` entpackt, sollte bei einem erneuten `ID=7045`-Anstieg das FrameView-Overlay dauerhaft deaktiviert werden, bis NVIDIA das Plugin auf `FrameViewKMD.sys` (`2028`) umstellt:
> ```powershell
> sc.exe config FvSvc start= disabled
> sc.exe stop FvSvc
> sc.exe stop FvKMDSvc
> sc.exe delete FvKMDSvc
> ```
> VR-Sessions in Assetto Corsa / SteamVR benötigen `FvSvc` nicht.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Übung 1 – `SCM ID 7045`-Ladeschleifen auf `SIMRACER` in 5 Sekunden prüfen:**
   Prüfe per `Get-WinEvent`, ob nach einem Windows-Update oder Treiberwechsel erneut Treiberinstallationen im Sekundentakt stattfinden:
   ```powershell
   Get-WinEvent -FilterHashtable @{LogName='System'; Id=7045; StartTime=(Get-Date).AddHours(-1)} |
     Group-Object { ($_.Properties[0]).Value } |
     Select-Object Count, Name
   ```
2. **Übung 2 – `FrameViewSDK` Messagebus-Wachstum &amp; Fehlerlog kontrollieren:**
   Vergleiche Dateianzahl und Loggröße, um frühzeitige Messagebus-Probleme zu erkennen, bevor eine Restart-Schleife entsteht:
   ```powershell
   (Get-ChildItem "C:\ProgramData\NVIDIA Corporation\FrameViewSDK\Messagebus" -ErrorAction SilentlyContinue).Count
   Get-Item "C:\Users\Mike\AppData\Local\NVIDIA Corporation\FrameViewSDK\SystemDataCollectorPlugin.log*" -ErrorAction SilentlyContinue |
     Select-Object Name, Length, LastWriteTime
   ```
3. **Übung 3 – Minidump-Abgleich gegen `EventLog ID 6008`:**
   Lies den Header-Zeitstempel eines neuen Minidumps aus oder vergleiche ihn mit `Kernel-Power ID 41` und `EventLog ID 6008`, um echte BSOD-Zeiten vom veralteten `LastAliveStamp` zu trennen.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* Rubrik-Übersicht: [`09_Troubleshootings_und_Fixes/README.md`](./README.md) · Zentraler Doku-Index: [`Doku/README.md`](../README.md)
* Hardware- &amp; Multi-Workspace-Referenz (`SimRacer` `192.168.178.68`): [`05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md`](../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
* VR-Architektur &amp; Compositor-Diagnose (`90 Hz` auf `SimRacer`): [`01_vr-architektur-frametimes-und-diagnose.md`](../07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md)
* Microsoft BugCheck-Referenz: [Bug Check `0x7E` (`SYSTEM_THREAD_EXCEPTION_NOT_HANDLED`)](https://learn.microsoft.com/en-us/windows-hardware/drivers/debugger/bug-check-0x7e--system-thread-exception-not-handled)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`SIMRACER (192.168.178.68)` · `BSOD 0x0000007E` · `FrameViewKM_x64.sys + 0x1540` · `nt!_purecall -> ExRaiseStatus(0xc0000002)` · `UnloadedDrivers 50/50` · `25934× SCM ID 7045` · `21438 MessageBus-Dateien` · `NVIDIA App 11.0.9.585` · `FrameView SDK 1.9.12728.38614306` · `Driver 621.47 WHQL` · `EventLog 6008 LastAliveStamp`

- **Merksatz 1:** `EventLog ID 6008` nennt oft nur den letzten `LastAliveStamp` (`21:39:50`), nicht zwingend die exakte BSOD-Sekunde (`22:01:59.567` laut `PAGEDU64`-Header im Minidump).
- **Merksatz 2:** `21438` angestaute `MessageBus_*.log*`-Dateien und ein `Messagebus interface not initialized`-Fehler führten zu ~10-s-Restarts von `FvContainer`, bis das ständige Nachladen/Entladen von `FrameViewKM_x64.sys` (`50/50 UnloadedDrivers`) einen `nt!_purecall`-Absturz im Worker-Thread auslöste.
- **Merksatz 3:** Saubere NVI2-Deinstallation, Löschung der Messagebus-Altlasten, Neuinstallation über `NVIDIA_app_v11.0.9.585_x64.exe` sowie In-Place-Refresh des `621.47 WHQL`-Treibers behoben die Schleife auf **`0` neue `ID=7045`-Events** bei vollem Erhalt aller VR- und Display-Profile.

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
.doku-arch-card.r8 { border-left-color: #14b8a6; border-top-color: #14b8a6; }
.doku-arch-card.r9 { border-left-color: #ef4444; border-top-color: #ef4444; }
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 356px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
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
details.doku-minimap .dot.r9 { background: #ef4444; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (9 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span><span><i class="dot r8"></i>VPN</span><span><i class="dot r9"></i>Fix</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md">Letztstand 07.12.</a></div>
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
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md">Letztstand 07.12. (Log-Forensik &amp; Fix)</a></li>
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
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="../08_Heimnetzwerk_VPN/README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
<div class="doku-arch-card r9">
<div class="doku-arch-card-title">🩹 <a href="./README.md">09_Troubleshootings_und_Fixes (Incidents &amp; Runbooks)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">01 • SimRacer BSOD 0x7E (FrameViewKM_x64.sys &amp; 10s-Loop)</a> <a class="doku-arch-badge" href="./01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">Fix</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
