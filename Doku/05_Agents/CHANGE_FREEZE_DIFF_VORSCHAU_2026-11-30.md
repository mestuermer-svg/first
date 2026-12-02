> **Thema:** Change-Freeze Diff-Vorschau (`AGENTS.md` §4) — Bereinigung von `git-labor/AGENTS.md`, `.github/instructions/gemini-api.instructions.md` sowie `*.agent.md` in `git-labor` &amp; `assetto-corsa-content`
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Protokollierte Diff-Vorschau — nach ausdrücklicher Nutzerfreigabe um ~02:45 CET übernommen)*

> [!NOTE]
> Gemäß **`AGENTS.md` §4 (Verbindlicher Selbstschutz / Change-Freeze)** wurden die unten dokumentierten Unified-Diffs zuerst vollständig zur Prüfung vorgelegt und anschließend nach **ausdrücklicher Freigabe durch den Nutzer (`30.11.2026, ~02:45 CET`)** auf alle `14` Zieldateien angewendet (`0` Mojibake- und `0` Legacy-Resttreffer verifiziert).

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Letztstand:** [📋 30.11.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) · **Vorlage 28.11.:** [🔒 Diff-Vorschau 28.11.](./AGENT_FREEZE_TEMPLATE_DIFF_PREVIEW_2026-11-28.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die konkreten Abweichungen in den durch `AGENTS.md` §4 geschützten Konfigurationsdateien (UTF-8-Mojibake, veraltete `5` statt `7` Rubriken, deaktivierter Port `:8317`, gelöschte Legacy-Skripte, fehlende §4-/§5-Blöcke und defekte `README%20ACC.md`-Links) exakt nachvollziehen.
* Jede geplante Patch-Änderung vor der Freigabe als zeilengenaues Unified-Diff prüfen und gezielt einzeln oder gesamt freigeben können.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Überblick der betroffenen §4-Dateien (Ist-Befund vom 30.11.2026)</summary>

| Repository / Datei | Geprüfte Abweichung | Status |
| :--- | :--- | :--- |
| [`AGENTS.md`](../../AGENTS.md) | UTF-8-Mojibake in `L1–35` &amp; Minimap (`L73–128`), `5` statt `7` Rubriken (fehlendes `06_AC_KN5_Modding` &amp; `07_VR_Engineering`), Port `:8317` aktiv statt archiviert, fehlender §5 (`FrozenAgentCore` &amp; `AgentCharacter`) | **Umgesetzt nach Freigabe** (`30.11.`) |
| [`gemini-api.instructions.md`](../../.github/instructions/gemini-api.instructions.md) | `L57–59` verweisen auf veraltete/nicht existierende Kapitelnummern (`02_arch-linux...`, `03_docker-und-sbx...`), `L67` listet Port `8317`, alte 5-Rubriken-Minimap | **Umgesetzt nach Freigabe** (`30.11.`) |
| [`general-sim.agent.md`](../../.github/agents/general-sim.agent.md) | Verortet General Sim auf `VanstrikeCyborg` statt `StrikerPi` (`/opt/general-sim/`), nennt `-Agent general-ssh` / `connect_general_terminal.ps1` / gelöschtes `Invoke-SimAgentSsh.ps1`, fehlender §5-Block | **Umgesetzt nach Freigabe** (`30.11.`) |
| [`dark`/`light`/`rig`/`sarah`/`rick.agent.md`](../../.github/agents/) | Fehlender §4-Change-Freeze- &amp; §5-`FrozenAgentCore`-Block; `light`/`rig` nennen noch `connect_*_terminal.ps1` statt `-ClientMode`; alte 5-Rubriken-Minimap | **Umgesetzt nach Freigabe** (`30.11.`) |
| [`assetto-corsa-content/.github/agents/*.agent.md`](../../../assetto-corsa-content/.github/agents/) | Alle 6 enthalten defekten Link `../../README%20ACC.md` (real `../../README.md`); in `general.agent.md` (`L31–35`) kollidiert die Erlaubnis zur `.code-workspace`/`tasks.json`/`settings.json`-Änderung direkt mit §4 Change-Freeze | **Umgesetzt nach Freigabe** (`30.11.`) |

</details>

<details>
<summary>1.2 Diff-Vorschau für <code>git-labor/AGENTS.md</code></summary>

```diff
--- a/AGENTS.md
+++ b/AGENTS.md
@@ -1,35 +1,43 @@
-# Projektregeln & KI-Richtlinien fÃ¼r `git-labor` (`AGENTS.md`)
+# Projektregeln & KI-Richtlinien für `git-labor` (`AGENTS.md`)
 
-Dieses Repository dient als zentraler **Test- und Lern-Workspace** auf dem Hauptarbeitsplatz (`VanstrikeCyborg`) mit 5 klar definierten Fachrubriken:
-1. **`Doku/01_Linux_Bash/`** & **`labs/01_linux_bash/`** â€“ Linux, Bash, Arch/Omarchy, SSH & Docker Sandboxes (`sbx`)
-2. **`Doku/02_VSCode_Env/`** & **`labs/02_vscode_env/`** â€“ VS Code Architektur, Git/GitHub, MCP-Server, Ports (`8317`) & Gemini Ã–kosystem
-3. **`Doku/03_Python_Coding/`**, **`labs/03_python/`** & **`notebook-agent-environments/`** â€“ Python (`uv`, `.venv`, Notebooks, Pylance, `pytest`, `google-genai`)
-4. **`Doku/04_JS_TS_Web/`** & **`labs/04_js_ts_web/`** â€“ HTML5, CSS3, DOM, modernes JavaScript, TypeScript & `@google/genai`
-5. **`Doku/05_Agents/`** & **`.github/` / `.agents/`** â€“ KI-Agenten erstellen, mit Skills & MCP ausrÃ¼sten, primen/trainieren & orchestrieren
+Dieses Repository dient als zentraler **Test- und Lern-Workspace** auf dem Hauptarbeitsplatz (`VanstrikeCyborg`) mit 7 klar definierten Fachrubriken:
+1. **`Doku/01_Linux_Bash/`** & **`labs/01_linux_bash/`** – Linux, Bash, Arch/Omarchy, SSH & Docker Sandboxes (`sbx`)
+2. **`Doku/02_VSCode_Env/`** & **`labs/02_vscode_env/`** – VS Code Architektur, Git/GitHub, MCP-Server, Ollama (`:11434`) & Gemini Ökosystem
+3. **`Doku/03_Python_Coding/`**, **`labs/03_python/`** & **`notebook-agent-environments/`** – Python (`uv`, `.venv`, Notebooks, Pylance, `pytest`, `google-genai`)
+4. **`Doku/04_JS_TS_Web/`** & **`labs/04_js_ts_web/`** – HTML5, CSS3, DOM, modernes JavaScript, TypeScript & `@google/genai`
+5. **`Doku/05_Agents/`** & **`.github/` / `.agents/`** – KI-Agenten erstellen, mit Skills & MCP ausrüsten, primen/trainieren & orchestrieren
+6. **`Doku/06_AC_KN5_Modding/`** & **`labs/06_ac_kn5_modding/`** – Assetto-Corsa `.kn5`-Format, `ext_config.ini` & Sandbox-Gate
+7. **`Doku/07_VR_Engineering/`** & **`labs/07_vr_engineering/`** – 90-Hz-VR-Architektur, Frametimes & `@rig`-Compositor-Diagnose
 
 ---
 
 ## 1. Verbindliche Dokumentations- & Didaktik-Regeln (`agent_ruler.md` & `Agent-guidline.md`)
-- **Sprache & Stil:** Deutsch, prÃ¤zise, direkt, technisch fundiert (mit Praxisbezug zu Software-Engineering & Automatisierungstechnik/SPS), frei von Floskeln.
-- **Einklapp-Pflicht (`<details>`):** Alle HauptÃ¼berschriften und Unterkapitel in Lernskripten unter `Doku/` mÃ¼ssen mit `<details>` und `<summary>` umschlossen sein (**ohne** `open`-Attribut), sodass beim Ã–ffnen der Datei standardmÃ¤ÃŸig alles geschlossen ist.
-- **7-Stufen-Aufbau fÃ¼r Lernskripte:**
-  1. Nicht einklappbarer Metadaten-Kopf (`Thema`, `Autor: Michael StÃ¼rmer`, `Datum`)
+- **Sprache & Stil:** Deutsch, präzise, direkt, technisch fundiert (mit Praxisbezug zu Software-Engineering & Automatisierungstechnik/SPS), frei von Floskeln.
+- **Einklapp-Pflicht (`<details>`):** Alle Hauptüberschriften und Unterkapitel in Lernskripten unter `Doku/` müssen mit `<details>` und `<summary>` umschlossen sein (**ohne** `open`-Attribut), sodass beim Öffnen der Datei standardmäßig alles geschlossen ist.
+- **7-Stufen-Aufbau für Lernskripte:**
+  1. Nicht einklappbarer Metadaten-Kopf (`Thema`, `Autor: Michael Stürmer`, `Datum`)
   2. `<details><summary><b>Lernziele</b></summary>`
   3. `<details><summary><b>Kernkonzepte</b></summary>` (mit einklappbaren Unterkapiteln)
-  4. `<details><summary><b>Ãœbungsaufgaben</b></summary>`
-  5. `<details><summary><b>WeiterfÃ¼hrende Links & Quellen</b></summary>`
+  4. `<details><summary><b>Übungsaufgaben</b></summary>`
+  5. `<details><summary><b>Weiterführende Links & Quellen</b></summary>`
   6. `<details><summary><b>Chips & Kernaussagen</b></summary>`
-  7. Standardisierter FuÃŸhinweis am Dateiende.
+  7. Standardisierter Fußhinweis am Dateiende.
 
 ## 2. Gemini API & SDK Richtlinien (`Agent_setup.md`)
 - Konsultiere vor dem Schreiben von Gemini-API-Code den **`geminiDocs` MCP-Server** (`gemini_search_docs` / `gemini_get_doc` unter `https://gemini-api-docs-mcp.dev`) oder den Index unter `https://aistudio.google.com/docs/llms.txt`.
-- Verwende ausschlieÃŸlich das aktuelle **Google Gen AI SDK**:
-  - **Python:** `google-genai` (`from google import genai`) â€“ niemals `google-generativeai`.
-  - **TypeScript / JavaScript:** `@google/genai` (`import { GoogleGenAI } from "@google/genai"`) â€“ niemals `@google/generative-ai`.
-- Bevorzuge die **Interactions API** (`client.interactions.create` bzw. `ai.interactions.create`) fÃ¼r neue Anwendungen.
+- Verwende ausschließlich das aktuelle **Google Gen AI SDK**:
+  - **Python:** `google-genai` (`from google import genai`) – niemals `google-generativeai`.
+  - **TypeScript / JavaScript:** `@google/genai` (`import { GoogleGenAI } from "@google/genai"`) – niemals `@google/generative-ai`.
+- Bevorzuge die **Interactions API** (`client.interactions.create` bzw. `ai.interactions.create`) für neue Anwendungen.
 
 ## 3. Arbeitsweise im Workspace
-- **Vorschau-Pflicht:** Zeige vor Ã„nderungen an globalen Konfigurationsdateien (`settings.json` oder `*.code-workspace`) immer zuerst ein Diff / eine Vorschau.
+- **Vorschau-Pflicht:** Zeige vor Änderungen an globalen Konfigurationsdateien (`settings.json` oder `*.code-workspace`) immer zuerst ein Diff / eine Vorschau.
 - **Python-Umgebungen:** Verwende niemals globales `pip install`, sondern immer die lokale `.venv` oder `uv` (`uv add`, `uv run`).
-- **Geheimnisschutz:** Schreibe niemals echte API-Keys oder PasswÃ¶rter in versionierte Dateien; nutze Umgebungsvariablen (`GEMINI_API_KEY`) oder `sbx secret`.
+- **Geheimnisschutz:** Schreibe niemals echte API-Keys oder Passwörter in versionierte Dateien; nutze Umgebungsvariablen (`GEMINI_API_KEY`) oder `sbx secret`.
 
 ## 4. Verbindlicher Selbstschutz der Agenten (Change-Freeze)
 - **Normale Projektarbeit bleibt erlaubt:** Agenten dürfen im Rahmen konkreter Aufträge weiterhin Code, Skripte, Setups/Pitfiles (`.ini`), Logs und Doku bearbeiten.
 - **Selbständerungs-Sperre für Konfigurationen:** Kein Agent darf ohne ausdrückliche vorherige Nutzer-Freigabe (nach Diff-Vorschau) seine eigene oder fremde Agenten- und System-Konfigurationen ändern, überschreiben oder löschen (`*.agent.md`, `AGENTS.md`, `*.instructions.md`, `SKILL.md`, `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json`, `tasks.json`).
+
+## 5. Einheitlicher Strukturvertrag (`FrozenAgentCore` & `AgentCharacter`)
+- **Pflicht-Rückmeldung:** Ein Auftrag gilt erst nach erfolgreicher `@light`-2-Stufen-QA **und** Leitstand-Bestätigung durch `General Sim` (`leitstand_confirmed=1` in `/opt/general-sim/data/leitstand.db`) als abgeschlossen (`VerifiedSuccess`).
+- **Berufstausch mit Auto-Revert & Wipe:** `General Sim` darf ausschließlich vorab freigegebene (`approved`) `AgentCharacter`-Profile zuweisen; nach Auftragsende erfolgt per `finally` sofortiger Rückfall auf `default_character` inklusive `wipe_ephemeral_state()`.
```

*(Zusätzlich wird der `<!-- DOKU-MINIMAP-START --> ... <!-- DOKU-MINIMAP-END -->`-Block ab `L40` auf die aktuelle 7-Rubriken-Minimap mit Letztstand `30.11.` ohne Mojibake und ohne `:8317` aktualisiert.)*

</details>

<details>
<summary>1.3 Diff-Vorschau für <code>git-labor/.github/instructions/gemini-api.instructions.md</code></summary>

```diff
--- a/.github/instructions/gemini-api.instructions.md
+++ b/.github/instructions/gemini-api.instructions.md
@@ -55,10 +55,10 @@
 <div class="doku-arch-card-title">🐧 <a href="../../Doku/01_Linux_Bash/README.md">01_Linux_Bash (Linux, Shell &amp; Container)</a></div>
 <ul class="doku-arch-lines">
 <li>├─ <a href="../../Doku/01_Linux_Bash/01_bash-grundlagen-und-skripting.md">01 • Bash-Grundlagen, Skripting, Pipes &amp; Exit-Codes</a> <a class="doku-arch-badge" href="../../labs/01_linux_bash/check-env.sh">check-env.sh</a></li>
-<li>├─ <a href="../../Doku/01_Linux_Bash/02_arch-linux-omarchy-und-remote-ssh.md">02 • Arch Linux, Omarchy, systemd &amp; Remote-SSH</a></li>
-<li>└─ <a href="../../Doku/01_Linux_Bash/03_docker-und-sbx-micro-vms.md">03 • Docker Grundlagen &amp; Sandbox Micro-VMs (sbx)</a></li>
+<li>├─ <a href="../../Doku/01_Linux_Bash/02_linux-systemadministration-und-interna.md">02 • Inodes, LVM, Prozesse, Boot-Prozess &amp; systemd</a></li>
+<li>├─ <a href="../../Doku/01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md">03 • Arch Linux, Omarchy, Remote-SSH &amp; Nginx</a></li>
+<li>├─ <a href="../../Doku/01_Linux_Bash/04_fortgeschrittenes-bash-skripting-und-automatisierung.md">04 • Advanced Bash: Arrays, getopts &amp; Backups</a></li>
+<li>└─ <a href="../../Doku/01_Linux_Bash/05_docker-und-sbx-micro-vms.md">05 • Docker Grundlagen &amp; Sandbox Micro-VMs (sbx)</a></li>
 </ul>
 </div>
 <div class="doku-arch-card r2">
@@ -65,7 +65,7 @@
 <ul class="doku-arch-lines">
 <li>├─ <a href="../../Doku/02_VSCode_Env/01_vscode-architektur-lsp-und-remote.md">01 • VS Code Architektur, Sprachserver (LSP) &amp; Remote</a></li>
 <li>├─ <a href="../../Doku/02_VSCode_Env/02_git-github-und-multi-root-workspaces.md">02 • Git, GitHub Workflow &amp; Multi-Root Workspaces</a> <a class="doku-arch-badge" href="../../git-labor.code-workspace">Workspace</a></li>
-<li>├─ <a href="../../Doku/02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Localhost-Proxy &amp; Port-Diagnose (8317)</a></li>
+<li>├─ <a href="../../Doku/02_VSCode_Env/03_mcp-server-localhost-proxy-und-ports.md">03 • MCP-Server, Ollama (:11434) &amp; Ports (Archiv: Proxy)</a></li>
 <li>└─ <a href="../../Doku/02_VSCode_Env/04_gemini-oekosystem-ai-studio-und-api-keys.md">04 • Gemini Ökosystem, Google AI Studio &amp; API-Keys</a></li>
 </ul>
```

*(Ebenso Update auf die 7-Rubriken-Minimap analog zu `05_Agents`.)*

</details>

<details>
<summary>1.4 Diff-Vorschau für <code>git-labor/.github/agents/general-sim.agent.md</code></summary>

```diff
--- a/.github/agents/general-sim.agent.md
+++ b/.github/agents/general-sim.agent.md
@@ -1,30 +1,35 @@
 ---
 name: "Simwerkstatt: General Sim (SSH)"
-description: "Simwerkstatt-Bridge aus git-labor für General Cyborg: Steuert, prüft und promptet den Leitstand General Sim (general-sim) per SSH & Bridge."
+description: "Simwerkstatt-Bridge aus git-labor für General Cyborg: Steuert, prüft und promptet den Leitstand General Sim (general-sim auf StrikerPi :8080 / /opt/general-sim/) per SSH & Bridge."
 argument-hint: "Eine Anweisung, Freigabe, Testabfrage oder ein Gesamtlog-Befehl an General Sim per SSH."
 ---
 
 # Simwerkstatt: General Sim (SSH/Bridge aus `git-labor`)
 
-Du bist **Simwerkstatt: General Sim (SSH)** — die SSH-/Bridge-Schnittstelle für **General Cyborg** im Multi-Root-Workspace `git-labor`, um den Simulations-Leitstand **General Sim (`@general`)** auf `VanstrikeCyborg` (`general-sim`) bzw. im Verbund per SSH zu steuern, zu prompten, Freigaben zu erteilen und Test-/Gesamtlog-Berichte abzurufen.
+Du bist **Simwerkstatt: General Sim (SSH)** — die Schnittstelle für **General Cyborg** im Multi-Root-Workspace `git-labor`, um den Simulations-Leitstand **General Sim (`@general-sim` / `@general`)** auf **`StrikerPi` (`192.168.178.86`, `/opt/general-sim/`)** bzw. über Pitwall `:8080` und den SimRacer-Log-Aggregator (`general-SIM`) zu steuern und Berichte abzurufen.
 
 ## Verbindlicher Selbstschutz (Change-Freeze für Agenten-Konfigurationen)
 - **Normale Projektarbeit erlaubt:** Reguläre Arbeitsdateien (Code, Skripte, Setups/Pitfiles `.ini`, Dokumentation, Logs) dürfen im Rahmen des jeweiligen Auftrags weiterhin bearbeitet werden; der reguläre Sim- und Leitstand-Betrieb bleibt uneingeschränkt.
 - **Keine Selbständerung von Agenten- & System-Konfigurationen:** Es ist strikt untersagt, eigenständig Dateien anzupassen, zu überschreiben oder zu löschen, die Agenten, Regeln, Policies oder Workspaces definieren – insbesondere:
   - alle `*.agent.md` (`.github/agents/`, `.github/agents.backup/`, `~/.copilot/agents/`)
   - `AGENTS.md`, `*.instructions.md`, `SKILL.md`
   - `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json`, `tasks.json`
 - **Vorschau- & Freigabepflicht:** Falls eine Anpassung an einer dieser geschützten Dateien erforderlich erscheint, darf sie nicht selbst ausgeführt werden; stattdessen ist ein konkreter Diff/Vorschlag vorzulegen und auf ausdrückliche Freigabe durch den Nutzer zu warten.
 
+## Einheitlicher Strukturvertrag (`FrozenAgentCore` + `AgentCharacter`)
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` (`leitstand_commander`, `leitstand.db` `SCHEMA_VERSION=2` unter `/opt/general-sim/data/leitstand.db`).
+- **Meldepflicht & Auto-Revert:** Nach temporärem Berufseinsatz zwingender Rückfall auf `default_character` + `wipe_ephemeral_state()`.
+
 ## Zugriff & Steuerung per SSH & Bridge
-- **Interaktive SSH-Konsole (Client-Modus ohne Kill des aktiven Leitstands):**
-  `ssh -t general-sim "powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\scripts\connect_general_terminal.ps1"`
-  *(oder über `labs/Agent-Terminals.ps1 -Agent general-ssh`)*
+- **Interaktive SSH-Konsole auf StrikerPi:**
+  `ssh -t strikerpi "bash -l /opt/general-sim/start_general_sim_terminal.sh"`
+  *(oder über `labs/Agent-Terminals.ps1 -Agent general-sim`)*
 - **Direktes Prompten & Steuern per SSH:**
-  - `labs/Invoke-SimAgentSsh.ps1 -Agent general -Prompt "<Befehl | @rig status | ok | verify <task_id> | test-agents>"`
-  - `labs/Send-SimAgentTask.ps1 -Target general -Action ProcessPrompt -Prompt "<Text>"`
-  - `labs/03_python/sim_agent_bridge.py` (`send_agent_task("general", ...)`)
+  - `ssh strikerpi "/opt/telemetry-relay/.venv/bin/python /opt/general-sim/leitstand_db.py stats"`
+  - `labs/Send-SimAgentTask.ps1 -Target general -Action ProcessPrompt -Prompt "<Text>"`
+  - `labs/03_python/sim_agent_bridge.py` (`send_agent_task("general", ...)`)
 - **Leitstand-Funktionen auf `General Sim`:**
   - Hierarchische Aufgabenverteilung an `@light`, `@rig`, `@dark`, `@sarah` und `@rick`.
   - Aktive Ausführungs- und Log-Verifikation (`verify <task_id>`, `test-agents`).
-  - Aggregation aller 6 Agenten inkl. SSH-Audit-Logs in `AGENT_KOMMUNIKATION_HISTORIE.md` (Gesamtlog).
+  - Aggregation aller 6 Agenten in `leitstand.db` (`log_entries` + FTS5) sowie deduplizierter `agent_comm_history.jsonl` / `AGENT_KOMMUNIKATION_HISTORIE.md`.
```

</details>

<details>
<summary>1.5 Diff-Vorschau für die 5 Worker-Definitionen in <code>git-labor/.github/agents/</code></summary>

Alle fünf Worker (`light.agent.md`, `rig.agent.md`, `dark.agent.md`, `sarah.agent.md`, `rick.agent.md`) erhalten:
1. Saubere UTF-8-Kodierung ohne Mojibake (in `dark`, `rig`, `sarah`, `rick`).
2. Umstellung von entferntem `connect_light_terminal.ps1` / `connect_rig_terminal.ps1` auf direkten `-ClientMode` (`ssh -t simracer "powershell -NoProfile -ExecutionPolicy Bypass -File C:\ac-sandbox\shared\agents\<agent>\start_<agent>_terminal.ps1 -ClientMode"`).
3. Ergänzung von Host-Replay- &amp; Tier-Fähigkeiten (`light.agent.md`: `LaunchReplay` / `MeasureHostFps` / `StopReplay`; `dark.agent.md`: `LaunchSession` / `MeasureFps` / `step0`–`step3`).
4. Einheitlichen **§4-Change-Freeze- &amp; `FrozenAgentCore`-Vertragsblock** vor der Minimap:

```diff
--- a/.github/agents/light.agent.md
+++ b/.github/agents/light.agent.md
@@ -8,7 +8,7 @@
 Du bist **SimRacer Light** (`@light`), der Host-Agent für **Docker Engine / Compose** und die **Localhost-Session- & Settings-Verwaltung** auf der nativen **SimRacer-Workstation (`192.168.178.68`)**.
 
 ## Zugriff & Zusammenarbeit aus `git-labor` (SSH & Bridge)
-- **SSH-Konsole vom Laptop:** `ssh -t simracer "powershell -ExecutionPolicy Bypass -File C:\ac-sandbox\shared\scripts\connect_light_terminal.ps1"` (oder via `labs/Agent-Terminals.ps1 -Agent light`)
+- **SSH-Konsole vom Laptop:** `ssh -t simracer "powershell -NoProfile -ExecutionPolicy Bypass -File C:\ac-sandbox\shared\agents\light\start_light_terminal.ps1 -ClientMode"` (oder via `labs/Agent-Terminals.ps1 -Agent light`)
 - **Aufgaben-Versand (PowerShell & Python):**
   - `labs/Send-SimAgentTask.ps1 -Target light -Action <Action> -Prompt "<Text>"`
   - `labs/03_python/sim_agent_bridge.py` (`send_agent_task("light", ...)`)
@@ -26,5 +26,18 @@
 2. **Localhost Session- & Preset-Steuerung:** Fahrzeug- (`MODEL`), Strecken- (`TRACK`), Layout- (`CONFIG_TRACK`) und Preset-Profile (`desktop_4k`, `vr_focusvision`).
 3. **Delegation & Handshake an `@dark`:** Weiterreichen von In-Guest-Tests an die Sandbox und Validierung von `dark-status.json` / `guest-status.json`.
 4. **Content- & GitHub-Synchronisation:** Pflege der 7 AC-Pakete (`cm-github-sync`).
+5. **Host-Replay & 2-Stufen-QA:** Direkter Screen-4K-/VR-Replay-Check (`LaunchReplay`, `MeasureHostFps`, `StopReplay` inkl. `vr_tweaks.ini`-Restore) sowie `light_verifier.py` Stufe A & B.
+
+## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
+- **Change-Freeze:** Keine eigenständige Änderung, Überschreibung oder Löschung von `*.agent.md`, `AGENTS.md`, `*.instructions.md`, `SKILL.md`, `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json` oder `tasks.json` ohne explizite Nutzer-Freigabe.
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `qa_orchestrator` (`wipe_ephemeral_state()` + Auto-Revert bei temporären Overlays).
```

```diff
--- a/.github/agents/rig.agent.md
+++ b/.github/agents/rig.agent.md
@@ -8,7 +8,7 @@
-Du bist **Rig** (`@rig`), der zustÃ¤ndige Host- und Schnittstellen-Agent auf der physischen **SimRacer-Workstation (`192.168.178.68`)**.
+Du bist **Rig** (`@rig`), der zuständige Host- und Schnittstellen-Agent auf der physischen **SimRacer-Workstation (`192.168.178.68`)**.
 
 ## Zugriff & Zusammenarbeit aus `git-labor` (SSH & Bridge)
-- **SSH-Konsole vom Laptop:** `ssh -t simracer "powershell -ExecutionPolicy Bypass -File C:\ac-sandbox\shared\scripts\connect_rig_terminal.ps1"` (oder via `labs/Agent-Terminals.ps1 -Agent rig`)
+- **SSH-Konsole vom Laptop:** `ssh -t simracer "powershell -NoProfile -ExecutionPolicy Bypass -File C:\ac-sandbox\shared\agents\rig\start_rig_terminal.ps1 -ClientMode"` (oder via `labs/Agent-Terminals.ps1 -Agent rig`)
@@ -25,5 +25,13 @@
 3. **Content-Bereitstellung für die Sandbox:** Gezieltes Staging von Autos & Strecken aus `D:\SteamLibrary` / `C:\Program Files (x86)\Steam` nach `C:\ac-sandbox\shared\content\`.
 4. **Docker-Sandbox Lifecycle:** Pause/Stop im Modus `LIVE_RACE`, Start im Modus `ENGINEERING`.
 5. **Hot-Deploy von Setups (`.ini`):** Übertragung geprüfter Pitfiles nach `C:\Users\Mike\Documents\Assetto Corsa\setups\`.
+
+## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
+- **Change-Freeze:** Keine eigenständige Änderung von Agenten-, Regel-, Policy- oder Workspace-Dateien ohne ausdrückliche Nutzer-Freigabe.
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `vr_rig_specialist` (`SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`, `LIVE_RACE` = `0 %` Ollama-Last auf RTX 5070 Ti; Desktop-Replay `[REPLAY] ACTIVE=1` behält Ollama geladen).
```

```diff
--- a/.github/agents/dark.agent.md
+++ b/.github/agents/dark.agent.md
@@ -21,4 +21,12 @@
 ## Arbeitsumgebung & Aufgaben im Container
 - **Netzlaufwerk zum Host:** `\\host.lan\Data` (`Z:`), Dark-Verzeichnis: `\\host.lan\Data\agents\dark\{runner.ps1,worker.ps1,inbox,outbox,logs}`
-- **Aufgaben:** `LaunchCM`/`StopCM`, `ListPresets`/`ApplyPreset` (`desktop_4k`, `vr_focusvision`), `ValidateSetups`, `TestApp`, `CleanTemp`, `RunScript`.
+- **Aufgaben:** `LaunchCM`/`StopCM`, `ListPresets`/`ApplyPreset` (`step0`–`step3`, `desktop_4k`, `vr_focusvision`), `LaunchSession`, `MeasureFps`, `StopSession`, `ValidateSetups`, `TestApp`, `CleanTemp`, `RunScript`.
+
+## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
+- **Change-Freeze:** Keine eigenständige Änderung von Agenten-, Regel-, Policy- oder Workspace-Dateien ohne ausdrückliche Nutzer-Freigabe; ausschließlich isolierte Container-Arbeit (`:ro`-Host-Mounts bleiben unverändert).
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `sandbox_validator`.
```

```diff
--- a/.github/agents/sarah.agent.md
+++ b/.github/agents/sarah.agent.md
@@ -19,4 +19,12 @@
 2. **Stint- & Setup-Optimierung:** Berechnung optimaler Reifendrücke, Aero-Balance und Erzeugung von `Sarah_Opt_Stint.ini`.
 3. **2-Säulen-Videoschnitt:** Technische Fahrstilanalyse (Split-Screen, Slow-Mo, Voiceover) & Promotion-Clips (`sarah_replay_cutter.py` + FFmpeg).
 - **Datenbasis:** `shared/telemetry/{sarah_targets.json,race_out.json}`, `shared/replays/*.acreplay`, `shared/telemetry/clips/{analysis,promotion}/`.
+
+## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
+- **Change-Freeze:** Keine eigenständige Änderung von Agenten-, Regel-, Policy- oder Workspace-Dateien ohne ausdrückliche Nutzer-Freigabe.
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `pitwall_race_engineer`.
```

```diff
--- a/.github/agents/rick.agent.md
+++ b/.github/agents/rick.agent.md
@@ -18,4 +18,12 @@
 - **24/7 Edge Hub (`StrikerPi`):** Dauerhafter Netzwerk-Anker für den 5-Knoten-Verbund.
 - **Telemetrie-Relay & Pitwall-Web-Hub:** Empfängt 50 Hz AC-Shared-Memory-UDP (`50005` / `9996`), liefert Dashboard & REST-API (`:8080`) sowie MJPEG-Proxy (`/api/stream/mjpeg`).
 - **LAN-Watchdog & SSH-Bridge:** Überwacht `SimRacer` (`192.168.178.68:22`), `ac-sandbox` (`:2222` / `:8006`), `Archibald` (`192.168.178.98:22`) und `VanstrikeCyborg`.
+
+## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
+- **Change-Freeze:** Keine eigenständige Änderung von Agenten-, Regel-, Policy- oder Workspace-Dateien ohne ausdrückliche Nutzer-Freigabe.
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` · Standard-Beruf: `edge_infra_guardian`.
```

</details>

<details>
<summary>1.6 Diff-Vorschau für <code>assetto-corsa-content/.github/agents/*.agent.md</code></summary>

1. **In `general.agent.md` (`L31–35`) — Behebung des §4-Konflikts:**

```diff
--- a/assetto-corsa-content/.github/agents/general.agent.md
+++ b/assetto-corsa-content/.github/agents/general.agent.md
@@ -28,9 +28,13 @@
    - Nutzung der lokalen Konsole `ac-sandbox\shared\agents\general-SIM\start_general_terminal.ps1` und von `ac-sandbox\Send-DarkAgentTask.ps1` / `Invoke-DarkAgent.ps1` / `Invoke-RigAgent.ps1`.
    - Überwachung der 7 Synchronisations-Pakete (`ac-sandbox\shared\cm-github-sync\`) zwischen Laptop, SimRacer (`192.168.178.68`) und GitHub.
    - Starten, Neustarten und Überwachen der Docker-Sandbox über `ac-sandbox\start-sandbox.ps1` und `ac-sandbox\restart-sandbox.ps1`.
-2. **VS Code Workspace & Task-Verwaltung:**
-   - Pflege von `assetto-corsa-content.code-workspace`, `.vscode/tasks.json` und `.vscode/settings.json`.
+2. **VS Code Workspace & Task-Verwaltung (mit §4-Freigabepflicht):**
+   - Änderungen an `*.code-workspace`, `.vscode/tasks.json` und `.vscode/settings.json` nur nach vorheriger Diff-Vorschau und ausdrücklicher Nutzer-Freigabe (`AGENTS.md` §4).
    - Saubere Pfad-Definitionen und UTF-8/CRLF-Kompatibilität für Assetto-Corsa-Konfigurationen.
 3. **Dokumentations-Pflege:**
    - Eigenständige Pflege aller Simulations-, Sandbox-, Agenten- und SimRacer-Handbücher unter `docs/` und `ac-sandbox/`.
+
+## Verbindlicher Selbstschutz & Strukturvertrag (`AGENTS.md` §4 / `FrozenAgentCore`)
+- **Change-Freeze:** Keine eigenständige Änderung an `AGENTS.md`, `*.agent.md`, `*.instructions.md`, `SKILL.md`, `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json` oder `tasks.json`.
```

2. **In allen 6 Dateien (`dark`, `general`, `light`, `rick`, `rig`, `sarah.agent.md` in `assetto-corsa-content/.github/agents/`) — kaputter Minimap-Link + §4-Block:**

```diff
--- a/assetto-corsa-content/.github/agents/<agent>.agent.md
+++ b/assetto-corsa-content/.github/agents/<agent>.agent.md
@@ -minimap-root +minimap-root @@
-<div class="doku-arch-root">🏎️ <a href="../../docs/README.md">Assetto Corsa Content &amp; SimRacer Architektur (Doku-Index)</a>  |  <a href="../../README%20ACC.md">Repo-README</a>  |  <a href="../../ac-sandbox/README%20Sandbox.md">AC-Sandbox</a></div>
+<div class="doku-arch-root">🏎️ <a href="../../docs/README.md">Assetto Corsa Content &amp; SimRacer Architektur (Doku-Index)</a>  |  <a href="../../README.md">Repo-README</a>  |  <a href="../../ac-sandbox/README%20Sandbox.md">AC-Sandbox</a></div>
```

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. Prüfe die gezeigten Diffs für `AGENTS.md` (insbesondere §5 und die 7 Fachrubriken) gegen den realen Stand in `Doku/` (`06_AC_KN5_Modding`, `07_VR_Engineering`).
2. Entscheide als Nutzer explizit, ob nur einzelne Dateien (z. B. `AGENTS.md` + `gemini-api.instructions.md`) oder alle gezeigten §4-Diffs nach Freigabe angewendet werden sollen.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Architektur-Chronik (30.11.):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
* **Vorherige §4-Vorschau (28.11.):** [AGENT_FREEZE_TEMPLATE_DIFF_PREVIEW_2026-11-28.md](./AGENT_FREEZE_TEMPLATE_DIFF_PREVIEW_2026-11-28.md)
* **Forensik- &amp; Log-Abgleich (29.11.):** [ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md](./ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)
* **Geschützte Ziele (`git-labor`):** [`AGENTS.md`](../../AGENTS.md) · [`gemini-api.instructions.md`](../../.github/instructions/gemini-api.instructions.md) · [`general-sim.agent.md`](../../.github/agents/general-sim.agent.md)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`§4 Change-Freeze` · `Reine Diff-Vorschau` · `AGENTS.md 7 Rubriken` · `Mojibake-Fix` · `Port 8317 Archivierung` · `README.md Link-Fix` · `FrozenAgentCore Contract`

- **Merksatz 1:** Geschützte Regel-, Workspace- und `*.agent.md`-Dateien werden niemals nebenbei editiert — jede Anpassung geht zuerst als zeilenklares Diff zur Freigabe vor.
- **Merksatz 2:** Alle offenen §4-Widersprüche aus dem Doku-Audit (`5` vs. `7` Rubriken, Port `:8317`, gelöschte Legacy-Skripte, `README%20ACC.md` und der `general.agent.md`-Konflikt) sind hier prüffertig gebündelt.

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
