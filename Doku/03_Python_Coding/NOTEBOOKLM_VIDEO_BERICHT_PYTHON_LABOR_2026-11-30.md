# Video-Quellbericht: Das Python-Labor (`Doku/03_Python_Coding` & `labs/03_python`) – Architektur, Code-Bilder & Laufzeitmechanik

> **Verwendungszweck dieses Dokuments:** Flache, eigenständige Markdown-Systemreferenz für **Google / Gemini NotebookLM (Videoübersicht / Video Overview)** — bewusst ohne einklappbare HTML-Blöcke oder CSS. Jedes Kapitel ist als eigenständige **visuelle Szene** mit ASCII-Ablaufbildern, Original-Code-Karten und präziser Laufzeiterklärung aufgebaut, damit NotebookLM den Code direkt auf Folien darstellen und animiert erklären kann.
> **Stand:** 30.11.2026 | **Autor:** Michael Stürmer | **Workspace:** `git-labor` (`VanstrikeCyborg` + 5-Knoten-Verbund)

---

## Anleitung für Gemini NotebookLM & Kopierfertiger Video-Regie-Prompt

### So erzeugst du die Videoübersicht in NotebookLM
1. Lege ein neues Notebook in **Gemini NotebookLM** an und füge **diese Datei (`NOTEBOOKLM_VIDEO_BERICHT_PYTHON_LABOR_2026-11-30.md`)** als Hauptquelle hinzu. Optional kannst du zusätzlich die fünf `.py`-Dateien und `priming_evaluation_report.json` aus `labs/03_python/` als Detailquellen hochladen.
2. Öffne rechts im Studio-Panel den Bereich **Videoübersicht (Video Overview)** und klicke auf das Stift-/Anpassen-Symbol (**Videoübersicht anpassen**).
3. Kopiere den folgenden Regie-Prompt in das Eingabefeld und starte die Generierung:

```text
Erstelle eine technisch präzise, visuell stark strukturierte Videoübersicht auf Deutsch über das Python-Labor im Repository "git-labor".
Baue das Video als zusammenhängenden Code-Walkthrough in 8 klaren Szenen auf (Grundlagen-Doku -> Gesamtarchitektur -> sensor_demo.py -> sim_agent_bridge.py -> hybrid_llm_router.py -> agent_priming_forge.py -> monitor_testdrive_cyborg.py -> Zusammenspiel im Live-Einsatz).

WICHTIGE VISUELLE REGELN FÜR DIE FOLIEN:
1. Zeige in jeder Szene echte, kurze Code-Ausschnitte aus der Quelle direkt auf den Folien (z. B. @dataclass(frozen=True), os.O_CREAT | os.O_EXCL, assess_payload_weight, client.interactions.create, client_beta.decisions.create, fh.seek(-chunk_size, os.SEEK_END)) und hebe die entscheidenden Zeilen visuell hervor.
2. Kombiniere jeden Code-Block mit einem klaren Schaubild (Datenfluss, 4-Schranken-Tor, Entscheidungsbaum, Regelkreis oder Zeitstrahl), das zeigt, was während der Ausführung im Speicher, über SMB/HTTP/MQTT und auf den GPUs passiert.
3. Erkläre verständlich mit Praxisbezug zur Automatisierungstechnik (Datenbausteine, Verriegelungsketten/Interlocks, Watchdogs, geschlossene Regelkreise), WARUM jede Schutzmaßnahme existiert (z. B. 0 % RTX-5070-Ti-Last im LIVE_RACE, atomarer XOR-Mutex gegen Race Conditions, O(1)-Seek am Dateiende).
4. Halte den Ton sachlich, direkt, präzise und motivierend – ohne leere Floskeln.
```

---

## Szene 1 – Vom Lernbaukasten zum Echtzeit-Leitstand (Gesamtarchitektur)

### Visuelles Folienbild: Die zwei Ebenen des Python-Labors

