> **Thema:** Charakterbereiche (`AgentCharacter`, `priming_profile.md` &amp; `skills/*.md`) sauber primen, neue Profile erstellen, HMAC-signiert in Umlauf bringen &amp; Host-Kompatibilität verstehen
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Praxis-Leitfaden für `git-labor`, `assetto-corsa-content` &amp; `strikerpi-hub`)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Vorheriges:** [⬅️ 06 • Agentenverbund &amp; Test-Suite T1–T7](./06_agentenverbund-kommunikation-und-testlaeufe.md) · **Letztstand:** [📋 30.11.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)

**Verwandte Grundlagen &amp; System-Chronik (`05_Agents/`):**
- [04 • Priming, Memory &amp; Multi-Agent-Orchestrierung](./04_agenten-trainieren-primen-und-orchestrieren.md)
- [06 • Verbund-Architektur, Kommunikation &amp; Testläufe (`T1`–`T7`)](./06_agentenverbund-kommunikation-und-testlaeufe.md)
- 👉 **[07 • Charakterbereiche primen, erstellen &amp; verteilen (dieses Handbuch)](./07_charakterbereiche-primen-erstellen-und-verteilen.md)** *(aktuell)*
- [Stand 30.11. (T1–T7, Host-4K-Replay, 2-Stufen-Priming, HMAC v2 &amp; 50/50 Dual-GPU)](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Den **eingefrorenen Strukturkern (`FrozenAgentCore`)** sauber von den **austauschbaren Charakterbereichen** (`AgentCharacter`-JSONs, `priming_profile.md` und Skill-Playbooks `skills/*.md`) trennen.
* **Charakter- &amp; Priming-Dateien modellgerecht schreiben**, sodass [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) Sicherheits-Invarianten (`SINGLE_PASS_STEREO_REAL=0`, `LIVE_RACE`, `Change-Freeze`) auch bei `compact_4b` (`700 + 1.800` Zeichen) ungekürzt behält und Ebene-2-Playbooks treffsicher scort.
* Einen **neuen Charakter (`<character_id>.json`) samt Skill-Playbook** fehlerfrei nach `AgentCharacter`-Schema anlegen, über StrikerPi mit **HMAC-Manifest v2** signieren, in `leitstand.db` einpflegen und schreibgeschützt (**NTFS `(RX)`** auf SimRacer / `chmod 444` auf Archibald) auf alle Knoten ausrollen.
* Begründen, warum **nicht jeder Agent jeden Charakter verwenden darf** (`allowed_hosts`, `approval_status`, `HMAC v2`, Auto-Revert + Ephemeral-Wipe), und anhand der vollständigen 8-Charakter-Matrix entscheiden, wie man gezielte Spezial- oder breitere Diagnose-Profile entwirft.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Eingefrorener Kern vs. austauschbarer Charakterbereich (Was darf geändert werden?)</summary>

In der Verbund-Architektur gilt eine strikte Zweiteilung zwischen **unveränderlicher Sicherheits- und Transportmechanik (`FrozenAgentCore`)** und den **austauschbaren Fachrollen (`AgentCharacter` + Priming-/Skill-Artefakte)**:

| Schicht | Konkrete Dateien (Stand 30.11.2026) | Wer darf sie ändern? | Schutzmechanismus |
| :--- | :--- | :--- | :--- |
| **Eingefrorener Kern (`FrozenAgentCore` + §4)** | [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py), [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py), [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py), [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py), `AGENTS.md`, `*.agent.md`, `*.instructions.md` | **Niemals** autonom durch Agenten; ausschließlich nach expliziter Nutzer-Freigabe (nach Diff-Vorschau) | Change-Freeze-Guards + NTFS `(RX)` auf SimRacer |
| **Austauschbarer Charakterbereich** | • `ac-sandbox/shared/memories/characters/<character_id>.json`<br/>• `ac-sandbox/shared/memories/characters/skills/<skill_name>.md`<br/>• `ac-sandbox/shared/memories/{host/<agent>\|sandbox}/priming_profile.md` | **Du (Entwickler)** pflegst, erstellst und signierst neue Profile/Playbooks; Agenten dürfen sie nur **lesen** und im Rahmen eines freigegebenen Tasks **temporär wechseln** | **`character_manifest.sha256.json` v2 (HMAC-SHA256)** + `download_enabled: false` + NTFS `(RX)` / `chmod 444` |

> [!IMPORTANT]
> **Warum Agenten ihre eigenen Charaktere nicht selbst erweitern:**
> Da `download_enabled` im gesamten System fest auf `false` steht und jede lokale Mutation ohne erneute HMAC-Signatur mit `LEITSTAND_API_TOKEN` sofort `CharacterIntegrityError` auslöst, bleibt der auswechselbare Charakterbereich vollständig manipulationssicher gegen Drift durch Agenten.

</details>

<details>
<summary>1.2 Charakterbereiche sauber primen (2-Stufen-Regeln für 4B, 9B &amp; Cloud)</summary>

[`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) (`build_modular_priming`) zerlegt jede `priming_profile.md` und jedes Skill-Playbook deterministisch in **Ebene 1 (`core_persona`)** und **Ebene 2 (`skill_text`)**. Damit sowohl **`qwen3.5:4b`** (`compact_4b`: `700` + `1.800` Zeichen) als auch **`qwen3.5:9b`** (`medium_9b`: `1.000` + `3.000` Zeichen) und **Gemini Cloud** (`full_cloud`: `1.400` + `6.600` Zeichen) präzise arbeiten, beachte diese **6 Priming-Regeln**:

1. **Ebene-1-Marker im `priming_profile.md` exakt benennen:**
   - Alle `##`- oder `###`-Überschriften, die eines der Schlüsselwörter aus `_CORE_HEADING_MARKERS` enthalten (**`Mission`**, **`Sicherheits-Invarianten`**, **`Verbindlicher Change-Freeze`**, **`Anti-Halluzinations`**, **`Kernregeln`**, **`Verbindliche Isolation`**), landen garantiert in **`core_persona`** (Ebene 1 — immer im Prompt).
   - **Sortierung beachten:** Sicherheits-Invarianten, Isolation, Change-Freeze, Anti-Halluzination und Kernregeln werden automatisch **vor** `Mission` einsortiert, damit Schutzregeln nie aus dem Budget rutschen.
2. **Harte Invarianten als kompakte Einzel-Bullets (`<= 265` Zeichen) schreiben:**
   - In `compact_4b` gilt `per_bullet_cap = 265` (`280` in `medium_9b`, `360` in `full_cloud`). Wichtige Werte (z. B. `SINGLE_PASS_STEREO_REAL=0`, `USE_VRS=0`, `LIVE_RACE`) müssen deshalb in **einzelnen kurzen Zeilen deutlich unter `265` Zeichen** stehen — sonst werden Parameter am Zeilenende abgeschnitten.
   - Innerhalb einer `core`-Sektion nimmt der Loader in `compact_4b` max. `2` Zeilen bei `Sicherheits-Invarianten`/`Isolation` bzw. `1` Zeile bei `Mission` (`line_cap = 135` für `Mission`).
3. **Alle Fachdetails in Ebene-2-Sektionen oder `characters/skills/*.md` auslagern:**
   - Jede Überschrift **ohne** `_CORE_HEADING_MARKERS` sowie jede Markdown-Datei in `ac-sandbox/shared/memories/characters/skills/*.md` wird als Ebene-2-Kandidat behandelt.
   - `_score_candidate()` bewertet Kandidaten gegen bereinigte Wörter (`>= 3` Zeichen, Umlaute gefaltet) aus dem **User-Prompt** (`+3` exakter Treffer / `+2` Wortstamm `>= 5` Zeichen) plus den **`capabilities` / `character_id`** des aktiven `AgentCharacter` (`+2` bis `+5` Bonus für Playbooks in `skills/*.md`). Maximal **`3`** Blöcke werden in `skill_text` geladen.
4. **Skill-Playbooks gezielt kompakt halten (`~1.000–1.700` Zeichen):**
   - Damit ein ganzes Playbook sogar ins `compact_4b`-Skill-Budget (`1.800` Zeichen) ungekürzt passt (wie [`vr_frametime_diagnostics.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vr_frametime_diagnostics.md) mit `1.203` Bytes und [`setup_preset_qa.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/setup_preset_qa.md) mit `1.299` Bytes), sollte es **`15–25` prägnante Zeilen** nicht überschreiten.
5. **Trigger-Metadaten an den Kopf jedes Playbooks setzen:**
   - Beginne mit `# Skill Playbook: ...` und den Kopfzeilen `- **Capabilities:** <capability_1>, <capability_2>` sowie `- **Target Nodes:** <node_1>, <node_2>`. So matchen sowohl Prompt-Begriffe als auch `AgentCharacter.capabilities` zuverlässig.
6. **Klare Befehls- statt Romanform:**
   - Nummerierte Checklisten (`1. Prüfe ...`, `2. Setze ...`, `3. Belege Vorher-/Nachher-Diff + SHA-256`) liefern bei kleinen Modellen (`4B`/`9B`) wesentlich stabilere Tool-Calls als lange Fließtexte.

</details>

<details>
<summary>1.3 Neuen Charakter (<code>AgentCharacter</code> JSON) &amp; Skill-Playbook erstellen (Vorlagen)</summary>

Lege neue Charaktere im Master-Workspace unter `C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\` als `<character_id>.json` an und das passende Fach-Playbook unter `characters\skills\<skill_name>.md`.

### A) Vorlage für ein neues `AgentCharacter`-JSON (`<character_id>.json`)

```json
{
  "character_id": "vr_telemetry_audit_specialist",
  "job_name": "VR- & Telemetrie-Audit-Spezialist (Read-Only)",
  "role_description": "Vorab freigegebener Tauschberuf für konsistente VR-Frametime-, Display- und Telemetrie-Audits mit anschließendem Auto-Revert und Ephemeral-Wipe.",
  "default_for_agent": "",
  "approval_status": "approved",
  "allowed_hosts": [
    "simracer",
    "cyborg"
  ],
  "skills_paths": [
    "Doku/07_VR_Engineering/01_vr-architektur-frametimes-und-diagnose.md",
    "Doku/05_Agents/07_charakterbereiche-primen-erstellen-und-verteilen.md"
  ],
  "capabilities": [
    "vr_telemetry",
    "display_diagnostics",
    "rig_status"
  ],
  "toolbox_tool_ids": [
    "analyze_vr_telemetry",
    "inspect_display_and_nvidia",
    "manage_rig_hub",
    "lookup_system_docs",
    "report_capability_gap"
  ],
  "priming_profile_ref": "host/rig/priming_profile.json"
}
```

| JSON-Feld | Pflicht / Bedeutung | Regel für fehlerfreien Betrieb |
| :--- | :--- | :--- |
| **`character_id`** | Eindeutige ID (`snake_case`) | Muss exakt zum Dateinamen `<character_id>.json` passen. |
| **`default_for_agent`** | Standard-Bindung an festen Agenten | **`""` (leer)** bei einwechselbaren Tauschberufen; kanonische ID (`general-sim`, `light`, `rig`, `dark`, `sarah`, `rick`) **nur** für Standardberufe. |
| **`approval_status`** | Freigabe-Status für General Sim | Erst nach deiner Prüfung auf **`"approved"`** setzen (`"pending"` wird von `find_matching_character()` blockiert). |
| **`allowed_hosts`** | Host-Whitelist des Charakters | Legt hart fest, auf welchen Ziel-Knoten der Charakter laufen darf (`"simracer"`, `"cyborg"`, `"sandbox"`, `"ac-sandbox"`, `"archibald"`, `"strikerpi"`). |
| **`capabilities`** | Schlagwörter für Swap &amp; Scoring | Matcht bei `char-req --capability` sowie im Ebene-2-Scoring von `priming_loader.py`. |
| **`toolbox_tool_ids`** | Kanonische Werkzeug-IDs | Nur Tool-Namen eintragen, die real in den jeweiligen `toolbox.json`-Dateien existieren (`lookup_system_docs` &amp; `report_capability_gap` immer aufnehmen). |
| **`priming_profile_ref`** | Zugehörige Basis-Priming-Referenz | Metadaten-Verweis (z. B. `"host/rig/priming_profile.json"`, `"sandbox/priming_profile.json"`). Die reale Ebene-1-Datei wird durch `priming_loader.py` anhand des Ziel-Agenten geladen (`host/<agent>/priming_profile.md` bzw. `sandbox/priming_profile.md`). |

### B) Vorlage für ein passendes Ebene-2-Skill-Playbook (`skills/<skill_name>.md`)

```markdown
# Skill Playbook: <Titel> (`<skill_name>`)

- **Capabilities:** `<capability_1>`, `<capability_2>`, `<capability_3>`
- **Target Nodes:** `simracer`, `cyborg`

## Ziel & Sicherheits-Schranken
- <Kurze fachliche Zielsetzung in 1 Zeile (max. 200 Zeichen).>
- **Sicherheits-Invariante:** <Konkrete harte Sperre (z. B. Read-Only, kein Schreibzugriff bei LIVE_RACE).>

## Prüf-Checkliste (Reihenfolge)
1. **Messwerte prüfen:** <Konkrete Log-/INI-/API-Ziele und Schwellwerte>
2. **Ausführen / Gegenprobe:** <Welches Toolbox-Werkzeug genutzt wird>
3. **Nachweis:** <Vorher-/Nachher-Diff, Exit-Code oder `report_capability_gap`>
```

</details>

<details>
<summary>1.4 In Umlauf bringen: 5-Schritte-Rollout (Signieren, Verteilen, Schreibschutz &amp; Test)</summary>

Sobald ein neuer Charakter, ein neues `skills/*.md` oder eine aktualisierte `priming_profile.md` fertig ist, bringst du die Änderung über diesen reproduzierbaren **5-Schritte-Rollout** vom Laptop (`VanstrikeCyborg`) sicher in den Verbund:

> [!NOTE]
> **SSH- &amp; ACL-Besonderheiten:** `strikerpi` läuft über SSH direkt als `root` (kein `sudo` erforderlich). Auf `simracer` sind `memories\characters` und `agents\core` per NTFS `(RX)` gesperrt — stage Dateien per `scp` über `C:\Temp\char_stage\` und aktualisiere per `ssh simracer` (Admin), bevor du `(RX)` wieder setzt.

1. **Schritt 1 — Master lokal anlegen &amp; `priming_profile.md`-Enden bereinigen:**
   - Neue `<character_id>.json` nach `C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\` und optional `<skill>.md` nach `...\characters\skills\` schreiben (UTF-8 ohne BOM).
2. **Schritt 2 — Auf StrikerPi hochladen, HMAC-Manifest v2 signieren &amp; `leitstand.db` syncen:**
   ```powershell
   # 1. Neue Dateien nach StrikerPi übertragen
   scp C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\<character_id>.json strikerpi:/opt/general-sim/characters/
   scp C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\skills\<skill>.md strikerpi:/opt/general-sim/characters/skills/
   # (Falls eine priming_profile.md geändert wurde: ebenfalls nach /opt/general-sim/priming/host/<agent>/ bzw. /opt/general-sim/priming/sandbox/ kopieren!)

   # 2. Manifest v2 neu bauen, mit LEITSTAND_API_TOKEN signieren & SQLite-Bibliothek aktualisieren
   ssh strikerpi "/opt/telemetry-relay/.venv/bin/python -c 'import json, sys; from pathlib import Path; sys.path.insert(0, \"/opt/general-sim\"); from leitstand_db import build_character_manifest; m = build_character_manifest(); assert m[\"signed\"], \"LEITSTAND_API_TOKEN fehlt\"; Path(\"/opt/general-sim/characters/character_manifest.sha256.json\").write_text(json.dumps(m, indent=2, ensure_ascii=False)+\"\n\", encoding=\"utf-8\"); print(\"SIGNED_OK v\"+str(m[\"version\"]), \"chars=\"+str(len(m[\"characters\"])), \"priming=\"+str(len(m[\"priming_files\"])), \"hmac=\"+m[\"manifest_hmac_sha256\"][:12])'"
   ssh strikerpi "/opt/telemetry-relay/.venv/bin/python /opt/general-sim/leitstand_db.py sync && systemctl restart telemetry-relay.service"

   # 3. Signiertes Manifest v2 ins lokale Master-Repo zurückholen
   scp strikerpi:/opt/general-sim/characters/character_manifest.sha256.json C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\
   ```
3. **Schritt 3 — Auf SimRacer ausrollen &amp; NTFS Read-Only `(RX)` verriegeln (deckt `@dark` direkt mit ab):**
   ```powershell
   ssh simracer "powershell -NoProfile -Command `"New-Item -ItemType Directory -Force -Path 'C:\Temp\char_stage\skills' | Out-Null`""
   scp C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\character_manifest.sha256.json C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\<character_id>.json simracer:C:/Temp/char_stage/
   scp C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\skills\<skill>.md simracer:C:/Temp/char_stage/skills/

   $simDeploy = @'
   Copy-Item -Force 'C:\Temp\char_stage\*.json' 'C:\ac-sandbox\shared\memories\characters\'
   Copy-Item -Force 'C:\Temp\char_stage\skills\*.md' 'C:\ac-sandbox\shared\memories\characters\skills\'
   Remove-Item -Recurse -Force 'C:\Temp\char_stage'
   icacls 'C:\ac-sandbox\shared\memories\characters' /inheritance:d /T
   icacls 'C:\ac-sandbox\shared\memories\characters' /grant:r '*S-1-5-18:(OI)(CI)(F)' '*S-1-5-32-544:(OI)(CI)(F)' '*S-1-5-32-545:(OI)(CI)(RX)' '*S-1-5-11:(OI)(CI)(RX)' /T
   '@
   $b64 = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($simDeploy))
   ssh simracer "powershell -NoProfile -EncodedCommand $b64"
   ```
   *(Hinweis: `@dark` in `ac-win11-sandbox` liest dieselben Dateien unmittelbar über `\\host.lan\Data\memories\characters\` — ein separater Container-Copy ist nicht nötig.)*
4. **Schritt 4 — Auf Archibald (`@sarah`) verteilen &amp; `chmod 444` setzen:**
   ```powershell
   ssh archibald "mkdir -p /home/archibald/ac-pitwall/memories/characters/skills && chmod u+w /home/archibald/ac-pitwall/memories/characters/character_manifest.sha256.json 2>/dev/null || true"
   scp C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\character_manifest.sha256.json archibald:/home/archibald/ac-pitwall/memories/characters/
   scp C:\Users\strik\assetto-corsa-content\ac-sandbox\shared\memories\characters\skills\<skill>.md archibald:/home/archibald/ac-pitwall/memories/characters/skills/
   ssh archibald "chmod 444 /home/archibald/ac-pitwall/memories/characters/character_manifest.sha256.json /home/archibald/ac-pitwall/memories/characters/skills/*.md && systemctl --user restart sarah-agent.service && systemctl --user is-active sarah-agent.service"
   ```
5. **Schritt 5 — Verifikation &amp; praktischer Aufruf im Betrieb:**
   ```powershell
   # HTTP-Manifest & SQLite-Katalog prüfen
   Invoke-RestMethod "http://192.168.178.86:8080/api/leitstand/characters/manifest" | Select-Object version, signed
   ssh strikerpi "/opt/telemetry-relay/.venv/bin/python /opt/general-sim/leitstand_db.py chars"

   # Dry-Run der Host-Kompatibilität (Autonomer Berufstausch-Check)
   ssh strikerpi "/opt/telemetry-relay/.venv/bin/python /opt/general-sim/leitstand_db.py char-req --agent light --character <character_id> --host simracer --dry-run"

   # Gezielter Live-Lauf mit Auto-Revert & Ephemeral-Wipe
   ssh simracer "python C:\ac-sandbox\shared\scripts\agent_ollama_tool_runtime.py --agent light --character <character_id> --prompt `"Pruefe das Setup`" --backend ollama"
   ```
   Optional über die StrikerPi REST-API (erfordert `LEITSTAND_API_TOKEN`): `POST /api/leitstand/characters/request` und nach Abschluss `POST /api/leitstand/characters/revert`.

</details>

<details>
<summary>1.5 Können alle Agenten alle Charaktere verwenden? (3 Schutzschranken &amp; Live-Matrix)</summary>

**Klare Antwort: Nein — bewusst nicht pauschal.** Ein Agent übernimmt einen fremden Charakter nur dann temporär, wenn [`find_matching_character()`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) und die Laufzeitumgebung **alle drei Schranken** passieren:

1. **Schranke 1 — Host-Kompatibilität (`allowed_hosts`):**
   - `AgentCharacter.supports_host(host_node)` prüft über `_normalize_host()`, ob der Ziel-Knoten des anfragenden Agenten in `allowed_hosts` steht.
   - Passt der Host nicht, blockiert der Leitstand den Wechsel hart mit **`host_incompatible_blocked`** (`approved: false`). So kann `@sarah` (auf `archibald`) z. B. **keinen** `vr_rig_specialist` (`allowed_hosts: ["simracer"]`) übernehmen, und `@light` (auf `simracer`) kann **keinen** `sandbox_validator` (`allowed_hosts: ["sandbox", "ac-sandbox"]`) laden.
2. **Schranke 2 — Vorab-Freigabe &amp; Integrität (`approval_status == "approved"` + HMAC v2):**
   - Nicht freigegebene Profile (`approval_status != "approved"`) führen zu `character_missing_escalated_to_user` (`download_enabled: false`). Jede Abweichung am Manifest oder an Skill-Dateien blockiert der Loader mit `CharacterIntegrityError`.
3. **Schranke 3 — Toolbox-Realität + Auto-Revert &amp; Wipe:**
   - Ein Charakter tauscht **Rollenfokus, Capabilities und Ebene-2-Skill-Playbooks**, erzeugt auf einem Zielhost aber **keine** nicht existierenden CLI-Werkzeuge. Fehlt einem Agenten ein in `toolbox_tool_ids` genanntes Tool in seiner lokalen `toolbox.json`, ruft er `report_capability_gap` statt eines Schein-Erfolgs auf.
   - Nach jedem Task greift `finally`: der Agent kehrt sofort zu `default_for_agent` zurück und leert temporäre Schlüssel (`wipe_ephemeral_state()`).

### Vollständige Live-Kompatibilitäts-Matrix aller `11` aktuellen Charaktere (Stand `06.12.2026`)

| `character_id` | Typ | `default_for_agent` | `allowed_hosts` | Wer darf ihn aktuell laden? |
| :--- | :--- | :--- | :--- | :--- |
| **`leitstand_commander`** | Standard | `general-sim` | `strikerpi`, `cyborg`, `simracer` | `@general-sim` (`StrikerPi`), sowie bei kompatiblem Swap auf `cyborg` / `simracer` (`@cyborg`, `@light`, `@rig`) |
| **`qa_orchestrator`** | Standard | `light` | `simracer`, `cyborg` | `@light` (`simracer`), `@rig` (`simracer`) und Cyborg-Ausführung (`4B`) |
| **`vr_rig_specialist`** | Standard | `rig` | `simracer` | **Ausschließlich Agenten auf `simracer`** (`@rig`, `@light`) — blockiert für `@dark`, `@sarah`, `@rick` |
| **`sandbox_validator`** | Standard | `dark` | `sandbox`, `ac-sandbox` | **Ausschließlich `@dark`** innerhalb `ac-win11-sandbox` — blockiert für `@light`/`@rig`/`@sarah`/`@rick` |
| **`pitwall_race_engineer`** | Standard | `sarah` | `archibald`, `cyborg` | `@sarah` (`archibald`) und Cyborg-Knoten (`cyborg`) — blockiert auf `simracer`, `sandbox`, `strikerpi` |
| **`edge_infra_guardian`** | Standard | `rick` | `strikerpi` | **Ausschließlich `@rick` / `@general-sim` auf `strikerpi`** — blockiert auf allen anderen Hosts |
| **`setup_and_preset_qa`** | **Tauschberuf** | `""` | `sandbox`, `ac-sandbox`, `simracer` | **`@dark`** (`sandbox`) sowie **`@light` / `@rig`** (`simracer`) — blockiert für `@sarah` (`archibald`) und `@rick` (`strikerpi`) |
| **`telemetry_diagnostics_specialist`** | **Tauschberuf** | `""` | `simracer`, `cyborg` | **`@rig` / `@light`** (`simracer`) sowie **`cyborg`-Fallback** (`4B`) — blockiert für `@dark`, `@sarah`, `@rick` |
| **`cm_track_architect`** | **Tauschberuf** | `""` | `simracer`, `sandbox`, `ac-sandbox`, `cyborg` | **`@light` / `@rig`** (`simracer`, `cyborg`-Fallback) und `@dark` (`sandbox` — `.kn5`/POT-DDS-Mipmapping mit Standby-Aktivierung) |
| **`cm_csp_operator`** | **Tauschberuf** | `""` | `simracer`, `sandbox`, `ac-sandbox`, `cyborg` | **`@light` / `@rig`** (`simracer`, `cyborg`) und `@dark` (`sandbox` — Content Manager &amp; CSP v0.2.11 über `manage_cm_csp_config`) |
| **`vivehub_vr_expert`** | **Tauschberuf** | `""` | `simracer`, `sandbox`, `ac-sandbox`, `cyborg` | **`@rig` / `@light`** (`simracer`, `cyborg`-Failover `4B`) und `@dark` (`sandbox` — VIVE Hub `2.5.6`, `RRServer 2.3.5`, OpenXR &amp; `manage_vivehub_vr`) |

> [!TIP]
> **Wie man einen universellen Charakter für *alle* Agenten baut — und die `@dark`-Dojo-Ausnahme:**
> - **Produktiv-Hosts (strikt):** Für echte Host-Agenten (`@light`, `@rig`, `@sarah`, `@rick`, `@general-sim`) gilt `allowed_hosts` ohne Ausnahme. Möchtest du eine reine Analyse-, Doku- oder Review-Rolle für **jeden** Knoten, trage alle 5 Hosts (`["simracer", "cyborg", "sandbox", "archibald", "strikerpi"]`) in `allowed_hosts` ein und nutze nur überall vorhandene Tools (`lookup_system_docs`, `report_capability_gap`).
> - **`@dark` Sandbox-Training-Dojo (Vorbereitung in `ac-win11-sandbox`):** Innerhalb der isolierten Windows-11-Sandbox darf **`@dark`** über `allow_sandbox_dojo` **alle `approved`-Charaktere** laden, primen und im Trainingsbetrieb erproben — Produktiv-Tools anderer Hosts bleiben dabei über ein Ausführungs-Airgap gesperrt (`sandbox_simulated_dry_run`). Details siehe Abschnitt `1.6`.

</details>

<details>
<summary>1.6 Sandbox-Charakter-Dojo (<code>@dark</code>) &amp; Portable Pfad-Abstraktion (<code>{{TOKEN}}</code>)</summary>

Damit Charaktere, Skill-Playbooks und Priming-Entwürfe isoliert innerhalb der Windows-11-Sandbox (`@dark`) trainiert und anschließend **ohne defekte Sandbox-Pfade** auf dem SimRacer-Host, Cyborg, Archibald oder StrikerPi eingesetzt werden können, arbeitet der Verbund mit [`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py) und [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py):

### A) Lösung des Pfad-Schnittstellenproblems (3-Stufen-Pfad-Abstraktion)

| Phase | Mechanismus | Effekt |
| :--- | :--- | :--- |
| **1. Disk &amp; Manifest v2** | Priming- &amp; Skill-Dateien speichern hostneutrale Platzhalter `{{TOKEN}}` (z. B. `{{AC_CFG}}/video.ini`). | Eine einzige HMAC-SHA256-Signatur in `character_manifest.sha256.json` gilt identisch über alle 5 Rechner. |
| **2. Runtime-Auflösung (`priming_loader.py`)** | Erst **nach** bestandener HMAC-Prüfung auf den Rohdateien übersetzt `resolve_logical_paths_in_text()` jedes `{{TOKEN}}` im Arbeitsspeicher in die nativen Pfade von `host_node`. | `@dark` sieht `C:\Users\Docker\...` und `\\host.lan\Data`; `@rig`/`@light` sehen `C:\Users\Mike\...` und `C:\ac-sandbox\shared`; `@sarah` sieht `/home/archibald/ac-pitwall`. |
| **3. Promotion-Gate (`export-portable`)** | Beim Export aus dem Sandbox-Dojo konvertiert `abstract_host_paths_to_tokens()` alle harten Sandbox-/Host-Pfade zurück nach `{{TOKEN}}`; `lint_portable_paths()` prüft auf `0` Restwarnungen. | Verhindert zuverlässig, dass beim Übernehmen auf den Host unlesbare Sandbox-Pfade zurückbleiben (`remaining_warnings_count == 0`). |

#### Alle `12` portablen Pfad-Tokens im Überblick (`HOST_PATH_PROFILES`)

| Token | Sandbox (`@dark`) | SimRacer Host (`@light` / `@rig`) | Archibald (`@sarah`) | StrikerPi (`@general-sim` / `@rick`) |
| :--- | :--- | :--- | :--- | :--- |
| **`{{SHARED_ROOT}}`** | `\\host.lan\Data` | `C:\ac-sandbox\shared` | `/home/archibald/ac-pitwall` | `/opt/general-sim` |
| **`{{AC_ROOT}}`** | `C:\AssettoCorsa` | `C:\Program Files (x86)\...\assettocorsa` | *(nicht lokal)* | *(nicht lokal)* |
| **`{{AC_DOCS}}`** | `C:\Users\Docker\Documents\Assetto Corsa` | `C:\Users\Mike\Documents\Assetto Corsa` | `/home/archibald/ac-pitwall` | *(nicht lokal)* |
| **`{{AC_CFG}}`** | `...\Docker\Documents\Assetto Corsa\cfg` | `...\Mike\Documents\Assetto Corsa\cfg` | `/home/archibald/ac-pitwall/cfg` | *(nicht lokal)* |
| **`{{AC_SETUPS}}`** | `...\Docker\Documents\Assetto Corsa\setups` | `...\Mike\Documents\Assetto Corsa\setups` | `/home/archibald/ac-pitwall/setups` | *(nicht lokal)* |
| **`{{AC_LOGS}}`** | `...\Docker\Documents\Assetto Corsa\logs` | `...\Mike\Documents\Assetto Corsa\logs` | `/home/archibald/ac-pitwall/logs` | `/opt/general-sim/logs` |
| **`{{AC_REPLAYS}}`** | `...\Docker\Documents\Assetto Corsa\replay` | `...\Mike\Documents\Assetto Corsa\replay` | `/home/archibald/ac-pitwall/replays` | `/opt/general-sim/replays` |
| **`{{CHARACTERS_DIR}}`** | `\\host.lan\Data\memories\characters` | `C:\ac-sandbox\shared\memories\characters` | `.../memories/characters` | `/opt/general-sim/characters` |
| **`{{SKILLS_DIR}}`** | `\\host.lan\Data\memories\characters\skills` | `C:\ac-sandbox\shared\memories\characters\skills` | `.../memories/characters/skills` | `/opt/general-sim/characters/skills` |
| **`{{MEMORIES_DIR}}`** | `\\host.lan\Data\memories` | `C:\ac-sandbox\shared\memories` | `/home/archibald/ac-pitwall/memories` | `/opt/general-sim/priming` |
| **`{{SCRIPTS_DIR}}`** | `\\host.lan\Data\scripts` | `C:\ac-sandbox\shared\scripts` | `/home/archibald/ac-pitwall` | `/opt/telemetry-relay` |
| **`{{PYTHON_EXE}}`** | `C:\Program Files\Python311\python.exe` | `python` | `/home/archibald/ac-pitwall/.venv/bin/python` | `/opt/telemetry-relay/.venv/bin/python` |

### B) `@dark` Dojo-Nutzung nach dem Sandbox-Start (`dark_character_dojo.py`)

1. **Sicherheits-Airgap &amp; Dual-Priming:**
   - Über `request_character_swap(..., host_node="sandbox")` und `leitstand_db.py char-req --agent dark --host sandbox` lädt `@dark` jedes der `8` (und künftiger `approved`) Profile (`sandbox_training_mode: true`), kombiniert `@dark`s `:ro`-Isolation in Ebene 1 mit dem Ziel-Priming (`target_character_priming_key`), validiert Tool-Aufrufe gegen `ollama_schema` + `check_safety_invariants()` und führt **host-exklusive Tools** ausschließlich als **`sandbox_simulated_dry_run`** (`PASSED_SIMULATION`) aus — nach Auftragsende greifen sofort Auto-Revert auf `sandbox_validator` und `wipe_ephemeral_state()`.
2. **Direkte Slash-Befehle im `@dark`-Terminal (`start_dark_terminal.ps1`):**
   - `/char list` → Alle in der Sandbox ladbaren Charaktere inkl. nativer vs. simulierter Tools auflisten
   - `/char preview <character_id> [prompt]` → Dual-Priming-Vorschau inkl. `portability_lint_warnings` anzeigen
   - `/char train <character_id> <prompt>` → Charakter-Training mit Ollama (`qwen3.5:4b`/`9b`), Airgap-Simulation und JSON-Trainingsprotokoll in `agents/dark/training_sessions/`
   - `/char export <input_file> [output_file]` → Physische Pfade in `{{TOKEN}}` abstrahieren (Ablage sicher in `agents/dark/training_drafts/`, blockiert gegen direkten Change-Freeze-Write)
3. **Aufruf per CLI oder `Send-SimAgentTask.ps1` (`worker.ps1`):**
   ```powershell
   # Im @dark-Gast oder direkt auf SimRacer als Dry-Run / Preview:
   python C:\ac-sandbox\shared\agents\dark\dark_character_dojo.py list
   python C:\ac-sandbox\shared\agents\dark\dark_character_dojo.py prime-preview --character vr_rig_specialist --prompt "Pruefe VR Frametime" --target-host sandbox
   python C:\ac-sandbox\shared\agents\dark\dark_character_dojo.py train --character vr_rig_specialist --prompt "Analysiere SteamVR Frametimes und AcquireSync" --backend ollama
   python C:\ac-sandbox\shared\agents\dark\dark_character_dojo.py export-portable --input C:\Temp\draft.md --output C:\ac-sandbox\shared\agents\dark\training_drafts\draft.portable.md

   # Per Handshake-Queue (bei laufender Sandbox):
   .\labs\Send-SimAgentTask.ps1 -TargetAgent dark -Action TrainCharacter -Params @{ character = "vr_rig_specialist" } -Prompt "Analysiere SteamVR Frametimes" -Wait
   ```

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Aufgabe 1 — `core_persona`-Budget &amp; Invarianten prüfen:**
   Starte auf SimRacer ein `build_modular_priming(Path(r"C:\ac-sandbox\shared"), "rig", "VR Reprojection Check", exec_profile=...)` für `compact_4b` und prüfe, dass `SINGLE_PASS_STEREO_REAL=0` ungekürzt in `core_text` steht (`core_chars <= 700`).
2. **Aufgabe 2 — Host-Kompatibilität per `char-req --dry-run` testen:**
   Führe auf StrikerPi erst `leitstand_db.py char-req --agent sarah --character vr_rig_specialist --host archibald --dry-run` (erwartet: `host_incompatible_blocked`) und danach `... --agent light --character setup_and_preset_qa --host simracer --dry-run` (erwartet: `character_assigned`) aus.
3. **Aufgabe 3 — Eigenen Diagnose-Charakter entwerfen:**
   Schreibe nach den Vorlagen aus Abschnitt `1.3` ein `AgentCharacter`-JSON + ein kompaktes `15`-Zeilen-Playbook, signiere mit `build_character_manifest()` auf StrikerPi und rolle es per 5-Schritte-Rollout inkl. NTFS `(RX)` auf SimRacer aus.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Modul 5.4 (Priming-Architektur):** [04_agenten-trainieren-primen-und-orchestrieren.md](./04_agenten-trainieren-primen-und-orchestrieren.md)
* **Modul 5.7 (Verbund &amp; Test-Suite `T1`–`T7`):** [06_agentenverbund-kommunikation-und-testlaeufe.md](./06_agentenverbund-kommunikation-und-testlaeufe.md)
* **Stand 30.11.2026 (`1.7`–`1.9`):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
* **Kern- &amp; Integritätsmodule:** [`priming_loader.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/priming_loader.py) · [`path_abstraction.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/path_abstraction.py) · [`character_model.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/character_model.py) · [`agent_core_framework.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/agent_core_framework.py) · [`leitstand_auth.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/core/leitstand_auth.py) · [`antigravity_safety_policies.py`](../../../assetto-corsa-content/ac-sandbox/shared/memories/shared/antigravity_safety_policies.py)
* **Manifest v2 &amp; aktive Playbooks:** [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) · [`vr_frametime_diagnostics.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/vr_frametime_diagnostics.md) · [`setup_preset_qa.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/skills/setup_preset_qa.md)
* **Dojo, Runtime &amp; StrikerPi Leitstand:** [`dark_character_dojo.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_character_dojo.py) · [`agent_ollama_tool_runtime.py`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_ollama_tool_runtime.py) · [`sarah_worker.py`](../../../assetto-corsa-content/ac-sandbox/shared/telemetry/sarah_worker.py) · [`leitstand_db.py`](../../../strikerpi-hub/general-sim/leitstand_db.py) · [`telemetry_relay.py`](../../../strikerpi-hub/telemetry-relay/telemetry_relay.py)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`AgentCharacter Schema` · `_CORE_HEADING_MARKERS` · `per_bullet_cap 265` · `Skill-Playbooks (~1.2 KB)` · `HMAC-Manifest v2 Signatur` · `5-Schritte-Rollout` · `NTFS (RX) + chmod 444` · `allowed_hosts Whitelist` · `host_incompatible_blocked` · `Auto-Revert & Wipe`

- **Merksatz 1 (Sauber primen):** Invarianten gehören als kurze Bullets (`<= 265` Zeichen) unter einen `_CORE_HEADING_MARKERS`-Header in `priming_profile.md`; detaillierte Arbeitsabläufe liegen kompakt (`15–25` Zeilen) mit `Capabilities` und `Target Nodes` als Playbook unter `characters/skills/*.md`.
- **Merksatz 2 (In Umlauf bringen &amp; Kompatibilität):** Jede Änderung wird zentral auf **StrikerPi** per `build_character_manifest()` mit `LEITSTAND_API_TOKEN` signiert und mit Read-Only-Rechten (`NTFS (RX)` / `chmod 444`) verteilt — verwenden darf einen Charakter jedoch nur ein Agent, dessen Ziel-Host in `allowed_hosts` freigegeben ist und der die `approval_status == "approved"`- sowie `HMAC-v2`-Prüfung besteht.

</details>

---
*Hinweis zur Organisation:* Die erstellte Dokumentation ist am Drehlaufwerk abgelegt und mit einer kurzen Zusammenfassung von den Chips auch in den Notebooks verlinkt.
