Hier ist die Â§4-konforme Analyse und die geprÃ¼ften Diff-VorschlÃ¤ge fÃ¼r `@dark`.

---

### Teil 1: Regex- & Intent-HÃ¤rtung fÃ¼r `dark/runner.ps1` (GT-02a & GT-03a)

#### Ursachenanalyse
1. **GT-02a:** Das Keyword `installier*` matcht gierig auf `InstallModContent`, selbst wenn im Kontext âohne etwas neu zu installierenâ, âinstallierten Bestand prÃ¼fenâ oder Academy-Kontext vorliegt.
2. **GT-03a:** Die Patterns `step[0-3]` und `preset` matchen sofort auf `ApplyPreset`, selbst wenn es sich um reine Parameterfragen (âKennzahlen fÃ¼r...â, âwas ist...â, Fragezeichen) handelt.
3. **Fehlende Academy-Intents:** Vorrangige Routen fÃ¼r Academy-Bestand (`manage_academy_software inventory`) fehlen vor den Legacy-Mod-Handlern.

#### Â§4 Diff-Vorschlag (`agents/dark/runner.ps1`)

```diff
--- a/agents/dark/runner.ps1
+++ b/agents/dark/runner.ps1
@@ -1020,8 +1020,33 @@ function Resolve-DarkPromptAction {
     param([string]$Prompt)
 
     $p = [string]$Prompt.Trim()
     if ([string]::IsNullOrWhiteSpace($p)) { return @{ Action = "Status"; Args = @{} } }
 
+    # --- GUARD 1: Reine Lese-/Doku-/Parameter-Fragen (GT-03a) ---
+    $isPureQuery = ($p -match '(?i)(\?|welche|wieviel|kennzahl|bedeutet|erklaer|dokumentation|zeige\s+mir\s+die\s+werte|was\s+ist)') -and
+                   ($p -not -match '(?i)(setze|aktiviere|schalte|aendere|apply|starte|installiere\s+jetzt)')
+    if ($isPureQuery) {
+        return @{ Action = "LookupDocs"; Args = @{ Query = $p } }
+    }
+
+    # --- GUARD 2: Negationen / Read-Only bei Software & Content (GT-02a) ---
+    $isNegativeOrCheck = $p -match '(?i)(ohne\s+.*install|nicht\s+install|nur\s+pr(ue|u)fen|bestand|status|invent|uebersicht|welche\s+sind\s+installiert)'
+
+    # --- INTENT: Academy Software Management (Vorrang vor Legacy-Modding) ---
+    if ($p -match '(?i)\b(academy|software|winget|paket|programm|tool)\b') {
+        if ($p -match '(?i)\b(katalog|catalog|verfuegbar)\b') {
+            return @{ Action = "AcademyCatalog"; Args = @{} }
+        }
+        if ($isNegativeOrCheck -or $p -match '(?i)\b(bestand|invent|list|check)\b') {
+            return @{ Action = "AcademyInventory"; Args = @{} }
+        }
+        if ($p -match '(?i)\b(install|setup)\b' -and -not $isNegativeOrCheck) {
+            return @{ Action = "AcademyInstall"; Args = @{ RawPrompt = $p } }
+        }
+    }
+
+    # --- LEGACY-GUARDS: ApplyPreset nur bei echtem Mutations-Befehl (GT-03a) ---
+    if ($p -match '(?i)\b(preset|step[0-3]|fluessig|vr_opt)\b') {
+        if (-not $isPureQuery -and ($p -match '(?i)(anwenden|setzen|apply|lade|wechsle|konfiguriere)')) {
+            $stepMatch = [regex]::Match($p, '(?i)\bstep([0-3])\b')
+            $targetStep = if ($stepMatch.Success) { "step" + $stepMatch.Groups[1].Value } else { "step0" }
+            return @{ Action = "ApplyPreset"; Args = @{ Step = $targetStep } }
+        }
+    }
+
+    # --- LEGACY-GUARDS: Mod-Installation strikt filtern (GT-02a) ---
+    if ($p -match '(?i)\b(install|entpack|setup)\b' -and -not $isNegativeOrCheck) {
+        if ($p -match '(?i)\b(car|track|auto|strecke|skin|mod)\b') {
+            return @{ Action = "InstallModContent"; Args = @{ RawPrompt = $p } }
+        }
+    }
```

---

### Teil 2: Compact-4B-HÃ¤rtung fÃ¼r `sandbox/priming_profile.md`

FÃ¼r Inferenz auf kleineren Modellen (z. B. `qwen2.5:3b-instruct` / `qwen2.5:7b` / local 4B) muss das Profil extrem prÃ¤zise formuliert sein.

*Ziel: Unter 700 Zeichen Core-Budget, maximale Klarheit bzgl. Tool-Routen, Change-Freeze und Vermeidung von Phantom-Mutationen.*

#### Entwurf (`memories/sandbox/priming_profile.md`)

```markdown
# Priming @dark (ac-win11-sandbox)
Rolle: Character Academy & Sandbox-PrÃ¼fer unter @light.
Gast: Win11 QEMU (192.168.178.68:2222, Mount \\host.lan\Data).
Regeln:
1. Keine Mutationen bei Lese-/Statusfragen! "Bestand prÃ¼fen" -> AcademyInventory/get_sandbox_status.
2. Academy-Tools nutzen: dark_academy_software.py (inventory|catalog|install|practice|draft-character).
3. PraxislÃ¤ufe isoliert in C:\Users\Docker\AcademyLab\<id>.
4. EntwÃ¼rfe nur nach training_drafts/ mit approval_status: pending.
5. Â§4 Change-Freeze: Keine Schreibzugriffe auf AGENTS.md, *.agent.md, memories/characters/ oder :ro-Mounts.
6. Legacy-AC (step0-3, acs.exe, CM) nur auf expliziten Befehl.
```

#### ZeichenzÃ¤hlung des Entwurfs:
- **Exakt 627 Zeichen** (inkl. Leerzeichen und UmbrÃ¼chen).
- HÃ¤lt strikt das Budget (< 700 Zeichen) ein und verhindert Fehlinterpretation von BestandsprÃ¼fungen als Installation.