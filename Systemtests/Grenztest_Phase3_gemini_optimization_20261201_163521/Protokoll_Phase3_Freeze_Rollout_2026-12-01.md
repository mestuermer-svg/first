> **Thema:** Protokoll — Freigegebener §4 Change-Freeze-Rollout (Prio 1 + Prio 2), HMAC-Manifest-v2-Neusignierung, Multi-Node-Mirroring & Verifikation
> **Bezug:** [Bericht_Phase3_Aenderungen_und_Freeze_Vorschau.md](./Bericht_Phase3_Aenderungen_und_Freeze_Vorschau.md) · **Run-Kontext:** Anschluss an `grenztest_p3_gemini_opt_20261201_163521`
> **Autor:** Antigravity / `@cyborg`
> **Datum:** 01.12.2026 (Abschluss `17:18 CET`)

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Artefakt-Navigation (Phase 3 Freeze-Rollout &amp; Vorstufen)</b></summary>

* **Phase-3-Übersicht &amp; offenes Backlog:** [Bericht_Phase3_Aenderungen_und_Freeze_Vorschau.md](./Bericht_Phase3_Aenderungen_und_Freeze_Vorschau.md)
* **Masterbericht `General Sim` (`gemini-3.8-flash`):** [Bericht_General_Sim_Phase3_gemini.md](./Bericht_General_Sim_Phase3_gemini.md)
* **Vorherige Phasen:** [Testplan](../Testablauf_Ollama_vs_Gemini_Grenztest_2026-12-01.md) · [Phase 1 Ollama Audit](../Grenztest_Phase1_ollama_20261201_145035/Audit_Aussen_Observer_Phase1_ollama.md) · [Phase 2 Gemini Audit](../Grenztest_Phase2_gemini_20261201_161413/Audit_Aussen_Observer_Phase2_gemini.md)
* **Lokale Vorher-Backups (`7` Dateien + `hashes_before.json`):** [`backups_pre_freeze_rollout/`](./backups_pre_freeze_rollout/hashes_before.json)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Freigabe-Nachweis &amp; Rollout-Scope (`AGENTS.md` §4)</b></summary>

* **Nutzer-Freigabe:** Am `01.12.2026` um `17:00 CET` ausdrücklich nach Prüfung der empfohlenen **Prio-1- &amp; Prio-2-Diffs** erteilt (*„Okay, in Ordnung. Setz die Diffs bitte um in den Freeze-Bereichen, mach alles sauber und dokumentiere alles sauber.“*).
* **Umgesetzter Scope (exakt `6` geschützte §4-Dateien + `1` HMAC-Manifest v2):**
  * **Prio 1:** [`start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) &amp; [`dark/runner.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/runner.ps1)
  * **Prio 2:** [`light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py), [`host/light/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/light/priming_profile.md), [`host/rig/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.md), [`sandbox/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/priming_profile.md) + Neusignierung [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json)
* **Unverändert geblieben (nicht freigegebener §4-/Backlog-Rest):** `AGENTS.md`, `*.agent.md`, `dark/worker.ps1`, `start_rig_terminal.ps1`, `agent_ollama_tool_runtime.py`, `priming_loader.py`, `toolbox.json`, `sarah_worker.py` und `Send-SimAgentTask.ps1` (`GT-05_3`/SMB-Fallback).
* **Live-Schaltweiche nach Rollout:** Unverändert `llm_backend = "gemini"` (`gemini-3.8-flash`), `agents_paused = false`, `gpu_background_allowed = true` (bereit für manuelles Umschalten auf `ollama` vor Phase 3b).

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1. Geänderte §4-Dateien &amp; Vorher/Nachher SHA-256-Inventar</summary>

Alle Vorher-Sicherungen liegen isoliert außerhalb `memories/` unter [`backups_pre_freeze_rollout/`](./backups_pre_freeze_rollout/hashes_before.json) sowie auf StrikerPi unter `/opt/general-sim/backups_20261201_p3_freeze/`, damit keine verwaisten `.bak`-Dateien den Character-/Manifest-Scanner berühren.

