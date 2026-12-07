> **Thema:** Python-Lab-Lernskript (`labs/03_python/`): `@dark` Sandbox-Startbeispiele (`9` Rollen), Freezed-Area-Schnittstellen (§4), Werkzeug-Magazin-Wechsel &amp; SQLite-Schema-v5-Versionierung (`character_versions` + `role_work_journal` FTS5)
> **Autor:** Michael Stürmer
> **Datum:** 05.12.2026 *(Lern- &amp; Praxisdokumentation im `git-labor` Python Lab)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Lab-Navigation &amp; Einordnung (Python Lab &amp; Agenten-System)</b></summary>

**Zentrale:** [📚 Doku-Index](../../Doku/README.md) · [🧪 Python Lab Übersicht](./README.md) · [🐍 Rubrik 03 Python](../../Doku/03_Python_Coding/README.md) · [🤖 08 • `@dark` Sandbox &amp; DB v5](../../Doku/05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)

**Begleitendes Lernmodul &amp; ausführbarer Code:**
- 🐍 **Lauffähiges Lab-Skript:** [`sandbox_roles_freeze_db_lab.py`](./sandbox_roles_freeze_db_lab.py) (`uv run python labs/03_python/sandbox_roles_freeze_db_lab.py`)
- 👉 **[Python-Lab-Lernskript (dieses Dokument)](./LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md)**
- **[Modul 3.5 in `Doku/03_Python_Coding/`](../../Doku/03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md)**

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die **Python-Konzepte hinter der Agenten-Absicherung (`FrozenAgentCore`)** verstehen: unveränderliche `@dataclass(frozen=True)`, kanonisches JSON-Hashing (`sort_keys=True`), selektive Pfad-Whitelistung unter §4 und `try ... finally`-Garantien.
* Nachvollziehen, wie **`path_abstraction.py`** (`{{TOKEN}}`) und **`priming_loader.py`** (`4B`/`9B`/`Cloud` Budgets) Rollen für völlig unterschiedliche Betriebssysteme (Windows Sandbox, Windows Host, Linux StrikerPi/Archibald) portabel halten.
* Den Mechanismus des **Magazin-Werkzeugwechsels (`@contextmanager` / `finally`-LIFO-Revert)** bei strengem GPU-Tool-Budget (`<= 12` bei `qwen3.5:4b`) sauber in Python abbilden können.
* Verstehen, wie **`leitstand_db.py` Schema v5** mit **SQLite WAL**, **Parent-verlinkten JSON-Snapshots (`character_versions`)**, **`difflib.unified_diff`** und **`FTS5 unicode61` (`role_work_journal_fts`)** eine gemeinsame Versions- und Wissensdatenbank für `@dark` und `@general-sim` bildet.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Überblick: Wie die 9 Sandbox-Rollen, §4-Freeze und SQLite v5 zusammenspielen</summary>

```mermaid
flowchart LR
    EX["9 Start-Examples (JSON + Playbooks)"] --> DOJO["dark_character_dojo.py"]
    DOJO --> CORE["FrozenAgentCore + §4-Guards"]
    CORE -->|"finally: Auto-Revert & Wipe"| SAFE["Stammsystem unveraendert"]
    DOJO -->|"HTTP + HMAC-SHA256"| API["StrikerPi :8080 (/api/leitstand/*)"]
    API --> DB["leitstand.db Schema v5"]
    DB --> VER["character_versions (Rev + Parent + Diff)"]
    DB --> JRN["role_work_journal + FTS5 (@dark + @general-sim)"]
```

Alle `9` aktuell definierten Rollen (`leitstand_commander`, `qa_orchestrator`, `vr_rig_specialist`, `sandbox_validator`, `pitwall_race_engineer`, `edge_infra_guardian`, `cm_track_architect`, `setup_and_preset_qa`, `telemetry_diagnostics_specialist`) liegen in der Sandbox unter [`start_examples/`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/README.md) mit je einem Snapshot (`roles/<id>.example.json`) und Test-Prompts vor.

</details>

