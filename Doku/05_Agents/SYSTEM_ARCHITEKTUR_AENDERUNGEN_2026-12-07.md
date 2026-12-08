> **Thema:** System- &amp; Architektur-Änderungen vom 07.12.2026 — VS-Code-Chat-Forensik (`SimRacer Light` / `qwen3.5:9b` Thinking-Bug &amp; Context-Overflow), Deaktivierung von `qwen3.5:9b`-Thinking (`settings.json`) sowie Härtung von `~/.copilot/agents/light.agent.md` auf Sofort-Dispatch (`Send-SimAgentTask.ps1`)
> **Autor:** Michael Stürmer
> **Datum:** 07.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ Stand 06.12. (Agent-Fenster &amp; 7 Dispatcher)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md) · **Stand 04.12.:** [📋 System-Änderungen 04.12.](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)

**Aktuelle System-Chronik (`05_Agents/`):**
- 👉 **[Letztstand 07.12. (VS Code `qwen3.5:9b` Thinking-Fix &amp; `@light`-Sofort-Dispatch)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md)** *(aktuell)*
- [Stand 06.12. (VS Code Agent-Fenster, globale `~/.copilot/agents/`-Dispatcher &amp; Remote-Environments)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md)
- [Fachbericht 06.12. (`@sarah` Live-Fixes, `@light`-SW-Handoff &amp; `qwen3.5:9b`-Forensik)](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md)
- [Stand 04.12. (`10`-Tool-Whitelist, GPU-Profile `5060`/`5070 Ti`, Pitwall `/api/ps` &amp; Sarah VR-Lease)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)
- [Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md) · [🌐 08 Heimnetzwerk &amp; VPN](../08_Heimnetzwerk_VPN/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die vollständige Fehlerkette der fehlgeschlagenen VS-Code-Chat-Session `a5d5a289-9bc0-447f-82a3-202dedefb286` nachvollziehen (`31.929` Baseline-Tokens, fehlender `Send-SimAgentTask.ps1`-Dispatch, `72.671 > 65.536` Context-Overflow, `num_ctx=76800`-Reload, Thinking-Verschlucken in `ollama.ollama-0.0.14` und `3×` Autopilot-Retry auf `Sorry, no response was returned.`).
* Verstehen, weshalb `"ollama.thinkingLevels": {"qwen3.5:9b": false}` in [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json) zwingend nötig ist und welche Trade-offs sich bei deaktiviertem `thinking` für `qwen3.5:9b` ergeben.
* Die Härtung des globalen Dispatchers [`~/.copilot/agents/light.agent.md`](../../../.copilot/agents/light.agent.md) auf das minimale Tool-Set `['execute/runInTerminal', 'execute/getTerminalOutput']` und den Sofort-Dispatch via [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) inklusive Change-Freeze-Hinweis anwenden und prüfen können.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Forensik: Warum der VS-Code-Chat-Lauf <code>SimRacer Light</code> auf <code>qwen3.5:9b</code> scheiterte</summary>

Die Analyse der Session `a5d5a289-9bc0-447f-82a3-202dedefb286` (`07.12.2026`, `20:28:17`–`20:33:31` MEZ, Workspace [`git-labor.code-workspace`](../../git-labor.code-workspace), Agent `SimRacer Light` im `autopilot`-Modus auf `ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b` via `http://192.168.178.68:11434`) zeigte fünf ineinandergreifende Ursachen:

| Phase / Komponente | Beobachteter Befund (Logs &amp; Extension-Code) | Auswirkung |
| :--- | :--- | :--- |
| **1. System-Prompt-Bloat (`31.929` Baseline-Tokens)** | Request 1 startete bereits mit **77 % System Instructions** (~`24,6K` Tokens durch [`vscode-experte.instructions.md`](../../../.copilot/instructions/vscode-experte.instructions.md) mit `applyTo: "**"`, [`AGENTS.md`](../../AGENTS.md) inkl. Minimap-HTML und `65` gelistete Skills), **19 % Tool Definitions** (`12` Tools) und **4 % User Context**. | Die knappen `21` Zeilen von `light.agent.md` gingen im System-Rauschen unter; `qwen3.5:9b` rief **kein einziges Mal** `run_in_terminal` / `Send-SimAgentTask.ps1` auf (`111,78 s` `firstProgress`, `162,15 s` Gesamtdauer in Request 1). |
| **2. Fehlende Tool-Disziplin &amp; Binärzugriff** | In Request 2 (`131,10 s`) suchte `qwen3.5:9b` ohne Pfadfilter über alle `5` Workspaces (`191` Treffer in `51` Dateien, u. a. `KunosSkins.json`), las `6×` Doku in `git-labor/Doku` inkl. HTML-Minimap-Fußzeilen (`58.850` &rarr; `72.671` Tokens) und versuchte schließlich `read_file` auf [`Content Manager.exe`](../../../ac-cm-csp-sandbox/07_Content_Manager_Binary/Content%20Manager.exe) (`1–100`). | Tool-Fehler `File seems to be binary and cannot be opened as text`; reale VR-/CSP-Dateien in `ac-cm-csp-sandbox` (`video.ini`, `graphics_adjustments.ini`, `VR_Optimized_FocusVision*.ini`) wurden nicht geprüft. |
| **3. Context-Overflow (`72.671 &gt; 65.536`)** | Die Extension meldet `maxInputTokens: 258048` an Copilot, sodass Copilot nicht kompaktierte. Serverseitig lief `qwen3.5:9b` jedoch mit `65.536` (`64K`). In `5-Ollama.log`: `Prompt (72671 tokens) exceeded Ollama context (65536). Retrying qwen3.5:9b with num_ctx=76800...`. | Da `provider.js` (`ollama.ollama-0.0.14`) `truncate: false` setzt, erzwang der Überlauf einen KV-Reload auf `num_ctx=76800` (`7,16 GB` VRAM per `/api/ps`). |
| **4. Thinking-Verschlucken in `ollama.ollama-0.0.14`** | Laut `/api/show` hat `qwen3.5:9b` `"thinking": {"values": [false, true], "default": true}`; in [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json) war zuvor nur `"qwen3.5:4b": false` gesetzt. Im Stream von `provider.js` (`Z. 287–296`) werden ausschließlich `response.message?.content` und `response.message?.tool_calls` gemeldet — `response.message?.thinking` wird verworfen. | Nach dem Binärfehler lieferten `4` Streams (`11–14 s`, HTTP 200 ohne `Ollama request failed`) jeweils `0` Zeichen `content` und `0` `tool_calls`. Copilot (`extension.js`) wertet `E \|\| x &gt; 0` als `false` &rarr; `{type: "unknown", reason: "No response from language model"}` (`Sorry, no response was returned.`). |
| **5. Deterministischer Autopilot-Retry (`3×`)** | Im `autopilot`-Modus wiederholt Copilots `shouldAutoRetry` jeden `type: "unknown"`-Fehler bis zu `MAX_AUTOPILOT_RETRIES = 3`. | Nach `20:32:39` wurden `3` weitere identische `72.671`-Token-Anfragen im Sekundentakt (`Autopilot recovered from a request error`) abgesetzt und scheiterten identisch. |

</details>

<details>
<summary>1.2 Umgesetzte Änderungen (<code>User\settings.json</code> &amp; <code>~/.copilot/agents/light.agent.md</code>)</summary>

Nach expliziter Nutzer-Freigabe (`07.12.2026`, `20:47`–`21:05` MEZ) wurden folgende zwei Konfigurationsdateien angepasst:

1. **Thinking für `qwen3.5:9b` deaktiviert ([`C:\Users\strik\AppData\Roaming\Code\User\settings.json`](../../../AppData/Roaming/Code/User/settings.json#L368-L371)):**
   ```json
   "ollama.thinkingLevels": {
       "qwen3.5:4b": false,
       "qwen3.5:9b": false
   }
   ```
   - `ollama.ollama-0.0.14` (`provider.js` + `diagnostics.js`) liest `ollama.thinkingLevels` dynamisch pro Anfrage anhand des exakten Modell-Tags (`qwen3.5:9b`) aus; da `"ollama.thinkingLevels"` in `"workbench.settings.applyToAllProfiles"` liegt, gilt der Eintrag profilübergreifend ab der nächsten Anfrage.

2. **Dispatcher-Härtung für `@light` ([`C:\Users\strik\.copilot\agents\light.agent.md`](../../../.copilot/agents/light.agent.md#L1-L22)):**
   - **`tools:`-Reduktion:** Von `7` Tools (`read/readFile`, `search/*`, `execute/*`, `todo`) auf **`['execute/runInTerminal', 'execute/getTerminalOutput']`** gekürzt. Lokale Datei-, Such- und Todo-Werkzeuge stehen dem Dispatcher nicht mehr zur Verfügung, wodurch Suchschleifen und Binär-Leseversuche mechanisch verhindert werden.
   - **Pflicht-Ablauf (Sofort-Dispatch):** Zwingt im allerersten Tool-Aufruf synchron `run_in_terminal` (`mode: "sync"`) mit [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) (`-TargetAgent light -Action ProcessPrompt -Prompt "<Auftrag>" -Wait -TimeoutSeconds 90`) ohne Vorab-Erklärungen, lokale Suche oder Halluzinationen.
   - **Change-Freeze-Hinweis im `-Prompt`:** Weist den Dispatcher an, geschützte Dateinamen (`settings.json`, `*.agent.md`, `AGENTS.md`) bei reinen Prüfaufträgen neutral zu umschreiben, da `$ChangeFreezeRegex` in `Send-SimAgentTask.ps1` sonst blockt.

</details>

<details>
<summary>1.3 Einordnung: Leistungsfähigkeit von Qwen 3.5 (<code>4B</code> / <code>9B</code>) ohne <code>thinking</code> &amp; Dispatcher-Vergleich</summary>

* **Für Tool-Dispatch &amp; strukturierte Werkzeuge (Vorteil):**
  * Ohne `thinking` schreibt `qwen3.5:9b` direkt in `content` und `tool_calls`. Dadurch greift das stille Verwerfen von `response.message?.thinking` in `ollama.ollama-0.0.14` nicht mehr, die Antwortzeit sinkt massiv und Tool-Calls kommen konsistent an (analog zu [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) mit `think=False` und dem `6/6`-Kompatibilitätstest in [`test_vivehub_qwen_compat.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/training_drafts/test_vivehub_qwen_compat.py)).
* **Für komplexe Analysen / Debugging (Trade-off):**
  * Ohne verdeckten Denkblock sinkt bei mehrstufigem Code-Debugging oder offenem Abwägen ohne Zwischennotizen die Trefferquote leicht. Für den VS-Code-Dispatcher `@light` ist das unkritisch, da die Fachlogik am SimRacer bzw. in dedizierten Cloud-/Expertentools liegt.

### Status der `7` globalen Profile unter `C:\Users\strik\.copilot\agents\` (`07.12.2026`)

| Datei (`~/.copilot/agents/`) | Anzeigename | Aktives `tools:`-Set | Sofort-Dispatch-Härtung |
| :--- | :--- | :--- | :--- |
| [`light.agent.md`](../../../.copilot/agents/light.agent.md) | `SimRacer Light` | `['execute/runInTerminal', 'execute/getTerminalOutput']` (`2` Tools) | **Aktiv (`07.12.`)** |
| [`general.agent.md`](../../../.copilot/agents/general.agent.md) | `General Cyborg` | `10` lokale Tools (`read`/`edit`/`search`/`execute`/`todo`) | Lokal-Master (unverändert) |
| [`general-sim.agent.md`](../../../.copilot/agents/general-sim.agent.md) | `General Sim` | `7` Tools (`read`/`search`/`execute`/`todo`) | Noch Stand `06.12.` (bei Bedarf angleichen) |
| [`rig.agent.md`](../../../.copilot/agents/rig.agent.md) | `Rig Agent` | `7` Tools (`read`/`search`/`execute`/`todo`) | Noch Stand `06.12.` (bei Bedarf angleichen) |
| [`dark.agent.md`](../../../.copilot/agents/dark.agent.md) | `Dark Agent` | `7` Tools (`read`/`search`/`execute`/`todo`) | Noch Stand `06.12.` (bei Bedarf angleichen) |
| [`sarah.agent.md`](../../../.copilot/agents/sarah.agent.md) | `Sarah Coach` | `7` Tools (`read`/`search`/`execute`/`todo`) | Noch Stand `06.12.` (bei Bedarf angleichen) |
| [`rick.agent.md`](../../../.copilot/agents/rick.agent.md) | `Rick Agent` | `7` Tools (`read`/`search`/`execute`/`todo`) | Noch Stand `06.12.` (bei Bedarf angleichen) |

</details>

<details>
<summary>1.4 Detailprüfung &amp; Verifikation aller beteiligten Konfigurationen (<code>07.12.2026</code>)</summary>

| Geprüfte Datei | Prüfergebnis (`07.12.2026`) | Relevante Schlüsseleinstellungen |
| :--- | :--- | :--- |
| [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json) | **OK** (`BOM=False`, valides JSON) | `"ollama.thinkingLevels": {"qwen3.5:4b": false, "qwen3.5:9b": false}`, in `"workbench.settings.applyToAllProfiles"` enthalten; `"chat.defaultModel"` nicht über Profiles erzwungen. |
| [`light.agent.md`](../../../.copilot/agents/light.agent.md) | **OK** (`BOM=False`, valides Frontmatter) | `tools: ['execute/runInTerminal', 'execute/getTerminalOutput']`, Sofort-Aufruf `Send-SimAgentTask.ps1 -TargetAgent light -Action ProcessPrompt ... -Wait -TimeoutSeconds 90`. |
| [`git-labor\.vscode\settings.json`](../../.vscode/settings.json) | **OK** (`BOM=False`, valides JSON) | `"chat.agentFilesLocations": {".github/agents": false, "~/.copilot/agents": true}` (verhindert Duplikate). |
| [`assetto-corsa-content\.vscode\settings.json`](../../../assetto-corsa-content/.vscode/settings.json) | **OK** (`BOM=False`, valides JSON) | `"chat.agentFilesLocations": {".github/agents": false, "~/.copilot/agents": true}`. |
| [`git-labor.code-workspace`](../../git-labor.code-workspace) | **OK** (`BOM=False`, valides JSON) | `"chat.agentFilesLocations"` schaltet `.github/agents` &amp; `../git-labor/.github/agents` auf `false` und `~/.copilot/agents` auf `true`. |

* **Aktivierungshinweis für VS Code:** `"ollama.thinkingLevels"` wirkt ab der nächsten Anfrage; für das geänderte Agent-Frontmatter von `light.agent.md` eine neue Chat-Session öffnen bzw. einmalig **`Developer: Reload Window`** ausführen.

</details>

</details>

---

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Thinking-Status prüfen:** Führe im VS Code Command Palette **`Ollama: Diagnose Models`** aus und kontrolliere bei `qwen3.5:9b`, dass `configured override: false; effective setting for next request: false` gemeldet wird.
2. **Sofort-Dispatch testen:** Starte im VS Code Chat eine neue Session mit **SimRacer Light**, stelle eine konkrete AC/VR-Statusfrage (ohne geschützte Dateinamen) und prüfe, dass der allererste Tool-Call `run_in_terminal` mit `Send-SimAgentTask.ps1` ist.
3. **Optionalen Rollout abwägen:** Entscheide bei Bedarf, ob die übrigen `5` Dispatcher (`general-sim`, `rig`, `dark`, `sarah`, `rick`) unter `~/.copilot/agents/` ebenfalls auf `['execute/runInTerminal', 'execute/getTerminalOutput']` gestrafft werden sollen.

</details>

---

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Rubrik-Übersicht &amp; Vorgänger:** [📂 Rubrik 05 Agents](./README.md) · [📋 Stand 06.12. (VS Code Agent-Fenster &amp; 7 Dispatcher)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md) · [📊 Bericht 06.12. (`@sarah` Fixes &amp; Qwen-9B)](./BERICHT_SARAH_SW_HANDOFF_UND_LIVE_FIXES_2026-12-06.md) · [📋 Stand 04.12. (GPU-Profile &amp; Tool-Whitelist)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md)
* **Angepasste Konfigurationen:** [`User\settings.json`](../../../AppData/Roaming/Code/User/settings.json) · [`light.agent.md`](../../../.copilot/agents/light.agent.md) · [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1)
* **Weitere geprüfte Dateien:** [`git-labor\.vscode\settings.json`](../../.vscode/settings.json) · [`assetto-corsa-content\.vscode\settings.json`](../../../assetto-corsa-content/.vscode/settings.json) · [`git-labor.code-workspace`](../../git-labor.code-workspace) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py)

</details>

---

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`qwen3.5:9b thinking=false` · `ollama.ollama-0.0.14 Thinking-Drop` · `72.671 &gt; 65.536 num_ctx=76800` · `31.929 Baseline-Tokens` · `light.agent.md 2-Tool-Dispatcher` · `Send-SimAgentTask.ps1 Sofort-Dispatch` · `Sorry, no response was returned (3x Autopilot)`

* **Merksatz 1:** `ollama.ollama-0.0.14` verwirft `response.message.thinking` im Stream — ohne `"qwen3.5:9b": false` unter `ollama.thinkingLevels` führt ein reiner Thinking-Turn bei Copilot Chat zu `type: "unknown"` (`Sorry, no response was returned.`) und `3×` Autopilot-Retry.
* **Merksatz 2:** Erst das Streichen von `read`/`search`/`todo` aus `~/.copilot/agents/light.agent.md` (`tools: ['execute/runInTerminal', 'execute/getTerminalOutput']`) verhindert Suchschleifen und Binärzugriffe kleiner lokaler Modelle und erzwingt den sofortigen Gateway-Dispatch über `Send-SimAgentTask.ps1`.
* **Merksatz 3:** Deaktiviertes `thinking` macht Qwen 3.5 (`4B`/`9B`) für Tool-Dispatch und kurze Bridge-Befehle schneller und zuverlässiger, während komplexe Analysen an die spezialisierten Ziel-Agenten (`@light`, `@rig`, `@dark`) delegiert bleiben.

</details>

---
*Hinweis zur Organisation:* `Doku-Navigation` und `Kernkonzepte` starten aufgeklappt (`<details open>`); alle Subklappbereiche und die übrigen Abschnitte bleiben standardmäßig eingeklappt und sind um `2` Tabulatorsprünge eingerückt. Aktualisierungsstand: **07.12.2026**.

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
<li>├─ <a href="../05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md">08 • @dark Sandbox-Examples, §4 &amp; DB v5</a></li>
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-06.md">Stand 06.12. (Agent-Fenster &amp; 7 Dispatcher)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-07.md">Letztstand 07.12. (9B Thinking-Fix &amp; @light Dispatch)</a></li>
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
