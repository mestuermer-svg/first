> **Thema:** System- &amp; Architektur-Änderungen vom 06.12.2026 — VS Code `1.149.0` Agent-Fenster (`Sessions`), `7` globale Dispatcher (`~/.copilot/agents/`), **Rollout `@light` (`cm_csp_operator`) &amp; `@rig` (`vivehub_vr_expert` / `manage_vivehub_vr`)**, VIVE-Hub-SDK/Sandbox-Befund sowie **4B/9B Tool-Budgets &amp; Rollenwechsel-Matrix**
> **Autor:** Michael Stürmer
> **Datum:** 06.12.2026 *(Umgesetzt nach §4-Change-Freeze-Freigabe über `change_freeze_diff_vorschau_vscode_agents.md`)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ 08 • `@dark` Sandbox-Werkstatt, Freezed-Area &amp; DB v5](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md) · **Stand 04.12.:** [📋 System-Änderungen 04.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Letztstand 06.12. (VS Code Agent-Fenster, globale `~/.copilot/agents/`-Dispatcher &amp; Remote-Environments-Einordnung)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md)** *(aktuell)*
- [08 • `@dark` Sandbox-Werkstatt, Freezed-Area &amp; DB-Versionierung v5 (`05.12.`)](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)
- [Stand 04.12. (`10`-Tool-Whitelist, GPU-Profile `5060`/`5070 Ti`, Pitwall `/api/ps` &amp; Sarah VR-Lease)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)
- [Stand 02.12. (`90 Hz` VR-Fix, Parakeet-STT, `:8092` Queue/Flush &amp; Gemini Live Ready)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-02.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Verstehen, warum **Remote Environments (`SSHRemoteAgentHost`)** im VS Code `1.149.0` Agent-Fenster (`Sessions`) Windows-SSH-Ziele (`ac-sandbox`, `simracer`, `vanstrikecyborg`) mit `uname -s` / `CommandNotFoundException` ablehnt und welche Rolle `remote.SSH.remotePlatform` ausschließlich für klassische Remote-SSH-Editorfenster spielt.
* Nachvollziehen, weshalb im Agent-Picker zuvor nur `General Cyborg` sichtbar war (Einzelordner wie `ac-cm-csp-sandbox` ohne `.github/agents/`, fehlende `tools:`-Deklaration in Repo-`.agent.md`-Dateien sowie `chat.defaultModel`-/`model:`-Mismatch in `agent-host-copilotcli`).
* Die projektübergreifende Architektur mit **7 globalen Custom Agents** unter `C:\Users\strik\.copilot\agents\` (inklusive absolutem Bridge-Aufruf `Send-SimAgentTask.ps1`, `7`-Tool-Budget für RTX 5060 und lokalem Doppelungs-Schutz) sicher anwenden und prüfen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Diagnose: Warum <code>ac-sandbox</code> in <i>Remote Environments</i> mit <code>uname -s</code> scheitert</summary>

Beim Verbindungsaufbau in der Ansicht **Remote Environments** des VS Code `1.149.0` Agent-Fensters (`Sessions`) liefert ein Klick auf `Connect` bei `ac-sandbox` (`Docker@192.168.178.68:2222`) folgenden Fehler:

```text
Connection to ac-sandbox failed: SSH command failed (exit 1): uname -s
stderr: uname : Die Benennung "uname" wurde nicht als Name eines Cmdlet, einer Funktion,
einer Skriptdatei oder eines ausführbaren Programms erkannt.
```

* **Technische Ursache in VS Code `1.149.0` (`sharedProcessMain.js` &rarr; `SSHRemoteAgentHost`):**
  * `SSHRemoteAgentHost` ermittelt das Zielsystem hart über `uname -s` und `uname -m` und lässt in `Su()` ausschließlich **`linux` (inkl. `alpine`)** und **`darwin`** zu.
  * `remote.SSH.remotePlatform` wird von `SSHRemoteAgentHost` **nicht** ausgewertet (gilt nur für die klassische *Remote - SSH*-Erweiterung in normalen Editor-Fenstern).
  * Da [`~/.ssh/config`](../../../.ssh/config) für `ac-sandbox` (`192.168.178.68:2222`), `simracer` (`192.168.178.68:22`) und `vanstrikecyborg` (`127.0.0.1:22`) auf **Windows-OpenSSH mit PowerShell** zeigt, schlägt `uname -s` mit `CommandNotFoundException` (`exit 1`) fehl; nach `10` Versuchen bricht VS Code ab (`renderer.log`).
* **Betriebsregel für das Agent-Fenster:**
  * **Linux-/macOS-Ziele** in *Remote Environments* (`archibald` für `@sarah`, `strikerpi`/`general-sim`/`pi4` für `@general-sim` &amp; `@rick`, WSL `archlinux`) sind direkt kompatibel.
  * **Windows-Ziele** (`ac-sandbox` / `@dark`, `simracer` / `@light` &amp; `@rig`) werden im Agent-Fenster nicht über *Remote Environments*, sondern lokal über die globalen Custom-Agent-Dispatcher und [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) (HTTP-Leitstand `http://192.168.178.86:8080/api/general-sim/dispatch`) beauftragt.

</details>

<details>
<summary>1.2 Diagnose: Warum nur <code>General Cyborg</code> sichtbar war &amp; weshalb Modell-Warnungen auftraten</summary>

Die Analyse von [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json), [`git-labor.code-workspace`](../../git-labor.code-workspace), [`renderer.log`](../../../AppData/Roaming/Code/logs/20261206T134243/window1/renderer.log) und [`agenthost.log`](../../../AppData/Roaming/Code/logs/20261206T134243/agenthost.log) ergab vier zusammenwirkende Ursachen:

| Befund | Ist-Zustand vor der Anpassung | Auswirkung im Agent-Fenster (`Sessions`) |
| :--- | :--- | :--- |
| **1. Globales Agent-Verzeichnis** | `"chat.agentFilesLocations": { "~/.copilot/agents": true }` in `User\settings.json` (vererbt per `applyToAllProfiles`); in `C:\Users\strik\.copilot\agents\` lag ausschließlich [`general.agent.md`](../../../.copilot/agents/general.agent.md). | Im Agent-Picker (`agentHostAgentPicker`) erschien projektunabhängig nur **`General Cyborg`**. |
| **2. Einzelordner statt Multi-Root** | Die `6` Einzel-Agenten (`dark`, `general-sim`, `light`, `rick`, `rig`, `sarah`) lagen nur in `.github/agents/` von `git-labor` und `assetto-corsa-content`. | Das Agent-Fenster öffnet Einzelordner (z. B. `ac-cm-csp-sandbox` ohne `.github/agents/`) statt `git-labor.code-workspace` &rarr; `agentPlugins` synchronisierte `0` Projekt-Agenten. |
| **3. Fehlende `tools:`-Deklaration** | Die `6` `.agent.md`-Dateien in `git-labor/.github/agents/` besaßen kein `tools:`-Feld im Frontmatter und nutzten relative `labs/`-Pfade. | Ohne Terminal-Tool (`execute/runInTerminal`) und absoluten Pfad scheitert die direkte Auftragsausführung aus anderen Repo-Kontexten. |
| **4. Modell-Race &amp; ID-Mismatch** | `chat.defaultModel` (`ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b`) wurde über `applyToAllProfiles` ins Agent-Fenster gespiegelt; `general.agent.md` trug dieselbe `workbench`-ID in `model:`. | `agent-host-copilotcli` meldete `None of the models ... found` und `[local-agent-host] Custom agent model preference is not available` (weil Ollama-BYOK-Modelle verzögert nach `conversation-restore` registriert werden und dort unter `agent-host-copilotcli:ollama-models/...` laufen) &rarr; Rückfall auf `auto`. |

</details>

<details>
<summary>1.3 Umgesetzte §4-Änderungen an VS-Code- &amp; Workspace-Settings</summary>

Nach Vorlage und ausdrücklicher Nutzer-Freigabe des Diff-Vorschlags wurden gemäß `AGENTS.md` §4 folgende Konfigurationsdateien aktualisiert:

1. **[`C:\Users\strik\AppData\Roaming\Code\User\settings.json`](../../../AppData/Roaming/Code/User/settings.json):**
   * `"chat.defaultModel"` aus `"workbench.settings.applyToAllProfiles"` entfernt, sodass der normale Editor-Chat weiterhin `ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b` nutzt, während das Agent-Fenster (`agent-host-copilotcli`) seine eigene Modellauswahl ohne Warnung behält.
   * `"chat.agentFilesLocations"` explizit auf `".github/agents": true` und `"~/.copilot/agents": true` gesetzt.
   * `"remote.SSH.remotePlatform"` von der reinen IP `"192.168.178.68"` auf alle realen SSH-Aliase erweitert:
     * `"windows"`: `"192.168.178.68"`, `"simracer"`, `"ac-sandbox"`, `"vanstrikecyborg"`
     * `"linux"`: `"archibald"`, `"omarchy"`, `"strikerpi"`, `"pi4"`, `"general-sim"`, `"strikerpi-ext"`
2. **Doppelungs-Schutz in den Verbund-Workspaces:**
   * [`git-labor/.vscode/settings.json`](../../.vscode/settings.json) und [`assetto-corsa-content/.vscode/settings.json`](../../../assetto-corsa-content/.vscode/settings.json) setzen `"chat.agentFilesLocations": { ".github/agents": false, "~/.copilot/agents": true }`.
   * [`git-labor.code-workspace`](../../git-labor.code-workspace) stellt `"../git-labor/.github/agents"` auf `false`.
   * *Effekt:* Da `sessions.desktop.main.js` (`preserveAgentFileCollisions`) Dateien aus `.github/agents/` und `~/.copilot/agents/` sonst doppelt bündelt, erscheinen im Verbund überall exakt **`7` eindeutige Agenten** (während fremde Repos ihre eigenen `.github/agents/` behalten).

</details>

<details>
<summary>1.4 Die <code>7</code> globalen Agent-Fenster-Profile unter <code>C:\Users\strik\.copilot\agents\</code></summary>

In [`general.agent.md`](../../../.copilot/agents/general.agent.md) wurde die starre `model:`-Zeile aus dem YAML-Frontmatter entfernt (`10` Tools erhalten). Ergänzend wurden `6` globale Verbund-Dispatcher mit strikter **`7`-Tool-Whitelist** (im `RTX-5060`-Budget von max. `8–12` Tools), ohne starre `model:`-Bindung und mit absolutem Aufruf von [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) angelegt:

```yaml
tools: ['read/readFile', 'search/listDirectory', 'search/fileSearch', 'search/textSearch', 'execute/runInTerminal', 'execute/getTerminalOutput', 'todo']
```

| Datei (`~/.copilot/agents/`) | Anzeigename | Ziel-Agent &amp; Kanal | Standard-Brückenbefehl |
| :--- | :--- | :--- | :--- |
| [`general.agent.md`](../../../.copilot/agents/general.agent.md) | `General Cyborg` | `@cyborg` (Laptop lokal, `10` Tools) | Lokale VS-Code-/Hardware-/Workspace-Steuerung |
| [`general-sim.agent.md`](../../../.copilot/agents/general-sim.agent.md) | `General Sim` | `@general-sim` (StrikerPi `:8080`, `7` Tools) | `Send-SimAgentTask.ps1 -TargetAgent general -Action ProcessPrompt -Prompt "<Auftrag>" -Wait` |
| [`light.agent.md`](../../../.copilot/agents/light.agent.md) | `SimRacer Light` | `@light` (SimRacer `.68`, `7` Tools) | `Send-SimAgentTask.ps1 -TargetAgent light -Action ProcessPrompt -Prompt "<Auftrag>" -Wait` |
| [`rig.agent.md`](../../../.copilot/agents/rig.agent.md) | `Rig Agent` | `@rig` (SimRacer `.68` VR/HW, `7` Tools) | `Send-SimAgentTask.ps1 -TargetAgent rig -Action ProcessPrompt -Prompt "<Auftrag>" -Wait` |
| [`dark.agent.md`](../../../.copilot/agents/dark.agent.md) | `Dark Agent` | `@dark` (`ac-win11-sandbox` `:2222`, `7` Tools) | `Send-SimAgentTask.ps1 -TargetAgent dark -Action ProcessPrompt -Prompt "<Auftrag>" -Wait` |
| [`sarah.agent.md`](../../../.copilot/agents/sarah.agent.md) | `Sarah Coach` | `@sarah` (Archibald `.98`, `7` Tools) | `Send-SimAgentTask.ps1 -TargetAgent sarah -Action ProcessPrompt -Prompt "<Auftrag>" -Wait` |
| [`rick.agent.md`](../../../.copilot/agents/rick.agent.md) | `Rick Agent` | `@rick` (StrikerPi `.86`, `7` Tools) | `Send-SimAgentTask.ps1 -TargetAgent rick -Action status -Prompt "<Auftrag>" -Wait` |

*Hinweis:* Da alle `6` Dispatcher den absoluten Pfad `C:\Users\strik\git-labor\labs\Send-SimAgentTask.ps1` verwenden, funktioniert der Auftrags-Versand im Agent-Fenster auch dann zuverlässig, wenn dort `ac-cm-csp-sandbox`, `local_Cyborg` oder `strikerpi-hub` ausgewählt ist. Die Schutzregeln (`AGENTS.md` §4 Change-Freeze, §5 `FrozenAgentCore` und GPU-Betriebssettings `RTX 5060` vs. `RTX 5070 Ti`) bleiben vollständig verankert.

</details>

<details>
<summary>1.5 Verifikation &amp; Live-Gateway-Check (<code>06.12.2026</code>)</summary>

* **JSON-Validierung (`json.loads`, ohne UTF-8-BOM):**
  * [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json): **OK**
  * [`git-labor\.vscode\settings.json`](../../.vscode/settings.json): **OK**
  * [`assetto-corsa-content\.vscode\settings.json`](../../../assetto-corsa-content/.vscode/settings.json): **OK**
  * [`git-labor.code-workspace`](../../git-labor.code-workspace): **OK**
* **YAML- &amp; UTF-8-Prüfung aller `7` Agenten unter `C:\Users\strik\.copilot\agents\`:**
  * `general.agent.md` (`General Cyborg`, `10` Tools, `model=None`), `general-sim.agent.md` (`General Sim`, `7` Tools), `light.agent.md` (`SimRacer Light`, `7` Tools), `rig.agent.md` (`Rig Agent`, `7` Tools), `dark.agent.md` (`Dark Agent`, `7` Tools), `sarah.agent.md` (`Sarah Coach`, `7` Tools), `rick.agent.md` (`Rick Agent`, `7` Tools) &mdash; alle ohne BOM und ohne Mojibake valide geparst.
* **Live-Bridge-Check (`Send-SimAgentTask.ps1 -QueryStatus`):**
  * StrikerPi HTTP-Gateway (`http://192.168.178.86:8080`): erreichbar (`MQTT=online`, `Pitwall Global-Gate: [FREIGEGEBEN]`, `General Sim Freigabe-Gate: [MANUAL]`, `Leitstand-DB: log_entries=505 | open_gaps=1 | schema_v=5`).
  * Agenten-Snapshots zum Prüfzeitpunkt: `DARK`, `GENERAL-SIM`, `LIGHT`, `RICK`, `SARAH` auf `status=ok`; `RIG` im DB-Snapshot auf `status=error` (`2026-12-05T17:14:00+00:00`).
* **Aktivierung in VS Code:** Nach einmaligem **`Developer: Reload Window`** im Agent-Fenster stehen alle `7` Agenten projektübergreifend im Agent-Picker bereit.

</details>

<details>
<summary>1.6 Rollout <code>@rig</code> (<code>vivehub_vr_expert</code> &amp; <code>manage_vivehub_vr</code>), VIVE-Hub-SDK/Sandbox-Befund &amp; 4B/9B-Verifikation</summary>

Nach Abschluss der VIVE-Hub-SDK-Prüfung, der `ac-win11-sandbox`-Installationsanalyse und Dual-Gate-Freigabe (`ws_vivehub_vr_expert_1796564426776_208f`, Revision `v1.0.2` / `ver_vivehub_vr_expert_r3_25c10a`) wurde die neue Rolle **`vivehub_vr_expert`** mit dem Werkzeug **`manage_vivehub_vr`** produktiv für `@rig` auf dem SimRacer ausgerollt:

### A) VIVE Hub SDK- &amp; Sandbox-Installationsbefund (`06.12.2026`)
* **Kein öffentliches RRServer-SDK:** Auf dem SimRacer laufen **VIVE Hub `2.5.6`**, **VIVE Business Streaming (`RRServer`) `2.3.5`** und **VIVE OpenXR `2.0.10.9`**. Die lokale [`RRServerManageStandardAPI.dll`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/workshop/_completed/ws_vivehub_vr_expert_1796564426776_208f/research/vivehub_sdk_and_installer.md) (`22` C++-PE-Exports wie `CreateManager`, `SetProperty_Bitrate`, `SendCommand`, `StopManager`) sowie `RRServerManageAPI.dll` / `RRServerReportAPI.dll` sind proprietäre interne Bibliotheken ohne öffentliche Header oder Doku; öffentliche HTC-SDKs existieren nur für **VIVE OpenXR**, **VIVE Wave** und **VIVE Business+ Cloud API**.
* **`manage_vivehub_vr` ([`rig_vivehub_manager.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_vivehub_manager.py)):** Kapselt alle **`7` Aktionen** crash-sicher über offizielle Configs (`serverSetting.setting`, `QualityPreset.json`, `FC.json`, `HmdList.json`, `ErrorMapping.ini`), Khronos-OpenXR-Registry/`VIVEAPILayers.json`, `Win32_SoundDevice`, Windows-Dienste und Logs (`rrServer-diagnosis_*.txt`, `rrServer_*.txt`, `vrserver.txt`): `inspect`, `validate`, `read-logs`, `check-openxr`, `check-audio`, `explain-error` (`100`–`601`) sowie `set-preset` (mit `.bak_`-Backup, `POLICY_REJECTED`- und `LIVE_RACE_BLOCKED`-Schutz bei `acs.exe`/`vrserver.exe`).
* **Kein VIVE-Hub-Setup in `ac-win11-sandbox`:** Der Web-Installer (`dl.vive.com/vshubpc` &rarr; `VIVEHUBInstaller.exe 1.0.0.32`) bricht in Session 0 und Session 1 unter Silent-Flags (`-silent -skipsteamvrcheck`, `-install -silent -skipsteamvrcheck`) mit `ExitCode=-532462766` (`LastTaskResult=3762504530`, `.NET Runtime` `System.NullReferenceException` in `MainWindow+<StartSilentInstall>d__39.MoveNext()`) ab; die KVM-VM besitzt zudem nur den `Red Hat VirtIO GPU DOD controller` (`0` AdapterRAM &rarr; Laufzeitfehler `330`/`311`/`102`). Verifikation in der Sandbox nutzt isolierte Fixtures (`test_rig_vivehub_manager.py`) plus reine Read-Only-Prüfungen auf dem SimRacer.

### B) Ausgerollte Produktiv-Komponenten (`AGENTS.md` §4 &amp; §5)
* **`@dark` Gemini-Recherche:** `agent_llm_backends["dark"] = "gemini"` (`gemini-3.8-flash` via [`dark_gemini_web_research.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_gemini_web_research.py)) für Web-Recherche aktiviert.
* **`@rig` Toolbox &amp; Runtime:** [`memories/host/rig/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/toolbox.json) erweitert (`9` &rarr; `10` aktive Tools + `2` Standby, Version `2026.12.06-v7`), Dispatcher + Read-Only/Mutating-Guards in [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) integriert (`inspect`/`validate`/`read-logs`/`check-openxr`/`check-audio`/`explain-error` &amp; `dry_run=true` ohne `--allow-mutating`; schreibendes `set-preset` erfordert `--allow-mutating`).
* **Signierte Rollenaktivierung:** [`vivehub_vr_expert.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/vivehub_vr_expert.json) + kompaktes Skill-Playbook [`vivehub_vr_expert.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vivehub_vr_expert.md) (`1.746` Bytes &rarr; `1.776/1.800` Zeichen gerendert im `compact_4b`-Profil) inklusive HMAC-Signatur (`manifest_signed=true`) in [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) aktiviert. Parallel wurde auch **`cm_csp_operator`** (`manage_cm_csp_config` via `cm_csp_manager.py`) für `@light` aktiviert.

### C) Verifizierte Test- &amp; Live-Ergebnisse nach Rollout (`06.12.2026`)
* **Unit-Tests:** `test_rig_vivehub_manager.py` **`2/2 OK`** (`0.091s`), `test_agent_core_framework.py` **`15/15 OK`** (`29.474s`), `test_agent_ollama_tool_runtime.py` **`11/11 OK`** (`8.896s`).
* **Live Ollama Tool-Calling (`test_vivehub_qwen_compat.py` über `6` Prüfprompts inkl. `report_capability_gap`):**
  * **`qwen3.5:4b`** (Cyborg `compact_4b`, `7/12` Rollen-Tools, `484/700 + 1.778/1.800` Zeichen Priming): **`6/6` bestanden**.
  * **`qwen3.5:9b`** (SimRacer `medium_9b`, `7/20` Rollen-Tools, `939/1.000 + 2.884/3.000` Zeichen Priming): **`6/6` bestanden**.
* **Produktiver E2E-Lauf `@rig --character vivehub_vr_expert`:**
  * **`qwen3.5:9b` (SimRacer):** `manage_vivehub_vr(action="inspect")` (`ok=true`), Doku-Rückfrage über `lookup_system_docs` (`8` Treffer), sofortiger Auto-Revert auf `vr_rig_specialist`.
  * **`qwen3.5:4b`-Failover (`--simulate-5070-lock` von SimRacer nach Cyborg):** `manage_vivehub_vr(action="check-openxr")` (`ok=true`, OpenXR `2.0.10.9`, `steamxr_win64.json`, `4` VIVE-Layer aktiv, `10/12` aktive Tools). *(Mechanik der 4B/9B-Budgets, Pflicht-Tools &amp; Rollenwechsel siehe [`08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md`](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md) Abschnitt `1.6`.)*

</details>

<details>
<summary>1.7 Nachtrag (17:45 Uhr): Sarah-Live-Fixes, <code>@light</code>-SW-Handoff (<code>manage_sw_tasks</code>), § 4-Rollout &amp; <code>@dark</code>-<code>qwen3.5:9b</code>-Forensik</summary>

Vollständiger Detailbericht siehe **[`BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md`](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md)**. Kurzfassung aller verifizierten Ergebnisse:

* **Live-Fixes auf `SimRacer` &amp; `Archibald`:** Doppelinstanz von [`simracer_vr_radio_bridge.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/simracer_vr_radio_bridge.py) (`39376`/`98652`) durch Win32-Single-Instance-Mutex (`Local\SimRacerVrRadioBridgeMutex`), `_ExclusiveThreadingHTTPServer` &amp; asynchronen `/health`-Cache auf eine stabile Instanz (`PID 736952`, `:8092/health` `195.0 ms` von `Archibald`) bereinigt; [`ac_telemetry_sender.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/ac_telemetry_sender.py#L16-L187) liest `max_rpm` nun korrekt an Offset `412` (`Pack = 4`) statt `276`; Timeout-/Cache-Resilienz in [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) sowie dynamisches Profil-Lookup in [`sarah_pitfile_optimizer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_pitfile_optimizer.py) behoben.
* **Sprachmodul, Renningenieur-Strategie &amp; `@light`-SW-Handoff:** [`sarah_voice.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_voice.py) auf `+5%` Standardrate, Einheiten-Normalisierung &amp; `--engine auto` (`gemini-tts` &rarr; `edge`) erweitert; [`sarah_engineer.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_engineer.py) mit `_STT_NOISE_RE`, F1-/AC-Reifen-/Strategie-Regeln und `last_light_confirmations.json`-Einblendung ergänzt; neues `@light`-Tool **`manage_sw_tasks`** via [`light_sw_handler.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_sw_handler.py) (`inspect`, `verify-tests`, Non-Freeze-`sync-sarah`, `handoff-dark`) inklusive Stage-A-Prüfung in [`light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py) und Rückmeldung an `@sarah` (`callback_agent="sarah"`, `confirm_*.json`).
* **Freigegebene § 4-Diffs &amp; HMAC-v2-Signatur:** `sarah.agent.md` &amp; `light.agent.md` (beide Repos), `pitwall_race_engineer.json`/`md`, `qa_orchestrator.json`, `sarah/priming_profile.{md,json}`, `light/toolbox.json` (`10` aktive / `2` Standby-Tools) und `sarah/toolbox.json` (`5` aktive Tools) aktualisiert sowie [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) über StrikerPi neu signiert (`signed: true`, `687d8eb2...080b33`).
* **`@dark` VS-Code-Log-Forensik ([`agenthost.log`](../../../AppData/Roaming/Code/logs/20261206T161825/agenthost.log)):** Turn 1 (`16:45:16.005`) lief vor Registrierung der BYOK-Modelle auf Copilot `Auto`; Turns 2–7 (`16:50:12`–`17:04:43`, inkl. Turn `"1"`) liefen nachweislich über `ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b` (nicht Gemini).
* **Gesamt-Verifikation:** Lokal `test_sarah_gates.py` (`14/14`), `test_telemetry.py` (`OK`), `test_agent_ollama_tool_runtime.py` (`12/12`) &amp; `test_agent_core_framework.py` (`15/15`); `SimRacer` `12/12` &amp; `15/15`; `Archibald` alle `3` Sarah-Dienste `active` + `14/14` &amp; Telemetry `OK`.

</details>

</details>

---

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Agent-Picker im Agent-Fenster prüfen:** Lade das VS Code Agent-Fenster über `Developer: Reload Window` neu, wähle nacheinander `ac-cm-csp-sandbox`, `git-labor` und `assetto-corsa-content` aus und verifiziere, dass im Agent-Picker jeweils exakt `7` eindeutige Agenten ohne Duplikate erscheinen.
2. **Direktauftrag testen:** Wähle im Agent-Fenster `SimRacer Light` (`@light`) oder `General Sim` (`@general-sim`) und frage den Verbund-Status ab; kontrolliere anschließend im [`renderer.log`](../../../AppData/Roaming/Code/logs/20261206T134243/window1/renderer.log) des aktuellen Starts, dass `Custom agent model preference is not available` nicht mehr auftritt.
3. **SSH-Abgrenzung verifizieren:** Vergleiche das Verhalten eines normalen Remote-SSH-Editorfensters auf `simracer` (nutzt `remote.SSH.remotePlatform`) mit *Remote Environments* im Agent-Fenster auf `strikerpi` (Linux `aarch64`, kompatibel) vs. `ac-sandbox` (Windows, nur über `@dark`-Bridge).

</details>

---

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Rubrik-Übersicht &amp; Vorgänger:** [📂 Rubrik 05 Agents](./README.md) · [📊 Sarah Live-Fixes, SW-Handoff &amp; Qwen-9B (06.12.)](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md) · [📋 System-Änderungen 04.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md) · [🧩 07 • Charakterbereiche (`11` Rollen)](./07_charakterbereiche-primen-erstellen-und-verteilen.md) · [🛠️ 08 • `@dark` Sandbox-Werkstatt, 4B/9B Tool-Wechsel &amp; DB v5](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)
* **`@rig` VIVE Hub &amp; `@light` CM/CSP:** [`rig_vivehub_manager.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/rig_vivehub_manager.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`memories/host/rig/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/toolbox.json) · [`vivehub_vr_expert.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/vivehub_vr_expert.json) · [`vivehub_vr_expert.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vivehub_vr_expert.md) · [`test_vivehub_qwen_compat.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/training_drafts/test_vivehub_qwen_compat.py)
* **Angepasste Konfigurationen:** [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json) · [`git-labor\.vscode\settings.json`](../../.vscode/settings.json) · [`assetto-corsa-content\.vscode\settings.json`](../../../assetto-corsa-content/.vscode/settings.json) · [`git-labor.code-workspace`](../../git-labor.code-workspace) · [`~/.ssh/config`](../../../.ssh/config)
* **Globale Custom Agents (`~/.copilot/agents/`):** [`general.agent.md`](../../../.copilot/agents/general.agent.md) · [`general-sim.agent.md`](../../../.copilot/agents/general-sim.agent.md) · [`light.agent.md`](../../../.copilot/agents/light.agent.md) · [`rig.agent.md`](../../../.copilot/agents/rig.agent.md) · [`dark.agent.md`](../../../.copilot/agents/dark.agent.md) · [`sarah.agent.md`](../../../.copilot/agents/sarah.agent.md) · [`rick.agent.md`](../../../.copilot/agents/rick.agent.md)
* **Bridge &amp; Repo-Spiegel:** [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) · [`Agent-Terminals.ps1`](../../labs/Agent-Terminals.ps1) · [`git-labor/.github/agents/`](../../.github/agents/general-sim.agent.md)

</details>

---

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`VS Code 1.149.0 Agent-Fenster` · `~/.copilot/agents/ (7 globale Agenten)` · `vivehub_vr_expert (@rig)` · `manage_vivehub_vr` · `cm_csp_operator (@light)` · `Sarah Live-Fixes (:8092 Mutex & max_rpm Offset 412)` · `manage_sw_tasks (@light SW-Handoff)` · `HMAC v2 687d8eb2` · `qwen3.5:9b Forensik`

* **Merksatz 1:** VS Code `Remote Environments` (`SSHRemoteAgentHost`) prüft per `uname -s` hart auf `linux` oder `darwin`; Windows-SSH-Hosts (`ac-sandbox`, `simracer`) werden deshalb nicht darüber eingebunden, sondern über die globalen Dispatcher und `Send-SimAgentTask.ps1` gesteuert.
* **Merksatz 2:** Erst durch das Spiegeln aller `6` Einzel-Agenten nach `C:\Users\strik\.copilot\agents\` (mit `7`-Tool-Budget und absolutem Bridge-Pfad) sowie `".github/agents": false` in den beiden Verbund-Repos stehen in **jedem** Projektordner exakt `7` eindeutige Agenten ohne Duplikate bereit.
* **Merksatz 3:** Das Entfernen von `chat.defaultModel` aus `applyToAllProfiles` und der starren `model:`-Zeile aus `general.agent.md` verhindert beim Start im Agent-Fenster das Zurückfallen auf `auto` durch verspätet registrierte Ollama-BYOK-Modelle.

</details>

---
*Hinweis zur Organisation:* `Doku-Navigation` und `Kernkonzepte` starten aufgeklappt (`<details open>`); alle Subklappbereiche und die übrigen Abschnitte bleiben standardmäßig eingeklappt und sind um `2` Tabulatorsprünge eingerückt. Aktualisierungsstand: **06.12.2026**.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md">Letztstand 06.12.</a></div>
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
<li>├─ <a href="../05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md">08 • @dark Sandbox-Examples, §4 &amp; DB v5</a></li>
<li>├─ <a href="../05_Agents/BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md">Bericht 06.12. (Sarah Fixes, SW-Handoff &amp; Qwen-9B)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md">Letztstand 06.12. (Agent-Fenster, SW-Handoff &amp; Dispatcher)</a></li>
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