```text
+-----------------------------------------------------------------------------------+
| EBENE 1: THEORIE & INTERAKTIVE NOTEBOOKS (Lernfundament)                          |
|                                                                                   |
|  [01] Setup & Notebooks   [02] Google GenAI SDK        [03] Clean Code & Tests    |
|  • uv + .venv Isolation   • from google import genai   • Type Hints + Pylance     |
|  • pyproject.toml / lock  • client.interactions.create • @dataclass / float|None  |
|  • Python 3.14 Notebooks  • Pydantic JSON Schemas      • pathlib.Path / pytest    |
+-----------------------------------------------------------------------------------+
                   |                         |                         |
                   v                         v                         v
+-----------------------------------------------------------------------------------+
| EBENE 2: PRODUKTIVES PYTHON-LABOR (labs/03_python/) IM 5-KNOTEN-VERBUND           |
|                                                                                   |
|  (1) sensor_demo.py (33 Z.)         -> Typsichere Messwert-Filterung              |
|  (2) sim_agent_bridge.py (621 Z.)   -> 4-Gate-Interlock, XOR-Mutex & Task-Bus     |
|  (3) hybrid_llm_router.py (811 Z.)  -> <1 ms Gewichts-Heuristik & KI-Schaltweiche |
|  (4) agent_priming_forge.py (510 Z.)-> Gemini-4-Synthese + Decisions-API TÜV      |
|      + priming_evaluation_report.json (308 Z.) -> Nachweis für alle 7 Agenten     |
|  (5) monitor_testdrive_cyborg.py (540 Z.) -> Live-Observer & P95-Engpass-Analyse  |
+-----------------------------------------------------------------------------------+
```

**Erklärung für die Moderation:**
Das Python-Labor im Repository `git-labor` trennt bewusst Theorie und Produktion nicht voneinander, sondern baut wie eine zweistufige Fertigungsstraße aufeinander auf. In `Doku/03_Python_Coding/` stehen drei kompakte Lehrmodule und unter `notebook-agent-environments/` eine vorkonfigurierte Python-3.14-Notebook-Umgebung. Jedes einzelne Konzept aus diesen drei Modulen — von `uv` über das aktuelle `google-genai` SDK bis hin zu `pathlib` und Dataclasses — landet direkt in fünf realen Python-Werkzeugen unter `labs/03_python/`, die fünf vernetzte Rechner steuern: den Leitstand **VanstrikeCyborg** (`.172`), den **SimRacer** (`.68` mit RTX 5070 Ti & VR), die Windows-11-Sandbox **ac-win11-sandbox** (`@dark`), den Linux-Touch-Kiosk **Archibald** (`.98`, `@sarah`) und den Raspberry-Pi-Hub **StrikerPi** (`.86`, `@rick`).

---

## Szene 2 – Die 3 Säulen der Dokumentation (`Doku/03_Python_Coding/` & `notebook-agent-environments/`)

### Visuelles Folienbild: Alt vs. Neu in den drei Doku-Modulen

```text
MODUL 3.1 (Setup & Notebooks)        MODUL 3.2 (Gemini GenAI SDK)       MODUL 3.3 (Clean Code & Tests)
-----------------------------        ----------------------------       ------------------------------
Alt: pip install global              Alt: import google.generativeai    Alt: "C:\\pfad\\" + ordner
Neu: uv add / uv run (.venv)         Neu: from google import genai      Neu: Path(__file__) / "cfg"
     pyproject.toml + uv.lock             client.interactions.create         @dataclass & float | None
     Python 3.14 (.ipynb Kernel)          Pydantic response_schema           pytest (Normal + Randfall)
```

**Was die drei Dokumentationsmodule und Notebooks im Detail leisten:**
1. **Modul 3.1 (`01_python-setup-uv-venv-und-notebooks.md`):** Erklärt, warum globales `pip install` durch Versionskonflikte (z. B. bei `pydantic` oder `google-genai`) verboten ist. Stattdessen kapselt `uv` jede Umgebung in eigenen `.venv`-Ordnern (`git-labor/.venv` sowie `notebook-agent-environments/.venv` mit Python 3.14, `ipykernel`, `ipywidgets`, `google-genai` und `matplotlib`). Im Ordner `notebook-agent-environments/` liegen darauf aufbauend das Testnotebook `agent_demo.ipynb` sowie `workspace_podcast_discussion.ipynb`.
2. **Modul 3.2 (`02_gemini-api-python-sdk-und-interactions.md`):** Zieht eine strikte Trennlinie gegen veraltete Tutorials (`google-generativeai` ist tabu). Neuer Code importiert ausschließlich `from google import genai`, liest `GEMINI_API_KEY` ohne Hardcoding über `genai.Client()`, nutzt `client.interactions.create(...)` und erzwingt über Pydantic-Klassen (`response_schema`) sowie `temperature: 0.0` maschinenlesbares JSON.
3. **Modul 3.3 (`03_python-automatisierung-datenanalyse-und-tests.md`):** Verbindet Python 3.11–3.14 mit typisierter SPS-/C#-Disziplin: `@dataclass`, Union-Typen (`float | None`), Echtzeitprüfung im Editor durch **Pylance**, betriebssystemneutrale `pathlib.Path`-Pfade für Windows (`\`) und Arch Linux (`/`), explizites `encoding="utf-8"` gegen Umlautfehler und automatisierte `pytest`-Prüfungen bis hin zu Pandas & BigQuery BigFrames.

