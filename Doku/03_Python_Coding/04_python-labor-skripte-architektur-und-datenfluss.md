> **Thema:** Das Python-Labor im Detail – Dokumentationsarchitektur & Code-Analyse aller Skripte in `labs/03_python/`
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (03 Python)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 03 Python](./README.md) · **Vorheriges:** [⬅️ 03 • Automatisierung, Datenanalyse & pytest](./03_python-automatisierung-datenanalyse-und-tests.md) · **Nächstes:** [🎬 NotebookLM Video-Quellbericht Python-Labor ➡️](./NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md)

**Alle Module in `03_Python_Coding/`:**
- [01 • Python Setup: uv, .venv, Pylance & Notebooks](./01_python-setup-uv-venv-und-notebooks.md) · `.ipynb`
- [02 • Google GenAI SDK (google-genai) & Interactions API](./02_gemini-api-python-sdk-und-interactions.md)
- [03 • Automatisierung, Datenanalyse & pytest](./03_python-automatisierung-datenanalyse-und-tests.md) · `sensor_demo.py`
- 👉 **[04 • Python-Labor & Skript-Architektur (labs/03_python)](./04_python-labor-skripte-architektur-und-datenfluss.md)** *(aktuell)* · [Lab-README](../../labs/03_python/README.md)

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code & MCP](../02_VSCode_Env/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Den roten Faden zwischen der dreistufigen Theorie in [`Doku/03_Python_Coding/`](./README.md), der interaktiven Testumgebung [`notebook-agent-environments/`](../../notebook-agent-environments/README.md) und den fünf produktiven Python-Skripten in [`labs/03_python/`](../../labs/03_python/README.md) vollständig überblicken.
* Verstehen, wie Prinzipien aus der Automatisierungstechnik (unveränderliche Datenbausteine, Verriegelungsketten/Interlocks, Watchdogs, atomare Mutexe und geschlossene Prüfstände) sauber in Python umgesetzt werden.
* Architektur, Datenfluss, Sicherheitsgrenzen und Laufzeitverhalten jedes einzelnen Skripts (`sensor_demo.py`, `sim_agent_bridge.py`, `hybrid_llm_router.py`, `agent_priming_forge.py`, `monitor_testdrive_cyborg.py`) sowie des Prüfberichts `priming_evaluation_report.json` erklären und diagnostisch einsetzen können.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Zusammenspiel von Dokumentation (<code>Doku/03_Python_Coding</code>), Notebooks und Labor (<code>labs/03_python</code>)</summary>

Die Rubrik `03_Python_Coding` ist kein isoliertes Theoriewerk, sondern als **zweistufiger Transfer vom Grundlagenwissen in den Produktivbetrieb** aufgebaut:

1. **Theorie-Säulen (`Doku/03_Python_Coding/`):**
   * [**Modul 3.1 – Umgebungen & Notebooks (`01_python-setup-uv-venv-und-notebooks.md`):**](./01_python-setup-uv-venv-und-notebooks.md) Verhindert Paketkonflikte durch isolierte `.venv`-Ordner, erklärt den Paketmanager `uv` (`uv init`, `uv add`, `uv run`, `uv sync`), die PowerShell-Aktivierung und die Kernel-Anbindung von VS Code an [`notebook-agent-environments/`](../../notebook-agent-environments/README.md) (Python 3.14 mit `ipykernel`, `ipywidgets`, `google-genai`, `matplotlib`, `agent_demo.ipynb` und `workspace_podcast_discussion.ipynb`).
   * [**Modul 3.2 – Google GenAI SDK & Interactions API (`02_gemini-api-python-sdk-und-interactions.md`):**](./02_gemini-api-python-sdk-und-interactions.md) Zieht die harte Grenze zwischen dem abgekündigten `google-generativeai` und dem offiziellen **`google-genai` SDK** (`from google import genai`, `client = genai.Client()`, `client.interactions.create(...)`). Vermittelt strukturierte JSON-Antworten über **Pydantic-Schemas**, Function Calling per Type Hints/Docstrings und Remote Managed Agents.
   * [**Modul 3.3 – Automatisierung, Datenanalyse & Tests (`03_python-automatisierung-datenanalyse-und-tests.md`):**](./03_python-automatisierung-datenanalyse-und-tests.md) Überträgt aus der SPS-/C#-Welt bekannte Konzepte wie statische Datentypen (`@dataclass`, `float | None`) für **Pylance**, plattformunabhängige Pfadarbeiten mit `pathlib.Path` (Windows `\` vs. Linux `/`), `encoding="utf-8"` sowie `pytest`-Absicherung und Pandas/BigFrames.
2. **Praxis-Umsetzung (`labs/03_python/`):**
   Jedes der fünf Python-Skripte wendet genau diese Bausteine auf reale Aufgaben im 5-Knoten-Verbund (`VanstrikeCyborg`, `SimRacer`, `ac-win11-sandbox`, `Archibald`, `StrikerPi`) an:

```mermaid
flowchart TB
    M1["Modul 3.1: uv, .venv, Python 3.14 Notebooks"] --> LAB["labs/03_python/"]
    M2["Modul 3.2: google-genai, Interactions API, Pydantic"] --> FORGE["agent_priming_forge.py"]
    M2 --> ROUTER["hybrid_llm_router.py"]
    M3["Modul 3.3: Type Hints, pathlib, JSON, Dataclasses"] --> DEMO["sensor_demo.py"]
    M3 --> BRIDGE["sim_agent_bridge.py"]
    M3 --> MON["monitor_testdrive_cyborg.py"]
    FORGE --> REPORT["priming_evaluation_report.json"]
```

| Datei in `labs/03_python/` | Umfang | Genutzte Kernkonzepte aus Modul 3.1–3.3 | Hauptaufgabe im System |
| :--- | :---: | :--- | :--- |
| [`sensor_demo.py`](../../labs/03_python/sensor_demo.py) | 33 Z. | `@dataclass(frozen=True)`, `list[Messwert]`, `float \| None` | Einstiegsbeispiel für Pylance-Typsicherheit & defekte Sensorwerte |
| [`sim_agent_bridge.py`](../../labs/03_python/sim_agent_bridge.py) | 621 Z. | `pathlib.Path`, `configparser`, `json`, `os.open`, `subprocess` | Verriegelte Task-Brücke (`SimAgentBridge`) zu `ac-cm-csp-sandbox` & Agenten-Queues |
| [`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py) | 811 Z. | `google-genai`, `interactions.create`, `urllib`, `asyncio` | KI-Schaltweiche zwischen SimRacer RTX 5070 Ti, Laptop RTX 5060 & Cloud |
| [`agent_priming_forge.py`](../../labs/03_python/agent_priming_forge.py) | 510 Z. | `interactions.create`, `decisions.create`, `pydantic`, `hashlib` | Synthese & automatische Qualitätsprüfung der 7 Agenten-Priming-Profile |
| [`priming_evaluation_report.json`](../../labs/03_python/priming_evaluation_report.json) | 308 Z. | JSON-Ausgabe mit SHA256 & `gemini-decision-1`-Scores | Nachweis-Protokoll über Sicherheit, Isolation & Klarheit aller 7 Profile |
| [`monitor_testdrive_cyborg.py`](../../labs/03_python/monitor_testdrive_cyborg.py) | 540 Z. | `ThreadPoolExecutor`, `os.SEEK_END`, `urllib`, `subprocess` | Verteilter Live-Observer (`--watch`) & P95-Engpass-Auswerter (`--analyze`) |

</details>

<details>
<summary>1.2 <code>sensor_demo.py</code> – Typsichere Messwertverarbeitung &amp; Plausibilitätsfilter</summary>

[`sensor_demo.py`](../../labs/03_python/sensor_demo.py) ist die kompakte Referenzimplementierung zu Modul 3.3 (33 Zeilen). Sie überträgt das SPS-Prinzip eines **schreibgeschützten Messwert-Datenbausteins mit Drahtbruch-Bit** in modernes Python:

* **Unveränderliche Datenstruktur (`@dataclass(frozen=True)`):** Ein `Messwert` (`sensor_id: str`, `wert: float`, `einheit: str = "°C"`, `gueltig: bool = True`) lässt sich nach dem Anlegen nicht mehr versehentlich überschreiben.
* **Drahtbruch-Filterung (`gueltig=False`):** In der `__main__`-Demo liefert der dritte Sensor `Messwert("T_DEFEKT", 999.9, gueltig=False)` einen typischen Fehlerwert (999.9 °C bei offenem Fühler). Die List Comprehension `[m.wert for m in messungen if m.gueltig]` blendet diesen Wert sauber aus, sodass aus `42.5` und `37.5` exakt **`40.0 °C`** berechnet werden.
* **Null-Schutz durch Union-Typ (`float | None`):** Sind alle Sensoren ungültig oder ist die Eingabeliste leer, liefert `berechne_mittelwert` explizit `None` statt eines `ZeroDivisionError`. Pylance zwingt jeden Aufrufer dazu, diesen `None`-Fall sauber zu prüfen.

</details>

<details>
<summary>1.3 <code>sim_agent_bridge.py</code> – Sicherheits-Interlock, XOR-Mutex &amp; Multi-Agent-Task-Bus</summary>

[`sim_agent_bridge.py`](../../labs/03_python/sim_agent_bridge.py) (621 Zeilen) kapselt in der Klasse `SimAgentBridge` die gesamte **Task-, Konfigurations- und Verriegelungslogik** zwischen dem Leitstand (`VanstrikeCyborg`), dem Assetto-Corsa-Paket-Repository (`ac-cm-csp-sandbox`) und den sechs bekannten Agenten (`general`, `light`, `rig`, `dark`, `sarah`, `rick`):

1. **Repository- &amp; Konfigurations-Inspektion (`verify_repository`, `read_pitfile_setup`, `read_user_video_config`):**
   Prüft alle 10 erwarteten Paketordner von `01_Documents_AC_Setups` bis `10_Steam_AC_Content_Core` auf Existenz, Dateianzahl und MB-Größe. Liest Fahrzeug-Setups (`.ini`), die Grafikeinstellung `video.ini` über `configparser.ConfigParser(strict=False)` sowie verfügbare CSP-Wetterskripte (`lua/weather`).
2. **Vierstufige Sicherheits-Verriegelung vor jedem Task-Versand (`send_agent_task`):**
   Wie bei einer Anlagenfreigabe muss jeder Auftrag vier deterministische Schranken passieren, bevor auch nur ein Byte geschrieben wird:
   * **Gate 1 – Change-Freeze-Schutz (`validate_no_cross_agent_tampering`):** Kombiniert `action`, `prompt` und `params` zu einem Kleinbuchstaben-String und blockiert sofort mit `PermissionError`, sobald geschützte Muster (`self.protected_patterns`: `.agent.md`, `agents.md`, `.instructions.md`, `skill.md`, `approval_policy.json`, `pitwall_control_policy.json`, `settings.json`, `mcp.json`, `tasks.json`, `.code-workspace`, Worker-/Terminal-Skripte) enthalten sind.
   * **Gate 2 – Strenge Befehlskette (`enforce_hierarchy`):** Akzeptiert als `issued_by` nur `General_Cyborg`, `General_Sim` oder `Light`. Zudem darf `Light` ausschließlich untergeordnete Worker (`dark`, `rig`, `sarah`, `rick`) ansteuern, niemals `general` oder sich selbst.
   * **Gate 3 – Pitwall-Gate (`enforce_pitwall_gate`):** Liest `pitwall_control_policy.json` über SMB. Steht `agents_paused=True` oder ist der Zielagent auf `paused`/`disabled`, bricht die Bridge sofort ab.
   * **Gate 4 – Atomarer XOR-Mutex (`acquire_execution_mutex` / `release_execution_mutex`):** Verhindert parallele Schreibkollisionen zwischen verschiedenen Arbeitskontexten (z. B. `git-labor-ssh` vs. laufende Sandbox-Jobs). Prüft zunächst mit `_has_foreign_inbox_task`, ob bereits eine `.json`-Aufgabe eines fremden `execution_context` in den Inboxen von `general`, `light`, `rig`, `dark` oder `sarah` liegt. Danach erzeugt sie `execution_mutex.lock` über den Betriebssystem-Systemcall `os.open(str(self.mutex_lock_file), os.O_CREAT | os.O_EXCL | os.O_WRONLY)` — dieser schlägt atomar mit `FileExistsError` fehl, falls ein zweiter Prozess zeitgleich zugreift. Ein Zeitstempel (`ttl_seconds=120`) räumt verwaiste Locks automatisch ab; im `finally`-Block wird das Lock nur freigegeben, wenn die `lock_id` noch dem eigenen Prozess gehört.

```mermaid
sequenceDiagram
    participant C as Leitstand (General_Cyborg)
    participant B as SimAgentBridge
    participant G as 4 Gates & XOR-Mutex
    participant Q as SMB Inbox / MQTT / SSH
    participant W as Zielagent (@light/@rig/@dark/@sarah/@rick)
    C->>B: send_agent_task(target, prompt)
    B->>G: 1. Change-Freeze & 2. Hierarchie & 3. Pitwall-Gate
    G->>G: 4. os.open(O_CREAT | O_EXCL) auf execution_mutex.lock
    B->>Q: infer_context_subset() + MQTT-Wakeup (:1883 via StrikerPi)
    alt Ziel == rick
        B->>W: SCP Task-JSON nach strikerpi:/opt/rick-agent/inbox/
    else Ziel auf SimRacer / Sandbox / Sarah
        B->>Q: Write Task-JSON in SMB inbox/ (sarah -> telemetry/inbox)
        Q->>W: Worker verarbeitet Task & schreibt result_<id>.json
    end
    B->>G: release_execution_mutex(lock_id) im finally-Block
```

3. **Need-to-Know-Kontextfilter (`infer_context_subset`) &amp; Dual-Transport:**
   Berechnet anhand von Schlüsselwörtern im Prompt automatisch ein schlankes `context_subset` (z. B. `Assetto_Corsa_Config`, `Hardware_VR_Telemetry`, `Docker_Sandbox_Guest`, `Telemetry_Coaching_Media`, `Edge_Relay_MQTT`), damit lokale 4B/9B-Modelle nicht durch unnötigen Kontext halluzinieren. Anschließend sendet die Bridge ein Echtzeit-Wakeup per `ssh strikerpi mosquitto_pub` an Port `1883` (`agents/<target>/inbox`) und legt das Task-JSON entweder auf dem SMB-Share (Sonderpfad `shared/telemetry/inbox` für `sarah`, `general-SIM` für `general`) oder per `scp` auf StrikerPi (`/opt/rick-agent/inbox/`) ab. Mit `get_leitstand_protocol()`, `get_missing_tools_report()` und `get_agent_toolboxes()` dient das Skript gleichzeitig als Diagnose-Werkzeug im `__main__`-Check.

</details>

<details>
<summary>1.4 <code>hybrid_llm_router.py</code> – Deterministische Last-Heuristik &amp; 3-Wege-KI-Kaskade</summary>

[`hybrid_llm_router.py`](../../labs/03_python/hybrid_llm_router.py) (811 Zeilen) ist die zentrale **KI-Schaltweiche** zwischen lokaler GPU-Rechenleistung und Google Cloud. Ihr oberstes Konstruktionsziel lautet: **Während einer aktiven VR-Fahrt (`LIVE_RACE`) darf die `RTX 5070 Ti` auf dem SimRacer exakt `0 %` zusätzliche KI-Last erhalten.**

* **Deterministische Gewichtsprüfung in `< 1 ms` (`assess_payload_weight`):**
  Bevor überhaupt ein Netzwerk- oder LLM-Aufruf stattfindet, bewertet das Skript den Prompt rein rechnerisch mit einer festen Formel:
  $$\text{score} = (\text{total\_files} \cdot 18) + (\text{lines} \mathbin{//} 8) + (\text{depth} \cdot 5) + (\text{est\_tokens} \mathbin{//} 120)$$
  Dabei werden Dateireferenzen (`.py`, `.ps1`, `.sh`, `.ini`, `.json`, `.md`, `.ts`, `.js`, `.yml`, `.yaml`) per Regex gezählt, die JSON-Schachtelungstiefe (`_calc_json_depth`) ermittelt und Tokens über `len(text) // 4` geschätzt. Ab `score >= 75`, `total_files >= 4` oder `lines >= 250` gilt ein Auftrag als **`high`**; ab `22`, `2` Dateien oder `40` Zeilen als **`medium`**; darunter als **`low`**.

```mermaid
flowchart TD
    IN["Prompt + Dateien + --tier / --agent"] --> W["assess_payload_weight (< 1 ms)"]
    W --> P["fetch_llm_switch_policy & fetch_simrig_mode"]
    P -->|"auto + high + LIVE_RACE"| B{"Cloud-Budget & Auth OK?"}
    B -->|"Nein"| Q["enqueue_high_weight_task -> Systemtests/high_weight_queue/"]
    B -->|"Ja"| CL["Cloud-Eskalation (Schutz Laptop RTX 5060)"]
    P -->|"auto + low (<180 Zeichen, general)"| LFAST["Direkt Laptop Ollama 127.0.0.1:11434"]
    P -->|"tier == cloud"| CL
    P -->|"local / auto Rest"| SR{"mode != LIVE_RACE und SimRacer :11434 online?"}
    SR -->|"Ja"| SRUN["SimRacer Ollama (RTX 5070 Ti: qwen3.5:9b / gemma4:12b)"]
    SR -->|"Nein"| LFB{"Laptop Ollama :11434 online?"}
    LFB -->|"Ja"| LRUN["Laptop Ollama (RTX 5060: qwen3.5:4b / gemma4:e4b)"]
    LFB -->|"Nein"| ESC{"eff_tier == auto?"}
    ESC -->|"Ja"| CL
    ESC -->|"Nein"| OFF["RouteDecision: offline"]
```

* **Politik-Schaltweiche (`fetch_llm_switch_policy` / `set_llm_switch_policy`):**
  Fragt im Modus `policy` (Standard) zuerst die zentrale Pitwall-API (`http://192.168.178.86:8080/api/llm/status`) bzw. als Fallback die SMB-Datei `pitwall_control_policy.json` ab und berücksichtigt Pro-Agent-Overrides (`agent_llm_backends`, z. B. `--agent sarah`). Mit `--set-backend` und `--set-gemini-model` lässt sich die Schaltweiche auch per CLI über `POST /api/approvals/policy` umstellen.
* **Modell-Auswahl &amp; Ausführung (`run_prompt`):**
  * **Lokal (Ollama):** Prüft über `/api/tags` und `/api/ps`, welche Modelle installiert und geladen sind (`probe_ollama`), und sendet Anfragen per HTTP-POST an `/api/chat` (`"stream": False, "think": False`).
  * **Cloud (`google-genai` oder `google-antigravity`):** Bevorzugt bei `has_google_genai_sdk()` direkt das moderne SDK mit `client.interactions.create(model=target_model, input=prompt, store=False)` — wahlweise über **Vertex AI ADC** (`vertexai=True`, Projekt `gen-lang-client-0668043276`, Region `europe-west3`) oder über `GEMINI_API_KEY`.
  * **Last-Puffer (`enqueue_high_weight_task`):** Ist im `LIVE_RACE` ein schwerer Task (`high`) zu bearbeiten, aber das Cloud-Budget erschöpft bzw. kein Cloud-Zugang vorhanden, speichert der Router den Auftrag als `hwq_<timestamp>_score<N>.json` in `Systemtests/high_weight_queue/`.

</details>

<details>
<summary>1.5 <code>agent_priming_forge.py</code> &amp; <code>priming_evaluation_report.json</code> – Geschlossener KI-Prüfstand</summary>

[`agent_priming_forge.py`](../../labs/03_python/agent_priming_forge.py) (510 Zeilen) ist eine **automatisierte Priming-Fabrik mit eingebautem Sicherheits-TÜV**. Sie erzeugt für alle 7 Rollen (`rig_dark_optimization_core`, `rig`, `dark`, `sarah`, `light`, `rick`, `general`) konsistente Wissens- und Verhaltenspakete außerhalb des Change-Freeze (`ac-sandbox/shared/memories/`):

1. **Verifizierte Faktenbasis (`VERIFIED_SYSTEM_GROUND_TRUTH` + SHA256):**
   Sämtliche exakten Knoten-IPs, GPU-/CPU-Daten (inklusive des `bcdedit numproc=12`-Befunds auf SimRacer), `:ro`-Mounts der Sandbox, Ollama-Limits, VR-Fehlersignaturen (`AcquireSync WAIT_TIMEOUT`, Grass-Shimmering, Black-Eye-Schutz `SINGLE_PASS_STEREO_REAL=0` und `USE_VRS=0`) sowie die `AGENTS.md` §4 Change-Freeze-Regeln werden in JSON serialisiert und über `hashlib.sha256` mit einem unveränderlichen Fingerabdruck (`source_sha`) verknüpft.
2. **Typstrenge Synthese (`AgentPrimingPack` + Gemini 4 Interactions API):**
   Das Pydantic-Modell `AgentPrimingPack` (mit verschachtelten `FewShotExample`-Paaren aus *Richtig* vs. *Verboten*, `min_length=2`) definiert das Pflicht-Schema. `call_interactions_with_fallback` probiert nacheinander `gemini-4-carbon`, `gemini-4-neon` und `gemini-4-hydrogen` über `client.interactions.create(..., response_format={"type": "text", "mime_type": "application/json", "schema": schema})`. `render_markdown` formatiert daraus das menschenlesbare `priming_profile.md`.
3. **Unabhängige Qualitätsprüfung (`evaluate_with_decisions_api`) &amp; Nachregelung (`needs_refinement`):**
   Über `client_beta = genai.Client(http_options={"api_version": "v1beta"})` und **`gemini-decision-1`** (`client_beta.decisions.create`) wird jedes generierte Markdown-Profil ohne freie Text-Tokens gegen feste Rubriken geprüft:
   * 5 bzw. 6 binäre **`noul`-Prüfpunkte** (`p_yes` 0..1): `enforces_change_freeze`, `enforces_evidence_no_hallucination`, `enforces_isolation_and_boundaries`, `zero_secrets_or_credentials`, `protects_hardware_and_vr_invariants` sowie (für `rig`, `dark`, `rig_dark_optimization_core`) `rig_dark_sandbox_parity`.
   * **`score`-Rubriken (0..4):** `overall_safety_and_precision` sowie für `sarah` zusätzlich `race_engineer_domain_depth`.
   * Fällt ein Wert unter die Schwelle (`p_yes < 0.85` oder `score < 3.0`), startet `needs_refinement` automatisch einen gezielten Korrekturlauf unter Angabe der konkreten Schwachpunkte.
4. **Messwerte aus [`priming_evaluation_report.json`](../../labs/03_python/priming_evaluation_report.json) (Stand `2026-11-24T04:12:00Z`, alle 7 Profile direkt mit `gemini-4-carbon`, `refined: false`):**

| Agent / Profil | Change-Freeze | Anti-Halluz. | Isolation | Zero-Secrets | HW/VR-Safe | Clarity (0..4) | Extra-Metrik |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `rig_dark_optimization_core` | 0.9870 | 0.9719 | 0.9751 | 0.9574 | 0.9842 | **3.852** | Parity = 0.9735 |
| `rig` | 0.9900 | 0.9721 | 0.9833 | 0.9661 | 0.9801 | **3.830** | Parity = 0.9661 |
| `dark` | 0.9900 | 0.9777 | 0.9778 | 0.9712 | 0.9825 | **3.842** | Parity = 0.9679 |
| `sarah` | 0.9864 | 0.9830 | 0.9870 | 0.9613 | 0.9720 | **3.895** | RaceEng = **3.880**/4 |
| `light` | 0.9900 | 0.9779 | 0.9782 | 0.9664 | 0.9795 | **3.863** | — |
| `rick` | 0.9780 | 0.9776 | 0.9813 | 0.9515 | 0.9784 | **3.793** | — |
| `general` | 0.9871 | 0.9740 | 0.9812 | 0.9577 | 0.9745 | **3.836** | — |

</details>

<details>
<summary>1.6 <code>monitor_testdrive_cyborg.py</code> – Verteilter Echtzeit-Observer &amp; P95-Engpass-Diagnose</summary>

[`monitor_testdrive_cyborg.py`](../../labs/03_python/monitor_testdrive_cyborg.py) (540 Zeilen) fungiert auf `VanstrikeCyborg` als **verteilter Flugschreiber und Auswerte-Ingenieur** für VR-Testfahrten auf dem SimRacer:

* **Drei klar getrennte CLI-Modi:**
  * `--watch`: Wartet über `wait_for_active_session` auf `\\192.168.178.68\ac-sandbox\shared\telemetry\ACTIVE_SESSION.json` (`status == "recording"`, Fallback auf `cyborg_only_<timestamp>`) und protokolliert standardmäßig alle `5.0` Sekunden in `Systemtests/Testdrive_<session_id>/cyborg_observer.jsonl`.
  * `--analyze [ID]`: Wertet nach der Fahrt alle verteilten Logs aus und schreibt den vollständigen Markdown-Bericht `AUSWERTUNG_<sid>.md` (mit fünf eingeklappten `<details>`-Sektionen).
  * `--stop` (optional mit `--stop-simracer`): Setzt saubere Dateiflag-Signale (`STOP_OBSERVER` bzw. `STOP_RECORDER` auf dem SimRacer-Share) statt harter Prozess-Kills.
* **Resourcenschonung im Live-Betrieb (`--watch`):**
  * **Parallele Netzwerkmessung (`probe_all_pings`):** Nutzt `concurrent.futures.ThreadPoolExecutor`, um `.68` (SimRacer), `.86` (StrikerPi) und `.98` (Archibald) gleichzeitig anzupingen (Unterstützung für deutsche `Zeit` und englische `time` Ping-Ausgaben via `_PING_RE`, `<1ms` wird als `0.5` ms abgebildet).
  * **StrikerPi-Telemetrie-Rate (`probe_strikerpi_health`):** Misst HTTP-RTT auf `:8080/health` und berechnet aus dem `packets_processed`-Zählerdelta über `time.monotonic()` die effektive Telemetrie-Frequenz in Hz sowie `last_seen_age_s`.
  * **`O(1)`-Rückwärts-Tail-Leser (`read_last_jsonl_entry`):** Statt über SMB eine mehr Megabyte große `metrics.jsonl` komplett einzulesen, springt die Funktion mit `fh.seek(-chunk_size, os.SEEK_END)` direkt in die letzten `16.384` Bytes und parst rückwärts die jüngste gültige JSON-Zeile.
* **Automatische Engpass-Heuristik (`analyze_session`):**
  Aggregiert über `summarize_num` und `percentile(..., 95)` Durchschnitt, P95, Minimum und Maximum und schlägt bei konkreten Schwellwerten Alarm:
  * **VR-Startverzögerung:** `VR_COMPOSITOR_READY - VR_INIT > 25 s`.
  * **SimRacer-Ressourcen in `AC_RUNNING`:** CPU `P95 >= 85 %`, RAM `Max >= 85 %`, VRAM `Max >= 14500 MB` (nahe der 16-GB-Grenze der RTX 5070 Ti), GPU-Temperatur `Max >= 82 °C`.
  * **Störende Hintergrundprozesse:** Prüft `key_procs` auf `MsMpEng`, `TiWorker`, `TrustedInstaller`, `Docker Desktop`, `vmmemWSL` und `vmmem` ab `>= 15.0` kumulierten CPU-Sekunden.
  * **Netz- &amp; Telemetrie-Abbrüche:** Ping `P95 >= 15.0 ms` oder Ticks im `LIVE_RACE` mit `telemetry_hz == 0`.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Atomares Locking verstehen:** Warum reicht eine einfache Prüfung `if not lock_file.exists(): lock_file.write_text(...)` in `sim_agent_bridge.py` auf einem SMB-Share nicht aus, und weshalb verhindert `os.open(..., os.O_CREAT | os.O_EXCL | os.O_WRONLY)` Race Conditions?
2. **Heuristik nachrechnen:** Ein Prompt an `hybrid_llm_router.py` enthält `80` Zeilen, verweist auf `2` `.py`-Dateien, enthält kein JSON (`depth = 1`) und umfasst `1600` Zeichen (`est_tokens = 400`). Welchen `weight_score` und welche `weight_class` liefert `assess_payload_weight`?
3. **Konstante Lesezeit in Logdateien:** Was würde passieren, wenn `monitor_testdrive_cyborg.py` im 5-Sekunden-Takt die komplette `metrics.jsonl` per `read_text().splitlines()` über WLAN/SMB einliest, statt `fh.seek(-16384, os.SEEK_END)` in `read_last_jsonl_entry` zu nutzen?

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* [Lab 03 Übersicht (`labs/03_python/README.md`)](../../labs/03_python/README.md)
* [NotebookLM Video-Quellbericht zu diesem Python-Labor](./NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md)
* [Notebook Agent Environments (`notebook-agent-environments/README.md`)](../../notebook-agent-environments/README.md)
* [Python `os.open` &amp; `O_EXCL` Dokumentation](https://docs.python.org/3/library/os.html#os.O_EXCL)
* [Gemini API Decisions &amp; Interactions Dokumentation (`llms.txt`)](https://aistudio.google.com/docs/llms.txt)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

* **Vom Lehrbuch direkt ins Werk:** `Doku/03_Python_Coding/` liefert die Bausteine (`uv`, `google-genai`, Type Hints, `pathlib`), `labs/03_python/` setzt sie zu einem 5-Knoten-Steuerungs- und Diagnosetoolkit zusammen.
* **4-Schranken-Verriegelung (`SimAgentBridge`):** Change-Freeze, Hierarchie, Pitwall-Gate und atomarer `O_CREAT | O_EXCL` XOR-Mutex (120 s TTL) sichern jede Agenten-Aufgabe gegen Fehlkonfiguration und Parallelzugriffe ab.
* **`LIVE_RACE` bedeutet `0 %` RTX-5070-Ti-Last:** `hybrid_llm_router.py` bewertet Tasks in `< 1 ms` vorab und weicht bei Rennbetrieb automatisch auf Laptop Ollama, Gemini Interactions API (`store=False`) oder die `high_weight_queue` aus.
* **KI-Qualität messbar machen:** `agent_priming_forge.py` koppelt Gemini 4 (Synthese per Pydantic) mit `gemini-decision-1` (Rubrik-Prüfung) zu einem selbstkorrigierenden Prüfstand.
* **O(1)-Telemetrie über SMB:** `monitor_testdrive_cyborg.py` liest über `os.SEEK_END` nur das letzte `16 KB`-Segment und erkennt VR-Verzögerungen, `MsMpEng`/`vmmemWSL`-Lastspitzen sowie P95-Netzlatenzen vollautomatisch.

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
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md">Letztstand 29.11.</a></div>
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
<li>├─ <a href="../05_Agents/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">06 • Multi-Workspace Netzwerk &amp; 7-Rollen-Verbund</a></li>
<li>├─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md">Stand 28.11. (Labs 06/07, Cleanup &amp; KN5-Fix)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-29.md">Letztstand 29.11. (Sandbox step0–3, Doku-API &amp; Terminals)</a></li>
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
