> **Thema:** Change-Freeze Diff-Vorschau — Einheitliche Antigravity-SDK- & `AgentCharacter`-Vorlage für die 6 Agenten
> **Autor:** Michael Stürmer
> **Datum:** 28.11.2026

> [!IMPORTANT]
> Dieses Dokument ist eine **reine Diff-Vorschau** gemäß `AGENTS.md` §4 (Verbindlicher Selbstschutz / Change-Freeze). Keine der gezeigten Dateien (`AGENTS.md`, `*.agent.md`) wurde im Rollout automatisch verändert. Erst nach deiner ausdrücklichen Diff-Freigabe dürfen diese Konfigurationen übernommen werden.

<details>
<summary><b>Lernziele</b></summary>

- Den Aufbau des unveränderlichen **Frozen Core (`FrozenAgentCore`)** vom austauschbaren **Berufsprofil (`AgentCharacter`)** in der SPS-analogen Trennung zwischen Sicherheits-Grundprogramm (OB/FB mit Know-How-Schutz) und parametrierbaren Funktionsbausteinen sauber abgrenzen.
- Alle **Change-Freeze-Vorgaben nach `AGENTS.md` §4** beim Aktualisieren von `AGENTS.md` und `.github/agents/*.agent.md` lückenlos einhalten.
- Die zentralisierte Rückmeldekette (`@light` 2-Stufen-QA -> `General Sim` Bestätigung -> `/opt/general-sim/data/leitstand.db`) inklusive dynamischer Provider-Umschaltung (`Ollama` vs. `Gemini`) nachvollziehen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Überblick: Frozen Core vs. austauschbarer AgentCharacter</summary>

Alle 6 operativen Verbund-Agenten (`@general-sim`, `@light`, `@rig`, `@dark`, `@sarah`, `@rick`) nutzen technisch dieselbe eingefrorene Basisschicht in `ac-sandbox/shared/agents/core/`:

- **Eingefrorener Kern (`agent_core_framework.py`):** Sicherheits-Invarianten (`LIVE_RACE` 0 % Ollama-Last auf RTX 5070 Ti, `SINGLE_PASS_STEREO_REAL=0` & `USE_VRS=0`, `:ro`-Isolation, `AGENTS.md` §4 Change-Freeze, Zero-Secrets), Hybrid-SDK-Erkennung (`google.antigravity` auf Cyborg/SimRacer + Stdlib-Fallback auf StrikerPi/Edge/Sandbox), Leitstand-Bestätigungsschranke (`enforce_mandatory_feedback`), Auto-Revert + `wipe_ephemeral_state()`.
- **Nicht-eingefrorener Bereich (`character_model.py` + `memories/characters/*.json`):** Austauschbare Berufe (`AgentCharacter`) mit `job_name`, `skills_paths`, `capabilities`, `toolbox_tool_ids` und `allowed_hosts`.

</details>

<details>
<summary>1.2 Diff-Vorschau für <code>AGENTS.md</code> (zur separaten Freigabe)</summary>

```diff
--- a/AGENTS.md
+++ b/AGENTS.md
@@ -39,3 +39,10 @@
 ## 4. Verbindlicher Selbstschutz der Agenten (Change-Freeze)
 - **Normale Projektarbeit bleibt erlaubt:** Agenten dürfen im Rahmen konkreter Aufträge weiterhin Code, Skripte, Setups/Pitfiles (`.ini`), Logs und Doku bearbeiten.
 - **Selbständerungs-Sperre für Konfigurationen:** Kein Agent darf ohne ausdrückliche vorherige Nutzer-Freigabe (nach Diff-Vorschau) seine eigene oder fremde Agenten- und System-Konfigurationen ändern, überschreiben oder löschen (`*.agent.md`, `AGENTS.md`, `*.instructions.md`, `SKILL.md`, `approval_policy.json`, `*.code-workspace`, `settings.json`, `mcp.json`, `tasks.json`).
+
+## 5. Einheitlicher 6-Agenten-Strukturvertrag (`FrozenAgentCore` & `AgentCharacter`)
+- **Pflicht-Rückmeldung:** Ein Auftrag gilt erst nach erfolgreicher `@light`-2-Stufen-QA **und** Leitstand-Bestätigung durch `General Sim` (`leitstand_confirmed=1` in `/opt/general-sim/data/leitstand.db`) als abgeschlossen (`VerifiedSuccess`).
+- **Berufstausch mit Auto-Revert & Wipe:** `General Sim` darf ausschließlich vorab freigegebene (`approved`) und host-kompatible `AgentCharacter`-Profile autonom zuweisen; nach Auftragsende erfolgt via `finally` sofortiger Rückfall auf `default_character` inklusive `wipe_ephemeral_state()`.
+- **Dynamisches Provider-Switching:** Bei `ollama` gelten kompakte JSON-Schemas, aktives lokales Budget (`12` Cyborg / `20` SimRacer) und `512` Output-Tokens; bei `gemini` flache Interactions-Schemas, bis `64` Katalog-/Standby-Tools und `2048` Output-Tokens.
```

</details>

