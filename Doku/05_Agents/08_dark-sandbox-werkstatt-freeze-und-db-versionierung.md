> **Thema:** `@dark` Sandbox-Werkstatt (`ac-win11-sandbox`): Charakterrollen als Start-Examples, Schnittstellen zur Freezed-Area (§4), Tool-Budgets (4B/9B), Kommunikations-/Doku-Kern, Werkzeug- &amp; Rollenwechsel-Mechanik &amp; `leitstand.db` Schema **v5**
> **Autor:** Michael Stürmer
> **Datum:** 06.12.2026 *(Praxis-Leitfaden für `git-labor`, `assetto-corsa-content` &amp; `strikerpi-hub`)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ 07 • Charakterbereiche primen, erstellen &amp; verteilen](./07_charakterbereiche-primen-erstellen-und-verteilen.md) · **Python Lab:** [🐍 05 • Python-Architektur (Sandbox, §4 &amp; SQLite v5)](../03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md)

**Verwandte Grundlagen &amp; Live-Material (`05_Agents/` &amp; Lab):**
- [07 • Charakterbereiche primen, erstellen &amp; verteilen](./07_charakterbereiche-primen-erstellen-und-verteilen.md)
- 👉 **[08 • `@dark` Sandbox-Werkstatt, Freezed-Area &amp; DB-Versionierung (dieses Handbuch)](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)** *(aktuell)*
- [Sandbox-Master direkt für `@dark`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md) · [`start_examples/`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/README.md)
- [🐍 Python Lab Lern-Skript &amp; Doku (`labs/03_python/`)](../../labs/03_python/LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Alle **`9` aktuell erstellten Charakterrollen** (`6` Stammrollen + `3` Tauschrollen) über [`start_examples/`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/README.md) direkt in `ac-win11-sandbox` laden, testen und isoliert verifizieren.
* Alle **8 Schnittstellen zur „Freezed Area“** (`FrozenAgentCore`, §4 Change-Freeze, `:ro`-Mounts, `IMMUTABLE_CORE_*`, HMAC-Manifest v2) unterscheiden und wissen, wie der selektive Werkstatt-Lock `'In Bearbeitung'` (`workshop_role_locks.json` über `resolve_workshop_locks_path` in [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py)) funktioniert.
* Rollen im Zusammenspiel aus **Software (`AcademyLab`)**, **Werkzeugen (`toolbox.json` Budget 12/20 + Standby-Magazin)** und **LLMs (`qwen3.5:4b`, `qwen3.5:9b`, Gemini MCP Doku)** unter §4 sauber entwickeln und primen.
* **Werkzeug- &amp; Rollenwechsel** über [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) (`select_tools_for_character`), [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) (`_activate_character_standby_tools`) und [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) im **4B- (`max 12`)** vs. **9B- (`max 20`) Budget** exakt verstehen und sicher anwenden.
* Gemeinsame Entwicklungsarbeit zwischen `@dark` und `@general-sim` über **Schema v5** (`character_versions` + `role_work_journal` mit FTS5) lückenlos versionieren und dokumentieren.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Sandbox Start-Examples für alle 9 Charakterrollen (<code>agents/dark/start_examples/</code>)</summary>

In der Docker-Sandbox (`\\host.lan\Data\agents\dark\start_examples\`, Master: `C:\ac-sandbox\shared\agents\dark\start_examples\`) liegen alle `9` existierenden Profile als direkt ausführbare Startbeispiele ([`examples_manifest.json`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/examples_manifest.json) + `roles/<cid>.example.json` + [`run_sandbox_role_examples.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/run_sandbox_role_examples.py)):

