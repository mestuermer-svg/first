# Modul 2.3: MCP-Server, Ollama (:11434) & Ports (Archiv: Localhost-Proxy)

- **Thema:** Model Context Protocol (MCP) in VS Code & Copilot CLI, 128-Tool-Budget-Throttling (`"tools": []`), Pro-GPU Tool-/Kontext-Profile (`RTX 5060` vs. `RTX 5070 Ti`), Ollama-Routing (`:11434`), dynamischer Antigravity-Port (`serverPort: 0`), StrikerPi Pitwall `/api/ps`-Fallback & Proxy-Archiv
- **Autor:** Michael Stürmer
- **Datum:** 04.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (02 VS Code &amp; MCP)</b></summary>

**Zentrale:** [🏠 Startseite](../../README.md) › [📚 Doku-Index](../README.md) › [🧩 02_VSCode_Env](./README.md) · **Vorheriges:** [02 • Git, GitHub Workflow & Multi-Root Workspaces](./02_git-github-und-multi-root-workspaces.md) · **Nächstes:** [04 • Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md)

**Alle Module in `02_VSCode_Env/`:**
- [01 • VS Code Architektur, Sprachserver (LSP) & Remote](./01_vscode-architektur-lsp-und-remote.md)
- [02 • Git, GitHub Workflow & Multi-Root Workspaces](./02_git-github-und-multi-root-workspaces.md) · `Workspace`
- 👉 **[03 • MCP-Server, Ollama (:11434) & Ports (Archiv: Proxy)](./03_mcp-server-localhost-proxy-und-ports.md)** · [`mcp.json`](../../.vscode/mcp.json) *(aktuell)*
- [04 • Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md)
- [05 • 5-Knoten-Verbund, 7-Rollen-Registry & Parity](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

---

<details>
<summary><b>Lernziele</b></summary>

Nach der Durcharbeitung dieses Moduls kannst du:
1. Die vier Konfigurationsebenen des **Model Context Protocol (MCP)** auf `VanstrikeCyborg` (`User/mcp.json`, `.vscode/mcp.json`, `.mcp.json`, `~/.copilot/mcp-config.json`) sauber voneinander abgrenzen.
2. Das **128-Tool-Budget** des VS Code `ByokLmProxyService` sowie Token-Overflows über gezieltes Tool-Whitelisting (`"tools": ["*"]` vs. `"tools": []`) und **NTFS-`0600`-ACLs** beherrschen.
3. Das **Ollama-Direct-Routing (`:11434`)** über `ollama.ollama` (`vendor: "ollama-models"`), die getrennte Modellablage (`C:\OllamaModels` auf `SimRacer` vs. `C:\Users\strik\.ollama\models` auf `VanstrikeCyborg`) und `OLLAMA_KEEP_ALIVE="-1"` inklusive VR-Entladungsregel korrekt konfigurieren.
4. Die produktive Verbund-Port-Matrix (`:11434`, `:13508`, `:8080`, `:80`/`:8085`, `:8092`, `:2222`, `:3390`, `:8006`, `antigravity.serverPort: 0`) mit PowerShell diagnostizieren und vom stillgelegten **Localhost-Proxy-Archiv (`8317`/`8318`)** abgrenzen.

</details>

---

<details open>
<summary><b>Kernkonzepte</b></summary>

In der industriellen Automatisierungstechnik dient ein Feldbus (wie OPC UA oder PROFINET) als einheitliche Schnittstelle zwischen SPS und Sensorik/Aktorik. Genau diese Rolle übernimmt das **Model Context Protocol (MCP)** zwischen einem KI-Client (VS Code, Antigravity, Copilot CLI) und spezialisierten Werkzeug-Servern — ergänzt durch lokale und LAN-verteilte Inferenz-, Telemetrie- und Hardware-Schnittstellen auf definierten TCP-Ports.

<details>
<summary><b>1.1 MCP-Grundprinzip, reales 4-Ebenen-Inventar & 128-Tool-Budget</b></summary>

Das **Model Context Protocol (MCP)** standardisiert über JSON-RPC 2.0 zwei Transportwege:
- **`stdio`:** VS Code oder die CLI startet einen lokalen Subprozess (z. B. `node` oder Python) und tauscht JSON-RPC-Nachrichten direkt über STDIN/STDOUT aus.
- **`http` (Streamable HTTP):** Der Client verbindet sich mit einem bereits laufenden lokalen Dienst (z. B. `127.0.0.1:13508/mcp`) oder einem Remote-Endpunkt (z. B. `https://gemini-api-docs-mcp.dev`).

Bis Ende November 2026 wuchs die Anzahl konfigurierter MCP-Server stark an. Dabei traten in VS Code `1.146` (inkl. **Agents Window** `profiles/builtin/agents`) zwei kritische Betriebsgrenzen zutage:
1. **128-Tool-Hard-Limit & 66.281-Token-Overflow (`ByokLmProxyService`):** Jede aktive Tool-Definition belegt System-Prompt-Tokens. Ungefilterte MCP-Server sprengten das **128-Tool-Limit** pro Request und blähten den Tool-Katalog auf **66.281 Tokens** auf.
2. **Tool-Drosselung mit `"tools": []`:** Statt Einträge hart zu löschen (was Installations-Fingerprints oder Registry-Einträge brechen kann), schaltet `"tools": []` die exponierten Tools eines Servers gezielt auf Null, während nur benötigte Server `"tools": ["*"]` behalten.

| Konfigurationsdatei | Geltungsbereich | Server gesamt | Aktiv (`tools: ["*"]` / `http`) | Gedrosselt (`"tools": []`) & Besonderheiten |
| :--- | :--- | :---: | :--- | :--- |
| `AppData\Roaming\Code\User\mcp.json` | Globaler VS-Code-User | **1** | `geminiDocs` (`http`: `https://gemini-api-docs-mcp.dev`) | Bereinigt von früheren Altlasten |
| [`git-labor/.vscode/mcp.json`](../../.vscode/mcp.json) | `git-labor` Workspace | **1** | `geminiDocs` (`http`: `https://gemini-api-docs-mcp.dev`) | Ergänzt durch `chat.mcp.serverSampling` in [`.vscode/settings.json`](../../.vscode/settings.json) für `geminiDocs` & `nvidia-app` |
| `assetto-corsa-content/.vscode/mcp.json` | AC-Content-Workspace | **0** | `{"servers": {}}` | Bewusst leer, um SimRacer/Sandbox-Agenten schlank zu halten |
| `git-labor/.mcp.json` | Repo-MCP-Registry | **17** | `io.github.shariqriazz/google-ai-search-mcp` (`vertex`, `gen-lang-client-0668043276`, `europe-west3`) | **16** gedrosselt: `local-workspace-filesystem`, `markitdown`, `github`, `nvidia-app` (`:13508/mcp`), **12×** `datacloud_*_remote` (`mcp_proxy.js`) |
| `C:\Users\strik\.copilot\mcp-config.json` | Copilot CLI & Agents | **19** | `google-ai-search-mcp` & `com.figma.mcp/mcp` (Fingerprint-Erhalt) | **17** gedrosselt: `nvidia-app`, `github-mcp-server`, `chrome-devtools-mcp`, `microsoftdocs/mcp`, `markitdown`, **12×** `datacloud_*_remote` |

> [!IMPORTANT]
> **NTFS-ACL-Härtung (`0600`) & Profil-Synchronität in VS Code `1.146`:**
> - Das Verzeichnis `C:\Users\strik\.copilot` ist per **NTFS-`0600`-ACL** auf den Benutzerkontext geschützt — Zugriffe aus anderen Konten/Prozessen scheitern kontrolliert mit **`os_error=5`**.
> - In `AppData\Roaming\Code\User\settings.json` verteilt `workbench.settings.applyToAllProfiles` zentrale Flags konsistent auf Desktop- und Agents-Window-Profile: `geminiMcp.taskCwd`, `chat.mcp.discovery.enabled`, `antigravity.serverPort` (`0`), `chat.agentHost.githubMcpServer.enabled`, `chat.agentHost.computerUse.enabled` und `ollama.thinkingLevels` (`{"qwen3.5:4b": false}`).

```mermaid
flowchart LR
    U["User & Workspace mcp.json (geminiDocs)"] --> B["VS Code ByokLmProxyService (Max. 128 Tools)"]
    R[".mcp.json (17 Eintraege, 16 mit tools=[])"] --> B
    C[".copilot/mcp-config.json (19 Eintraege, NTFS 0600)"] --> B
    B --> O["Ollama Direct :11434 (vendor: ollama-models)"]
    B --> G["Google / Copilot Native Endpoints"]
```

</details>

<details>
<summary><b>1.2 Verbund-Ports, Ollama-Direct-Routing (:11434) & dynamischer Antigravity-Port</b></summary>

Statt eines zwischengeschalteten Localhost-Proxys sprechen VS Code, Copilot und die PowerShell-Steuerskripte (Stand `02.12.2026`) direkt die nativen Endpunkte auf den beteiligten Knoten an (`VanstrikeCyborg`, `SimRacer`, `StrikerPi`, `Archibald`).

**Ollama-Integration (`vendor: "ollama-models"` — nativ via Extension, nicht über MCP):**
- In `User\chatLanguageModels.json` ist die Extension `ollama.ollama` (freigeschaltet im Agents Window über `"extensions.supportAgentsWindow": {"ollama.ollama": true}`) mit zwei Knoten registriert:
  1. **Primär (Dual-GPU LAN):** `Ollama (SimRacer RTX 5070 Ti)` auf `http://192.168.178.68:11434` — trägt das Standard-Chat-Modell `ollama-models/Ollama (SimRacer RTX 5070 Ti)/qwen3.5:9b` sowie `qwen2.5-coder:14b` und `gemma4:12b` in **`C:\OllamaModels`** (NVMe-Ablage nach Umzug von `D:\OllamaModels`, `21,943 GB` bei `75,1 MB/s`).
  2. **Lokal/Fallback (`VanstrikeCyborg`):** `Ollama (VanstrikeCyborg RTX 5060)` auf `http://127.0.0.1:11434` (`ollama.endpoint`) bzw. im WLAN auf **`http://192.168.178.145:11434`** (`OLLAMA_HOST=0.0.0.0:11434`, Autostart-/Task-Eintrag `\Ollama-Server-Cyborg`). Auf `VanstrikeCyborg` (Laufwerke `C:\` NVMe + `G:\` Google Drive Desktop) liegen die Modelle im Standardpfad **`C:\Users\strik\.ollama\models`** (`qwen3.5:4b` mit `ollama.thinkingLevels: false` und `gemma4:e4b` als `inlineChat.defaultModel` in [`git-labor.code-workspace`](../../git-labor.code-workspace)).
- **VRAM-Pinning &amp; GPU-spezifische Betriebsprofile (`30.11.–04.12.2026`):** Auf SimRacer (`RTX 5070 Ti`, `16 GB`) gelten eigene Settings (`qwen3.5:9b`/`gemma4:12b`/`qwen2.5-coder:14b`, `10–20` Tools, `recommended_num_ctx=65536`, `OLLAMA_KEEP_ALIVE="-1"` außerhalb von VR, `0 %` Last bei aktivem SteamVR/`acs.exe`). Auf `VanstrikeCyborg` (`RTX 5060`, `8151 MiB`) gelten strikte `4B`-Grenzen (`max_tools: 12`, `general.agent.md` auf `10` Tools per Whitelist begrenzt gegen `151.557`-Token-Eskalation &amp; `exit status 1`, Chat `num_ctx <= 32768`, Runtime-Cap `8192`, KV `q8_0`, Flash Attention `true`, `NUM_PARALLEL=1`, `chat.byokUtilityModelDefault: "mainAgent"` ohne mehrdeutige `chat.utilityModel`-Overrides). Im VR-SimRacing weichen Agenten auf die RTX 5060 aus und nehmen dort `@sarah`-Aufträge zu Setup- &amp; Grafikeinstellungen entgegen ([`ollama_gpu_profiles.json`](../../../strikerpi-hub/telemetry-relay/ollama_gpu_profiles.json)). StrikerPi [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) prüft zudem `/api/ps` auch dann, wenn `/api/tags` unter Last HTTP `500`/Timeout liefert (schützt vor falscher `Leerlauf`-Anzeige).

**Dynamischer Antigravity-Port (`antigravity.serverPort: 0`):**
- Sowohl [`git-labor.code-workspace`](../../git-labor.code-workspace) als auch `User\settings.json` (`applyToAllProfiles`) setzen `"antigravity.serverPort": 0`. Der Host vergibt damit automatisch einen freien Ephemeral-Port statt mit dem früheren Proxy-Port `8317` zu kollidieren.

| Port | Protokoll | Host / Bindung | Dienst & verifizierter Betriebsstand (`02.12.2026`) |
| :---: | :--- | :--- | :--- |
| **`11434`** | HTTP / REST | `127.0.0.1` / `.145` (Cyborg) & `192.168.178.68` (SimRacer) | **Ollama Inferenz-API** (`vendor: "ollama-models"`, `C:\Users\strik\.ollama\models` auf Cyborg, `C:\OllamaModels` + `KEEP_ALIVE="-1"` auf SimRacer) |
| **`13508`** | Streamable HTTP | `127.0.0.1` (`VanstrikeCyborg`) | **NVIDIA App MCP Server** (`/mcp`, in `.mcp.json` / `.copilot` gelistet, via `"tools": []` budgetschonend gedrosselt) |
| **`8080`** | HTTP & WebSocket | `192.168.178.86` (`StrikerPi`) | **`telemetry_relay.py v2.0.0`** — **52 Routen** inkl. `/health`, `/api/docs/*`, `/api/agents/ensure`, `/api/llm/gemini` |
| **`80` / `8085`** | HTTP | `192.168.178.86` (`StrikerPi`) | **Caddy Reverse Proxy (`:80`)** auf den lokalen Web-/Pitwall-Dienst (`:8085`) |
| **`1883` / `9001`** | MQTT / WebSocket | `192.168.178.86` (`StrikerPi`) | **MQTT-Broker** für Agenten-Telemetrie und Rig-Status |
| **`8092`** | HTTP | `192.168.178.68` (`SimRacer`) | **`simracer_vr_radio_bridge.py`** — Host-VR- & Boxenfunk-Schnittstelle (inkl. Queue-Worker & `POST /flush`) |
| **`22` / `2222`** | SSH | `192.168.178.68` (`SimRacer` Host / Sandbox) | Host-OpenSSH (`:22`) sowie direkt gemappter Sandbox-SSH-Port **`:2222`** (`docker-compose.yml`, `-ClientMode`) |
| **`3390` / `8006`** | RDP / HTTP-VNC | `192.168.178.68` (`ac-win11-sandbox`) | RDP-Mapping `3390:3389` und QEMU/Web-Konsole `:8006` |
| *`8317` / `8318`* | *HTTP (Archiv)* | *`127.0.0.1` (deaktiviert)* | *Historische Proxy-Ports (`CLIProxyAPI` / `llm-gateway`), seit `23.11.` außer Betrieb* |

</details>

<details>
<summary><b>1.3 NVIDIA App MCP Server (`:13508`) & lokale GPU-Telemetrie</b></summary>

Die auf `VanstrikeCyborg` (RTX 5060 Laptop) installierte NVIDIA App stellt einen integrierten lokalen HTTP-MCP-Server auf `http://127.0.0.1:13508/mcp` bereit:

```json
"nvidia-app": {
  "type": "http",
  "url": "http://127.0.0.1:13508/mcp",
  "tools": []
}
```

- **Fähigkeiten:** Status des NVIDIA-Overlays (`nvapp_overlay_get_status`), Treiberversion & Release-Notes (`nvapp_client_get_driver_status`), Spiel-Optimierung und Laptop-Power-Modi (`nvapp_client_get_laptop_features`).
- **Bewusste Steuerung:** In [`.vscode/settings.json`](../../.vscode/settings.json) bleibt `nvidia-app` unter `chat.mcp.serverSampling` aufgeführt, während `.mcp.json` und `~/.copilot/mcp-config.json` den Server per `"tools": []` drosseln. So belegt er bei normalen Coding-Aufgaben keinen Platz im **128-Tool-Budget**, kann aber bei konkreten GPU-Diagnosen gezielt freigegeben werden.
- **Praxis-Check in PowerShell:**

```powershell
Test-NetConnection -ComputerName 127.0.0.1 -Port 13508
```

</details>

<details>
<summary><b>1.4 GitHub MCP Server: Native Integration & Read-Only-Governance</b></summary>

Statt eines lokal per Docker betriebenen GitHub-PAT-Containers wird GitHub MCP direkt nativ und schreibgeschützt über Copilot bzw. den Host-Agenten eingebunden:

```json
"github.copilot.chat.githubMcpServer.enabled": true,
"github.copilot.chat.githubMcpServer.lockdown": true,
"github.copilot.chat.githubMcpServer.readonly": true
```

Diese drei Schalter in [`git-labor.code-workspace`](../../git-labor.code-workspace) (ergänzt durch `"chat.agentHost.githubMcpServer.enabled": true` in `applyToAllProfiles`) verhindern, dass ein KI-Agent unbeabsichtigt Issues, Pull Requests oder Branch-Zustände mutiert (`readonly: true`, `lockdown: true`). Zusätzliche Einträge wie `"github"` in `.mcp.json` und `"io.github.github/github-mcp-server"` in `.copilot/mcp-config.json` tragen `"tools": []`, um doppelte GitHub-Tools und Token-Overhead zu vermeiden.

</details>

<details>
<summary><b>1.5 Archiv (23.11.2026): Warum der Localhost-Proxy (`8317` / `8318`) stillgelegt wurde</b></summary>

> [!NOTE]
> **Historisches Archiv:** Dieser Abschnitt dokumentiert ein inzwischen **deaktiviertes Legacy-Setup**. Keine dieser Proxy-Komponenten läuft noch im Workspace; der Abschnitt dient ausschließlich dem architektonischen Verständnis.

Bis zum **23.11.2026** arbeiteten im Setup zwei lokale Proxy-Komponenten:
1. **`CLIProxyAPI` (Port `8317`):** Übersetzte lokale CLI-OAuth-Logins in einen lokalen API-Endpunkt, um Cloud-Prompts ohne dedizierten API-Key durchzuleiten.
2. **`llm-gateway` (Port `8318`):** Lokales Model-Name-Mapping für VS Code.

**Warum der Proxy abgeschaltet wurde:**
1. **Unklare Provider-ToS-Grenze bei OAuth-Wrapping:** Lokales Abgreifen und Weiterleiten von Web-/Consumer-OAuth-Tokens über einen Zwischenproxy widerspricht den API-Nutzungsbedingungen und wurde im **Google ToS Audit (`26.11.2026`)** endgültig durch offizielle Authentifizierung (`GEMINI_API_KEY` / `${input:chat.lm.secret.*}` / `aiplatform.googleapis.com` ADC) abgelöst.
2. **Saubere native Konnektivität:** Für Cloud-Inferenz greifen direkte SDK-Aufrufe (`google-genai`, `@google/genai`) bzw. der offizielle Copilot-/Antigravity-Client; für lokale GPU-Inferenz spricht VS Code nativ über `vendor: "ollama-models"` Port `:11434` an.
3. **Port- & Diagnoseklarheit:** Trat auf Ports `8317` oder `8318` ein Fehler auf, musste eine künstliche Zwischenschicht debuggt werden. Heute genügt der direkte Gesundheitscheck an `:11434` (Ollama) bzw. `:8080/health` (StrikerPi).

</details>

</details>

---

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **128-Tool-Budget prüfen:** Vergleiche [`.vscode/mcp.json`](../../.vscode/mcp.json) (`1` Server) mit `.mcp.json` (`17` Einträge) und `C:\Users\strik\.copilot\mcp-config.json` (`19` Einträge). Liste alle Server auf, bei denen `"tools": ["*"]` gesetzt ist, und begründe, warum alle übrigen `"tools": []` tragen.
2. **Verbund-Ports verifizieren:** Führe auf `VanstrikeCyborg` eine PowerShell-Portprüfung durch und prüfe, welche Produktiv-Ports erreichbar sind und dass auf den Archiv-Ports nichts mehr lauscht:
   ```powershell
   11434, 13508, 8317, 8318 | ForEach-Object {
       [PSCustomObject]@{ Port = $_; Open = (Test-NetConnection 127.0.0.1 -Port $_ -WarningAction SilentlyContinue).TcpTestSucceeded }
   }
   11434, 8092, 2222, 3390 | ForEach-Object {
       [PSCustomObject]@{ Host = '192.168.178.68'; Port = $_; Open = (Test-NetConnection 192.168.178.68 -Port $_ -WarningAction SilentlyContinue).TcpTestSucceeded }
   }
   80, 8080, 8085, 1883 | ForEach-Object {
       [PSCustomObject]@{ Host = '192.168.178.86'; Port = $_; Open = (Test-NetConnection 192.168.178.86 -Port $_ -WarningAction SilentlyContinue).TcpTestSucceeded }
   }
   ```
3. **Ollama-Keep-Alive & NVMe-Pfad kontrollieren:** Frage die laufenden Modelle lokal (`http://127.0.0.1:11434/api/ps`) sowie auf SimRacer (`http://192.168.178.68:11434/api/ps`) per `Invoke-RestMethod` ab und verifiziere, ob `qwen3.5:9b` auf SimRacer gepinnt ist.
4. **Governance & Security:** Erkläre die Wechselwirkung zwischen `github.copilot.chat.githubMcpServer.readonly: true`, `"antigravity.serverPort": 0` und den NTFS-`0600`-ACLs auf `C:\Users\strik\.copilot`.

</details>

---

<details>
<summary><b>Weiterführende Links & Quellen</b></summary>

- **Vorheriges & nächstes Modul:** [Modul 2.2: Git, GitHub Workflow & Multi-Root Workspaces](./02_git-github-und-multi-root-workspaces.md) | [Modul 2.4: Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md)
- **Live-Konfigurationsdateien im Repo:** [`.vscode/mcp.json`](../../.vscode/mcp.json) | [`.vscode/settings.json`](../../.vscode/settings.json) | [`git-labor.code-workspace`](../../git-labor.code-workspace)
- **System-Changelogs & Forensik:** [Architektur-Changelog 26.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md) | [Architektur-Changelog 29.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md) | [Architektur-Changelog 30.11.2026](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) | [Logfile-Forensik 29.11.2026](../05_Agents/ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md)
- **Externe Dokumentation:** [Model Context Protocol (MCP) Spezifikation](https://modelcontextprotocol.io/) | [VS Code MCP Server Guide](https://code.visualstudio.com/docs/copilot/chat/mcp-servers) | [Ollama API Documentation](https://github.com/ollama/ollama/blob/main/docs/api.md)

</details>

---

<details>
<summary><b>Chips & Kernaussagen</b></summary>

- `MCP 1+1 / 17 / 19`: `User/mcp.json` & `.vscode/mcp.json` aktivieren nur `geminiDocs`; `.mcp.json` (`17`) und `.copilot/mcp-config.json` (`19`) drosseln ungenutzte Server per `"tools": []`.
- `128-Tool-Limit`: `ByokLmProxyService` erzwingt maximal 128 Tools pro Request (Schutz vor dem früheren 66.281-Token-Overflow).
- `Ollama :11434`: Nativ via `ollama.ollama` (`vendor: "ollama-models"`), auf SimRacer unter NVMe `C:\OllamaModels` (`qwen3.5:9b`, `OLLAMA_KEEP_ALIVE="-1"`), auf VanstrikeCyborg unter `C:\Users\strik\.ollama\models` (`127.0.0.1` / WLAN `.145`).
- `serverPort: 0`: Dynamischer Port für Antigravity; die alten Proxy-Ports `8317`/`8318` sind seit `23.11.2026` archiviert.
- `Verbund-Ports`: StrikerPi (`192.168.178.86`) `telemetry_relay v2.0.0` (`:8080`, 52 Routen), Caddy (`:80`/`:8085`), MQTT (`:1883`/`:9001`), SimRacer VR Radio Bridge (`:8092`), Sandbox SSH (`:2222`), NVIDIA MCP (`:13508`).

</details>

---

> 📝 **Hinweis zur Nutzung:** `Doku-Navigation` und `Kernkonzepte` starten aufgeklappt (`<details open>`); alle Subklappbereiche und die übrigen Abschnitte bleiben standardmäßig eingeklappt und sind um `2` Tabulatorsprünge eingerückt. Aktualisierungsstand: **04.12.2026**.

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
<li>└─ <a href="../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund, 7-Rollen-Registry &amp; Parity</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="../03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a> <a class="doku-arch-badge" href="../../notebook-agent-environments/agent_demo.ipynb">.ipynb</a></li>
<li>├─ <a href="../03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>├─ <a href="../03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="../../labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
<li>└─ <a href="../03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md">04 • Python-Labor &amp; Skript-Architektur</a> <a class="doku-arch-badge" href="../../labs/03_python/README.md">Lab 03</a></li>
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
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
