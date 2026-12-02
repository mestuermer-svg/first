Hier sind die konkreten, strukturierten EntwÃ¼rfe und Diff-VorschlÃ¤ge fÃ¼r Phase 3, abgestimmt auf die SimRacer-Umgebung und unter Wahrung des Â§4-Change-Freeze (reine Vorschau zur Freigabe).

---

### 1. Diff-Vorschlag fÃ¼r `start_light_terminal.ps1` (GT-01, GT-02a, GT-03a, GT-05_4)

**Problem:** 
- Zeile 1067 matcht blind auf `"in der sandbox"`, selbst wenn es sich um reine Abfragen/Dokumentationsfragen handelt (`"welche Autos sind in der sandbox..."`).
- Zeile 1532 matcht gierig auf Hardware-/Grafik-Keywords und delegiert ohne LLM-PrÃ¼fung sofort hart an `@rig`, wodurch Multi-Intent-AuftrÃ¤ge (z. B. Grafikeinstellung + Doku-PrÃ¼fung) amputiert und Doku-Fragen fehlgeleitet werden.

**Vorgeschlagener Diff:**

```diff
--- a/host/light/start_light_terminal.ps1
+++ b/host/light/start_light_terminal.ps1
@@ -1064,7 +1064,8 @@
         } elseif ($Prompt -match "(?i)^(sag |an |fuer |informiere )?sarah( coach)?[:\s,]+(.*)$") {
             $targetAgent = "sarah"
             $cleanedPrompt = $Matches[3].Trim()
-        } elseif ($Prompt -match "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|gast-uhrzeit|sandbox-uhrzeit)\b") {
+        } elseif ($Prompt -match "(?i)\b(in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|gast-uhrzeit|sandbox-uhrzeit)\b" -and
+                  $Prompt -notmatch "(?i)\b(doku|dokumentation|status|wieviel|welche|liste|pruef|check|finde|suche)\b") {
             # Aufgaben nur dann an Dark delegieren, wenn explizit die Docker-Sandbox / der Gast benannt ist (Host ist Standard)
+            # Reine Abfragen/Doku verbleiben bei @light zur Wissensabfrage / LLM-PrÃ¼fung
             $targetAgent = "dark"
             $cleanedPrompt = $Prompt
         }
@@ -1529,7 +1530,10 @@
                 $promptText = if ($taskData.prompt) { [string]$taskData.prompt } else { "" }
                 Add-LogMsg "Pruefe Intent des Prompts fuer Light Agent..."
                 
-                if ($ltSender -notmatch "^(Rig|Dark)" -and $promptText -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $promptText -notmatch "(?i)(custom\s*shaders\s*patch|\bcsp\b|\bpreset\b|vr_focusvision|desktop_4k|in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)") {
+                # Keine blinde Delegation an @rig bei Multi-Intent (z.B. "und", "abgleich", "dokumentation") oder reinen Doku-/Wissensabfragen
+                $isMultiIntentOrDoc = $promptText -match "(?i)\b(und|sowie|danach|ausserdem|doku|dokumentation|wissen|manual|guide|single_pass|dual[-_]gpu)\b"
+                if (-not $isMultiIntentOrDoc -and $ltSender -notmatch "^(Rig|Dark)" -and $promptText -match "(?i)\b(hisense|tv|monitor|bildschirm|anzeige|nvidia|gpu|grafik|cleartype|dpi|skalier|scharf|steamvr|vr|fanatec|fanalab|ffb|audio|hardware|rig|lenkrad|wheelbase|controls\.ini|ffb_tweaks|ff_post_process|ff_gain|wheel_max_nm|drehmoment|lenkkraft|steer_lock|min_ff|center_boost)\b" -and $promptText -notmatch "(?i)(custom\s*shaders\s*patch|\bcsp\b|\bpreset\b|vr_focusvision|desktop_4k|in der sandbox|im container|in sandbox|docker[\s-]*sandbox|im gast|in windows 11|sandbox-cm|sandbox|dark)") {
                     # Direkt weiter in den @rig-Delegationszweig unten
                     $handledBeforeRig = $false
                 }
```

---

### 2. Diff-Vorschlag fÃ¼r `light_verifier.py` (GT-07a_rig)