<details>
<summary>1.3 Diff-Vorschau für die 6 Custom-Agent-Definitionen (<code>.github/agents/*.agent.md</code>)</summary>

Nach Freigabe erhält jede der 6 Dateien (`general-sim.agent.md`, `light.agent.md`, `rig.agent.md`, `dark.agent.md`, `sarah.agent.md`, `rick.agent.md`) einen einheitlichen Referenz-Block unter Wahrung bestehender Change-Freeze-Klauseln:

```diff
--- a/.github/agents/<agent>.agent.md
+++ b/.github/agents/<agent>.agent.md
@@ -28,3 +28,11 @@
+
+## Einheitlicher Strukturvertrag (`FrozenAgentCore` + `AgentCharacter`)
+- **Eingefrorener Kern:** `C:\ac-sandbox\shared\agents\core\agent_core_framework.py` (`google.antigravity` SDK auf Cyborg/SimRacer, Pure-Python-Fallback auf StrikerPi/Edge).
+- **Standard-Beruf:** Verknüpft mit dem zugehörigen `approval_status="approved"`-Profil in `C:\ac-sandbox\shared\memories\characters\` und `leitstand.db`.
+- **Meldepflicht:** Ergebnisse, Probleme, fehlende Tools/Berufe und Status-Snapshots laufen zentral über `@light` an `General Sim` (`/api/leitstand/ingest`, `/api/leitstand/health`); ohne Leitstand-Bestätigung kein `VerifiedSuccess`.
+- **Auto-Revert & Wipe:** Nach temporärem Berufseinsatz zwingender Rückfall auf `default_character` + Löschung flüchtiger Arbeitszustände (`wipe_ephemeral_state()`).
```

Beispielhafter Abgleich mit den bestehenden Dateien:
- [`general-sim.agent.md`](../../.github/agents/general-sim.agent.md): Standardberuf `leitstand_commander`
- [`light.agent.md`](../../.github/agents/light.agent.md): Standardberuf `qa_orchestrator`
- [`rig.agent.md`](../../.github/agents/rig.agent.md): Standardberuf `vr_rig_specialist`
- [`dark.agent.md`](../../.github/agents/dark.agent.md): Standardberuf `sandbox_validator`
- [`sarah.agent.md`](../../.github/agents/sarah.agent.md): Standardberuf `pitwall_race_engineer`
- [`rick.agent.md`](../../.github/agents/rick.agent.md): Standardberuf `edge_infra_guardian`

</details>

<details>
<summary>1.4 Pitwall- & StrikerPi-Schnittstellenvertrag</summary>

1. Alle bestehenden Pitwall-REST- und WebSocket-Endpunkte (`/api/status`, `/api/agents/registry`, `/api/llm/*`, `/api/leitstand/{protocol,toolboxes,db/*,tools/*}`, `/ws/telemetry`, `/ws/terminal/{agent}`) bleiben vollständig kompatibel.
2. Neu hinzugekommene Endpunkte auf StrikerPi (`:8080`):
   - `GET /api/leitstand/characters`, `POST /api/leitstand/characters/request`, `POST /api/leitstand/characters/revert`
   - `POST /api/leitstand/ingest`, `GET /api/leitstand/health`, `POST /api/leitstand/health`
3. In `telemetry_relay.py` werden `general` und `general-sim` einheitlich aufgelöst (`/api/llm/gemini`, `/api/logs/task/{agent}/{task_id}`, `/api/leitstand/protocol/{task_id}`).

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. Vergleiche die im Change-Freeze blockierten Pfade in `agent_core_framework.py` mit [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py) und prüfe, wie `build_agent_safety_policies()` und `FrozenAgentCore.check_safety_invariants()` auf StrikerPi ohne installiertes `google.antigravity` übereinstimmen.
2. Simuliere einen fehlgeschlagenen Leitstand-Ingest (`stage_a_passed=false`) gegen `leitstand_db.py ingest` und verifiziere, dass `leitstand_confirmed = 0` sowie `final_status = "VerificationFailed"` resultieren.
3. Prüfe per `ProviderExecutionProfile`, weshalb `ollama` (`qwen3.5:4b` = `12` Tools, `qwen3.5:9b` = `20` Tools, `512` Output-Tokens) strikt von `gemini` (`64` Tools inkl. Standby, `2048` Tokens, flaches Interactions-Schema) getrennt parametriert wird.

</details>

<details>
<summary><b>Weiterführende Links & Quellen</b></summary>

- [05_Agents Modulübersicht](./README.md)
- [01 • Agent-Stilfibel, Didaktik-Ruler & 7-Stufen-Aufbau](./01_agent-stilfibel-und-didaktik-ruler.md)
- [02 • Agenten erstellen: Instructions, Rules & Prompts](./02_agenten-erstellen-instructions-rules-und-prompts.md)
- [`FrozenAgentCore` (`agent_core_framework.py`)](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py)
- [`AgentCharacter` (`character_model.py`)](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py)
- [`leitstand_db.py` (Schema v2)](../../../strikerpi-hub/general-sim/leitstand_db.py)

</details>

<details>
<summary><b>Chips & Kernaussagen</b></summary>

- `#ChangeFreeze` · `#FrozenAgentCore` · `#AgentCharacter` · `#LeitstandConfirmed` · `#AutoRevert` · `#EphemeralWipe` · `#HybridSDK` · `#OllamaGeminiSwitch`
- **Kein Schein-Erfolg:** Nur mit `@light` 2-Stufen-QA **und** `General Sim` Leitstand-Bestätigung (`leitstand_confirmed == 1`) entsteht `VerifiedSuccess`.
- **Sauberer Rückbau:** Nach jedem temporären Berufseinsatz räumt `finally` (`revert_character` + `wipe_ephemeral_state`) den Agenten-Kontext vollständig auf.
- **Vorschau statt Alleingang:** Geschützte `AGENTS.md`- und `*.agent.md`-Dateien werden erst nach expliziter Nutzerfreigabe editiert.

</details>

---
*Hinweis zur Organisation:* Diese Diff-Vorschau dient zur gezielten Freigabeprüfung gemäß `AGENTS.md` §4 und ist über die Rubrik [05_Agents](./README.md) verlinkt.