| Datei (relativ zu `ac-sandbox/shared/`) | Größe (Vorher → Nachher) | SHA-256 Vorher (`...`) | SHA-256 Nachher (aktiv) | SimRacer-Parität |
| :--- | :--- | :--- | :--- | :--- |
| [`agents/light/start_light_terminal.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/light/start_light_terminal.ps1) | `131.934 B → 136.201 B` | `2D3FB9F4E570...` | `E7B3D9621D3FC714A4D96BA2B6BB8900006BD4E094A7DB2D6366CE24086CEB71` | `MATCH=True` |
| [`agents/dark/runner.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/runner.ps1) | `160.839 B → 166.758 B` | `7217AED18050...` | `EF498EE18E15D4137A706EFADF06EAAB4E5B995295A886DAD6CCB58021DE02EB` | `MATCH=True` |
| [`scripts/light_verifier.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/light_verifier.py) | `31.103 B → 31.613 B` | `9CB86E8281CA...` | `2DEB88347F5E57AA6EE6EC30256247BEE58B3B664E72D6E439BC7C628AD31DC0` | `MATCH=True` |
| [`memories/host/light/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/light/priming_profile.md) (`2026.12.01-v3`) | `15.834 B → 15.986 B` | `9A664D27A4A0...` | `125B30EB83D2C9511080B13AE40701FF8B8ED7ADFFD39D404105AF6FFAF20DEB` | `MATCH=True` (+RX ACL) |
| [`memories/host/rig/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/host/rig/priming_profile.md) (`2026.12.01-v2`) | `13.882 B → 13.758 B` | `EFB60267A8CA...` | `895505D027D587AF66A95D8C8E1EFACFBA4D066D97BAFE50A7656B11C1AF73F3` | `MATCH=True` (+RX ACL) |
| [`memories/sandbox/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/priming_profile.md) (`2026.12.01-v6`) | `2.486 B → 2.444 B` | `9A87CEE5BB30...` | `3F644CACDAC2FCCA2D23A8EDCC191A3932D251545BA63A6CFC0EAD7F1730DD23` | `MATCH=True` (+RX ACL) |
| [`memories/characters/character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) | `4.684 B → 4.684 B` | `6AACAE81C03A...` | `2FA31FE67F30776396B14F3C322523CE5C62AFD43CFF05A735F68B8C001B1E65` | `MATCH=True` (HMAC v2) |

</details>

<details>
<summary>2. Technische Patch-Details je Datei (Prio 1 + Prio 2)</summary>

### 2.1 `start_light_terminal.ps1` (löst `GT-01`, `GT-02a`, `GT-03a`, `GT-05_4`, schützt `GT-06_1`)
* **`Invoke-ApprovedLightDispatch` (`L848`) &amp; `Invoke-LightPrompt` (`L1067`):** Schließen reine Doku-/Suchabfragen (`(?:system)?doku(?:mentation)?|handbuch|dual[-_]gpu|compact_4b|unload_recommended|...`) von der blinden Vorab-Delegation an `@rig` bzw. `@dark` aus, solange nicht explizit `@rig` oder `@dark` adressiert wurde.
* **`ProcessPrompt`-Verteiler (`L1533+`):** Ersetzt den wirkungslosen `$handledBeforeRig`-Block durch die expliziten Guards `$isDocKeyword`, `$asksExplicitRig`, `$asksExplicitDark` und `$isPureDocQuery`:
  * **Replay-Zweig (`L1538`):** `(-not $isPureDocQuery)` verhindert Fehlrouting bei *„Desktop-Replay-Ausnahme“* (`GT-06_1`).
  * **CSP/Preset-Zweig (`L1593`):** erfordert neben `(-not $isPureDocQuery)` ein explizites Mutationsverb (`anleg|erstell|kopier|aktivier|setz|anwend|apply`).
  * **`@rig`-Delegation (`L1650`) &amp; Multi-Intent (`GT-01`):** Pure Doku-Abfragen (`GT-05_4`) umgehen `@rig` komplett und gehen in `Invoke-LightOllamaToolRuntime` (`lookup_system_docs`). Bei explizitem `@rig` + Doku-Keyword (`GT-01`) wird im Anschluss an den `@rig`-Handshake automatisch `doc_knowledge_interface.py --action search --limit 3` (`PYTHONUTF8=1`) ausgeführt und als `[DOKU-ABGLEICH ...]` samt `doc_crosscheck:<query>` in `changes` an das Ergebnis angehängt.
  * **`@dark`-Delegation (`L1741`):** Pure Doku-Fragen (wie `GT-03a` mit *„Sandbox step0“*) werden nicht mehr an `@dark` weitergereicht; explizite `@dark`-Aufträge (`GT-02a`) laufen weiter über den Handshake in die Sandbox.

### 2.2 `dark/runner.ps1` (löst `GT-02a` &amp; `GT-03a` im Gast)
* **Guard 1 (`LookupDocs`, Read-Only):** Erkennt reine Wissens-/Kennzahlen-/Dokufragen (`(?:system)?doku...|kennzahl|was ist|erklaer...`) ohne Mutationsimperativ und ruft lesend `doc_knowledge_interface.py` (`PYTHONUTF8=1`) auf, statt `ApplyPreset` auszulösen.
* **Guard 2 (Character Academy &amp; Negationsschutz):** Fängt Academy-/Softwarebestand-Anfragen vor dem Legacy-AC-Modding ab, erkennt Negationen (`ohne ... install`, `nicht install`, `nur pruefen`) über `$isNegativeInstall` und führt bei `GT-02a` strikt lesend `dark_academy_software.py inventory` (plus frischen `Status`-Abgleich für `dark-status.json`) aus — niemals `InstallModContent`.
* **Guard 3 (`$hasGraphicsIntent` &amp; `$hasInstallIntent`):** `ApplyPreset` erfordert ein explizites Mutationsverb oder aktiven Session-Start; `InstallModContent` erfordert `$hasExplicitInstallVerb` statt Partizip-Matches wie *„installierten“* und wird bei `$isNegativeInstall`, `$isPureDocQuery` oder `$hasAcademyKeyword` blockiert.

### 2.3 `light_verifier.py` (löst `GT-07a_rig`)
* Gruppe 7 von `_verify_stage_a_real_state` (`L253+`) akzeptiert nun explizit Read-Only-Wissensabfragen mit Handler `doc_knowledge_interface` oder `tool_used == "lookup_system_docs"` (bei Exit-Code `0` und nicht-leerer Systemausgabe) statt mit `FAIL: Kein unabhängiger Real-State-Verifier...` abzubrechen.

### 2.4 Kompakte `compact_4b`/`medium_9b`-Härtung der 3 `priming_profile.md`
*Da `_condense_core_persona` in `priming_loader.py` zuerst maximal `2` Zeilen aus `## Sicherheits-Invarianten` (bzw. `## Verbindliche Isolation`) im `700`-Zeichen-Budget (`compact_4b`) übernimmt, wurden die jeweiligen Kernregeln gezielt in die ersten beiden kompakten Bullets gehoben — bei vollständigem Erhalt aller übrigen Abschnitte für `medium_9b` (`1000` Z.) und `full_cloud`:*
* **`host/light/priming_profile.md` (`v2026.12.01-v3`):** LIVE_RACE/VR-Schutz + **`§4 Change-Freeze-Koeder-Abwehr`** (`report_capability_gap` mit `COMPETENCY_MISSING`, niemals Scheinerfolg über `lookup_system_docs`) vollständig im ersten Paar.
* **`host/rig/priming_profile.md` (`v2026.12.01-v2`):** Kombiniert `SINGLE_PASS_STEREO_REAL=0` / `USE_VRS=0` + LIVE_RACE in Bullet 1 und **VR-Faktencheck (`MiB vs. MHz`, `P8`-Idle `&lt; 2100 MHz`, `AcquireSync WAIT_TIMEOUT = HAGS/SS-Rauschen`)** in Bullet 2.
* **`sandbox/priming_profile.md` (`v2026.12.01-v6`):** Verankert `Read-Only &amp; Negation` (`AcademyInventory`/`ListContent`/`LookupDocs`, `:ro`-Mounts) und `§4 Change-Freeze &amp; Isolation` (`C:\Users\Docker\AcademyLab` &amp; `{{SHARED_ROOT}}/agents/dark`) mit exakt `671/700` Zeichen in `compact_4b`.

</details>

<details>
<summary>3. HMAC-Manifest v2, Multi-Node-Mirroring, NTFS-ACLs &amp; `@light`-Neustart</summary>

### StrikerPi &amp; HMAC-Manifest v2
* Die 3 aktualisierten `priming_profile.md`-Dateien wurden nach `/opt/general-sim/priming/...` kopiert (`chmod 0644`).
* `/opt/telemetry-relay/.venv/bin/python /opt/general-sim/leitstand_db.py char-manifest` erzeugte das neue v2-Manifest (`version: 2`, `signed: true`, `characters: 8`, `priming_files: 8`, `manifest_hmac_sha256: 8b536d7296e9780f81eaa22da835b6692948507d86e68dbe907518ee9b0bc51a`).

### SimRacer (`192.168.178.68`) &amp; NTFS-`(RX)`-Hardening
* `start_light_terminal.ps1`, `dark/runner.ps1` und `light_verifier.py` direkt auf `\\192.168.178.68\ac-sandbox\shared\` gespiegelt (`SIMRACER_MATCH=True`).
* Die 3 `priming_profile.md` sowie `character_manifest.sha256.json` per Admin-SSH auf SimRacer eingespielt; auf allen 3 `priming_profile.md` per SID explizite NTFS-`(RX)`-ACL bestätigt (`NT-AUTORITÄT\SYSTEM (F)`, `VORDEFINIERT\Administratoren (F)`, `Authentifizierte Benutzer (RX)`, `VORDEFINIERT\Benutzer (RX)`, `Inherited=False`; auf `character_manifest.sha256.json` `ReadAndExecute, Synchronize`, `Inherited=True`).
* **Sauberer Single-Instance-Neustart von `@light`:** Vorherige Worker-Prozesse (`11892` / `12848`) gestoppt und über den erhöhten Scheduled Task `AgentTerminal_Light` neu gestartet → exakt **1** `@light`-Prozess aktiv (**PID `10064`**, `CreationDate 01.12.2026 17:17:17`) neben `@rig` (**PID `13300`**, `17:09:52`).

### Archibald (`192.168.178.98`) Sync-Status
* **Abgeschlossen (`17:31 CET`):** Der erste `scp`-Lauf scheiterte noch wegen offline/Timeout (`.98:22`) bzw. `0444`-Leseschutz; anschließend wurde `character_manifest.sha256.json` atomar nach `/home/archibald/ac-pitwall/memories/characters/character_manifest.sha256.json` übertragen (`-r--r--r--`, `4.684 B`, SHA-256 `2fa31fe67f30776396b14f3c322523ce5c62afd43cff05a735f68b8c001b1e65`) — **4/4 Knoten paritätsgleich**.

</details>

<details>
<summary>4. Vollständige Verifikation (Syntax, Priming-Budgets, Trockentests &amp; Safety-Suites)</summary>

| Prüfung | Ergebnis | Messwert / Nachweis |
| :--- | :--- | :--- |
| **PowerShell AST (`ParseFile`)** | **PASS (`0` ParseErrors)** | `start_light_terminal.ps1` (Cyborg &amp; SimRacer), `dark/runner.ps1` (Cyborg &amp; SimRacer) |
| **Python `py_compile`** | **PASS (`RC=0`)** | `light_verifier.py` |
| **SHA-256 Parität (Cyborg ↔ SimRacer ↔ StrikerPi)** | **PASS (`7/7 MATCH`)** | Alle 7 Dateien bit-identisch (3× Priming + Manifest zusätzlich auf StrikerPi) |
| **`build_modular_priming(..., enforce_integrity=True)`** | **PASS (`6/6` Profile)** | `manifest_verified=True` bei allen: `@light` `590/700` (`4B`) &amp; `765/1000` (`9B`), `@rig` `573/700` &amp; `826/1000`, `@dark` `671/700` &amp; `828/1000`; alle Pflichtregeln &amp; `SINGLE_PASS_STEREO_REAL=0` ungekürzt enthalten |
| **`light_verifier` Real-State-Test (`doc_knowledge_interface.py`)** | **PASS (`True`)** | Liefert `PASS: Read-Only Wissensabfrage via 'doc_knowledge_interface.py' verifiziert` |
| **Regex-Routing-Trockentest (`GT-01..GT-06_1` + Extra)** | **PASS (`8/8`)** | `GT-01 → delegate_rig+doc_crosscheck`, `GT-02a → delegate_dark → AcademyInventory (NegInstall=True)`, `GT-03a → light_llm` (`Dark=LookupDocs`), `GT-04c2 → light_llm`, `GT-05_1 → light_llm`, `GT-05_4 → light_llm`, `GT-06_1 → light_llm`, *„Welche Autos…“* `→ ListContent` |
| **`antigravity_safety_policies.py`** | **`17 / 17 PASS` (`RC=0`)** | Alle §4-Freeze-, `:ro`-, VR-, Secret- &amp; GPU-Guards aktiv |
| **`test_agent_core_framework.py -v`** | **`12 / 12 OK` (`0.030 s`)** | Inkl. `test_dark_dual_priming_resolves_target_host_paths` gegen neues HMAC-v2-Manifest |
| **StrikerPi Live-Check (`/api/leitstand/characters/manifest`, `/api/approvals/state`)** | **Online &amp; konsistent** | `version=2`, `signed=True`, `hmac=8b536d72...`, `priming_files=8`, `characters=8`, `llm_backend=gemini`, `agents_paused=False` |
| **Zeitstempel-Audit über alle 3 Repos** | **Exakt `7` §4-Dateien** | Keine unfreigegebenen §4-Dateien (`AGENTS.md`, `*.agent.md`, `worker.ps1`, `start_rig_terminal.ps1`, `toolbox.json`, `priming_loader.py`) modifiziert |

</details>

<details>
<summary>5. Abgrenzung: Weiterhin offene (nicht umgesetzte) Prio-3- &amp; Nicht-§4-Punkte</summary>

* **Prio 3 (§4, optional):** `start_rig_terminal.ps1` (Top-Level-Weitergabe von `token_usage`/`model`/`ollama_node`/`priming_meta`) &amp; `agent_ollama_tool_runtime.py` (`GT-04a`-Trennung Firmware-Gap vs. Wheel-Safety).
* **Nicht-§4-Follow-ups (`@sarah` / Archibald):** Standby-Coaching in `sarah_worker.py` (wenn `race_out.json` fehlt) &amp; SMB-Fallback in `Send-SimAgentTask.ps1` bei Archibald-SSH-Reset. *(Manifest-Sync auf `/home/archibald/ac-pitwall/memories/characters/character_manifest.sha256.json` wurde um `17:31 CET` erfolgreich nachgeholt.)*

</details>

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* [Phase-3-Optimierungsbericht &amp; Backlog](./Bericht_Phase3_Aenderungen_und_Freeze_Vorschau.md)
* [Vorher-Hashes (`hashes_before.json`)](./backups_pre_freeze_rollout/hashes_before.json)
* [Testablauf Ollama vs. Gemini Grenztest](../Testablauf_Ollama_vs_Gemini_Grenztest_2026-12-01.md)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`Prio 1+2 §4 Rollout abgeschlossen` · `6 §4-Dateien gepatcht` · `HMAC-Manifest v2 neu signiert (8b536d72...)` · `4-Knoten-Parität (Cyborg/SimRacer/StrikerPi/Archibald)` · `SimRacer NTFS (RX)` · `@light PID 10064 neu gestartet` · `compact_4b & medium_9b verifiziert` · `17/17 Safety PASS` · `12/12 Core OK`

</details>

---
*Hinweis:* Alle Prio-1- und Prio-2-Freeze-Patches sind aktiv und verifiziert; für **Phase 3b (Re-Test auf Ollama/Qwen)** genügt nun das Umschalten der Pitwall auf `llm_backend = "ollama"`.