| # | `character_id` | Typ | Default-Agent | Erlaubte Hosts | Priming &amp; Playbook | Sandbox-Ausführungsmodus |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| 1 | `leitstand_commander` | Stammrolle | `general-sim` | `strikerpi, cyborg, simracer` | `host/general/priming_profile.json` | Airgapped Host-Simulation |
| 2 | `qa_orchestrator` | Stammrolle | `light` | `simracer, cyborg` | `host/light/priming_profile.json` | Airgapped Host-Simulation |
| 3 | `vr_rig_specialist` | Stammrolle | `rig` | `simracer` | `host/rig/priming_profile.json` + [`vr_frametime_diagnostics.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vr_frametime_diagnostics.md) | Airgapped Host-Simulation |
| 4 | `sandbox_validator` | Stammrolle | `dark` | `sandbox, ac-sandbox` | `sandbox/priming_profile.json` | Nativ in `ac-win11-sandbox` |
| 5 | `pitwall_race_engineer` | Stammrolle | `sarah` | `archibald, cyborg` | `host/sarah/priming_profile.json` + [`pitwall_race_engineer.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/pitwall_race_engineer.md) | Airgapped Host-Simulation |
| 6 | `edge_infra_guardian` | Stammrolle | `rick` | `strikerpi` | `host/rick/priming_profile.json` | Airgapped Host-Simulation |
| 7 | `cm_track_architect` | Tauschrolle | `""` | `simracer, sandbox, ac-sandbox, cyborg` | `sandbox/priming_profile.json` + [`cm_track_architect.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/cm_track_architect.md) | Hybrid (Sandbox + Host) |
| 8 | `setup_and_preset_qa` | Tauschrolle | `""` | `sandbox, ac-sandbox, simracer` | `sandbox/priming_profile.json` + [`setup_preset_qa.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/setup_preset_qa.md) | Hybrid (Sandbox + Host) |
| 9 | `telemetry_diagnostics_specialist` | Tauschrolle | `""` | `simracer, cyborg` | `host/rig/priming_profile.json` | Airgapped Host-Simulation |

```powershell
# Im Sandbox-Gast (ssh ac-sandbox):
python \\host.lan\Data\agents\dark\dark_character_dojo.py examples-list
python \\host.lan\Data\agents\dark\start_examples\run_sandbox_role_examples.py --role all
python \\host.lan\Data\agents\dark\start_examples\run_sandbox_role_examples.py --role cm_track_architect --test-swaps --record-journal
```

</details>

<details>
<summary>1.2 Die 8 Schnittstellen zur „Freezed Area“ (§4 Change-Freeze, Locks &amp; <code>:ro</code>)</summary>

Das Einfrieren der Agenten-Infrastruktur schützt Produktivsysteme wie in einer SPS-Sicherheitsverriegelung über **mehrere unabhängige Ebenen**:

1. **[`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py):** `FrozenAgentCore`, `CHANGE_FREEZE_FILENAMES`, `IMMUTABLE_CORE_FILENAMES` (`19` Dateinamen), `is_sandbox_workshop_freeze_lifted(...)` (hebt §4 ausschließlich innerhalb der Sandbox für `@dark` und ausschließlich unter `agents/dark/workshop/<cid>/...` bei aktivem Lock auf) sowie `run_task_scoped(...)` inkl. `finally`-Auto-Revert + Wipe.
2. **[`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py):** `AgentCharacter`, `IN_EDITING_STATES`, `load_workshop_role_locks()`, `verify_character_catalog_integrity()`, `load_character_catalog()`. Blockiert alle übrigen Agenten (`@light`, `@rig`, `@sarah`, `@rick`), solange eine Rolle `'In Bearbeitung'` trägt (`role_in_editing_locked`).
3. **[`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py):** `build_agent_safety_policies()` (`PreToolCall`-Hooks) blockiert Mutationen auf `:ro`-Mounts (`D:\Original_AC_Tracks`, `Original_AC_*`), prüft VR-Invarianten (`SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`), Live-Race-Sperren und Zero-Secret.
4. **[`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py):** `build_modular_priming()` erzwingt Modell-Budgets (`compact_4b`: `700+1800`, `medium_9b`: `1000+3000`, `full_cloud`: `1400+6600`), `_CORE_HEADING_MARKERS` und `per_bullet_cap=265`.
5. **[`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py):** `HOST_PATH_PROFILES` (`12` `{{TOKEN}}`-Platzhalter wie `{{SHARED_ROOT}}`, `{{AC_ROOT}}`, `{{DOC_ROOT}}`), `lint_portable_paths()`, `abstract_host_paths_to_tokens()`.
6. **[`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py):** HMAC-SHA256-Signatur (`sign_leitstand_request`, `compute_manifest_hmac`, `compute_character_canonical_sha256`).
7. **Lock-Datei `agents/general-SIM/workshop_role_locks.json` ([`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) &rarr; `_sync_workshop_locks_to_simracer`):** Von StrikerPi per SSH auf SimRacer gespiegelter Laufzeit-Lock-Zustand.
8. **[`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py):** Laufzeit-Router für `toolbox.json`, automatisches Standby-Swap &amp; LIFO-Revert.

> **Immer unveränderlich (auch bei aktivem `'In Bearbeitung'`-Lock):** `AGENTS.md`, `*.agent.md`, `*.instructions.md`, `SKILL.md`, `*.code-workspace`, `agents/core/*.py`, `dark_character_dojo.py`, `antigravity_safety_policies.py`, `light_verifier.py`, `agent_ollama_tool_runtime.py`, `character_manifest.sha256.json`, `/opt/general-sim/data/leitstand.db`, `leitstand_api.token` sowie alle `:ro` AC-Originalmounts.

</details>

<details>
<summary>1.3 Entwicklung mit Software, Tools &amp; LLMs sicher unter §4 Primen</summary>

1. **Software-Labor (`dark_academy_software.py`):** Paketinstallation läuft ausschließlich isoliert in der Sandbox nach `C:\Users\Docker\AcademyLab` (`academy_state.json`; installiert u. a. `git`, `vscode`, `uv`, `python 3.11.9`, `node`, `7zip`, `sqlite`). Jeder Software-Einsatz kann direkt mit `entry_type='software_lab'` ins DB-Journal gebucht werden.
2. **Tools &amp; Magazin-Budget (`toolbox.json`):** `qwen3.5:4b` (RTX 5060) erlaubt maximal **`12` aktive Tools** (`@dark` liegt exakt bei `12 active / 11 standby`), `qwen3.5:9b` (RTX 5070 Ti) maximal `20`. Zusatzwerkzeuge liegen in `standby` und werden bei Bedarf per Magazin-Wechsel temporär aktiviert (`finally`-LIFO-Revert).
3. **LLM-Auswahl &amp; Portables Priming:**
   - `ollama_router.py` steuert `qwen3.5:4b` (`compact_4b`, `thinking=False`) vs. `qwen3.5:9b` (`medium_9b`, `keep_alive=-1`).
   - Aktuelle Gemini-SDK-Referenzen (`google-genai`) liest `@dark` Zero-Secret &amp; Read-Only über `dark_gemini_mcp_tool.py` (`query_gemini_docs`).
   - Portabilitätsprüfung vor jeder Abgabe: `dark_character_dojo.py export-portable --input ... --lint-only` (`0` Warnings Ziel).
4. **Werkstatt-Zyklus:** `workshop-begin` &rarr; Bearbeitung ausschließlich unter `workshop/<cid>/working/` &rarr; `workshop-test` &rarr; `workshop-submit` (`geprimed &amp; getestet`) &rarr; Dual-Gate (User + `@General Cyborg`) &rarr; `workshop-queue-sync` / `/api/leitstand/workshop/complete` (HMAC-v2 + Lock-Entfernung).

</details>

<details>
<summary>1.4 Werkzeug- &amp; Rollenwechsel mit <code>@general-sim</code> &amp; <code>leitstand.db</code> testen</summary>

* **Rollenwechsel (`character_swap_audit`):**
  1. Dry-Run Positivtest: `POST /api/leitstand/characters/request` (`agent="dark"`, `host_node="sandbox"`, `dry_run=true`) prüft `approval_status`, Lock-Freiheit und Kompatibilität.
  2. Negativtest: Derselbe Request für einen produktiven Host-Agenten auf fremdem Host (`agent="rick"`, `requested_character_id="vr_rig_specialist"`, `host_node="strikerpi"`) muss `host_incompatible_blocked` liefern; während `'In Bearbeitung'` muss `role_in_editing_locked` greifen.
  3. Live-Scoped-Swap + LIFO-Revert: `dry_run=false` &rarr; `POST /api/leitstand/characters/revert` (`reason="task_completed"`) &rarr; Kontrolle per `GET /api/leitstand/characters/audit`.
* **Werkzeugwechsel (`tool_swap_audit`):**
  1. Magazin-Request: `POST /api/leitstand/tools/request` (`auto_swap_if_full=true`) bzw. expliziter Tausch `POST /api/leitstand/tools/swap` (`activate_tool`, `deactivate_tool` unter Wahrung des `12`-Tool-Budgets).
  2. Rückbau &amp; Kontrolle: `POST /api/leitstand/tools/revert` + `GET /api/leitstand/tools/audit` bzw. isoliert in der Sandbox über `dark_character_dojo.py train`.

</details>

<details>
<summary>1.5 Datenbank-Struktur Schema v5: Versionierung &amp; Arbeitsjournal (<code>leitstand.db</code>)</summary>

Umgesetzt in [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py), [`general_sim_terminal.py`](../../../strikerpi-hub/general-sim/general_sim_terminal.py) und [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py):

1. **`character_versions` + `character_profiles.current_revision / current_version / last_version_id`:**
   - Jede Rolle erhält beim Schema-v5-Init automatisch Baseline `v1.0.0` (Revision `1`, `is_current=1`).
   - Jede Aktivierung (`workshop_complete_activation`) erzeugt atomar die nächste unveränderliche Version (`v1.0.1`, …) mit `parent_version_id`, `canonical_sha256`, `bundle_sha256`, `character_snapshot_json`, `skills_snapshot_json`, `toolbox_snapshot_json`, `diff_from_parent` und `release_notes`.
2. **`role_work_journal` + `role_work_journal_fts` (SQLite FTS5 `unicode61`):**
   - Gemeinsame Dokumentationsdatenbank für `@dark` und `@general-sim` (`design_note`, `priming_tuning`, `software_lab`, `tool_swap_test`, `role_swap_test`, `llm_eval`, `sandbox_test`, `verification_note`, `release_summary`, `freeze_audit`, `rollback_note`).
   - `workshop_submit_primed_and_tested` bucht automatisch je einen Eintrag von `@dark` (`sandbox_test`) und `@general-sim` (`verification_note`); `workshop_complete_activation` bucht `release_summary` direkt auf die neue `version_id`.
3. **Schnittstellen-Übersicht:**

| Aktion | `@dark` Sandbox Dojo | `@general-sim` Terminal / CLI | StrikerPi Pitwall API (`:8080`) |
| :--- | :--- | :--- | :--- |
| Versionen listen | `role-versions --character <cid>` | `db versions [cid]` | `GET /api/leitstand/roles/versions` |
| Version diffen | `role-version-diff --from-version <v1> --to-version <v2>` | `db version-diff <v1> <v2>` | `GET /api/leitstand/roles/versions/diff` |
| Journal schreiben | `journal-log --character <cid> --title "..."` *(inkl. Offline-Queue)* | `db doc-add <cid> <type> <title> \| <sum>` | `POST /api/leitstand/roles/journal` |
| Journal durchsuchen | `journal-list --q <Suchbegriff>` | `db doc-search <Suchbegriff>` | `GET /api/leitstand/roles/journal?q=...` |

</details>

<details>
<summary>1.6 Mechanik des Werkzeug- &amp; Rollenwechsels: 4B vs. 9B Budgets, Kommunikations-/Doku-Kern &amp; Swap-Matrix</summary>

Wie viele Werkzeuge ein Agent in einem Task tatsächlich sieht — und wie sich ein **Werkzeugwechsel** (Standby-Aktivierung) vom **Rollenwechsel** (`AgentCharacter`-Swap) unterscheidet — steuert deterministisch [`FrozenAgentCore.select_tools_for_character()`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) im Zusammenspiel mit [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py).

### 1. Harte Modell-Budgets (`4B` vs. `9B` vs. `Gemini Cloud`)

| Ausführungspfad | Profil-Tier | Max. aktive Tools | Standby-Tools direkt sichtbar? | Priming-Budget (`core + skill`) | `thinking` &amp; Zweck |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **`qwen3.5:4b`** (`Cyborg` RTX 5060) | `compact_4b` | **`12`** | Nein (`include_standby=false`) | **`700 + 1.800`** Zeichen | `false` — VS Code &amp; `LIVE_RACE`-Failover |
| **`qwen3.5:9b`** (`SimRacer` RTX 5070 Ti) | `medium_9b` | **`20`** | Nein (`include_standby=false`) | **`1.000 + 3.000`** Zeichen | `null` (auto) — Produktivbetrieb `@rig` / `@light` / `@dark` |
| **`gemini-3.8-flash`** (`Hybrid Cloud`) | `full_cloud` | **`64`** | Ja (`include_standby=true`) | **`1.400 + 6.600`** Zeichen | `@dark`-Web-Recherche (`google_search`) &amp; Cloud-Analyse |

*Wichtige Sicherheitsregel:* Auch auf `9B` (`max 20`) bleiben Werkzeuge im Status `standby` standardmäßig **unsichtbar** (`include_standby_tools=false`) und kosten somit weder Kontext-Tokens noch verursachen sie Fehl-Tool-Calls. Sie werden nur dann aktiv in den Pool gezogen, wenn ein konkreter **Werkzeug- oder Rollenwechsel** sie anfordert.

### 2. Gemeinsame Pflicht-Tools für Dokumentation &amp; Kommunikation

Damit keine Rolle im Rollenwechsel „blind“ (ohne Handbuch) oder „stumm“ (ohne Meldeweg an den Leitstand) wird, erzwingt `select_tools_for_character()` einen zweistufigen Kern:

1. **Universeller `2`-Tool-Pflicht-Kern (in jeder Rolle automatisch injiziert):**
   * **`lookup_system_docs`** — Einheitliche Dokumentations-Schnittstelle ([`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py)) über `git-labor/Doku`, Memories und Konfig-Index; wird per Code in `allowed_ids` ergänzt, falls es in einer Zielrolle fehlt.
   * **`report_capability_gap`** — Einheitlicher Eskalations- und Feedback-Kanal an den Leitstand (`leitstand.db`); steht in allen `11/11` Charakterprofilen und in sämtlichen Host-Toolboxes.
2. **Host-gebundene Kommunikations- &amp; Protokoll-Tools (bleiben beim Rollenwechsel erhalten):**
   * **`@light` (`4` Comms-/Protokoll-Tools):** `verify_worker_result`, `delegate_to_rig`, `delegate_to_dark`, `export_leitstand_protocol`.
   * **`@general-sim` (`2`):** `query_leitstand_protocol`, `review_missing_tools_digest`.
   * **`@dark` (`3` Werkstatt-Tools):** `workshop_set_role_editing`, `workshop_test_and_submit_role`, `workshop_apply_released_role`.
   * **`@sarah` / `@rick`:** `live_race_coach_and_tts` (`:8092` VR-Boxenfunk) bzw. `edge_relay_and_mqtt_status` (`:1883` / `:8080`).

### 3. Wie Werkzeugwechsel &amp; Rollenwechsel technisch zusammenarbeiten

Beim Task-Start mit aktiver Rolle laufen drei exakte Schritte ab:

```text
[1] Charakter-Tausch (on_task_received -> request_character_swap)
      └─ Prüft: allowed_hosts, approval_status == "approved", kein Lock 'In Bearbeitung'
[2] Tool-Magazin-Aktivierung (_activate_character_standby_tools)
      └─ Steht ein benötigtes Tool der Zielrolle noch auf 'standby', aktiviert
         General SIM es temporär (auto_swap_if_full=true). Ist das 4B-Budget
         (12 Tools) bereits voll, werden hinterste Stammtools per LIFO pausiert.
[3] Priorisierte Tool-Liste (select_tools_for_character)
      └─ Reihenfolge in Ollama 'tools[]':
         (a) Zielrollen-Tools + 'lookup_system_docs' + 'report_capability_gap'
         (b) Dahinter: default_character.toolbox_tool_ids (Stamm- & Comms-Tools)
         (c) Cut at max_tools (12 auf 4B / 20 auf 9B)
[4] Auto-Revert in finally
      └─ LIFO-Rückbau aller temporär aktivierten/pausierten Tools in toolbox.json
         + Rücksprung auf default_character + wipe_ephemeral_state().
```

* **Merksatz zum Unterschied:**
  * **Werkzeugwechsel (Magazin-Swap)** verändert die physische `status: active/standby`-Verteilung in `toolbox.json` (temporär bis `finally`).
  * **Rollenwechsel (Character-Swap)** tauscht Persona, Priming (`skills/<cid>.md`) und die **Prioritätsreihenfolge** vor `max_tools` — **nicht** blind alle Werkzeuge: Bewährte Host- und Kommunikations-Tools des eigenen Standard-Charakters bleiben dahinter erhalten, solange Platz unter `12` (`4B`) bzw. `20` (`9B`) ist.

### 4. Vermessene Belegung, austauschbare Fach-Slots &amp; Wechsel-Deltas (`06.12.2026`)

| Agent (Stammrolle) | Stamm `4B` / `9B` | Frei ohne Verdrängung (`4B` / `9B`) | Tauschbare Fach-Slots max. (`4B` / `9B`) | Gemessene Rollenwechsel (`4B` &#124; `9B` Ergebnis) |
| :--- | :--- | :--- | :--- | :--- |
| **`@rig`** (`vr_rig_specialist`) | `9 / 12` &middot; `9 / 20` | **`3`** (`4B`) &middot; **`11`** (`9B`) | `10` / `18` *(hinter 2 Pflicht-Tools)* | &rarr; `vivehub_vr_expert`: **`+1` Tool** (`manage_vivehub_vr`), gesamt **`10/12` &#124; `10/20`**, `0` verdrängt<br>&rarr; `cm_track_architect`: **`+2` Standby**, **`11/12` &#124; `11/20`**, `0` verdrängt<br>&rarr; `telemetry_diagnostics`: **`+0`** Tools (reiner Priming-Fokus `9` Tools) |
| **`@light`** (`qa_orchestrator`) | `8 / 12` &middot; `8 / 20` | **`4`** (`4B`) &middot; **`12`** (`9B`) | `6` / `14` *(bei Erhalt der `4` Comms-Tools)* | &rarr; `cm_csp_operator`: **`+3` Tools** (`manage_cm_csp_config` + `2` Track), **`11/12` &#124; `11/20`**, `0` verdrängt<br>&rarr; `cm_track_architect`: **`+2` Standby**, **`10/12` &#124; `10/20`**, `0` verdrängt |
| **`@dark`** (`sandbox_validator`) | **`12 / 12`** &middot; `12 / 20` | **`0`** (`4B`, voll!) &middot; **`8`** (`9B`) | **`0`** frei (`1:1`-LIFO auf `4B`) / **`8`** (`9B`) | &rarr; `cm_csp_operator` / `cm_track_architect` / `setup_and_preset_qa`: **`+2` Standby**; auf **`9B` `14/20` (`0` verdrängt)**, auf **`4B` `12/12` (`2` neu rein / `2` Stammtools wie `read_sandbox_logs` &amp; `query_gemini_docs` per LIFO raus)** |
| **`@sarah` / `@general-sim` / `@rick`** | `4` / `4` / `3` | **`8–9`** (`4B`) &middot; **`16–17`** (`9B`) | `10` / `18` *(hinter Pflicht-Kern)* | Schlanke Fix-Toolboxen ohne Standby-Ballast (`0` Standby) |

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — Start-Examples &amp; §4-Negativprobe prüfen:** Starte in der Sandbox `run_sandbox_role_examples.py --role all` und erkläre anhand des JSON-Outputs `freeze_check`, weshalb `agents/core/agent_core_framework.py` blockiert bleibt, während `agents/dark/workshop/<cid>/working/playbook.md` nur für `@dark` in `sandbox` freigegeben wird.
2. **Aufgabe 2 — Portabilitäts-Warnings analysieren:** Vergleiche `portability_lint_warnings` von `vr_rig_specialist` (`6`) und `edge_infra_guardian` (`5`) mit `cm_track_architect` (`0`) über `dark_character_dojo.py prime-preview` und skizziere einen sauberen Workshop-Umbau mit `{{TOKEN}}`-Platzhaltern.
3. **Aufgabe 3 — Versionierung &amp; gemeinsames Journal im Python Lab nachbauen:** Führe im lokalen Workspace `uv run python labs/03_python/sandbox_roles_freeze_db_lab.py` aus und inspiziere in [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py), wie `_create_character_version_conn` und `_insert_journal_entry_conn` in einer Transaktion `character_versions` und `role_work_journal_fts` synchron halten.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Sandbox-Master-Handbuch (`@dark`):** [`HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/HANDBUCH_SANDBOX_ROLLEN_FREEZE_UND_DB.md) · [`start_examples/README.md`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/README.md) · [`run_sandbox_role_examples.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/start_examples/run_sandbox_role_examples.py)
* **Python Lab (`labs/03_python/` &amp; `Doku/03_Python_Coding/`):** [`05_sandbox-rollen-freeze-und-sqlite-versionierung.md`](../03_Python_Coding/05_sandbox-rollen-freeze-und-sqlite-versionierung.md) · [`LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md`](../../labs/03_python/LERNSKRIPT_SANDBOX_ROLLEN_FREEZE_UND_SQLITE_VERSIONIERUNG.md) · [`sandbox_roles_freeze_db_lab.py`](../../labs/03_python/sandbox_roles_freeze_db_lab.py)
* **Freezed-Area &amp; Dojo-Code:** [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) · [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) · [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) · [`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py) · [`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py) · [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) · [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py)
* **StrikerPi DB &amp; API:** [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) · [`general_sim_terminal.py`](../../../strikerpi-hub/general-sim/general_sim_terminal.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`9 Start-Examples` · `FrozenAgentCore (§4)` · `IMMUTABLE_CORE_FILENAMES` · `In Bearbeitung Lock` · `Toolbox Budget 12 (4B) / 20 (9B)` · `lookup_system_docs + report_capability_gap Pflicht-Kern` · `LIFO Tool- & Auto-Revert` · `12 {{TOKEN}}-Pfade` · `Schema v5` · `character_versions` · `role_work_journal + FTS5`

* **Merksatz 1 (Freed-Area respektieren):** `@dark` entwickelt frei in `agents/dark/workshop/<cid>/working/` unter aktivem `'In Bearbeitung'`-Lock, während `IMMUTABLE_CORE_FILENAMES` (`agent_core_framework.py`, `leitstand.db`, `AGENTS.md`, `*.agent.md`, `character_manifest.sha256.json`) und `:ro`-Mounts zu 100 % gesperrt bleiben.
* **Merksatz 2 (Gemeinsames Gedächtnis in Schema v5):** Jeder Workshop-Lauf, Tool-/Rollen-Test und jedes Release landet versioniert in `character_versions` samt Eltern-Linie und durchsuchbarem `@dark`/`@general-sim`-Arbeitsjournal (`role_work_journal` + FTS5).

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