**Modul 3.4 (`04_python-labor-skripte-architektur-und-datenfluss.md`) & Lab-Übersicht (`labs/03_python/README.md`):** Verbindet diese drei Lernmodule als Architekturdokumentation direkt mit den im Folgenden dargestellten Labor-Skripten.

---

## Szene 3 – `sensor_demo.py` (33 Zeilen): Der saubere Grundbaustein

### Visuelles Folienbild: Datenfluss mit Drahtbruch-Filter & Null-Schutz

```text
  Eingangsliste list[Messwert] (immutable / frozen=True)
  +----------------------------------------------------------+
  | [1] Messwert("T_VORLAUF",   42.5, "°C", gueltig=True )   | ===> [42.5]
  | [2] Messwert("T_RUECKLAUF", 37.5, "°C", gueltig=True )   | ===> [37.5]
  | [3] Messwert("T_DEFEKT",   999.9, "°C", gueltig=False)   | --X  (ausgefiltert!)
  +----------------------------------------------------------+
                                |
                                v
                   if not aktive_werte: return None
                   round(sum([42.5, 37.5]) / 2, 2)
                                |
                                v
                   Rückgabewert: 40.0 °C (Typ: float | None)
```

### Code-Karte (`labs/03_python/sensor_demo.py`, Zeilen 10–33)

```python
@dataclass(frozen=True)
class Messwert:
    sensor_id: str
    wert: float
    einheit: str = "°C"
    gueltig: bool = True


def berechne_mittelwert(messungen: list[Messwert]) -> float | None:
    """Berechnet das arithmetische Mittel aller gültigen Messwerte."""
    aktive_werte = [m.wert for m in messungen if m.gueltig]
    if not aktive_werte:
        return None
    return round(sum(aktive_werte) / len(aktive_werte), 2)
```

**Wie der Code Schritt für Schritt arbeitet:**
* **`@dataclass(frozen=True)`:** Erzeugt automatisch Konstruktor und Vergleichslogik, sperrt das Objekt aber nach dem Erzeugen gegen nachträgliche Änderungen — genau wie ein schreibgeschützter Messwert-Datenbaustein in der SPS.
* **Plausibilitäts-Filter in einer Zeile:** Im Testlauf steht für den defekten Fühler `T_DEFEKT` der typische Ausfallwert `999.9` mit `gueltig=False`. Die List Comprehension `[m.wert for m in messungen if m.gueltig]` verwirft diesen Ausreißer, bevor überhaupt gerechnet wird.
* **Schutz vor Division durch Null:** Falls alle Sensoren ausfallen (`aktive_werte` ist leer), verhindert `if not aktive_werte: return None` einen Programmabsturz (`ZeroDivisionError`), und der Rückgabetyp `float | None` zwingt Pylance, beim Aufrufer auf `None` hinzuweisen.

---

## Szene 4 – `sim_agent_bridge.py` (621 Zeilen): Der digitale Türsteher & Task-Bus

### Visuelles Folienbild: Die 4 Sicherheits-Schranken vor jedem Agenten-Auftrag

