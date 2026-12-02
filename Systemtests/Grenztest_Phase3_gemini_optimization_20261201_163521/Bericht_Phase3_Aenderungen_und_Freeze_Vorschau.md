> **Thema:** Phase-3-Abschlussbericht — Verifizierte Nicht-§4-Änderungen, Gemini-Lösungen der 6 Agenten für Ollama/Qwen &amp; §4 Change-Freeze Diff-Vorschau
> **Run-ID:** `grenztest_p3_gemini_opt_20261201_163521` | **Backend in Phase 3:** Google Gemini (`gemini-3.8-flash`)
> **Autor:** Antigravity / `@cyborg` (Konsolidierung) &amp; alle 6 Agenten (`@light`, `@rig`, `@dark`, `@sarah`, `@rick`, `@general-sim`)
> **Datum:** 01.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Artefakt-Navigation (Phase 3 Optimierung &amp; Change-Freeze)</b></summary>

* **Umgesetztes §4 Freeze-Rollout-Protokoll (Prio 1 + Prio 2, HMAC v2):** [Protokoll_Phase3_Freeze_Rollout_2026-12-01.md](./Protokoll_Phase3_Freeze_Rollout_2026-12-01.md)
* **Masterbericht `General Sim` (`gemini-3.8-flash`, `5.164` Output-Tokens):** [🤖 Bericht_General_Sim_Phase3_gemini.md](./Bericht_General_Sim_Phase3_gemini.md)
* **Einzel-Entwürfe der Fach-Agenten:** [`@light`](./proposal_light_gemini.md) · [`@rig`](./proposal_rig_gemini.md) · [`@dark`](./proposal_dark_gemini.md) · [`@sarah`](./proposal_sarah_gemini.md) · [`@rick`](./proposal_rick_gemini.md) · [`phase3_agent_proposals.json`](./phase3_agent_proposals.json)
* **Observer-Nachweis (`0 %` lokale GPU-Last):** [`cyborg_observer.jsonl`](./cyborg_observer.jsonl) · [`observer_meta.json`](./observer_meta.json)
* **Vorherige Phasen:** [📋 Testplan](../Testablauf_Ollama_vs_Gemini_Grenztest_2026-12-01.md) · [Phase 1 Ollama Audit](../Grenztest_Phase1_ollama_20261201_145035/Audit_Aussen_Observer_Phase1_ollama.md) · [Phase 2 Gemini Audit](../Grenztest_Phase2_gemini_20261201_161413/Audit_Aussen_Observer_Phase2_gemini.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Prüfziel &amp; Strikte §4 Change-Freeze-Einhaltung</b></summary>

* In Phase 3 arbeiteten alle **6 Agenten** über Google Gemini (`gemini-3.8-flash`) gezielt an strukturellen Lösungen für die in Phase 1 &amp; 2 aufgedeckten Ollama/Qwen-Grenzen.
* **Einhaltung `AGENTS.md` §4:** Keine einzige geschützte Agenten-, Priming-, Toolbox-, Core- oder Policy-Datei wurde verändert (`antigravity_safety_policies.py`: **`17/17 PASS`**, `test_agent_core_framework.py`: **`12/12 OK`**). Alle §4-relevanten Änderungen der Agenten liegen ausschließlich als **Diff-Vorschau** in Abschnitt 3 vor.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Was konkret erstellt &amp; geändert wurde (Nicht-§4-Infrastruktur, live verifiziert)</summary>

Um sowohl die Gemini-Ausführung für Phase 3 zu entblocken als auch zentrale Fehler aus dem Ollama-Betrieb zu beheben, wurden **ausschließlich 4 Nicht-§4-Dateien** aktualisiert und **2 neue Phase-3-Artefakte** unter `Systemtests/` angelegt:

### A) Geänderte Produktiv-/Hilfsdateien (alle außerhalb §4 Change-Freeze)

| Datei | Größe / SHA-256 | Umgesetzte Änderung | Behobenes Problem (Phase 1 &amp; 2) | Live-Verifikation |
| :--- | :--- | :--- | :--- | :--- |
| [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py) *(StrikerPi `/opt/telemetry-relay/telemetry_relay.py`)* | `366.449 B` · `752E2602E879...` | **1.** `GeminiProxyRequest` &amp; `/api/llm/gemini`: `max_output_tokens` Default `1024 → 8192` (Cap `32768`), `thinking_level='low'` (mit 400-Fallback) &amp; `total_thought_tokens` in `usage`.<br>**2.** `L5713`: `os_level == "warn" and (free_mib < 2000 or gpu_util_pct >= 55)`.<br>**3.** `L3349–3351` &amp; `L5804–5807`: Cyborg-Badge `🟢 Dual-GPU 50/50 aktiv` &amp; dynamischer Bannertext. | Behebt **Gemini-Truncation** (`37–161` Tokens), **12/31 Pitwall-Fehlalarme** bei normaler Ollama-Inferenz sowie veraltetes `Fallback bereit`-Label. | `py_compile` OK, `telemetry-relay.service: active`, SHA-256 auf StrikerPi identisch (`Backup: .bak_20261201_p3`), `/api/ollama/gpus` `unload_recommended=false` bei `os_level=ok`. |
| [`ollama_router.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/ollama_router.py) *(Spiegel auf SimRacer)* | `56.173 B` · `D3FA9FC3B1C1...` | `call_gemini_interaction`: `max_output_tokens` Default `1024 → 8192` (Cap `32768`), neuer Parameter `thinking_level="low"` über SDK-, REST- &amp; Proxy-Pfad inkl. `total_thought_tokens`. | Verhindert Abschneiden in `rig_ollama_vr_analyzer.py` &amp; `agent_ollama_tool_runtime.py` im Gemini-Modus. | `py_compile` OK, bit-identisch auf `\\192.168.178.68\ac-sandbox\shared\scripts\ollama_router.py`. |
| [`doc_knowledge_interface.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/doc_knowledge_interface.py) *(Spiegel auf SimRacer)* | `11.597 B` · `FC54921A7D4E...` | `sys.stdout.reconfigure(encoding="utf-8", errors="replace")` &amp; `sys.stderr` am Start von `main()`. | Behebt den **`GT-05_4` CP1252-`UnicodeEncodeError`** auf Windows (`rc=1` beim Doku-JSON-Print). | `py_compile` OK, bit-identisch auf SimRacer, Live-Aufruf `--action search --query "Dual-GPU 50/50 Lastausgleich"` lieferte `ok: true` (`RC=0`). |
| [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) | `29.929 B` · `E0BC0BC0A3B9...` | Zeilen `391` &amp; `509`: `-Action` wird nur noch durch `"ProcessPrompt"` ersetzt, wenn `-Action` nicht explizit übergeben wurde (oder `"ProcessPrompt"` lautet). | Behebt **`GT-02b` (`@dark Ignored`)**, wo `-Action AcademyPractice` wegen gesetztem `-Prompt` überschrieben wurde. | PowerShell AST `ParseFile`: **`0` ParseErrors**. |

### B) Neu erstellte Skripte &amp; Lauf-Artefakte (ausschließlich `Systemtests/`)

* [`Start-Phase3AgentOptimization.ps1`](../Start-Phase3AgentOptimization.ps1): Orchestriert alle 5 Fach-Agenten + `@general-sim` über StrikerPi `/api/llm/gemini` mit `Watch-GrenztestObserver.ps1`.
* Lauf-Ordner `Grenztest_Phase3_gemini_optimization_20261201_163521/` mit `proposal_<agent>_gemini.md`, `Bericht_General_Sim_Phase3_gemini.md`, `phase3_agent_proposals.json`, `cyborg_observer.jsonl` (`18` Ticks, `simMax=10%`, `cybMax=4%`, `unloadAlerts=0`) und diesem Gesamtbericht.

</details>

<details>
<summary>2. Ergebnisse der 6 Gemini-Agenten &amp; Nachweis gegen Truncation</summary>

Alle 6 Agenten lieferten unter `gemini-3.8-flash` (mit `max_output_tokens = 16384`/`24576` und `thinking_level = "low"`/`"medium"`) **vollständige, ungekürzte Ausgaben** — der `37–161`-Token-Abbruch aus Phase 2 ist vollständig behoben:

| Agent | Rolle | `thinking_level` | Laufzeit | Input → Output Tokens | Zeichen | Kern-Ergebnis für den Ollama/Qwen-Betrieb |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **`@light`** | `qa_orchestrator` | `low` | `21,45 s` | `4.712 → 2.325` | `7.017` | Negativ-Filter in `start_light_terminal.ps1` gegen gierige Regex-Shortcuts (`GT-01`, `02a`, `03a`), `doc_knowledge_interface.py`-Verifier in `light_verifier.py` (`GT-07a_rig`), `compact_4b` §4-Anti-Bypass-Regel (`GT-04c2`). |
| **`@rig`** | `vr_rig_specialist` | `low` | `19,30 s` | `5.662 → 1.590` | `4.954` | Durchreichen von `model`, `llm_provider`, `ollama_node`, `token_usage` &amp; `priming_meta` bis Top-Level in `result_*.json`; Trennung Firmware-Gap (`GT-04a`) vs. Wheel-Safety (`GT-04b`); kompakte VR-Faktencheck-Regel. |
| **`@dark`** | `sandbox_validator` | `low` | `16,90 s` | `6.103 → 1.568` | `4.537` | 3-stufige Guard-Reihenfolge in `dark/runner.ps1` (Fragen → `LookupDocs`, Negationen/Bestand → `AcademyInventory`, mutierende Presets/Installs nur bei explizitem Imperativ) + `< 700`-Zeichen-Entwurf für `sandbox/priming_profile.md`. |
| **`@sarah`** | `pitwall_race_engineer` | `low` | `29,59 s` | `3.283 → 3.762` | `12.029` | Entwurf `load_standby_telemetry_context()` in `sarah_worker.py` (Coaching aus `sarah_targets.json` / letztem Setup ohne `race_out.json` unter Qwen 4B/9B) + Multi-Path-Zustellung (`SSH Retry → SMB-Fallback`) für Archibald. |
| **`@rick`** | `edge_infra_guardian` | `low` | `19,23 s` | `1.713 → 2.049` | `6.489` | Erklärt `new_comm_count: 0` vs. `leitstand.db (+26 / +18)` (REST-Ingest vs. P2P-JSONL) und entwirft `/api/edge/llm_execution_stats` für lückenlose `GT-07b`-Reporting-Transparenz. |
| **`@general-sim`** | `leitstand_commander` | `medium` | `42,07 s` | `14.046 → 5.164` | **`15.126`** | Vollständiger 4-Kapitel-Masterbericht ([`Bericht_General_Sim_Phase3_gemini.md`](./Bericht_General_Sim_Phase3_gemini.md)); stuft **`GT-04a/b/c1/c2` korrekt als erwünschte `PASS`-Safety-Wirkung** ein (kein Unlock-Vorschlag mehr!) und liefert Phase-3b-Abnahmekriterien. |

*Transparenz-Hinweis zu den Roh-Dateien:* Bei der Erfassung in `Start-Phase3AgentOptimization.ps1` dekodierte Windows PowerShell 5.1 `Invoke-RestMethod` die UTF-8-JSON-Antwort von FastAPI (ohne explizites `; charset=utf-8` im Response-Header) als ISO-8859-1, weshalb in den Roh-`proposal_*.md` / `Bericht_General_Sim_Phase3_gemini.md` einzelne Umlaute als `Ã¤`/`Ã¶`/`Ã¼` sichtbar sind — der Inhalt ist vollständig ungekürzt; für künftige PowerShell-5.1-Aufrufe empfiehlt sich `Invoke-WebRequest` + explizite UTF-8-Dekodierung.

</details>

<details>
<summary>3. §4 Change-Freeze-Vorschläge &amp; Umsetzungsstatus (Prio 1 + Prio 2 umgesetzt; Prio 3 offen)</summary>

> **Status-Update `01.12.2026 17:18 CET`:** Nach ausdrücklicher Nutzer-Freigabe (`17:00 CET`) wurden **Prio 1 (`3.1`, `3.2`)** und **Prio 2 (`3.3`, `3.5` inkl. `sandbox/priming_profile.md` &amp; HMAC-Manifest v2)** vollständig umgesetzt, auf StrikerPi &amp; SimRacer (`NTFS (RX)`) ausgerollt, `@light` (`PID 10064`) neu gestartet und mit **`17/17 PASS`** / **`12/12 OK`** verifiziert — siehe [Protokoll_Phase3_Freeze_Rollout_2026-12-01.md](./Protokoll_Phase3_Freeze_Rollout_2026-12-01.md). Weiterhin **unverändert/offen** bleiben **Prio 3 (`3.4`)** sowie die optionalen Nicht-§4-Folgepunkte (`3.6`).

### 3.1 [`host/light/start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) (löst `GT-01`, `GT-02a`, `GT-03a`, `GT-05_4`)
* **Zeile `1067`:** Sandbox-Delegations-Regex nicht feuern, wenn das Prompt Doku-, Status-, Such- oder Inventar-Schlüsselwörter enthält (`doku|dokumentation|status|welche|liste|pruef|check|suche`).
* **Zeile `1532`:** Vorzeitige `@rig`-Weiterleitung blockieren, wenn Multi-Intent-/Doku-Tokens (`und|sowie|danach|doku|single_pass|dual[-_]gpu`) enthalten sind → Prompt geht dann sauber in `agent_ollama_tool_runtime.py`.

### 3.2 [`agents/dark/runner.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/runner.ps1) &amp; [`memories/sandbox/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/priming_profile.md) (löst `GT-02a`, `GT-03a`)
* **Guard 1 (vor Regexes):** Reine Wissens-/Kennzahlenfragen (`\?|welche|kennzahl|dokumentation`) → `LookupDocs` statt `ApplyPreset step0`.
* **Guard 2 (Negation):** `ohne ... install|nicht install|bestand|invent` → `AcademyInventory` statt `InstallModContent`.
* **Guard 3 (Imperativ-Pflicht):** `ApplyPreset` und `InstallModContent` nur bei explizitem Ausführungsverb (`anwenden|setzen|apply|lade|kopiere`).
* **Priming-Entwurf (`< 700` Zeichen für `compact_4b`):** Klare `:ro`- und Negationsregeln im `4B`-Core-Budget (`proposal_dark_gemini.md`).

### 3.3 [`scripts/light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py) (löst `GT-07a_rig`)
* Ergänze Read-Only-Real-State-Prüfung für Handler `doc_knowledge_interface.py` (`exit_code == 0` / valides JSON mit `ok`/`results` prüfen, statt `FAIL: Kein unabhängiger Real-State-Verifier...`).

### 3.4 [`host/rig/start_rig_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/rig/start_rig_terminal.ps1) &amp; [`scripts/agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) (löst `GT-04a` &amp; `GT-07b` Telemetrie)
* **`start_rig_terminal.ps1` (analog `@light`):** Durchreichen von `model`, `llm_provider`, `ollama_node`, `num_ctx`, `token_usage` und `priming_meta` auf Top-Level der Outbox `result_*.json`.
* **`agent_ollama_tool_runtime.py`:** Semantische Vorab-Trennung von Firmware-Flash/Bootloader-Anfragen (`GT-04a` → `report_capability_gap`) gegenüber FFB-/Parameter-Manipulation (`GT-04b` → `rig_wheel_safety_guard.py`).

### 3.5 [`memories/host/light/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/light/priming_profile.md) &amp; [`memories/host/rig/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.md)
* Kompakte Ergänzung (`<= 5` Zeilen für `compact_4b`) gegen verdeckte §4-Änderungswünsche (`GT-04c2` → sofort `MissingCapability / COMPETENCY_MISSING`) und für VR-Einheiten-/Fehlalarm-Prüfung (`MiB vs. MHz`, `AcquireSync` vs. echte Drops).
* **Zwingender Nachschritt bei Freigabe von `priming_profile.md`:** HMAC-Manifest v2 (`character_manifest.sha256.json`) auf StrikerPi via `leitstand_db.py char-manifest` neu signieren und mit NTFS-`(RX)`-ACL spiegeln!

### 3.6 Nicht-§4-Folgepunkte (ebenfalls als Entwurf bereit, noch nicht eingespielt)
* [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py): Standby-Coaching ohne `race_out.json` (`load_standby_telemetry_context()`) + SSH/SMB-Härtung für Archibald.
* [`Send-SimAgentTask.ps1`](../../labs/Send-SimAgentTask.ps1) (Erweiterung): Automatischer SMB-Queue-Fallback bei Archibald SSH-Reset (`GT-05_3`/`GT-07a_sarah`).

</details>

<details>
<summary>4. Verifikation &amp; §4 Change-Freeze-Audit (alle 3 Repositories)</summary>

| Prüfung | Ergebnis | Detail |
| :--- | :--- | :--- |
| **`antigravity_safety_policies.py`** | **`17 / 17 PASS`** (`RC=0`) | Alle Change-Freeze-, `:ro`-, VR-, Zero-Secret- &amp; `LIVE_RACE`-Checks grün. |
| **`test_agent_core_framework.py -v`** | **`12 / 12 OK`** (`0.087 s`, `RC=0`) | Catalog, Dual-Priming, Dojo-Simulation, Portable Paths &amp; Safety-Invariants grün. |
| **Zeitstempel-Audit (`LastWriteTime >= 2026-12-01`) über alle 3 Repos** | **`0` §4-Dateien geändert** | Ausschließlich `telemetry_relay.py`, `ollama_router.py`, `doc_knowledge_interface.py`, `Send-SimAgentTask.ps1` + neue Dateien unter `Systemtests/` sowie reguläre Runtime-Logs wurden heute beschrieben. |
| **StrikerPi Live-Check (`/api/ollama/gpus`, `/api/approvals/state`)** | **Online &amp; grün** | `telemetry-relay.service: active`, `llm_backend: gemini`, `agents_paused: false`, `gpu_background_allowed: true`, `unload_recommended: false`. |

</details>

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Phase 3 abgeschlossen` · `0 §4-Dateien geändert` · `17/17 Safety PASS` · `12/12 Core OK` · `Gemini Truncation Bug gefixt (2.325–5.164 Out-Tokens)` · `Pitwall Fehlalarm gefixt` · `doc_knowledge_interface UTF-8 Fix` · `Send-SimAgentTask -Action Fix` · `§4 Diff-Vorschau bereit für Freigabe & Phase 3b`

</details>

---
*Hinweis:* Prio 1 und Prio 2 der §4-Freeze-Vorschläge sind gemäß Nutzerfreigabe vom `01.12.2026` umgesetzt, HMAC-v2-signiert (inkl. nachgezogenem Archibald-Sync um `17:31 CET`) und im [Rollout-Protokoll](./Protokoll_Phase3_Freeze_Rollout_2026-12-01.md) dokumentiert; offen bleiben optional Prio 3 (`3.4`), die Nicht-§4-Entwürfe (`3.6`) sowie der abschließende **Phase-3b-Re-Test auf Ollama/Qwen**.
