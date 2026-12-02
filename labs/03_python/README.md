# Lab 03 – Python Coding, Agent-Steuerung, Routing & Telemetrie-Diagnose

Dieses Labor ergänzt [`Doku/03_Python_Coding/`](../../Doku/03_Python_Coding/README.md) sowie die interaktive Jupyter-Umgebung [`notebook-agent-environments/`](../../notebook-agent-environments/README.md) um produktive Werkzeuge und Lernmodule für das 5-Knoten-System (**VanstrikeCyborg**, **SimRacer**, **ac-win11-sandbox**, **Archibald** und **StrikerPi**).

## Enthaltene Dateien

| Datei | Umfang | Kernbibliotheken & APIs | Einsatzzweck |
| :--- | :---: | :--- | :--- |
| [`sensor_demo.py`](./sensor_demo.py) | 33 Zeilen | `dataclasses` (`frozen=True`), Type Hints (`float \| None`) | Einstiegsmodul für statische Typprüfung (Pylance) und Plausibilitätsfilterung defekter Sensorwerte (`gueltig=False`). |
| [`sim_agent_bridge.py`](./sim_agent_bridge.py) | 621 Zeilen | `pathlib`, `json`, `configparser`, `os.open`, `subprocess` (SSH/SCP/MQTT) | Zentrale Sicherheits-Bridge (`SimAgentBridge`) zwischen `git-labor`, `ac-cm-csp-sandbox` und den Agenten-Queues mit 4-stufiger Schutzschranke & atomarem XOR-Mutex (`execution_mutex.lock`, 120 s TTL). |
| [`hybrid_llm_router.py`](./hybrid_llm_router.py) | 811 Zeilen | `google-genai` (`interactions.create`), `google-antigravity`, `urllib.request`, `asyncio` | KI-Schaltweiche zwischen SimRacer Ollama (`:11434`, RTX 5070 Ti), Laptop Ollama (`127.0.0.1:11434`, RTX 5060) und Google Cloud (Gemini / Vertex AI ADC) inkl. `< 1 ms` Last-Heuristik, `LIVE_RACE`-GPU-Schutz und `high_weight_queue`. |
| [`agent_priming_forge.py`](./agent_priming_forge.py) | 510 Zeilen | `google-genai` (`interactions.create` + `decisions.create`), `pydantic`, `hashlib` | Synthetisiert und härtet alle 7 Agenten-Priming-Profile (`ac-sandbox/shared/memories/`) aus `VERIFIED_SYSTEM_GROUND_TRUTH` (SHA256) mit automatischer `gemini-decision-1`-Qualitätsprüfung und Nachregelschleife. |
| [`priming_evaluation_report.json`](./priming_evaluation_report.json) | 308 Zeilen | JSON-Prüfbericht (`gemini-decision-1`) | Persistiertes Bewertungsergebnis über alle 7 synthetisierten Profile (`p_yes` 0.95–0.99 für Change-Freeze/Isolation/Anti-Halluzination, Clarity-Scores `3.79–3.895 / 4.0`). |
| [`monitor_testdrive_cyborg.py`](./monitor_testdrive_cyborg.py) | 540 Zeilen | `concurrent.futures`, `urllib.request`, `subprocess`, `os.SEEK_END` | Verteilter Testfahrt-Observer (`--watch`), P95-Engpass-Auswerter (`--analyze`) und Stoppsignal-Sender (`--stop`) mit `16 KB`-Rückwärts-Tail-Reader und automatischer `AUSWERTUNG_<SessionId>.md`-Generierung. |

## Architektur-Dokumentation & Video-Vorlage

- **Technisches Lernskript (7-Stufen-Aufbau):** [`Doku/03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md`](../../Doku/03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md)
- **NotebookLM Video-Quellbericht (flach, mit Szenen & Code-Bildern):** [`Doku/03_Python_Coding/NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md`](../../Doku/03_Python_Coding/NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md)

## Schnellstart (Schreibgeschützte Diagnose & Demos)

```powershell
# 1. Sensor-Demo im lokalen uv-Environment ausführen
uv run python labs/03_python/sensor_demo.py

# 2. Hybrid-LLM-Router ohne bezahlten API-Aufruf diagnostizieren (--check)
uv run python labs/03_python/hybrid_llm_router.py --check

# 3. Repository-Vollständigkeit, Pitwall-Policy, XOR-Mutex & Agenten-Queues prüfen
uv run python labs/03_python/sim_agent_bridge.py

# 4. Vorhandene Testfahrt-Logs auswerten (ohne Live-Observer zu starten)
uv run python labs/03_python/monitor_testdrive_cyborg.py --analyze
```

> [!NOTE]
> `agent_priming_forge.py` ruft kostenpflichtige Google Gemini Interactions & Decisions APIs auf und setzt eine gesetzte Umgebungsvariable `GEMINI_API_KEY` sowie Zugriff auf `c:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories` voraus.