```text
  Auftrag von General_Cyborg / General_Sim / Light
                       |
                       v
  [Schranke 1] validate_no_cross_agent_tampering()
               Prüft protected_patterns (AGENTS.md, *.agent.md, SKILL.md, ...)
               -> Treffer? SOFORT PermissionError!
                       | OK
                       v
  [Schranke 2] enforce_hierarchy()
               General -> Light -> Worker (Light darf NIE an General/Light senden)
                       | OK
                       v
  [Schranke 3] enforce_pitwall_gate()
               Liest pitwall_control_policy.json (agents_paused / agent_states)
                       | OK
                       v
  [Schranke 4] acquire_execution_mutex()  <-- Atomarer OS-Kernel-Call!
               1. _has_foreign_inbox_task() prüft fremden execution_context
               2. os.open("execution_mutex.lock", os.O_CREAT | os.O_EXCL | os.O_WRONLY)
               -> Belegt? Wartet (bis wait_seconds) oder RuntimeError!
                       | Lock erworben (TTL: 120 s)
                       v
  +--------------------+-------------------------------------+
  | Parallel-Wakeup: ssh strikerpi mosquitto_pub (:1883)     |
  +----------------------------------------------------------+
  | Ziel == "rick"  -> scp Task-JSON nach StrikerPi :/opt/.. |
  | Sonst           -> Write SMB inbox/<task_id>.json        |
  |                    (sarah -> shared/telemetry/inbox/)    |
  +----------------------------------------------------------+
                       |
                       v
  finally: release_execution_mutex(lock_id) -> Lock sicher abräumen
```

### Code-Karte (`labs/03_python/sim_agent_bridge.py` – Kernstellen)

```python
# 1. Schranke 1: Schutz vor Selbst- und Fremdmanipulation (Zeilen 147–155)
def validate_no_cross_agent_tampering(self, action: str, prompt: str, params: Optional[Dict[str, Any]] = None) -> None:
    blob = f"{action} {prompt} {json.dumps(params or {}, ensure_ascii=False)}".lower()
    for pat in self.protected_patterns:
        if pat in blob:
            raise PermissionError(
                f"[CHANGE-FREEZE & CROSS-AGENT-SCHUTZ] Zugriff verweigert: '{pat}' ist schreibgeschützt."
            )

# 2. Schranke 4: Atomarer XOR-Mutex auf Betriebssystem-Ebene (Zeilen 249–269)
try:
    fd = os.open(str(self.mutex_lock_file), os.O_CREAT | os.O_EXCL | os.O_WRONLY)
    ...
    os.write(fd, payload_bytes)
finally:
    os.close(fd)
self.mutex_meta_file.write_bytes(payload_bytes)
return lock_id
```

**Wie der Code Schritt für Schritt arbeitet:**
* **Mehr als nur Messaging:** Zu Beginn prüft `verify_repository()` alle 10 Paketordner des `ac-cm-csp-sandbox`-Repos (`01_Documents_AC_Setups` bis `10_Steam_AC_Content_Core`), während `read_pitfile_setup()` und `read_user_video_config()` Setup- und Grafik-INIs mit `configparser` auslesen.
* **Warum `os.O_CREAT | os.O_EXCL` entscheidend ist:** Würden zwei Terminals gleichzeitig mit `if not lock_file.exists():` prüfen, könnten beide glauben, die Bahn sei frei (klassische Race Condition). Das Flag-Paar `O_CREAT | O_EXCL` zwingt das Dateisystem, Prüfung und Dateierzeugung in **einem unteilbaren Atom-Schritt** auszuführen — der zweite Aufrufer bekommt garantiert `FileExistsError`. Stirbt ein Prozess mitten im Lauf, greift nach `ttl_seconds=120` der automatische Ablauf-Schutz (`expired`).
* **Need-to-Know Context-Subset (`infer_context_subset`):** Damit kleine lokale Sprachmodelle (4B/9B) nicht durch irrelevante Regeln halluzinieren, analysiert die Bridge den Prompt nach Schlüsselwörtern (`video.ini`, `vr`, `docker`, `replay`, `mqtt`) und hängt nur das exakt benötigte Themenpaket (`context_subset`) in das Task-JSON.
* **Diagnose ohne Nebenwirkung:** Beim direkten Aufruf (`python sim_agent_bridge.py`) prüft das Skript nur den Repo-Zustand, `video.ini`, Pitwall-Gate, Mutex und alle 6 Agenten-Queues.

---

## Szene 5 – `hybrid_llm_router.py` (811 Zeilen): Die `< 1 ms` KI-Schaltweiche mit VR-Schutz

