# Modul 2.4: Gemini Ökosystem, Google AI Studio & API-Keys

- **Thema:** Google AI Pro vs. Gemini API (`google-genai 3.2.0`, Interactions & Decisions API), Vertex AI (`gen-lang-client-0668043276`), Google ToS Audit (`✅ KONFORM`), Secret-Schutz & `VanstrikeCyborg`-Hardware inkl. Ollama `0.40.18` Fallback
- **Autor:** Michael Stürmer
- **Datum:** 30.11.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (02 VS Code &amp; MCP)</b></summary>

**Zentrale:** [🏠 Startseite](../../README.md) › [📚 Doku-Index](../README.md) › [🧩 02_VSCode_Env](./README.md) · **Vorheriges:** [03 • MCP-Server, Ollama (:11434) & Ports (Archiv: Proxy)](./03_mcp-server-localhost-proxy-und-ports.md) · **Nächstes:** [05 • 5-Knoten-Verbund, 7-Rollen-Registry & Parity](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)

**Alle Module in `02_VSCode_Env/`:**
- [01 • VS Code Architektur, Sprachserver (LSP) & Remote](./01_vscode-architektur-lsp-und-remote.md)
- [02 • Git, GitHub Workflow & Multi-Root Workspaces](./02_git-github-und-multi-root-workspaces.md) · `Workspace`
- [03 • MCP-Server, Ollama (:11434) & Ports (Archiv: Proxy)](./03_mcp-server-localhost-proxy-und-ports.md) · `mcp.json`
- 👉 **[04 • Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md)** *(aktuell)*
- [05 • 5-Knoten-Verbund, 7-Rollen-Registry & Parity](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

---

<details>
<summary><b>Lernziele</b></summary>

Nach der Durcharbeitung dieses Moduls kannst du:
1. Die vier Produkt- und Zugangswege im Google-KI-Ökosystem (**Google AI Pro**, **Gemini Developer API**, **Vertex AI** mit `gen-lang-client-0668043276` / `europe-west3` sowie die **StrikerPi LAN-Bridge `/api/llm/gemini`**) klar trennen.
2. Neue Anwendungen konsequent auf dem konsolidierten SDK (**`google-genai` `3.2.0`** in Python bzw. **`@google/genai`** in TypeScript), der **Interactions API** und der **Decisions API (`gemini-decision-1`)** aufbauen und vorab den **`geminiDocs` MCP-Server** (`https://gemini-api-docs-mcp.dev`) konsultieren.
3. API-Key-Typen, `HTTP 402`-Fehler, den **Google ToS Audit (`26.11.2026`, `✅ KONFORM`)** sowie VS-Code-Secret-Variablen (`${input:chat.lm.secret.*}`) sicher anwenden.
4. Das verifizierte Hardware-Profil von **`VanstrikeCyborg` (`MS-15Q3`)** inklusive **Ollama `0.40.18` Dual-GPU-Fallback**, **`C:\OllamaModels`** und **`"disable-hardware-acceleration": "true"`** einordnen.

</details>

---

<details open>
<summary><b>Kernkonzepte</b></summary>

In der industriellen Automatisierung trennt man strikt zwischen der Bedienoberfläche eines Leitsystems (HMI für menschliche Operatoren) und der Maschinen-zu-Maschinen-Schnittstelle (API/OPC UA für deterministische Abläufe). Genauso trennt das Gemini-Ökosystem zwischen Endnutzer-Abos und programmatischen Cloud-Endpunkten — ergänzt im `git-labor` durch kontrolliertes lokales Ollama-Fallback.

<details>
<summary><b>1.1 AI Pro (Abo) vs. Gemini Developer API vs. Vertex AI & StrikerPi-Bridge</b></summary>

| Dimension | **Google AI Pro (Abo)** | **Gemini Developer API (`Google AI Studio`)** | **Vertex AI (`GCP`) & LAN-Bridge** |
| :--- | :--- | :--- | :--- |
| **Zielgruppe** | Endnutzer (Web-Chat, Workspace-Integration) | Entwickler, lokale Skripte, VS Code Extensions | Produktive Cloud-/Search-MCPs (`AI_PROVIDER=vertex`) |
| **Authentifizierung** | Google-Account-Login (Web/App) | `GEMINI_API_KEY` / `${input:chat.lm.secret.*}` | GCP ADC (`gen-lang-client-0668043276`, `europe-west3`) |
| **Zentrale Endpunkte** | Weboberfläche | **Interactions API** (`interactions.create`) & **Decisions API** (`gemini-decision-1`) | Vertex Endpoints + **StrikerPi `/api/llm/gemini`** (`:8080`) |
| **SDK-Pflicht (`AGENTS.md` §2)** | *n/a* | **`google-genai` (`3.2.0`)** / **`@google/genai`** | **`google-genai`** (Vertex-Modus) / MCP `google-ai-search-mcp` |

**Aktuelle SDK- & API-Regeln im Workspace (Stand `30.11.2026`):**
- **Vorab-Dokumentation ist Pflicht:** Vor dem Schreiben von Gemini-API-Code werden zuerst die aktuellen Signaturen über den **`geminiDocs` MCP-Server** (`gemini_search_docs` / `gemini_get_doc` unter `https://gemini-api-docs-mcp.dev`) geprüft ([`.github/instructions/gemini-api.instructions.md`](../../.github/instructions/gemini-api.instructions.md)).
- **Ausschließlich aktuelle SDKs:** Python nutzt `google-genai` (im Workspace auf **`3.2.0`** verifiziert, `from google import genai`), TypeScript/JavaScript nutzt `@google/genai` (`import { GoogleGenAI } from "@google/genai"`). Veraltete Pakete (`google-generativeai`, `@google/generative-ai`) sind in [`AGENTS.md`](../../AGENTS.md) §2 untersagt.
- **Interactions API & Decisions API:** Neue Agenten- und Automatisierungs-Workflows bevorzugen **`client.interactions.create`** (statt Legacy-`generate_content`) sowie **`gemini-decision-1`** für kalibrierte Ja/Nein-, Auswahl- und Rubric-Entscheidungen.
- **Modell-Familien in Konfiguration &amp; Doku *(Update `08.12.2026`)*:** Produktive Pitwall-/Router-Liste (`ALLOWED_GEMINI_MODELS` in `telemetry_relay.py` &amp; `ollama_router.py`): **`gemini-3.8-flash`** (Live-Standard für schnellen `@sarah`-Funk), **`gemini-4-carbon`** (automatischer/manueller Diagnose- &amp; Analyse-Switch via `llm_analysis_gemini_model`), **`gemini-4-hydrogen`**, `gemini-3.5-flash-lite`, `gemini-2.5-pro` und `gemini-4-neon` *(Hinweis: `gemini-4-neon` rief im Verbundtest keine Tools auf; `gemini-4-argon` und `gemini-2.5-flash` sind serverseitig mit `HTTP 404` abgekündigt und entfernt — siehe [Incident 03](../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md))*.
- **Vertex AI & StrikerPi LAN-Bridge:** Sowohl [`git-labor.code-workspace`](../../git-labor.code-workspace) als auch `.mcp.json` (`google-ai-search-mcp` mit `AI_PROVIDER=vertex`) binden das Google-Cloud-Projekt **`gen-lang-client-0668043276`** in **`europe-west3`** ein. Im lokalen Agenten-Verbund vermittelt zudem der StrikerPi-Endpunkt **`/api/llm/gemini`** (`telemetry_relay.py v2.0.0`, Port `:8080`) Cloud-Anfragen abgestimmt mit dem zentralen KI-Schalter (`ollama` / `auto` / `gemini`).

</details>

<details>
<summary><b>1.2 API-Key-Typen, HTTP 402 & Google ToS Audit (26.11.2026 — ✅ KONFORM)</b></summary>

Bei der Arbeit mit Google AI Studio und Vertex AI treten zwei typische Missverständnisse auf:
1. **Standard-API-Key vs. fehlendes Billing (`HTTP 402`):** Ein bloßes Google-AI-Pro-Consumer-Abo schaltet **kein** kostenfreies Developer-API-Kontingent mit unbegrenztem Zugriff frei. Fehlen aktiviertes Cloud-Billing oder ein gültiges Projekt-Kontingent, liefern API-Clients **`HTTP 402`** bzw. Quota-Fehler.
2. **Authentifizierung ohne ToS-Verstoß (`Google ToS Audit 26.11.2026`):**
   - Frühere Experimente mit lokalen Wrapper-Proxys (`8317`/`8318`) wurden am `23.11.` eingestellt und am **`26.11.2026`** durch ein formales **Google ToS Audit** mit Status **`✅ KONFORM`** abgeschlossen.
   - **Zulässige Pfade:** Entweder ein regulärer `GEMINI_API_KEY` aus Google AI Studio, GCP Application Default Credentials (ADC) für Vertex AI (`gen-lang-client-0668043276`) oder die interaktive VS-Code-Key-Abfrage.
   - **Secret-Prompting in VS Code:** In `AppData\Roaming\Code\User\chatLanguageModels.json` werden Provider-Keys (`gemini`, `openai`) ausschließlich über die Platzhalter **`${input:chat.lm.secret.*}`** angefordert — niemals als Klartext-Tokens in `settings.json`, `mcp.json` oder Git-Repositories (`AGENTS.md` §3).

</details>

<details>
<summary><b>1.3 GEMINI_API_KEY sicher verwalten & schnell testen</b></summary>

Um API-Keys sauber von Quellcode und Git-Historie zu trennen, gelten im `git-labor` drei Übergabewege:
- **Windows-Entwicklung (`VanstrikeCyborg`):** Umgebungsvariable `GEMINI_API_KEY` (Benutzerebene via PowerShell) oder VS-Code-Secret-Store (`${input:chat.lm.secret.*}`).
- **Docker / Sandbox (`sbx`):** Übergabe per `sbx secret` bzw. `.env` im ignorierten lokalen Pfad (`.gitignore` schließt `.env` und `.env.*` aus).

**Minimales Python-Testmuster (`google-genai`, Interactions API):**

```python
from google import genai

# Liest automatisch $env:GEMINI_API_KEY
client = genai.Client()
interaction = client.interactions.create(
    model="gemini-2.5-flash",
    input="Prüfe kurz in einem Satz, ob die Interactions API erreichbar ist.",
)
print(interaction.outputs[-1].text)
```

**Minimales TypeScript-Testmuster (`@google/genai`, Interactions API):**

```ts
import { GoogleGenAI } from "@google/genai";

const ai = new GoogleGenAI();
const interaction = await ai.interactions.create({
  model: "gemini-2.5-flash",
  input: "Prüfe kurz in einem Satz, ob die Interactions API erreichbar ist.",
});
console.log(interaction.outputs.at(-1));
```

> [!TIP]
> Die ausführliche SDK-Referenz mit Multimodalität, Kalibrierter Entscheidung (`gemini-decision-1`) und Streaming findest du im Modul [Python & Google GenAI SDK](../03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md) sowie im [TypeScript Web-SDK Modul](../04_JS_TS_Web/03_gemini-sdk-typescript-und-web-apps.md).

</details>

<details>
<summary><b>1.4 Hardware-Profil VanstrikeCyborg & Dual-GPU-Ollama-0.40.18-Fallback (30.11.2026)</b></summary>

Der Hauptarbeitsplatz **`VanstrikeCyborg`** (`General Cyborg`, `@cyborg`) dient als Entwicklungs-, Steuer- und Dual-GPU-Fallback-Knoten im Verbund.

| Komponente | Verifizierte Spezifikation (`VanstrikeCyborg`) | Betriebshinweis im Verbund (`30.11.2026`) |
| :--- | :--- | :--- |
| **Plattform / Firmware** | `MSI Cyborg 15` (`MS-15Q3`), BIOS `E15Q3IMS.110`, EC `15Q3EMS1.108` | Windows 11 Home 26H2 (Build `26300.9711`) |
| **CPU & Arbeitsspeicher** | Intel Core 7 `240H`, `16 GB DDR5-5600` (2×8 GB Kingston) | Steuerung & IDE (`VS Code 1.146`), keine schweren 3D-Sim-Workloads |
| **Diskrete & iGPU** | **NVIDIA RTX 5060 Laptop (`8 GB` @ `55 W`, Treiber `617.42`)** + Intel Graphics (`32.0.101.5972`) | `User\settings.json`: `"disable-hardware-acceleration": "true"`, `"terminal.integrated.gpuAcceleration": "off"` |
| **Massenspeicher** | **SanDisk `SN5000S 1 TB` NVMe** + WD `My Passport 0741` (extern) | Seit `29.11.`: lokale Ollama-Modelle auf NVMe **`C:\OllamaModels`** (`21,943 GB` @ `75,1 MB/s`) |
| **Netzwerk & Displays** | Wi-Fi 6E `AX211`, Realtek GbE, USB-C PD (`45–100 W`), 3 Displays | NetBird-Overlay-IP **`100.95.101.63`**; historische VIVE-Hub-Fehler `337`/`3105` -> VR läuft strikt auf `SimRacer` |
| **MCP-Steuerung** | `nvidia-app` (`127.0.0.1:13508/mcp`) & `geminiDocs` | `nvidia-app` in `.mcp.json` / `.copilot` mit `"tools": []` budgetschonend gedrosselt |

**Dual-GPU-Fallback mit Ollama `0.40.18` (`Ollama-Server-Cyborg`):**
- Nach dem Fix von Ollama `0.40.18` und dem Umzug nach `C:\OllamaModels` bedient `VanstrikeCyborg` (`http://127.0.0.1:11434`) lokale Tasks sowie den Fallback, sobald `SimRacer` seine RTX 5070 Ti für **SteamVR (`OPENVR`)** oder aktive Live-Rennen benötigt:
  - **`qwen3.5:4b`** — belegt **`4.855 MiB`** VRAM (`ollama.thinkingLevels: {"qwen3.5:4b": false}` verhindert unnötigen Reasoning-Overhead bei `32K`-Kontext).
  - **`gemma4:e4b`** — belegt **`5.551 MiB`** VRAM und ist in [`git-labor.code-workspace`](../../git-labor.code-workspace) als `"inlineChat.defaultModel": "gemma4:e4b (ollama-models)"` gesetzt.
- **`ollama_router.py` (`gpu_routing_plan.json`):** Wählt dynamisch zwischen `SimRacer` (`qwen3.5:9b`, `5.622 MiB`, `num_ctx=16384`, `OLLAMA_KEEP_ALIVE="-1"` — selbst im **Host-4K-Replay bei `119,98 FPS`** stabil), `VanstrikeCyborg` (`qwen3.5:4b`/`gemma4:e4b`) und der Cloud-Brücke `/api/llm/gemini`.

</details>

</details>

---

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **ToS- & Secret-Check:** Überprüfe deinen Workspace mit `rg` (nur lesend), dass keine hartcodierten API-Keys existieren, sondern ausschließlich Umgebungsvariablen (`GEMINI_API_KEY`) oder `${input:chat.lm.secret.*}` referenziert werden.
2. **Interactions & `geminiDocs` testen:** Stelle sicher, dass `$env:GEMINI_API_KEY` nur in der aktuellen PowerShell-Session (oder User-Env) gesetzt ist, lies über den `geminiDocs` MCP-Server die Parameter von `client.interactions.create` nach und führe das Python-Snippet aus Abschnitt 1.3 mit `uv run python` aus.
3. **Dual-GPU-Fallback & Cyborg-VRAM prüfen:** Vergleiche die lokal auf `VanstrikeCyborg` (`127.0.0.1:11434/api/ps`) geladenen Modelle (`qwen3.5:4b` mit `4.855 MiB` / `gemma4:e4b` mit `5.551 MiB`) mit `SimRacer` (`192.168.178.68:11434/api/ps`) und prüfe per `nvidia-smi`, wie viel Speicher auf der `8 GB` RTX 5060 frei bleibt.
4. **Vertex AI & LAN-Bridge abgrenzen:** Erkläre in zwei Sätzen, warum `google-ai-search-mcp` in `.mcp.json` auf `AI_PROVIDER=vertex` (`gen-lang-client-0668043276`, `europe-west3`) konfiguriert ist, während allgemeine Verbund-Agenten über `/api/llm/gemini` bzw. `ollama_router.py` schalten.

</details>

---

<details>
<summary><b>Weiterführende Links & Quellen</b></summary>

- **Vorheriges & nächstes Modul:** [Modul 2.3: MCP-Server, Ollama (:11434) & Ports](./03_mcp-server-localhost-proxy-und-ports.md) | [Modul 2.5: 5-Knoten-Verbund, 7-Rollen-Registry & Parity](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
- **Workspace-Regeln & SDK-Vertiefung:** [`AGENTS.md`](../../AGENTS.md) | [`.github/instructions/gemini-api.instructions.md`](../../.github/instructions/gemini-api.instructions.md) | [`git-labor.code-workspace`](../../git-labor.code-workspace) | [Python GenAI SDK & Interactions API](../03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md)
- **System-Changelogs:** [Änderungen 26.11.2026 (ToS Audit & Ollama 0.40.18)](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md) | [Änderungen 27.11.2026 (Dual-GPU Router)](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-27.md) | [Änderungen 29.11.2026 (`C:\OllamaModels` NVMe)](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md) | [Änderungen 30.11.2026 (`KEEP_ALIVE=-1` & Host-4K)](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
- **Externe Dokumentation:** [Google AI Studio](https://aistudio.google.com/) | [Gemini API Docs Index (`llms.txt`)](https://aistudio.google.com/docs/llms.txt) | [Vertex AI Dokumentation](https://cloud.google.com/vertex-ai/docs)

</details>

---

<details>
<summary><b>Chips & Kernaussagen</b></summary>

- `google-genai 3.2.0` & `@google/genai`: Einzig zulässige SDKs im Workspace; Pflicht zur `Interactions API` und `Decisions API` (`gemini-decision-1`) nach vorherigem `geminiDocs`-Check.
- `Vertex & LAN-Bridge`: `.mcp.json` (`google-ai-search-mcp`) nutzt GCP-Projekt `gen-lang-client-0668043276` (`europe-west3`); StrikerPi stellt `/api/llm/gemini` bereit.
- `Google ToS Audit`: Seit `26.11.2026` auf **`✅ KONFORM`**; Provider-Keys nur via `GEMINI_API_KEY`, ADC oder `${input:chat.lm.secret.*}`.
- `VanstrikeCyborg (MS-15Q3)`: Core 7 `240H`, RTX 5060 `8 GB` (`617.42`), `16 GB DDR5-5600`, `SN5000S 1 TB` (`C:\OllamaModels`), NetBird `100.95.101.63`.
- `Ollama 0.40.18 Fallback`: Lokal `qwen3.5:4b` (`4.855 MiB`, `thinkingLevels: false`) & `gemma4:e4b` (`5.551 MiB`, `inlineChat.defaultModel`) bei `32K`-Kontext plus `disable-hardware-acceleration: true`.

</details>

---

> 📝 **Hinweis zur Nutzung:** `Doku-Navigation` und `Kernkonzepte` starten aufgeklappt (`<details open>`); alle Subklappbereiche und die übrigen Abschnitte bleiben standardmäßig eingeklappt und sind um `2` Tabulatorsprünge eingerückt. Aktualisierungsstand: **30.11.2026**.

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
