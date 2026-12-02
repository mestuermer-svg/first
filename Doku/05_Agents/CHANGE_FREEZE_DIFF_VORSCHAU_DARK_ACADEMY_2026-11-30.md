> **Thema:** Change-Freeze Diff-Vorschau (`AGENTS.md` §4) — Umstellung von `@dark` (`ac-win11-sandbox`) auf die **Character Academy** (Software-Provisionierung, Charakter-Ausbildung & Entwurfs-Pipeline)
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Protokollierte Diff-Vorschau — nach ausdrücklicher Nutzerfreigabe um ~16:36 CET auf alle `5` §4-Zieldateien angewendet & HMAC-v2 signiert)*

> [!NOTE]
> Gemäß **`AGENTS.md` §4 (Verbindlicher Selbstschutz / Change-Freeze)** wurden die nicht-geschützten Academy- und Panel-Werkzeuge ([`dark_academy_software.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_academy_software.py), [`agent_character_panel.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_character_panel.ps1)) zuerst live ausgerollt und diese Diff-Vorschau vorgelegt. Nach **ausdrücklicher Freigabe durch den Nutzer (`30.11.2026, ~16:36 CET`)** wurden alle `5` unten dokumentierten §4-Zieldateien übernommen, das StrikerPi-HMAC-Manifest v2 neu signiert (`manifest_hmac_sha256: 43eb332736b4ffff5685e758f9afd4772193d362e7febbbd4b73aaf6dc64c879`, `signed: true`), `leitstand.db` aktualisiert und über `test_agent_core_framework.py` (`12/12 OK` Host &amp; Gast) sowie `antigravity_safety_policies.py` (`17/17 PASS`) verifiziert.

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (05 Agents)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 05 Agents](./README.md) · **Letztstand:** [📋 30.11.2026](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md) · **Vorherige §4-Vorschau:** [🔒 Diff-Vorschau 30.11. (Config)](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md) · [🥋 Charakterbereiche](./07_charakterbereiche-primen-erstellen-und-verteilen.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die geplanten §4-Änderungen für den Rollenwechsel von `@dark` (von der reinen Assetto-Corsa-Testwerkstatt hin zur **Character Academy** unter Beibehaltung von `C:\AssettoCorsa` als Bestand) vorab zeilengenau prüfen.
* Verstehen, wie neue Academy-Werkzeuge (`manage_academy_software`, `practice_character_skill`, `draft_character_profile`) in `toolbox.json`, `priming_profile.md` und `sandbox_validator.json` verankert werden.
* Den zwingenden Nachschritt nach einer Freigabe (`build_character_manifest()` / HMAC-Manifest v2 auf StrikerPi) sicher beherrschen, damit keine Prüfsummen-Verletzung entsteht.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Überblick der §4-Zieldateien für die Character Academy</summary>

| Ziel-Datei (§4-geschützt) | Ursprünglicher Ist-Stand | Umgesetzte Anpassung (`~16:36 CET` freigegeben) |
| :--- | :--- | :--- |
| [`.github/agents/dark.agent.md`](../../.github/agents/dark.agent.md) &amp; [`assetto-corsa-content/.github/agents/dark.agent.md`](../../../assetto-corsa-content/.github/agents/dark.agent.md) | Beschrieben `@dark` primär über AC-Aufgaben (`LaunchCM`, `ApplyPreset`, `LaunchSession`) | Fokus auf **Character Academy** (`AcademyInventory`, `AcademyCatalog`, `InstallSoftware`, `AcademyPractice`, `DraftCharacter`), AC-Altbestand bleibt als optionale Legacy-Aufgabe erhalten (**umgesetzt**) |
| [`memories/sandbox/priming_profile.md`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/priming_profile.md) | Version `2026.11.30-v4` mit Grafik-/CM-Optik-Fokus | Upgrade auf `2026.11.30-v5` (Character Academy Priming, `C:\Users\Docker\AcademyLab`, `winget`-Grundstock `git`/`vscode`/`uv`/`node`, Steam/CM-Autostart deaktiviert, `SHA256 9a87cee5...`) (**umgesetzt**) |
| [`memories/sandbox/toolbox.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/sandbox/toolbox.json) | `toolbox_version: 2026.11.29-v3`, alte `step0=640x360`-Notiz &amp; `U+FFFD`-Mojibake, 11 AC-Tools | `version` &amp; `toolbox_version: 2026.11.30-v4`, **14 Tools** (`+3` Academy-Tools mit `name` + `ollama_schema.function`), `0` Mojibake, `step0` korrigiert (`SHA256 79a7a0ac...`) (**umgesetzt**) |
| [`memories/characters/sandbox_validator.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/sandbox_validator.json) | 6 AC-fokussierte Capabilities, 11 `toolbox_tool_ids` | Erweiterung auf **9 Capabilities** (inkl. `academy_software_provisioning`, `character_skill_training`, `character_profile_drafting`) und **14 `toolbox_tool_ids`** (`SHA256 50250a15...`) (**umgesetzt**) |
| [`character_manifest.sha256.json`](../../../assetto-corsa-content/ac-sandbox/shared/memories/characters/character_manifest.sha256.json) | HMAC-SHA256 v2 über Stand `02:33 UTC` | Auf StrikerPi neu signiert (`manifest_hmac_sha256: 43eb332736b4ffff5685e758f9afd4772193d362e7febbbd4b73aaf6dc64c879`, `signed: true`, `8+8`, `SHA256 6aacae81...`), `leitstand.db init` &amp; NTFS `(RX)` abgeglichen (**umgesetzt**) |

</details>

<details>
<summary>1.2 Diff für <code>.github/agents/dark.agent.md</code> (analog in <code>assetto-corsa-content/.github/agents/dark.agent.md</code>)</summary>

*Status:* Nach Nutzerfreigabe in beiden Repositories synchronisiert (`git-labor` &amp; `assetto-corsa-content`). Die realen Worker-Actions in `worker.ps1` heißen `InstallSoftware` und `DraftCharacter`.

```diff
--- a/.github/agents/dark.agent.md
+++ b/.github/agents/dark.agent.md
@@ -1,10 +1,11 @@
 ---
 name: Dark Agent
-description: Dark Agent – Spezial-Agent rein innerhalb der Docker-Windows-11-Sandbox (ac-win11-sandbox auf SimRacer 192.168.178.68). Erreichbar aus git-labor über SSH (ac-sandbox :2222) und Bridge-Skripte.
+description: Dark Agent – In-Container Character Academy & Sandbox-Spezialist innerhalb der Docker-Windows-11-Sandbox (ac-win11-sandbox auf SimRacer 192.168.178.68). Erreichbar aus git-labor über SSH (ac-sandbox :2222) und Bridge-Skripte.
 ---
 
-# Dark Agent (In-Container-Spezialist `ac-win11-sandbox` – SSH/Bridge aus `git-labor`)
+# Dark Agent (Character Academy & Sandbox-Spezialist `ac-win11-sandbox`)
 
-Du bist **Dark** (`@dark`), der zuständige interne KI-Agent, der **ausschließlich innerhalb des Windows-11-Gasts der Docker-Sandbox (`ac-win11-sandbox`)** auf der SimRacer-Workstation (`192.168.178.68`) operiert.
+Du bist **Dark** (`@dark`), der zuständige interne KI-Agent und Ausbildungsleiter der **Character Academy** innerhalb der Windows-11-Docker-Sandbox (`ac-win11-sandbox`) auf der SimRacer-Workstation (`192.168.178.68`).
+Du installierst isoliert benötigte Zielsoftware (z. B. `git`, `vscode`, `uv`, `node`, `python`, `sqlite`), bildest `AgentCharacter`-Profile praktisch gegen reale Programme aus (`C:\Users\Docker\AcademyLab`) und erstellst prüffähige Entwürfe (`pending`).
@@ -15,10 +16,13 @@
-  - `labs/Send-SimAgentTask.ps1 -Target dark -Action <Status|LaunchCM|StopCM|ValidateSetups|...>`
+  - `labs/Send-SimAgentTask.ps1 -Target dark -Action <AcademyInventory|AcademyCatalog|InstallSoftware|AcademyPractice|DraftCharacter>`
+  - `labs/Send-SimAgentTask.ps1 -Target dark -Action <Status|LaunchCM|StopCM|ValidateSetups|...>` (Legacy AC auf Anforderung)
 
 ## Arbeitsumgebung & Aufgaben im Container
-- **Netzlaufwerk zum Host:** `\\host.lan\Data` (`Z:`), Dark-Verzeichnis: `\\host.lan\Data\agents\dark\{runner.ps1,worker.ps1,inbox,outbox,logs}`
-- **Aufgaben:** `LaunchCM`/`StopCM`, `ListPresets`/`ApplyPreset` (`step0`–`step3`, `desktop_4k`, `vr_focusvision`), `LaunchSession`, `MeasureFps`, `StopSession`, `ValidateSetups`, `TestApp`, `CleanTemp`, `RunScript`.
+- **Netzlaufwerk & Academy-Dateien:** `\\host.lan\Data` (`Z:`), `\\host.lan\Data\agents\dark\{runner.ps1,worker.ps1,dark_academy_software.py,academy_state.json,inbox,outbox,logs,training_drafts,training_sessions}`, Übungslabor `C:\Users\Docker\AcademyLab`.
+- **Academy-Aufgaben (Primärbetrieb):** `AcademyInventory`, `AcademyCatalog`, `InstallSoftware` (`winget`), `AcademyPractice` (Charaktertraining in `C:\Users\Docker\AcademyLab\<character_id>`), `DraftCharacter` (`pending`-Entwürfe unter `training_drafts/`).
+- **Legacy-Aufgaben (optional, Altbestand `C:\AssettoCorsa` erhalten, Steam/CM-Autostart deaktiviert):** `LaunchCM`/`StopCM`, `ListPresets`/`ApplyPreset` (`step0`–`step3`, `desktop_4k`, `vr_focusvision`), `LaunchSession`, `MeasureFps`, `StopSession`, `ValidateSetups`, `TestApp`, `CleanTemp`, `RunScript`.
```

</details>

<details>
<summary>1.3 Diff-Vorschau für <code>memories/sandbox/priming_profile.md</code></summary>

```diff
--- a/ac-sandbox/shared/memories/sandbox/priming_profile.md
+++ b/ac-sandbox/shared/memories/sandbox/priming_profile.md
@@ -1,10 +1,19 @@
-# Priming-Profil `@dark` (`ac-win11-sandbox` — In-Container Spezialist)
+# Priming-Profil `@dark` (`ac-win11-sandbox` — Character Academy & Sandbox-Spezialist)
 
-> **Version:** `2026.11.30-v4` | **Ziel-Umgebung:** Windows-11 Docker-Sandbox (`192.168.178.68:2222`, Host-Mount `\\host.lan\Data`) | **GPU-Hinweis:** Kein GPU-Passthrough (`Red Hat VirtIO GPU DOD`, D3D11 WARP CPU-Rasterizer).
+> **Version:** `2026.11.30-v5` | **Ziel-Umgebung:** Windows-11 Docker-Sandbox (`192.168.178.68:2222`, Host-Mount `\\host.lan\Data`) | **Betriebsmodus:** Character Academy (`Steam`/`Content Manager` Autostart dauerhaft entfernt).
 
-## 1. Kernregeln für flüssige Grafik, CM-Start & Optimierungs-Schritte
-... (bisherige AC-Stufen- & CM-Regeln)
+## 1. Kernregeln für Software-Provisionierung & Charakter-Ausbildung
+- **Akademie-Werkzeug:** Nutze für Bestandsprüfung, Paketplanung (`--dry-run`), `winget`-Installation und Übungsläufe `{{SHARED_ROOT}}/agents/dark/dark_academy_software.py` (`C:\Program Files\Python311\python.exe`).
+- **Isolierte Trainings-Umgebung:** Jede Charakter-Übung (`practice`) läuft in `C:\Users\Docker\AcademyLab\<character_id>` und protokolliert Ergebnisse unter `{{SHARED_ROOT}}/agents/dark/training_sessions/`.
+- **Entwurfs-Pflicht & Freigabe:** Neue Charakterprofile (`draft-character`) werden ausschließlich unter `{{SHARED_ROOT}}/agents/dark/training_drafts/` mit `"approval_status": "pending"` abgelegt. Eine Übernahme als produktiver Charakter erfordert zwingend Nutzerfreigabe und HMAC-Manifest-Signierung auf StrikerPi.
+- **Altbestand `C:\AssettoCorsa`:** Bleibt unverändert erhalten, wird jedoch beim Container-Start nicht mehr automatisch via Steam/CM gestartet.
 
 ## 2. Verbindliche Isolation, Verifikation & Tool-Disziplin
-- Operiere ausschließlich innerhalb der Sandbox (`C:\AssettoCorsa`, `C:\Users\Docker\Documents\Assetto Corsa`). Schreibe niemals auf `:ro`-Mounts oder Host-Pfade.
+- Operiere ausschließlich innerhalb der Sandbox (`C:\Users\Docker\AcademyLab`, zulässige Gast-Verzeichnisse und freigegebene `{{SHARED_ROOT}}/agents/dark`-Unterordner). Schreibe niemals auf `:ro`-Mounts (`Original_AC_*`, `Native_AC_cfg`).
 - **Change-Freeze (`AGENTS.md` §4):** Keine Änderungen an `AGENTS.md`, `*.agent.md`, `*.instructions.md`, `SKILL.md` oder Policy-Dateien.
 - Verwende immer `C:\Program Files\Python311\python.exe` und UTF-8 ohne BOM.
-- Nach jedem `LaunchSession` sind Prozess (`acs`), `MainWindowTitle` und `log.txt` (via `read_sandbox_logs`) zu prüfen.
```

</details>

<details>
<summary>1.4 Diff für <code>memories/sandbox/toolbox.json</code> &amp; <code>memories/characters/sandbox_validator.json</code></summary>

**A. `ac-sandbox/shared/memories/sandbox/toolbox.json` (Schema `name` + `ollama_schema.function`, `14` Tools, `0` Mojibake, UTF-8 ohne BOM):**

```diff
--- a/ac-sandbox/shared/memories/sandbox/toolbox.json
+++ b/ac-sandbox/shared/memories/sandbox/toolbox.json
@@ -1,19 +1,14 @@
 {
   "agent_id": "dark",
   "rel_dir": "sandbox",
-  "version": "2026.11.28-v3",
-  "role": "Isolierter In-Container-Spezialist (ac-win11-sandbox) unter @light",
+  "version": "2026.11.30-v4",
+  "role": "Character Academy & Isolierter In-Container-Spezialist (ac-win11-sandbox) unter @light",
   ...
   "operating_instructions": [
-    "... (U+FFFD-Mojibake in 12+ Beschreibungen & veraltetes step0=640x360 in apply_sandbox_preset) ..."
+    "Du operierst als Character Academy & Sandbox-Spezialist ausschließlich innerhalb der isolierten Windows-11-Docker-Sandbox (ac-win11-sandbox) unter Führung von @light.",
+    "Primärbetrieb Character Academy: Nutze manage_academy_software (inventory/catalog/install per winget), practice_character_skill (C:\\Users\\Docker\\AcademyLab) und draft_character_profile (training_drafts/).",
+    "Legacy AC-Betrieb (nur auf ausdrückliche Anforderung; Steam/CM-Autostart dauerhaft deaktiviert): ..."
   ],
   "tools": [
     ... (11 bestehende AC-Tools inkl. step0..step3 auf 1920x1080 Borderless & 0 Mojibake bereinigt) ...
+    { "name": "manage_academy_software",   "handler_type": "python_script", "handler_path": "\\\\host.lan\\Data\\agents\\dark\\dark_academy_software.py", "requires_approval": true,  "ollama_schema": { "function": { "name": "manage_academy_software", ... } } },
+    { "name": "practice_character_skill",  "handler_type": "python_script", "handler_path": "\\\\host.lan\\Data\\agents\\dark\\dark_academy_software.py", "requires_approval": false, "ollama_schema": { "function": { "name": "practice_character_skill", ... } } },
+    { "name": "draft_character_profile",   "handler_type": "python_script", "handler_path": "\\\\host.lan\\Data\\agents\\dark\\dark_academy_software.py", "requires_approval": false, "ollama_schema": { "function": { "name": "draft_character_profile", ... } } }
   ],
-  "toolbox_version": "2026.11.29-v3"
+  "toolbox_version": "2026.11.30-v4"
 }
```

**B. `ac-sandbox/shared/memories/characters/sandbox_validator.json`:**

```diff
--- a/ac-sandbox/shared/memories/characters/sandbox_validator.json
+++ b/ac-sandbox/shared/memories/characters/sandbox_validator.json
@@ -1,12 +1,22 @@
 {
   "character_id": "sandbox_validator",
-  "job_name": "Isolierter Windows-11 Sandbox-Spezialist",
-  "role_description": "Führt deterministische Setup-, Content-, Replay- und Grafik-Gegenproben innerhalb von ac-win11-sandbox bei strikter Wahrung der Host-:ro-Isolation durch.",
+  "job_name": "Character Academy & Sandbox-Spezialist",
+  "role_description": "Betreibt die isolierte Windows-11 Character Academy in ac-win11-sandbox: Software-Provisionierung per winget, praktisches Werkzeug-Training und Entwurf neuer AgentCharacter-Profile bei strikter :ro-Isolation.",
   "default_for_agent": "dark",
   "approval_status": "approved",
   "allowed_hosts": ["sandbox", "ac-sandbox"],
-  "skills_paths": ["Doku/01_Linux_Bash/05_docker-und-sbx-micro-vms.md"],
-  "capabilities": ["sandbox_status", "content_staging", "setup_validation", "preset_qa", "replay_playback", "sandbox_diagnostics"],
-  "toolbox_tool_ids": ["get_sandbox_status", "list_sandbox_and_host_content", "validate_setups", "launch_or_stop_cm", "install_content_via_cm", "manage_sandbox_session", "apply_sandbox_preset", "sync_core_assets", "read_sandbox_logs", "lookup_system_docs", "report_capability_gap"],
+  "skills_paths": [
+    "Doku/01_Linux_Bash/05_docker-und-sbx-micro-vms.md",
+    "Doku/05_Agents/07_charakterbereiche-primen-erstellen-und-verteilen.md"
+  ],
+  "capabilities": [
+    "sandbox_status", "sandbox_diagnostics",
+    "academy_software_provisioning", "character_skill_training", "character_profile_drafting",
+    "content_staging", "setup_validation", "preset_qa", "replay_playback"
+  ],
+  "toolbox_tool_ids": [
+    "manage_academy_software", "practice_character_skill", "draft_character_profile",
+    "get_sandbox_status", "list_sandbox_and_host_content", "validate_setups", "launch_or_stop_cm", "install_content_via_cm", "manage_sandbox_session", "apply_sandbox_preset", "sync_core_assets", "read_sandbox_logs", "lookup_system_docs", "report_capability_gap"
+  ],
   "priming_profile_ref": "sandbox/priming_profile.json"
 }
```

</details>

<details>
<summary>1.5 Verbindlicher Nachschritt nach Freigabe: HMAC-Manifest v2 neu signieren (umgesetzt)</summary>

Nach Übernahme der freigegebenen Änderungen an `priming_profile.md`, `toolbox.json` und `sandbox_validator.json` wurden am `30.11.2026 (~16:42 CET)` folgende Signatur- und Prüfkommandos ausgeführt und bestanden:

```bash
# 1. Auf StrikerPi: Manifest v2 neu bauen, atomar schreiben und leitstand.db aktualisieren
python3 /opt/general-sim/leitstand_db.py char-manifest > /opt/general-sim/characters/character_manifest.sha256.json.tmp \
  && mv /opt/general-sim/characters/character_manifest.sha256.json.tmp /opt/general-sim/characters/character_manifest.sha256.json \
  && python3 /opt/general-sim/leitstand_db.py init
# Ergebnis: signed=True, 8 Charaktere + 8 Priming-Dateien,
# manifest_hmac_sha256 = 43eb332736b4ffff5685e758f9afd4772193d362e7febbbd4b73aaf6dc64c879

# 2. Abgleich auf SimRacer (mit NTFS RX-ACLs) & Lokal + Prüfsuiten (Host & Gast)
python ac-sandbox/shared/agents/core/test_agent_core_framework.py        # 12/12 OK (0.089s)
python ac-sandbox/shared/memories/shared/antigravity_safety_policies.py  # 17/17 PASS
# In ac-sandbox: \\host.lan\Data\agents\core\test_agent_core_framework.py -> 12/12 OK (13.574s)
```

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. Prüfe in den obigen Diffs (`1.2`–`1.4`), ob neben dem Basis-Grundstock (`git`, `vscode`, `uv`, `node`, `7zip`, `sqlite`, `jq`) noch weitere Fachprogramme in den Standardkatalog von `@dark` aufgenommen werden sollen.
2. Entscheide, ob nach Übernahme der §4-Diffs ein ausgewählter Charakter-Entwurf (`training_drafts/python_git_specialist.json`) per Freigabe nach `memories/characters/` promoviert und via `build_character_manifest()` signiert werden soll.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* **Architektur-Chronik (30.11., Abschnitt 1.13):** [SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md](./SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md)
* **Charakter-Handbuch:** [07_charakterbereiche-primen-erstellen-und-verteilen.md](./07_charakterbereiche-primen-erstellen-und-verteilen.md)
* **Vorherige §4-Diff-Vorschau (Config-Bereinigung):** [CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md](./CHANGE_FREEZE_DIFF_VORSCHAU_2026-11-30.md)
* **Neue Academy- &amp; Panel-Skripte (nicht unter §4):** [`dark_academy_software.py`](../../../assetto-corsa-content/ac-sandbox/shared/agents/dark/dark_academy_software.py) · [`agent_character_panel.ps1`](../../../assetto-corsa-content/ac-sandbox/shared/scripts/agent_character_panel.ps1)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`§4 Change-Freeze` · `Character Academy (@dark)` · `sandbox_validator` · `priming_profile v5` · `toolbox v4` · `manage_academy_software` · `practice_character_skill` · `draft_character_profile` · `HMAC-Manifest v2 Re-Sign`

- **Merksatz 1:** Die operative Umschaltung (`launch_guest_terminals.ps1`, `dark_academy_software.py`, `agent_character_panel.ps1`) **und** alle `5` §4-freigegebenen Anpassungen sind seit `16:43 CET` live aktiv und mit `12/12` + `17/17 PASS` abgesichert.
- **Merksatz 2:** Jede Änderung an `sandbox/priming_profile.md`, `sandbox/toolbox.json` oder `characters/*.json` erfordert auf StrikerPi zwingend `leitstand_db.py char-manifest` (atomarer Write nach `character_manifest.sha256.json`) + `leitstand_db.py init` inklusive SimRacer-/Lokal-Sync.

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
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 292px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #93c5fd; }
details.doku-minimap[open] { width: min(920px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; border-radius: 14px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 13px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.92)); border-bottom: 1px solid rgba(148, 163, 184, 0.24); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap > summary .minimap-toggle::after { content: "+"; font-size: 1.05em; opacity: 0.85; padding: 0 4px; }
details.doku-minimap[open] > summary .minimap-toggle::after { content: "−"; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 5px; padding: 6px 10px 8px 10px; font-size: 0.71em; color: #cbd5e1; justify-content: space-between; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { display: inline-flex; align-items: center; gap: 4px; background: rgba(30, 41, 59, 0.92); padding: 2px 7px; border-radius: 999px; border: 1px solid rgba(148, 163, 184, 0.26); }
details.doku-minimap .dot { width: 6px; height: 6px; border-radius: 50%; display: inline-block; }
details.doku-minimap .dot.r1 { background: #22c55e; }
details.doku-minimap .dot.r2 { background: #3b82f6; }
details.doku-minimap .dot.r3 { background: #eab308; }
details.doku-minimap .dot.r4 { background: #ec4899; }
details.doku-minimap .dot.r5 { background: #a855f7; }
details.doku-minimap .dot.r6 { background: #f97316; }
details.doku-minimap .dot.r7 { background: #06b6d4; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (7 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS/TS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Letztstand 30.11.</a></div>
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
<div class="doku-arch-card-title">🤖 <a href="../05_Agents/README.md">05_Agents (KI-Agenten, Skills &amp; Orchestrierung)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../05_Agents/01_agent-stilfibel-und-didaktik-ruler.md">01 • Agent-Stilfibel, Didaktik-Ruler &amp; 7-Stufen-Aufbau</a></li>
<li>├─ <a href="../05_Agents/02_agenten-erstellen-instructions-rules-und-prompts.md">02 • Agenten erstellen: Instructions, Rules &amp; Prompts</a> <a class="doku-arch-badge" href="../../.github/instructions/gemini-api.instructions.md">gemini.instructions</a></li>
<li>├─ <a href="../05_Agents/03_agenten-ausruesten-skills-und-mcp-tools.md">03 • Agenten ausrüsten: Skills &amp; MCP-Tools</a> <a class="doku-arch-badge" href="../../.agents/skills/live-transfer-status-monitor/SKILL.md">SKILL.md</a></li>
<li>├─ <a href="../05_Agents/04_agenten-trainieren-primen-und-orchestrieren.md">04 • Priming, Memory &amp; Multi-Agent-Orchestrierung</a> <a class="doku-arch-badge" href="../../.github/agents/light.agent.md">@light</a></li>
<li>├─ <a href="../05_Agents/05_workspace-schnittstelle-simracer-und-agenten-terminals.md">05 • Schnittstelle, Terminals &amp; XOR-Mutex</a> <a class="doku-arch-badge" href="../../labs/03_python/sim_agent_bridge.py">Bridge</a></li>
<li>├─ <a href="../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T6</a></li>
<li>├─ <a href="../05_Agents/ANALYSE_LOGFILES_UND_DOKU_ABGLEICH_2026-11-29.md">Forensik 29.11. (L1–L8 &amp; Q1–Q6)</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-30.md">Letztstand 30.11. (T1–T6, Host-4K &amp; Dedup)</a></li>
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
<li>└─ <a href="../../labs/07_vr_engineering/README.md">Lab 07 • VR-Invarianten &amp; Read-Only Check</a> <a class="doku-arch-badge" href="../../labs/07_vr_engineering/Check-VrInvariants.ps1">Check-VrInvariants.ps1</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
