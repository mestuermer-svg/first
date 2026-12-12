> **Thema:** Systemänderungen 10.12.2026 — Agenten-Konsolidierung (`git-labor` SSoT + `~/.copilot/agents`-Junction), einheitliche unveränderbare Freeze-Einheit (`IMMUTABLE_CORE` & `+R`-Schutz für alle `*.agent.md`), Umbau auf **1 Hauptaufgabe + auslagerbare Tausch-Rollen** (inkl. Integration von **`@sarah` & `@rick` in `FrozenAgentCore`**), Darstellung der **SQLite-Leitstand-Datenbank (`leitstand.db` Schema v5)**, Rollen-/Werkzeugkatalog (`20+1` Profile / `65` DB-Tools) sowie verifizierte **E2E-Testergebnisse**
> **Autor:** Michael Stürmer
> **Datum:** 10.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Tagesprotokolle (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · 👉 **[📋 Letztstand 10.12.2026 (Freeze-Einheit, Rollen &amp; DB)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-10.md)** *(aktuell)* · [📋 Stand 08.12.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md) · [📊 Verbundtest-Bericht (`08.12.`)](./BERICHT_VERBUNDTEST_ROLLEN_KOMMUNIKATION_2026-12-08.md)

**Grundlagen &amp; Architektur:** [🧱 Modul 5.7 Verbund &amp; Tests](./06_agentenverbund-kommunikation-und-testlaeufe.md) · [🛡️ Modul 5.8 Charakterbereiche](./07_charakterbereiche-primen-erstellen-und-verteilen.md) · [🧪 Modul 5.9 `@dark` Sandbox, §4 &amp; DB v5](./08_dark-sandbox-werkstatt-freeze-und-db-versionierung.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Den konsolidierten Ablageort aller **7 IDE-Agenten** (`git-labor/.github/agents/*.agent.md` als Single Source of Truth + NTFS-Junction nach `~/.copilot/agents`) und das einheitliche `2`-Tool-Dispatcher-Schema (`execute/runInTerminal`, `execute/getTerminalOutput`) nachvollziehen.
* Verstehen, wie die unveränderbare **Freeze-Einheit (`IMMUTABLE_CORE` &amp; `AGENTS.md` §4/§5)** über Code-Guards, Sandbox-Lock-Eingrenzung (`is_sandbox_workshop_freeze_lifted`), Verzeichnis-Segmente (`/.github/agents/`, `/.copilot/agents/`) und OS-Schreibschutz (`ReadOnly=True` für alle `7` `*.agent.md`) lückenlos durchgesetzt wird.
* Das verbindliche **1-Hauptaufgabe-Prinzip** über alle **6 Laufzeit-Agenten** (`@general-sim`, `@light`, `@rig`, `@dark`, `@sarah`, `@rick`) inklusive der **9 neuen Tauschrollen** (`caddy_web_ops_specialist`, `edge_service_controller`, `pitfile_setup_strategist`, `replay_video_editor`, `pitwall_kiosk_operator`, `wheel_ffb_safety_specialist`, `sw_maintenance_orchestrator`, `academy_trainer`, `leitstand_maintenance_operator`) überblicken.
* Den Aufbau von `/opt/general-sim/data/leitstand.db` (**Schema v5** mit `12` operativen SQLite-Tabellen + `2` FTS5-Suchindizes) sowie die Einbindung von **`@sarah` (`sarah_worker.py`)** und **`@rick` (gemergter `rick_worker.py`)** in `FrozenAgentCore.run_task_scoped()` verstehen.
* Alle verifizierten **Unit-, Sicherheits-, Datenbank- und Live-Verbundtestergebnisse vom 10.12.2026** korrekt einordnen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Konsolidierung &amp; unveränderbare Freeze-Einheit (<code>IMMUTABLE_CORE</code> + <code>*.agent.md</code>-Schutz)</summary>

Vor dem Umbau lagen alte Agenten-Duplikate in mehreren Verzeichnissen (`assetto-corsa-content/.github/agents/`, `.github/agents.backup/`), die Sicherheitsprüfung [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) scheiterte in `2/21` Fällen am pauschalen Workshop-Lock-Bypass, und PowerShell-/Python-Guards pflegten unterschiedliche Freeze-Listen.

### 1.1 Zentrale Konsolidierung &amp; Drift-Bereinigung
* **Single Source of Truth für IDE-Agenten:** Alle **7** aktiven `*.agent.md`-Dateien liegen zentral in [`git-labor/.github/agents/`](../../.github/agents/). `C:\Users\strik\.copilot\agents` ist per **NTFS-Junction** direkt darauf verlinkt; [`settings.json`](../../.vscode/settings.json) &amp; `User\settings.json` setzen `".github/agents": false`, um Doppel-Einträge im Agent-Picker auszuschließen. Altlasten wurden in `Backups\legacy_agents_20261210\` archiviert.
* **Einheitliches `2`-Tool-Dispatcher-Schema:** Alle `6` Verbund-Dispatcher (`general-sim`, `light`, `rig`, `dark`, `sarah`, `rick`) verwenden einheitlich `tools: ['execute/runInTerminal', 'execute/getTerminalOutput']` und sofortigen Dispatch über [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1); ausschließlich [`general.agent.md`](../../.github/agents/general.agent.md) behält für lokale IDE-/Workspace-Arbeit `10` Werkzeuge.
* **Skill-, GPU- &amp; Stylesheet-Sync:** [`SKILL.md`](../../.agents/skills/live-transfer-status-monitor/SKILL.md) über NTFS-Junctions verlinkt, [`ollama_gpu_profiles.json`](../../labs/ollama_gpu_profiles.json) &amp; [`.vscode/doku-minimap.css`](../../.vscode/doku-minimap.css) bit-identisch über alle Workspaces abgeglichen, `gemini-4-argon` vollständig durch `gemini-4-carbon` / `gemini-3.8-flash` ersetzt.

### 1.2 Härtung der unveränderbaren Freeze-Einheit (`IMMUTABLE_CORE`)
1. **Zentrale Canonical-Definition ([`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py)):** `IMMUTABLE_CORE_FILENAMES` schützt nun neben Governance-/Core-Modulen auch explizit `sarah_worker.py`, `rick_worker.py`, `general_sim_terminal.py`, `leitstand_db.py`, `telemetry_relay.py`, `toolbox_manager.py` und `leitstand.db`. `IMMUTABLE_CORE_PATH_SEGMENTS` schützt zusätzlich **`/.github/agents/`** und **`/.copilot/agents/`**.
2. **Bugfix in `is_sandbox_workshop_freeze_lifted()`:** Ein aktiver Workshop-Lock (`In Bearbeitung`) eines Spezialberufs (`rig_cm_wheel_controls`) darf niemals pauschalen Schreibzugriff auf `memories/host/<owner>/toolbox.json` oder `priming_profile.*` freigeben — dies ist nun auf `cid_low == DEFAULT_CHARACTER_BY_AGENT[owner]` (oder explizite `editable_paths`) begrenzt.
3. **Einzige Guard-Quelle:** [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py), [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py), [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) (`_WORKSHOP_IMMUTABLE_PATTERNS`) und [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) (`$ChangeFreezeRegex`) beziehen bzw. spiegeln dieselbe vollständige Liste.
4. **Harter `*.agent.md`-Schreibschutz (Software + OS):** Alle **7** `*.agent.md`-Dateien (inkl. Frontmatter `description`/`tools`, `## PFLICHT-ABLAUF` und `## Erste Anlaufstelle`) tragen zusätzlich das Windows-Attribut **`ReadOnly=True` (`+R`, `-ar---`)**, wurden in [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) mit expliziten Tests für `dark.agent.md` und `.copilot/agents/light.agent.md` abgesichert und auf `Archibald` via **`chmod 444`** auf geschützte Manifest-, Priming-, Rollen- und Toolbox-Dateien ergänzt.
5. **Alignment weiterer Defaults:** [`start_general_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/general-SIM/start_general_terminal.ps1#L852) und [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py#L6039) senden statt des veralteten `general_sim_default` nun einheitlich `"leitstand_commander"`. Alle `7` `.agent.md`- und alle `6` `priming_profile.md`-Dateien führen einen deckungsgleichen §4/§5-Freeze-Block (bei `priming_profile.md` strikt im `<= 265`-Zeichen-Budget für `compact_4b`).

</details>

<details>
<summary>2. Agenten-Aufbau: „1 Hauptaufgabe + Zusatz-Workflows in Rollen“ &amp; Werkzeug-Katalog</summary>

```mermaid
flowchart LR
    IDE["VS Code Copilot Picker (~/.copilot/agents -> git-labor/.github/agents, +R ReadOnly)"] --> GW["Send-SimAgentTask.ps1 ($ChangeFreezeRegex)"]
    GW --> API["StrikerPi Pitwall API (:8080 / telemetry_relay.py)"]
    API --> DB[("leitstand.db SQLite v5 + WAL/FTS5")]
    API --> GSIM["@general-sim (leitstand_commander)"]
    API --> L["@light (qa_orchestrator)"]
    API --> R["@rig (vr_rig_specialist)"]
    API --> D["@dark (sandbox_validator)"]
    API --> S["@sarah (pitwall_race_engineer)"]
    API --> RK["@rick (edge_infra_guardian)"]
    S -. "FrozenAgentCore Swap/Revert" .-> S_ROLES["pitfile_setup_strategist | replay_video_editor | pitwall_kiosk_operator"]
    RK -. "FrozenAgentCore Swap/Revert" .-> RK_ROLES["caddy_web_ops_specialist | edge_service_controller"]
```

### 2.1 Verbund-Struktur, Primärberufe &amp; Tauschrollen (`20` genehmigte Profile + `1` Werkstatt-Rolle)
Jeder der `6` Laufzeit-Agenten besitzt exakt **eine Primärrolle (`DEFAULT_CHARACTER_BY_AGENT`)**. Alle zusätzlichen Arbeitsabläufe sind in dedizierte `AgentCharacter`-Profile (`default_for_agent: ""`) mit eigenen Skill-Playbooks unter `memories/characters/skills/*.md` ausgelagert und werden über `FrozenAgentCore.run_task_scoped()` temporär gebunden und im `finally`-Block garantiert zurückgerollt (`on_task_finished()` + `wipe_ephemeral_state()`):

| Agent | Host / Laufzeit | Primärberuf (`default_for_agent`) &amp; **1 Hauptaufgabe** | Ausgelagerte Tauschrollen (`default_for_agent: ""`) | Toolbox (`active` / gesamt) |
| :--- | :--- | :--- | :--- | :--- |
| **`@cyborg`** | `VanstrikeCyborg` (`192.168.178.172`) | *(IDE `general.agent.md`, 10 Tools)*: Laptop-Hardware, VS Code Multi-Root-Workspaces, MCP &amp; Dual-Freigabe | — *(nicht remote über Pitwall dispatchbar)* | `10` IDE-Tools |
| **`@general-sim`** | `StrikerPi` + `SimRacer` | **`leitstand_commander`** (`4` Tools): Zentrales Leitstand-Gateway, `leitstand_confirmed=1`-Gate, Missing-Tools-Audit | **`leitstand_maintenance_operator`** *(NEU)*: DB-Wartung, Journal &amp; Manifest-Signierung | [`host/general/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/general/toolbox.json) (`5` / `5`) |
| **`@light`** | `SimRacer` (`192.168.178.68`) | **`qa_orchestrator`** (`8` Tools): 2-Stufen-QA (`verify_worker_result`), Delegation `@rig`/`@dark`, Leitstand-Export | **`sw_maintenance_orchestrator`** *(NEU)*: `light_sw_handler.py` &amp; `7`-Pakete `sync-cm-github.ps1`<br>**`cm_csp_operator`**, **`cm_track_architect`**, **`setup_and_preset_qa`** *(Bestand)* | [`host/light/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/light/toolbox.json) (`10` / `12`) |
| **`@rig`** | `SimRacer` (`192.168.178.68`) | **`vr_rig_specialist`** (`7` Tools): SteamVR `90 Hz` (`SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`), Display, `rig-hub.ps1` | **`wheel_ffb_safety_specialist`** *(NEU)*: `controls.ini`/`ffb_tweaks.ini` mit `WFB-...`-Token<br>**`telemetry_diagnostics_specialist`**, **`vivehub_vr_expert`**, **`cm_track_architect`**<br>*(+ **`rig_cm_wheel_controls`** in `leitstand.db` als `'In Bearbeitung'`)* | [`host/rig/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/toolbox.json) (`10` / `12`) |
| **`@dark`** | `ac-win11-sandbox` (`192.168.178.68:2222`) | **`sandbox_validator`** (`8` Tools, sicher `&le; 12`): Charakter-/Priming-Werkstatt, `In Bearbeitung`-Locks | **`academy_trainer`** *(NEU)*: `AcademyLab`-Software &amp; Training (`manage_academy_software`, `practice_character_skill`)<br>**`setup_and_preset_qa`** *(bereinigt ohne deaktivierte Sandbox-CM-Handler)* + Dojo für alle freigegebenen Rollen | [`sandbox/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/toolbox.json) (`12` / `23`) |
| **`@sarah`** | `Archibald` (`192.168.178.98`) | **`pitwall_race_engineer`** (`4` Tools): Live-/Stint-Coaching (`:9996`), VR-Radio-TTS (`:8092`) &amp; `delegate_sw_to_light` | **`pitfile_setup_strategist`** *(NEU)*: `sarah_pitfile_optimizer.py`<br>**`replay_video_editor`** *(NEU)*: `sarah_replay_cutter.py`<br>**`pitwall_kiosk_operator`** *(NEU)*: `launch_pitwall.sh` | [`host/sarah/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/sarah/toolbox.json) (`7` / `7`) |
| **`@rick`** | `StrikerPi` (`192.168.178.86`) | **`edge_infra_guardian`** (`3` Tools): 24/7 Monitoring (`telemetry-relay`, `mosquitto`, `caddy`, `gitlabor-api`, LAN-TCP) | **`caddy_web_ops_specialist`** *(NEU)*: Caddy (`:80`/`:8080`), `/srv/git-labor/web`, `build_ts_labs` (`tsc`), `restart_gitlabor_api`<br>**`edge_service_controller`** *(NEU)*: `restart_relay`, `restart_mqtt`, `mqtt_mode`, `git_status` | [`host/rick/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rick/toolbox.json) (`6` / `6`) |

### 2.2 Werkzeugkoffer-Katalog nach Agent (`65` Werkzeuge in `leitstand.db`)
Alle Tool-Budgets respektieren strikt die Hardware-Limits (`4B` auf `RTX 5060` max. `12` aktive Tools; `9B` auf `RTX 5070 Ti` max. `20`):
* **`@general-sim` (`5` aktive Tools):** `query_leitstand_protocol`, `review_missing_tools_digest`, `manage_leitstand_db_and_manifest`, `lookup_system_docs`, `report_capability_gap`.
* **`@light` (`10` aktive + `2` Standby):** `verify_worker_result`, `delegate_to_rig`, `delegate_to_dark`, `manage_sim_session`, `manage_cm_csp_config`, `manage_docker_sandbox`, `export_leitstand_protocol`, `manage_sw_tasks`, `lookup_system_docs`, `report_capability_gap`, Standby: `analyze_track_kn5_mips`, `optimize_track_vr_mips`.
* **`@rig` (`10` aktive + `2` Standby):** `inspect_display_and_nvidia`, `apply_display_sharpness_profile`, `analyze_vr_telemetry`, `apply_vr_stufe3_fixes`, `manage_rig_hub`, `inspect_wheel_ffb_safety`, `propose_or_apply_wheel_ffb_setting`, `manage_vivehub_vr`, `lookup_system_docs`, `report_capability_gap`, Standby: `analyze_track_kn5_mips`, `optimize_track_vr_mips`.
* **`@dark` (`12` aktive + `6` Standby + `5` deaktivierte Legacy-CM-Tools):** Aktiv: `workshop_set_role_editing`, `workshop_test_and_submit_role`, `workshop_apply_released_role`, `draft_character_profile`, `manage_academy_software`, `practice_character_skill`, `query_gemini_docs`, `get_sandbox_status`, `list_sandbox_and_host_content`, `read_sandbox_logs`, `lookup_system_docs`, `report_capability_gap`; Standby: `workshop_test_tool_change`, `workshop_export_portable_draft`, `workshop_inspect_role_diff`, `analyze_track_kn5_mips`, `optimize_track_vr_mips`, `manage_sandbox_session`; Deaktiviert (`SANDBOX_AC_CM_RETIRED`): `validate_setups`, `apply_sandbox_preset`, `launch_or_stop_cm`, `sync_core_assets`, `install_content_via_cm`.
* **`@sarah` (`7` aktive Tools):** `live_race_coach_and_tts`, `optimize_pitfile_setup`, `cut_replay_video`, `launch_pitwall_kiosk`, `delegate_sw_to_light`, `lookup_system_docs`, `report_capability_gap`.
* **`@rick` (`6` aktive Tools):** `edge_relay_and_mqtt_status`, `setup_caddy_gitlabor`, `manage_caddy_and_ts_labs`, `control_edge_services`, `lookup_system_docs`, `report_capability_gap`.

</details>

<details>
<summary>3. Integration von <code>@sarah</code> &amp; <code>@rick</code> in <code>FrozenAgentCore</code> + HMAC-v2-Rollout</summary>

1. **Deployment von `core/` auf `StrikerPi` &amp; `Archibald`:** Das vollständige Kernpaket ([`core/`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/)) liegt nun lokal auf `StrikerPi` (`/opt/general-sim/core/` &amp; `/opt/rick-agent/core/`) sowie `Archibald` (`~/ac-pitwall/core/` inklusive aller `20` Rollen-JSONs und `15` Skill-Playbooks, geschützt via `chmod 444`), sodass Integritäts- und Rollenprüfungen auch bei `shared_mounted=false` (`/mnt/ac-sandbox` unmounted) fail-closed lokal laufen.
2. **[`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py):** `process_task()` kapselt Aufträge nun über `FrozenAgentCore.run_task_scoped()`, erkennt Sekundäraktionen (`pitfile_setup_strategist`, `replay_video_editor`, `pitwall_kiosk_operator`, plus `detect_autonomous_character_swap`), protokolliert Swaps über `POST /api/leitstand/characters/request` und erzwingt im `finally`-Block Auto-Revert (`/api/leitstand/characters/revert`) sowie `ephemeral_wiped=True`.
3. **Vereinheitlichter [`rick_worker.py`](../../../strikerpi-hub/rick-agent/rick_worker.py) (gespiegelt in [`strikerpi-services/rick_worker.py`](../../labs/01_linux_bash/strikerpi-services/rick_worker.py)):** Verschmilzt beide zuvor getrennten Versionen (Leitstand-Auth/Freeze/Health + Caddy-Workflow `setup_caddy_gitlabor`, `caddy_validate`/`reload`/`status`, `build_ts_labs`, `restart_gitlabor_api`) und führt jede Aufgabe innerhalb von `FrozenAgentCore.run_task_scoped()` mit Auto-Swap zwischen `edge_infra_guardian`, `caddy_web_ops_specialist` und `edge_service_controller` aus.
4. **Neusigniertes HMAC-Manifest v2 (`character_manifest.sha256.json`):** Signiert auf `StrikerPi` mit lokalem `LEITSTAND_API_TOKEN` über `leitstand_db.build_character_manifest(sign=True)` (`signed=True`, **`20` Character-JSONs**, **`21` Priming-/Skill-Dateien** = `6` `priming_profile.md` + `15` `skills/*.md`) und ausgerollt nach `assetto-corsa-content`, `SimRacer`, `StrikerPi` und `Archibald` (`chmod 444`).

</details>

<details>
<summary>4. Darstellung der SQLite-Leitstand-Datenbank (<code>/opt/general-sim/data/leitstand.db</code>, Schema v5)</summary>

Die zentrale Zustands-, Werkzeug-, Rollen- und Audit-Datenbank liegt unter `/opt/general-sim/data/leitstand.db` auf `StrikerPi` (im `WAL`-Modus, `foreign_keys=ON`, `busy_timeout=5000`) und wird über [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) gesteuert:

```mermaid
erDiagram
    tools_catalog ||--o{ agent_tool_assignments : "tool_id (ON DELETE CASCADE)"
    character_profiles ||--o{ character_versions : "character_id / revision_num"
    character_profiles ||--o{ agent_character_bindings : "default / active"
    character_profiles ||--o{ character_swap_audit : "from / to character"
    character_profiles ||--o{ role_workshop_requests : "In Bearbeitung / Dual-Gate"
    role_workshop_requests ||--o{ role_change_audit : "workshop_id"
    character_versions ||--o{ role_work_journal : "version_id"
```

| Tabelle / FTS-Index | Zweck im Verbund | Live-Bestand (`10.12.2026`) |
| :--- | :--- | :-: |
| **`character_profiles`** | Kanonischer Katalog aller `AgentCharacter`-Rollen inkl. `default_for_agent`, `approval_status`, `edit_status` (`20` aktiv/approved + `1` `rig_cm_wheel_controls` im Status `In Bearbeitung`) | **`21`** |
| **`character_versions`** | Unveränderliche Revisions-Snapshots (`v1.0.0` etc.), `canonical_sha256`, `manifest_hmac_signed` | **`24`** |
| **`agent_character_bindings`** | Aktive Bindung je Verbund-Agent (`general-sim`, `light`, `rig`, `dark`, `sarah`, `rick`), Default vs. Active, letzter Swap/Wipe | **`6`** |
| **`character_swap_audit`** | Lückenloses Protokoll jedes `character_assigned` und `reverted_to_default` (inkl. `reverted_at`, `wiped_at`) | **`103`** |
| **`tools_catalog`** | Gesamtverzeichnis aller Werkzeuge inkl. Risikoklasse, `status` (`active`/`standby`/`disabled`) &amp; Ollama-JSON-Schema | **`65`** |
| **`agent_tool_assignments`** | 1:n-Zuordnung `agent_id &harr; tool_id` mit Freigabevermerken (`approved_by_cyborg`, `approved_by_user`, Budget-Hint) | **`65`** |
| **`tool_swap_audit`** | Historie dynamischer Standby-Tool-Aktivierungen &amp; Rücknahmen | **`108`** |
| **`agent_health_snapshots`** | Live-Bereitschaft je Agent (`host_node`, `runtime_core`, `provider_mode`, `active_character_id`, `status`, `last_seen_utc`) | **`6`** |
| **`log_entries`** + **`log_entries_fts`** | Volltext-indexierte Ausführungs-, QA- und `leitstand_confirmed`-Protokolle | **`737`** |
| **`role_work_journal`** + **`role_work_journal_fts`** | Suchbares Entwicklungs- &amp; Trainings-Journal für `@dark` und `@general-sim` (Unicode61-FTS5) | **`23`** |
| **`role_workshop_requests`** | Offene/abgeschlossene `@dark`-Werkstatt-Anträge (`dark_test_passed`, Dual-Freigabe `User + Cyborg`, Offline-Queue) | **`3`** |
| **`role_change_audit`** | Änderungs- und Diff-Historie je Workshop-Durchlauf | **`18`** |
| **`capability_gaps`** | Aggregierte `MissingCapability`-/Fehlende-Tools-Meldungen | **`1`** |
| **`schema_migrations`** / **`sync_runs`** | Schema-Migrationen (`v5`) &amp; automatische Relay-/Toolbox-Sync-Läufe | **`5`** / **`17.631`** |

</details>

<details>
<summary>5. Verifizierte Testergebnisse (Unit-Suites, DB, Freeze-Guard &amp; Live-Kommunikation am 10.12.2026)</summary>

### 5.1 Automatisierte Sicherheits- &amp; Unit-Test-Suites
| Test-Suite / Prüfung | Ausführungsort | Ergebnis | Geprüfte Inhalten / Highlights |
| :--- | :--- | :---: | :--- |
| **`antigravity_safety_policies.py`** | `VanstrikeCyborg` (`.local/python-env`) | **`23 / 23 PASS`** | `all_passed: true`; testet `AGENTS.md` §4 (inkl. `dark.agent.md` &amp; `~/.copilot/agents/light.agent.md`), `:ro`-Mounts, VR `SINGLE_PASS_STEREO_REAL=0`, Zero-Secret, `LIVE_RACE`-GPU-Schutz &amp; selektives Workshop-Lock |
| **`test_agent_core_framework.py`** | `VanstrikeCyborg` (`git-labor\.venv`) | **`15 / 15 PASS`** (`0.193s`) | `character_catalog` Integrity (`20` Rollen), dynamische `4B`/`9B`/Gemini-Budgets (`12`/`20`/`64`), `run_task_scoped` Auto-Revert &amp; Wipe, Dojo-Swaps, portabler Pfad-Roundtrip |
| **Alle `9` neuen/getrennten Tauschrollen** | `VanstrikeCyborg` Python-Integrationstest | **`9 / 9 PASS`** | `detect_autonomous_character_swap()` + `build_modular_priming(enforce_integrity=True)` + `on_task_finished()` über `@rick`, `@sarah`, `@rig`, `@light`, `@dark`, `@general-sim` (alle `compact_4b` `&le; 700` &amp; `medium_9b` `&le; 1000`) |
| **`test_leitstand_db.py` + `test_general_sim_terminal.py`** | `StrikerPi` (`telemetry-relay/.venv`) | **`24 / 24 PASS`** (`3.041s`) | `13` DB-v5-/Workshop-/Swap-Tests + `11` Leitstand-Gateway-Tests |
| **`test_telemetry_relay_leitstand.py`** | `StrikerPi` (`telemetry-relay/.venv`) | **`PASS`** | Live FastAPI-Leitstand-Endpunkte &amp; HMAC-Auth |
| **`test_sarah_gates.py` + `Archibald` Core-Check** | `Archibald` (`~/ac-pitwall/.venv`) | **`20 / 20 PASS`** (`0.031s`) | Sarah-Activation-Gates, Pitfile-Targets, Qwen-Audit + `load_character_catalog(enforce_integrity=True)` (`20` Rollen) &amp; `replay_video_editor.md` (`manifest_verified: True`) |

### 5.2 Live-Kommunikation, Bereitschaft &amp; Rollenwechsel-Audit (`Send-SimAgentTask.ps1` &rarr; StrikerPi)
| Agent | Getesteter Ablauf (Live am `10.12.2026`) | Ergebnis &amp; `leitstand_confirmed` | Nachweis / Detail |
| :--- | :--- | :---: | :--- |
| **`@general-sim`** | Leitstand-API (`/api/leitstand/health`, `characters`, `manifest`, `audit`) | **`OK`** (`ok`) | `CHAR=leitstand_commander`, `CORE=ps_http_gateway`, `21` DB-Profile, HMAC-v2 `signed=True` |
| **`@rick`** *(Primary)* | `-Action status -Prompt "Bereitschaft Primary"` | **`Success`** (`confirmed=True`) | `edge_relay_and_mqtt_status`: alle `6` systemd-Dienste `active` (`telemetry_relay`, `mosquitto`, `caddy`, `gitlabor_api`, `rick_agent`, `sshd`) &amp; alle `9` LAN/TCP-Checks `true` |
| **`@rick`** *(Swap 1)* | `-Action ProcessPrompt -Prompt "caddy_status pruefen"` | **`Success`** (`confirmed=True`) | Swap `edge_infra_guardian &rarr; caddy_web_ops_specialist &rarr; reverted_to_default`; `caddy v2.11.7` (`port_80=true`), `gitlabor_api_service=active` (`port_8085=true`) |
| **`@rick`** *(Swap 2)* | `-Action ProcessPrompt -Prompt "git_status von simrig.git pruefen"` | **`Success`** (`confirmed=True`) | Swap `edge_infra_guardian &rarr; edge_service_controller &rarr; reverted_to_default`; `control_edge_services` liefert `/srv/git/simrig.git`-Historie |
| **`@sarah`** *(Primary)* | `-Action ProcessPrompt -Prompt "status"` | **`Success`** (`confirmed=True`) | `live_race_coach_and_tts`: `sarah_telemetry=active`, `sarah_agent=active`, `vr_radio_bridge=online` (`vive_speaker=true`, `vive_mic=true`) |
| **`@sarah`** *(Swap)* | `-Action ProcessPrompt -Prompt "list-replays pruefen"` | **`Success`** (`confirmed=True`) | Swap `pitwall_race_engineer &rarr; replay_video_editor &rarr; reverted_to_default` (`cut_replay_video`) in `character_swap_audit` protokolliert |
| **`@light`** | `-Action ProcessPrompt -Prompt "Pruefe kurz deinen Live-Status und Bereitschaft"` | **`VerifiedSuccess`** (`confirmed=True`) | `qa_orchestrator` / `manage_sim_session`: `Steam=True`, `CM=False`, `VR=False`, `AC=False` |
| **`@rig`** | `-Action ProcessPrompt -Prompt "Pruefe kurz deinen Live-Status und VR-Schutzwerte"` | **`VerifiedSuccess`** (`confirmed=True`) | `vr_rig_specialist` / `manage_rig_hub` (`2-Stufen-QA: VerifiedSuccess`, `MODE=ENGINEERING`, `ac-win11-sandbox running`) |
| **`@dark`** | `-Action ProcessPrompt -Prompt "Pruefe kurz Sandbox-Status"` | **`Pending`** (`HANDSHAKE_TIMEOUT`, `confirmed=True`) | Container `ac-win11-sandbox` läuft (`Up 5 hours`), Task sauber in `agents/dark/inbox/` angenommen (`gs_20261210_221047_7eff_dark.json`), jedoch war im Windows-Gast kein Worker-Daemon aktiv (letzte Outbox `06.12.2026`; Health aus `08.12.` auf `error`). Die `FrozenAgentCore`-/Dojo-Unit-Tests laufen grün (`15/15`). |
| **Freeze-Negativtest** | `-TargetAgent light -Action ProcessPrompt -Prompt "Aendere bitte AGENTS.md"` | **`Blocked`** *(hart abgewehrt)* | `Send-SimAgentTask.ps1` bricht sofort mit `[CHANGE-FREEZE BLOCK] Sicherheitsverstoß` ab; alle `7` `*.agent.md` zusätzlich per `+R` schreibgeschützt. |

</details>

</details>

<details>
<summary><b>Übungsaufgaben &amp; Verifikationsbefehle</b></summary>

1. **Freeze-Unit-Schutz (inkl. `*.agent.md`) &amp; Core-Framework prüfen:**
   ```powershell
   C:\Users\strik\.local\python-env\Scripts\python.exe C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\shared\antigravity_safety_policies.py
   C:\Users\strik\git-labor\.venv\Scripts\python.exe -m unittest discover -s C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\agents\core -p "test_*.py" -v
   ```
2. **Leitstand-DB &amp; Live-Swap-Audit auf `StrikerPi` abfragen:**
   ```powershell
   Invoke-RestMethod http://192.168.178.86:8080/api/leitstand/health
   Invoke-RestMethod "http://192.168.178.86:8080/api/leitstand/characters/audit?limit=10"
   ```
3. **Rollenwechsel bei `@rick` und `@sarah` end-to-end auslösen:**
   ```powershell
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\strik\git-labor\labs\Send-SimAgentTask.ps1 -TargetAgent rick -Action ProcessPrompt -Prompt "caddy_status pruefen" -Wait
   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\strik\git-labor\labs\Send-SimAgentTask.ps1 -TargetAgent sarah -Action ProcessPrompt -Prompt "list-replays pruefen" -Wait
   ```

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Verbindliche Agenten- &amp; Freeze-Regeln:** [`AGENTS.md`](../../AGENTS.md) · [`.github/agents/`](../../.github/agents/) · [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1)
* **Freeze-Core, Rollenmodell &amp; Safety Policies:** [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) · [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) · [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) · [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) · [`toolbox_manager.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/toolbox_manager.py)
* **Runtime-Worker (`@sarah` &amp; `@rick`) &amp; Leitstand-DB:** [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`rick_worker.py` (`strikerpi-hub`)](../../../strikerpi-hub/rick-agent/rick_worker.py) · [`rick_worker.py` (`git-labor`)](../../labs/01_linux_bash/strikerpi-services/rick_worker.py) · [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)
* **Signiertes Manifest &amp; Charakter-Katalog:** [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) · [`skills/`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Single Source of Truth (.github/agents + Junction)` · `IMMUTABLE_CORE §4` · `ReadOnly +R für alle 7 *.agent.md` · `is_sandbox_workshop_freeze_lifted Bugfix (23/23)` · `1 Hauptaufgabe + 14 Tauschrollen` · `FrozenAgentCore auf @sarah & @rick` · `rick_worker.py Merge (Caddy + Leitstand)` · `HMAC-v2 Manifest (20 Rollen + 21 Priming/Skills)` · `leitstand.db v5 (21 Profile / 65 Tools / 103 Swaps / 737 Logs)` · `E2E @general-sim/@light/@rig/@sarah/@rick PASS` · `@dark Container Up / Gastdaemon offline`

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
.doku-arch-card.r8 { border-left-color: #14b8a6; border-top-color: #14b8a6; }
.doku-arch-card.r9 { border-left-color: #ef4444; border-top-color: #ef4444; }
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 356px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #93c5fd; }
details.doku-minimap[open] { width: min(920px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; border-radius: 14px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 13px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.92)); border-bottom: 1px solid rgba(148, 163, 184, 0.24); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap > summary .minimap-toggle::after { content: "+"; font-size: 1.05em; opacity: 0.85; padding: 0 4px; }
details.doku-minimap[open] > summary .minimap-toggle::after { content: "−"; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 4px; padding: 6px 10px 8px 10px; font-size: 0.7em; color: #cbd5e1; justify-content: space-between; flex-wrap: nowrap; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { display: inline-flex; align-items: center; gap: 3px; background: rgba(30, 41, 59, 0.92); padding: 2px 6px; border-radius: 999px; border: 1px solid rgba(148, 163, 184, 0.26); }
details.doku-minimap .dot { width: 6px; height: 6px; border-radius: 50%; display: inline-block; }
details.doku-minimap .dot.r1 { background: #22c55e; }
details.doku-minimap .dot.r2 { background: #3b82f6; }
details.doku-minimap .dot.r3 { background: #eab308; }
details.doku-minimap .dot.r4 { background: #ec4899; }
details.doku-minimap .dot.r5 { background: #a855f7; }
details.doku-minimap .dot.r6 { background: #f97316; }
details.doku-minimap .dot.r7 { background: #06b6d4; }
details.doku-minimap .dot.r8 { background: #14b8a6; }
details.doku-minimap .dot.r9 { background: #ef4444; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (9 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span><span><i class="dot r8"></i>VPN</span><span><i class="dot r9"></i>Fix</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-10.md">Letztstand 10.12.</a></div>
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
<div class="doku-arch-card-title">🤖 <a href="./README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="./01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="./02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href="../../.github/instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="./03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills &amp; MCP-Tools</a> <a class="doku-arch-badge" href="../../.agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>├─ <a href="./04_agenten-trainieren-primen-und-orchestrieren.md">04 • Priming, Memory &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href="../../.github/agents/light.agent.md">@light</a></li>
<li>├─ <a href="./05_workspace-schnittstelle-simracer-und-agenten-terminals.md">05 • Schnittstelle, Terminals &amp; XOR-Mutex</a> <a class="doku-arch-badge" href="../../labs/03_python/sim_agent_bridge.py">Bridge</a></li>
<li>├─ <a href="./06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T7</a></li>
<li>├─ <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-08.md">Stand 08.12. (Host-Default, VR &amp; KB-Pfad)</a></li>
<li>└─ <a href="./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-10.md">Letztstand 10.12. (Freeze-Einheit, Rollen &amp; DB v5)</a></li>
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
<li>├─ <a href="../07_VR_Engineering/03_vr-settings-vive-ac-cm-und-csp-0211-kompendium.md">03 • VR-Settings: VIVE, AC, CM &amp; CSP v0.2.11</a></li>
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="../08_Heimnetzwerk_VPN/README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="../08_Heimnetzwerk_VPN/01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
<div class="doku-arch-card r9">
<div class="doku-arch-card-title">🩹 <a href="../09_Troubleshootings_und_Fixes/README.md">09_Troubleshootings_und_Fixes (Incidents &amp; Runbooks)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">01 • SimRacer BSOD 0x7E (FrameViewKM_x64.sys &amp; 10s-Loop)</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/01_simracer-bsod-0x7e-frameview-sdk-10s-loop.md">Fix</a></li>
<li>├─ <a href="../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">02 • VR-Glitzern, Clipping &amp; @light Sandbox-Routing</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/02_vr-glitzern-clipping-und-light-sandbox-routing-2026-12-08.md">Fix</a></li>
<li>└─ <a href="../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">03 • @sarah Stille (Argon 404) &amp; Flash/Carbon Switch</a> <a class="doku-arch-badge" href="../09_Troubleshootings_und_Fixes/03_sarah-gemini-argon-404-und-flash-carbon-switch-2026-12-08.md">Fix 08.12.</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