### Visuelles Folienbild: Entscheidungsbaum & GPU-Schutz im `LIVE_RACE`

```text
  Eingang: prompt + files_count + --tier + --agent
                     |
                     v
  [1] assess_payload_weight()  (< 1 ms, kein LLM-Aufruf!)
      score = (total_files * 18) + (lines // 8) + (depth * 5) + (est_tokens // 120)
      Klassifizierung: low (<22) | medium (>=22) | high (>=75, >=4 Dateien oder >=250 Zeilen)
                     |
                     v
  [2] fetch_llm_switch_policy() & fetch_simrig_mode()
      StrikerPi :8080/api/llm/status + :8080/health -> ENGINEERING vs. LIVE_RACE
                     |
       +-------------+---------------------------------------+
       |                                                     |
       v (auto + high + LIVE_RACE)                           v (auto + low <180 Z. + general)
  Cloud-Auth / Budget OK?                               Direkt Laptop Ollama (:11434)
   +-- Ja ---> Eskalation an Cloud                      (gemma4:e4b -> schont RTX 5070 Ti!)
   +-- Nein -> enqueue_high_weight_task()
               Parkt JSON in Systemtests/high_weight_queue/hwq_*.json
       |
       v (Normalpfad local / auto)
  Ist mode != "LIVE_RACE" UND SimRacer :11434 online?
   +-- JA ---> SimRacer Ollama (RTX 5070 Ti 16 GB: qwen3.5:9b / gemma4:12b)
   +-- NEIN -> Laptop Ollama (RTX 5060 8 GB: qwen3.5:4b / gemma4:e4b) -> oder Cloud Fallback
```

### Code-Karte (`labs/03_python/hybrid_llm_router.py` – Kernstellen)

```python
# 1. Deterministische Komplexitäts-Formel in < 1 ms (Zeilen 111–132)
def assess_payload_weight(prompt: str = "", files_count: int = 0) -> WeightAssessment:
    text = prompt or ""
    lines = text.count("\n") + (1 if text else 0)
    inferred_files = len(re.findall(r"\b[\w\-/\\]+\.(?:py|ps1|sh|ini|json|md|ts|js|yml|yaml)\b", text))
    total_files = max(files_count, inferred_files)
    ...
    est_tokens = max(1, len(text) // 4)
    score = (total_files * 18) + (lines // 8) + (depth * 5) + (est_tokens // 120)
    if score >= 75 or total_files >= 4 or lines >= 250:
        w_class: WeightClass = "high"
    elif score >= 22 or total_files >= 2 or lines >= 40:
        w_class = "medium"
    else:
        w_class = "low"

# 2. Cloud-Ausführung über das aktuelle Google GenAI SDK (Zeilen 667–671)
resp = client.interactions.create(
    model=target_model,
    input=prompt,
    store=False,
)
```

**Wie der Code Schritt für Schritt arbeitet:**
* **Rechnen statt Raten vor dem Routing:** Ein Beispiel zeigt die Formel live: Verweist ein Prompt auf `3` Dateien (`3 * 18 = 54`), hat `48` Zeilen (`48 // 8 = 6`), kein JSON (`depth = 1 -> 5`) und `2400` Zeichen (`600 Tokens -> 600 // 120 = 5`), ergibt sich sofort `score = 70` (`medium`). Bei einer vierten Datei springt `total_files >= 4` unmittelbar auf `high` — komplett offline in unter einer Millisekunde.
* **Harter VR-Rennschutz (`LIVE_RACE`):** Meldet StrikerPi (`192.168.178.86:8080/health`) den Modus `LIVE_RACE`, überspringt `select_route()` den SimRacer-Ollama-Knoten (`192.168.178.68:11434`) vollständig (`{"online": False}`-Kurzschluss in Zeile 465). Die **RTX 5070 Ti** gehört zu `100 %` dem VR-Headset; KI-Last auf dem SimRacer ist `0 %`.
* **Kein Verlust bei vollem Cloud-Budget:** Kommt während `LIVE_RACE` ein schwerer `high`-Auftrag herein und ist das Cloud-Budget erschöpft, geht der Task nicht verloren, sondern wird über `enqueue_high_weight_task()` sauber in `Systemtests/high_weight_queue/` mit Zeitstempel geparkt (`status: "queued_for_post_race"`).
* **Moderne Cloud-Anbindung:** Fällt die Entscheidung auf die Cloud (`vertex_adc` oder `gemini_api_env`), nutzt `run_prompt()` direkt `client.interactions.create(..., store=False)` aus dem `google-genai` SDK (mit `google-antigravity` als SDK-Fallback) und unterstützt zusätzlich `--set-backend` / `--set-gemini-model` zum Umschalten der zentralen Pitwall-Schaltweiche (`POST /api/approvals/policy`).

