> **Thema:** Python-Architektur der `@dark`-Sandbox (`9` Start-Examples), Freezed-Area-Schnittstellen (§4), Magazin-Swaps (`finally`) &amp; SQLite-Schema-v5-Versionierung (`character_versions` + `role_work_journal_fts`)
> **Autor:** Michael Stürmer
> **Datum:** 05.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (03 Python)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 03 Python](./README.md) · **Vorheriges:** [⬅️ 04 • Python-Labor &amp; Skript-Architektur](./04_python-labor-skripte-architektur-und-datenfluss.md) · **Agenten-Praxis:** [🤖 08 • `@dark` Sandbox &amp; DB v5](../05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)

**Alle Module in `03_Python_Coding/`:**
- [01 • Python Setup: uv, .venv, Pylance &amp; Notebooks](./01_python-setup-uv-venv-und-notebooks.md) · `.ipynb`
- [02 • Google GenAI SDK (google-genai) &amp; Interactions API](./02_gemini-api-python-sdk-und-interactions.md)
- [03 • Automatisierung, Datenanalyse &amp; pytest](./03_python-automatisierung-datenanalyse-und-tests.md) · `sensor_demo.py`
- [04 • Python-Labor &amp; Skript-Architektur (labs/03_python)](./04_python-labor-skripte-architektur-und-datenfluss.md) · [Lab-README](../../labs/03_python/README.md)
- 👉 **[05 • Sandbox-Rollen, §4-Freeze-Code &amp; SQLite-Versionierung (v5)](./05_sandbox-rollen-freeze-und-sqlite-versionierung.md)** *(aktuell)* · [`sandbox_roles_freeze_db_lab.py`](../../labs/03_python/sandbox_roles_freeze_db_lab.py)

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die Python-Architektur hinter [`run_sandbox_role_examples.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/run_sandbox_role_examples.py), [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py), [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) und [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) anhand des kompakten Lernmoduls [`sandbox_roles_freeze_db_lab.py`](../../labs/03_python/sandbox_roles_freeze_db_lab.py) sicher durchdringen.
* Verstehen, wie Python `@dataclass(frozen=True)`, `@contextmanager`/`try...finally`, `pathlib`, Regex-Portabilitäts-Linting, `difflib.unified_diff`, `hmac` und SQLite **WAL + FTS5** praxisnah ineinander greifen.
* Selbstständig neue Rollen-Snapshots testen, Diffs berechnen und Arbeitsjournal-Abfragen mit `sqlite3` schreiben.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Vom Lern-Lab (`labs/03_python/sandbox_roles_freeze_db_lab.py`) zum Produktivcode</summary>

Das neue Übungsmodul [`sandbox_roles_freeze_db_lab.py`](../../labs/03_python/sandbox_roles_freeze_db_lab.py) plus zugehöriges [Lab-Lernskript (`LERNSKRIPT_...md`)](../../labs/03_python/LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md) isoliert die fünf wichtigsten Python-Muster der `@dark`-Werkstatt in **ca. `240` Zeilen ohne Produktiv-Side-Effects** (lauffähig per `uv run python labs/03_python/sandbox_roles_freeze_db_lab.py`):

| Lektion im Lab-Skript | Python-Sprachmittel | Produktiv-Gegenstück im Verbund |
| :--- | :--- | :--- |
| **1. Rollen &amp; Token-Pfade** | `@dataclass(frozen=True)`, `re.compile`, `dict` Host-Profile | [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py), [`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py) |
| **2. §4-Freeze-Interlock** | Pfad-Normalisierung (`\` &rarr; `/`), Positiv-/Negativ-Tupel | [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py), [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) |
| **3. Magazin-Werkzeugwechsel** | `@contextmanager` + `try ... finally` LIFO-Revert | [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) |
| **4. Versionierung &amp; Journal** | `sqlite3` WAL, `json.dumps(sort_keys=True)`, `difflib.unified_diff`, `FTS5 unicode61` + `bm25()` | [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) (`Schema v5`), [`general_sim_terminal.py`](../../../strikerpi-hub/general-sim/general_sim_terminal.py) |
| **5. Manifest-Signatur** | `hashlib.sha256`, `hmac.new`, `hmac.compare_digest` | [`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py) |

</details>

<details>
<summary>1.2 Python-Pattern: Ausnahmefester Rückbau (Auto-Revert) über <code>try ... finally</code> &amp; Kontextmanager</summary>