<details>
<summary>1.2 Konzept A: Typsichere Rollenprofile &amp; <code>{{TOKEN}}</code>-Portabilität</summary>

Wie schon in [`sensor_demo.py`](./sensor_demo.py) werden Stammdaten in `character_model.py` (`AgentCharacter`) bzw. im Lab-Skript [`sandbox_roles_freeze_db_lab.py`](./sandbox_roles_freeze_db_lab.py) unveränderlich gekapselt (`@dataclass(frozen=True)`):
* **Warum keine harten Pfade (`C:\Users\Mike\...`) in Rollen-JSONs?**
  Dasselbe Profil muss in der Sandbox (`\\host.lan\Data\...`), auf SimRacer (`C:\ac-sandbox\shared\...`), auf StrikerPi (`/opt/general-sim/...`) und auf Archibald (`/home/archibald/ac-pitwall/...`) funktionieren.
* **`path_abstraction.py` + `HARDCODED_PATH_RE`:** Beim Entwickeln prüft ein Regex-Lint auf harte Laufwerkspfade (`portability_lint_warnings`), ersetzt sie durch `{{SHARED_ROOT}}`, `{{DOC_ROOT}}` oder `{{AC_ROOT}}` und löst sie erst zur Laufzeit anhand von `target_host` auf.

</details>

<details>
<summary>1.3 Konzept B: §4 Change-Freeze als deterministische Guard-Funktion in Python</summary>

In der Automatisierungstechnik entscheidet nicht der „gute Wille“ eines Bedieners über die Maschinensicherheit, sondern eine **mehrstufige Verriegelungskette**. Genau so arbeitet `agent_core_framework.py` zusammen mit `antigravity_safety_policies.py`:

```python
# Vereinfachtes Kernprinzip (siehe sandbox_roles_freeze_db_lab.py -> check_freeze_access):
if is_immutable_core(path) or is_ro_original_mount(path):
    return False, "BLOCKED"  # greift IMMER - selbst bei aktivem Workshop-Lock!
if agent == "dark" and host == "sandbox" and role_locked_in_editing and "/agents/dark/workshop/" in path:
    return True, "ALLOWED"   # einziges erlaubtes Arbeitsfenster unter §4
```

* **`IMMUTABLE_CORE_FILENAMES` (`19` Dateien):** `AGENTS.md`, `*.agent.md`, `agents/core/*.py`, `dark_character_dojo.py`, `leitstand.db`, `character_manifest.sha256.json` usw. bleiben **ausnahmslos** schreibgeschützt.
* **`workshop_role_locks.json`:** Setzt `@dark` eine Rolle via `workshop-begin` auf `'In Bearbeitung'`, sperrt `character_model.py` sofort alle produktiven Host-Agenten (`role_in_editing_locked`) und erlaubt Änderungen ausschließlich im Sandkasten-Arbeitsordner.

</details>

<details>
<summary>1.4 Konzept C: Werkzeug-Magazin-Wechsel &amp; garantiert sicherer <code>finally</code>-Rückbau</summary>

Lokale `qwen3.5:4b`-Modelle werden ab `> 12` aktiven Tool-Schemas unzuverlässig bzw. sprengen den GPU-Kontext (RTX 5060 `8 GB`). Deshalb trennt `toolbox.json` zwischen **`active`** (`<= 12`) und **`standby`**.
In Python wird der dynamische Nachladevorgang (`scoped_tool_magazine` in [`sandbox_roles_freeze_db_lab.py`](./sandbox_roles_freeze_db_lab.py) bzw. `_request_tool_from_general_sim` + `finally` in `agent_ollama_tool_runtime.py`) als **`@contextmanager` mit `try ... finally`** umgesetzt:
1. Bei vollem `12`-er Magazin wird ein aktuelles Tool sauber ausgelagert (`evicted -> standby`) und genau das benötigte Tool aktiviert (`standby -> active`).
2. Nach Task-Ende — **selbst bei Exceptions oder Tool-Fehlern** — stellt der `finally`-Block exakt die ursprüngliche Reihenfolge (LIFO-Revert) wieder her.