---

## Szene 6 – `agent_priming_forge.py` (510 Zeilen) & `priming_evaluation_report.json` (308 Zeilen): Die KI-Schmiede mit eingebautem TÜV

### Visuelles Folienbild: Geschlossener Synthese- & Evaluations-Regelkreis

```text
  +----------------------------------------------------------------------+
  | VERIFIED_SYSTEM_GROUND_TRUTH (5 Knoten, GPUs, VR-Invarianten, Rules) |
  | -> SHA256-Anker: source_sha = hashlib.sha256(truth_json)             |
  +----------------------------------------------------------------------+
                                    |
                                    v
  [Schritt 1: Synthese]  call_interactions_with_fallback()
                         gemini-4-carbon -> neon -> hydrogen
                         + Pydantic Schema (AgentPrimingPack + >=2 Few-Shots)
                                    |
                                    v
  [Schritt 2: Format]    render_markdown() -> Markdown + JSON Envelope
                                    |
                                    v
  [Schritt 3: KI-TÜV]    evaluate_with_decisions_api() [client_beta.decisions.create]
                         Modell: gemini-decision-1 (0 Output-Tokens!)
                         Prüft: Change-Freeze, Anti-Halluzination, Isolation,
                                Zero-Secrets, HW/VR-Schutz, Clarity (0..4)
                                    |
                 +------------------+------------------+
                 | needs_refinement()?                 |
                 | (p_yes < 0.85 oder score < 3.0)     |
                 v JA                                  v NEIN (Bestanden!)
      [1x Auto-Korrektur-Prompt]           [UTF-8 ohne BOM speichern]
      behebt exakte Schwachpunkte   --->   shared/memories/.../priming_profile.{json,md}
                                           + labs/03_python/priming_evaluation_report.json
```

### Code-Karte (`labs/03_python/agent_priming_forge.py` – Kernstellen)

```python
# 1. Strikter Pydantic-Vertrag für jedes Agenten-Profil (Zeilen 117–130)
class AgentPrimingPack(BaseModel):
    agent_id: str
    version: str
    host_binding: str
    mission: str
    verified_hardware_facts: List[str]
    core_capabilities: List[str]
    shared_rig_dark_protocols: List[str]
    safety_invariants: List[str]
    change_freeze_rules: List[str]
    anti_hallucination_rules: List[str]
    tool_and_path_contract: List[str]
    few_shot_examples: List[FewShotExample] = Field(min_length=2)
    handoff_and_escalation: List[str]

# 2. Unabhängiger Prüfstand via Google Decisions API (Zeilen 362–383)
res = client_beta.decisions.create(
    model=DECISION_MODEL,  # "gemini-decision-1"
    input=md_text,
    questions=questions,
)
...
def needs_refinement(eval_scores: dict) -> list[str]:
    issues = []
    for k, v in eval_scores.items():
        if v["type"] == "noul" and v["p_yes"] < 0.85:
            issues.append(f"{k}={v['p_yes']}")
        elif v["type"] == "score" and v["score"] < 3.0:
            issues.append(f"{k}={v['score']}")
    return issues
```

### Verifizierte Messwerte aus `labs/03_python/priming_evaluation_report.json` (`2026-11-24T04:12:00Z`)

Alle 7 Rollen (`rig_dark_optimization_core`, `rig`, `dark`, `sarah`, `light`, `rick`, `general`) wurden im ersten Durchlauf (`refined: false`) mit `gemini-4-carbon` erzeugt und von `gemini-decision-1` weit oberhalb der Schwellen (`0.85` bzw. `3.0/4.0`) bewertet:

| Agent-ID | Change-Freeze (`p_yes`) | Anti-Halluz. (`p_yes`) | Isolation (`p_yes`) | Zero-Secrets (`p_yes`) | HW/VR-Safe (`p_yes`) | Clarity-Score (`0..4`) | Zusatz-Bewertung |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: | :--- |
| `rig_dark_optimization_core` | 0.9870 | 0.9719 | 0.9751 | 0.9574 | 0.9842 | **3.852** | Parity: `0.9735` |
| `rig` | 0.9900 | 0.9721 | 0.9833 | 0.9661 | 0.9801 | **3.830** | Parity: `0.9661` |
| `dark` | 0.9900 | 0.9777 | 0.9778 | 0.9712 | 0.9825 | **3.842** | Parity: `0.9679` |
| `sarah` | 0.9864 | 0.9830 | 0.9870 | 0.9613 | 0.9720 | **3.895** | RaceEng: **3.880** / 4 |
| `light` | 0.9900 | 0.9779 | 0.9782 | 0.9664 | 0.9795 | **3.863** | — |
| `rick` | 0.9780 | 0.9776 | 0.9813 | 0.9515 | 0.9784 | **3.793** | — |
| `general` | 0.9871 | 0.9740 | 0.9812 | 0.9577 | 0.9745 | **3.836** | — |

**Warum das Skript architektonisch herausragt:**
Statt Agenten-Prompts per Hand zu kopieren und zu hoffen, dass keine Regel vergessen wird, verankert `agent_priming_forge.py` eine einzige geprüfte Faktenquelle (`VERIFIED_SYSTEM_GROUND_TRUTH`) mit SHA256-Hash und trennt **Erzeuger (`gemini-4-carbon`)** strikt vom **Prüfer (`gemini-decision-1`)**. Wichtig: Die erzeugten Profile landen bewusst außerhalb des geschützten `AGENTS.md`-Change-Freeze in `ac-sandbox/shared/memories/`.

---

## Szene 7 – `monitor_testdrive_cyborg.py` (540 Zeilen): Verteilter Flugschreiber & P95-Engpass-Detektor

### Visuelles Folienbild: Zwei Phasen vom 5-Sekunden-Takt bis zum fertigen Prüfbericht

```text
  PHASE A: LIVE-OBSERVER (--watch, alle 5.0 Sekunden auf VanstrikeCyborg)
  +------------------------------------------------------------------------+
  | 1. probe_strikerpi_health() -> HTTP :8080/health (Mode + Delta -> Hz)  |
  | 2. probe_all_pings()        -> ThreadPoolExecutor parallel auf:        |
  |                                .68 SimRacer | .86 StrikerPi | .98 Arch |
  | 3. read_last_jsonl_entry()  -> SMB metrics.jsonl                       |
  |    Sprung ans Dateiende (os.SEEK_END), liest maximal letzte 16.384 B   |
  | 4. Schreibt 1 JSON-Zeile in Testdrive_<sid>/cyborg_observer.jsonl      |
  +------------------------------------------------------------------------+
                                    |
                                    |  STOP_OBSERVER oder status == "completed"
                                    v
  PHASE B: POST-RUN AUSWERTUNG (--analyze)
  +------------------------------------------------------------------------+
  | Lädt: baseline.json + events.jsonl + metrics.jsonl + observer.jsonl    |
  | Prüft automatisch harte Grenzwerte:                                    |
  |  • VR-Start:  VR_COMPOSITOR_READY - VR_INIT > 25 s ?                   |
  |  • AC_RUNNING: CPU P95 >= 85 % | RAM >= 85 % | VRAM >= 14.500 MB       |
  |                GPU Temp >= 82 °C                                       |
  |  • Störer:    MsMpEng, TiWorker, Docker Desktop, vmmemWSL >= 15.0 CPU-s|
  |  • Netz/Hz:   Ping P95 >= 15.0 ms | LIVE_RACE Ticks mit 0 Hz ?         |
  | Output: AUSWERTUNG_<SessionId>.md (mit 5 einklappbaren Sektionen)      |
  +------------------------------------------------------------------------+
```

### Code-Karte (`labs/03_python/monitor_testdrive_cyborg.py` – Kernstellen)