Sowohl der Charakterwechsel in [`FrozenAgentCore`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) (`on_task_started` &rarr; `finally: on_task_finished`) als auch der Magazin-Werkzeugwechsel (`scoped_tool_magazine` in [`sandbox_roles_freeze_db_lab.py`](../../labs/03_python/sandbox_roles_freeze_db_lab.py)) verzichten bewusst auf „Rücksetzen am Ende des Happy-Paths“. Stattdessen steht der Rückbau immer im **`finally`-Block**:
* Tritt bei einem LLM-Tool-Call ein Timeout, Schemafehler oder Policy-Block auf, werden temporär eingewechselte Standby-Tools und ausgeliehene Tauschberufe trotzdem deterministisch zurückgerollt.
* Bei `leitstand_db.py` Schema **v5** bleibt zusätzlich jede Version als unveränderliche Zeile in `character_versions` bestehen (`is_current` wandert lediglich atomar zur aktiven Revision).

</details>

<details>
<summary>1.3 Python-Pattern: SQLite WAL, FTS5-Volltextsuche (<code>bm25</code>) &amp; <code>difflib</code> in <code>leitstand_db.py</code></summary>

[`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) zeigt produktiv, wie man mit reiner Python-Standardbibliothek (`sqlite3`, `difflib`, `uuid`, `hashlib`) saubere Datenbank-Migrationen (`schema_migrations` `v1 -> v5`) baut:
1. **Idempotente Migration (`init_db`):** `PRAGMA table_info(character_profiles)` prüft fehlende Spalten (`current_revision`, `current_version`, `last_version_id`) vor `ALTER TABLE`, legt `character_versions` samt `UNIQUE(character_id, revision_num)` an und füllt für Rollen ohne Historie atomar Revision `1` (`v1.0.0`).
2. **Transaktionale FTS5-Synchronisation (`_insert_journal_entry_conn`):** Jeder Eintrag von `@dark` oder `@general-sim` wird innerhalb derselben SQLite-Transaktion in `role_work_journal` **und** `role_work_journal_fts` (`tokenize='unicode61'`) geschrieben.
3. **Sicheres Query-Escaping (`_safe_fts_query`):** Benutzersuchen werden tokenweise in Anführungszeichen gekapselt (`"tok1" "tok2"`), sodass Satzzeichen in Modellnamen (`qwen3.5:4b`) oder Bindestriche (`Magazin-Swap`) keine SQLite-FTS5-Syntaxfehler auslösen.

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Lab-Selbstcheck starten:** Führe `uv run python labs/03_python/sandbox_roles_freeze_db_lab.py` aus und vergleiche die berechnete `canonical_sha256`-Ausgabe mit dem `character_manifest.sha256.json`-Aufbau in `leitstand_auth.py`.
2. **Unit-Test-Aufbau nachvollziehen:** Lies `test_schema_v5_character_versions_and_joint_work_journal` in [`test_leitstand_db.py`](../../../strikerpi-hub/general-sim/test_leitstand_db.py) und führe `python -m unittest discover -s ..\strikerpi-hub\general-sim -p "test_*.py" -v` aus.
3. **Start-Examples Code lesen:** Analysiere in [`run_sandbox_role_examples.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/run_sandbox_role_examples.py), wie `cmd_prime_preview` und `cmd_train` die Isolations- und Budgetgrenzen für alle `9` Rollen programmatisch prüfen.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Lab 03 Lernpaket:** [`labs/03_python/README.md`](../../labs/03_python/README.md) · [`LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md`](../../labs/03_python/LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md) · [`sandbox_roles_freeze_db_lab.py`](../../labs/03_python/sandbox_roles_freeze_db_lab.py)
* **Agenten-Handbuch (Rubrik 05):** [`08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md`](../05_Agents/08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md) · [`HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md)
* **Produktivcode:** [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) · [`test_leitstand_db.py`](../../../strikerpi-hub/general-sim/test_leitstand_db.py) · [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py)
* **Python Standard Library:** [`sqlite3`](https://docs.python.org/3/library/sqlite3.html) · [`difflib`](https://docs.python.org/3/library/difflib.html) · [`contextlib`](https://docs.python.org/3/library/contextlib.html) · [`hmac`](https://docs.python.org/3/library/hmac.html)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Modul 3.5` · `sandbox_roles_freeze_db_lab.py` · `@dataclass(frozen=True)` · `@contextmanager finally` · `SQLite WAL + FTS5` · `bm25()` · `difflib.unified_diff` · `canonical JSON SHA-256` · `HMAC-SHA256`

* **Merksatz 1 (Lernbar isoliert):** `sandbox_roles_freeze_db_lab.py` bildet die Schutz-, Tausch- und SQLite-v5-Mechanismen des gesamten 5-Knoten-Agentenverbunds in reiner Python-Standardbibliothek lokal im Temp-Verzeichnis ab.
* **Merksatz 2 (Clean State durch `finally` &amp; WAL):** Ressourcen-Tausch (`finally`-LIFO-Revert) und Wissens-Persistenz (`character_versions` + `role_work_journal_fts`) trennen flüchtige Laufzeit sauber von dauerhafter Historie.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