</details>

<details>
<summary>1.5 Konzept D: SQLite WAL, unveränderliche Versionierung (<code>difflib</code>) &amp; FTS5-Journal (Schema v5)</summary>

In [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) (Schema **v5**) dokumentieren und versionieren `@dark` und `@general-sim` gemeinsam jede Änderung über zwei verknüpfte Tabellen:
1. **`character_versions`:** Speichert je Revision einen kanonischen Snapshot (`json.dumps(..., sort_keys=True)` + `SHA-256`), `parent_version_id`, `is_current` und den per `difflib.unified_diff(...)` berechneten Vergleich zur Vorgängerversion.
2. **`role_work_journal` + `role_work_journal_fts`:** Gemeinsames Markdown-Logbuch mit SQLite **`FTS5` (`tokenize='unicode61'`)**, sodass Umlaute, Modellnamen (`qwen3.5:4b`) und Fachbegriffe (`Magazin-Swap`, `Lanczos`) in Millisekunden über `bm25()`-Ranking gefunden werden.
3. **Kryptografische Integrität (`leitstand_auth.py`):** Signierte Requests und das `character_manifest.sha256.json` nutzen **`hmac.new(..., hashlib.sha256)`** und zeitkonstanten Vergleich via **`hmac.compare_digest`**, niemals Klartext-Secrets in Skripten oder Datenbanken.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Praxis-Lauf (lokal, sicher in Temp-DB):** Führe im Terminal `uv run python labs/03_python/sandbox_roles_freeze_db_lab.py` aus und überprüfe alle fünf JSON-Abschnitte (`token_resolution`, `freeze_interlock_verified`, `magazine_swap_lifo_reverted`, `sqlite_v5_demo`, `hmac_canonical_verified`).
2. **Code-Erweiterung:** Ergänze in `sandbox_roles_freeze_db_lab.py` bei `scoped_tool_magazine` einen absichtlichen `RuntimeError("Simulierter Tool-Absturz")` innerhalb des `with`-Blocks (abgefangen außerhalb mit `try/except`) und beweise, dass `active` trotzdem wieder exakt `12` Tools inklusive `tool_11` enthält.
3. **FTS5-Abfrage üben:** Erweitere `run_sqlite_v5_demo` um einen dritten Journaleintrag von `@dark` (`entry_type='software_lab'`, `title='uv und Python 3.11.9 KN5 Test'`) und frage gezielt nur Einträge mit `author_agent = '@dark'` über `role_work_journal_fts MATCH '"Python"'` ab.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Ausführbares Lab-Skript:** [`sandbox_roles_freeze_db_lab.py`](./sandbox_roles_freeze_db_lab.py)
* **Python Lab Übersicht &amp; Schwester-Modul:** [`labs/03_python/README.md`](./README.md) · [`Doku/03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md`](../../Doku/03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md) · [`Doku/03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md`](../../Doku/03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md)
* **Agenten-Doku &amp; Live-Implementierung:** [`Doku/05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md`](../../Doku/05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md) · [`HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md)
* **Live-Produktionscode:** [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) · [`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py) · [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py) · [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`labs/03_python/` · `@dataclass(frozen=True)` · `{{TOKEN}} Regex-Lint` · `check_freeze_access` · `@contextmanager + finally` · `SQLite WAL + FTS5 unicode61` · `difflib.unified_diff` · `hmac.compare_digest` · `Schema v5`

* **Merksatz 1 (Python als Verriegelungslogik):** Unveränderliche `@dataclass`-Typen, deterministisches Canonical-JSON und `try ... finally`-Kontextmanager übertragen bewährte SPS-Interlocks 1:1 in wartbaren Python-Code.
* **Merksatz 2 (Nachvollziehbare Weiterentwicklung):** `character_versions` hält die vollständige Snapshot-Ahnenreihe inklusive `difflib`-Vergleich fest, während `role_work_journal_fts` das Wissen von `@dark` und `@general-sim` sofort per Volltextsuche zugänglich macht.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