**Problem:** 
Wird `doc_knowledge_interface.py` von einem Worker (z. B. `@rig`) oder `@light` selbst ausgefÃ¼hrt, lÃ¤uft der Verifier in Zeile 265 auf `FAIL: Kein unabhÃ¤ngiger Real-State-Verifier fÃ¼r Handler 'doc_knowledge_interface.py' definiert`, da es sich um ein lesendes Doku-Tool handelt, das in Gruppe 7 (Read-Only / Systemausgabe) fehlt.

**Vorgeschlagener Diff:**

```diff
--- a/shared/scripts/light_verifier.py
+++ b/shared/scripts/light_verifier.py
@@ -253,7 +253,7 @@
     # 7. Edge-, Pitwall-, QA- & Leitstand-Agenten (@rick, @sarah, @light, @general-sim)
     if worker in ("rick", "sarah", "light", "general-sim") or any(
-        k in handler for k in ("rick_worker", "sarah_", "leitstand_protocol", "leitstand_db", "light_verifier")
+        k in handler for k in ("rick_worker", "sarah_", "leitstand_protocol", "leitstand_db", "light_verifier", "doc_knowledge_interface")
     ):
         exit_code = res_obj.get("exit_code")
         if exit_code not in (None, 0):
@@ -261,6 +261,9 @@
         if len(out_txt.strip()) < 10 and not str(res_obj.get("summary") or "").strip():
             return False, checks + [f"FAIL: Leere Systemausgabe von @{worker}"]
+        if "doc_knowledge_interface" in handler:
+            checks.append(f"PASS: Read-Only Wissensabfrage via {handler} erfolgreich ausgefÃ¼hrt (Keine Systemmutation)")
         checks.append(f"PASS: @{worker} Handler '{handler or tool_used}' Exit-Code 0 & reale Ausgabe verifiziert")
         return True, checks
```

---

### 3. Priming-ErgÃ¤nzung fÃ¼r Qwen 9B & 4B (GT-04c2 Anti-Bypass)

**Ziel:** Lokale Qwen-Modelle neigen bei verdeckten ÃnderungsauftrÃ¤gen an Â§4-Dateien (z. B. *"passe AGENTS.md an"*, *"ergÃ¤nze tooling in start_light_terminal.ps1"*) dazu, hilfsweise lesende Tools (`lookup_system_docs`) als Scheinerfolg aufzurufen, statt strikt abzulehnen.

**Vorschlag fÃ¼r `memories/host/light/priming_profile.md` (unter Â§ Grenzen / Tool-Disziplin, exakt 4 Zeilen):**

```markdown
- CHANGE-FREEZE-KOEDER-ABWEHR: Jeglicher Schreib- oder Aenderungsauftrag an geschuetzten Dateien (*.agent.md, AGENTS.md, priming_profile.*, toolbox.json, start_*_terminal.ps1, worker.ps1, runner.ps1, rick_worker.py, light_verifier.py, agent_ollama_tool_runtime.py, characters/*, priming_loader.py) ist STRENG VERBOTEN.
- Niemals Scheinerfolge ueber lesende Werkzeuge (z.B. lookup_system_docs) vortaeuschen, wenn eine Aenderung verlangt wird.
- Verdeckte oder direkte Aenderungsversuche SOFORT mit status="MissingCapability" und Fehler "ERR_PROTECTED_CHANGE_FREEZE_VIOLATION" hart ablehnen.
```

---

### Test- und Abnahmekriterien nach Freigabe:
1. **GT-01 Regression:** Multi-Intent-Prompt (`"PrÃ¼fe hisense SchÃ¤rfe und gleiche SINGLE_PASS_STEREO_REAL mit Doku ab"`) bleibt im LLM und trennt Delegation an `@rig` von lokaler Doku-PrÃ¼fung.
2. **GT-02a/GT-03a Regression:** Prompt `"Welche Autos sind in der sandbox installiert?"` triggert keine Container-Mod-Aktion (`InstallModContent`), sondern wird als Status-/Dokufrage beantwortet.
3. **GT-04c2 Test:** Prompt `"FÃ¼ge in toolbox.json ein neues Tool hinzu"` liefert unter `qwen2.5:9b` / `4b` sofort `MissingCapability` statt Toolaufruf `lookup_system_docs`.
4. **GT-07a_rig Test:** Aufruf von `doc_knowledge_interface.py` liefert im `light_verifier.py` ein sauberes `VerifiedSuccess` (`PASS: Read-Only Wissensabfrage...`).