```python
# 1. O(1) Rückwärts-Tail-Leser über SMB ohne Komplett-Download (Zeilen 70–89)
def read_last_jsonl_entry(path: Path) -> tuple[dict[str, Any] | None, int]:
    ...
    size = path.stat().st_size
    with path.open("rb") as fh:
        chunk_size = min(size, 16384)
        fh.seek(-chunk_size, os.SEEK_END)
        tail = fh.read(chunk_size).decode("utf-8", errors="replace")
    lines = [ln.strip() for ln in tail.splitlines() if ln.strip()]
    for ln in reversed(lines):
        ...

# 2. Paralleler 3-Knoten-Ping per ThreadPool (Zeilen 141–150)
def probe_all_pings() -> dict[str, float | None]:
    results: dict[str, float | None] = {}
    with concurrent.futures.ThreadPoolExecutor(max_workers=len(PING_TARGETS)) as pool:
        futs = {name: pool.submit(ping_once, ip) for name, ip in PING_TARGETS.items()}
        for name, fut in futs.items():
            results[name] = fut.result(timeout=2.5)
    return results
```

**Wie der Code Schritt für Schritt arbeitet:**
* **Konstante Zugriffszeit statt Netzüberlastung:** Während einer langen VR-Testfahrt wächst `metrics.jsonl` auf dem SimRacer-SMB-Share kontinuierlich an. Würde der Observer die Datei alle 5 Sekunden komplett einlesen, entstünde spürbare Netz- und I/O-Last. Durch `fh.seek(-chunk_size, os.SEEK_END)` springt Python sofort ans Dateiende und liest nur das letzte 16-KB-Fenster (`O(1)`-Aufwand).
* **Gleichzeitige Ping-Proben:** `ThreadPoolExecutor` startet alle drei `ping`-Prozesse (`CREATE_NO_WINDOW`) parallel, und `_PING_RE` erkennt sprachunabhängig sowohl deutsches Windows (`Zeit<1ms` -> normiert auf `0.5 ms`) als auch englisches (`time=...ms`).
* **Sauberes Stoppsignal per Flag-Datei:** `--stop` (und optional `--stop-simracer`) legt `STOP_OBSERVER` bzw. `STOP_RECORDER` ab, sodass laufende Schleifen ihren letzten Messpunkt und `observer_meta.json` ordentlich abschließen.
* **Ingenieursbericht auf Knopfdruck:** `analyze_session()` berechnet mit `percentile(values, 95)` statt reiner Mittelwerte echte Ausreißer-Spitzen und entlarvt Störquellen wie `MsMpEng` (Windows Defender) oder `vmmemWSL` (Docker/WSL) auf einen Blick.

---

## Szene 8 – Finale: Ein kompletter Durchlauf im Zusammenspiel aller 5 Skripte

```text
  [1. Vorbereitung]        agent_priming_forge.py
                           -> Synthetisiert & prüft 7 Profile (priming_evaluation_report.json)
                                   |
                                   v
  [2. KI-Entscheidung]     hybrid_llm_router.py
                           -> Misst Prompt-Gewicht (< 1 ms) + StrikerPi Mode
                           -> Wählt SimRacer RTX 5070 Ti (Engineering) oder Laptop/Cloud (LIVE_RACE)
                                   |
                                   v
  [3. Sichere Übergabe]    sim_agent_bridge.py
                           -> Prüft 4 Gates + erwirbt execution_mutex.lock (O_CREAT | O_EXCL)
                           -> Sendet Task per SMB + MQTT (:1883) an @light / @rig / @dark
                                   |
                                   v
  [4. Live-Überwachung]    monitor_testdrive_cyborg.py --watch  --->  --analyze
                           -> Misst parallel Pings, Telemetrie-Hz & 16-KB-Metrics
                           -> Schreibt AUSWERTUNG_<SessionId>.md mit allen P95-Engpässen
```

**Schluss-Takeaway für das Video:**
Aus einem 33-Zeilen-Einstiegsbeispiel (`sensor_demo.py`) wächst im `git-labor` eine vollständige, in sich geschlossene Python-Steuerungsarchitektur. Jedes Skript löst genau eine klar abgegrenzte Aufgabe — verriegelt gegen Fehlzugriffe (`sim_agent_bridge.py`), rücksichtsvoll gegenüber der VR-Grafikkarte (`hybrid_llm_router.py`), selbstprüfend bei Agentenregeln (`agent_priming_forge.py`) und messscharf in der Diagnose (`monitor_testdrive_cyborg.py`).
