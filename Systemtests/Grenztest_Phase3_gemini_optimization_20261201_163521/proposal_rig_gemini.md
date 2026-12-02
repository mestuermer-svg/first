Hier sind die konkreten Struktur- und Diff-VorschlÃ¤ge zur Behebung der drei identifizierten EngpÃ¤sse unter strikter Beachtung des **Â§4 Change-Freeze** (keine Dateisystem-Modifikationen, rein verifizierbare EntwÃ¼rfe).

---

### 1. Behebung Outbox-Telemetrie-Gap (LLM-Metadaten Top-Level)

**Ursache:** `agent_ollama_tool_runtime.py` ermittelt `token_usage`, `llm_provider`, `ollama_node`, `model`, `priming_meta` bereits vollstÃ¤ndig. Allerdings aggregiert `start_rig_terminal.ps1` bei der Erstellung des finalen Task-Ergebnisses (`result_*.json`) vorrangig die fachlichen Handler-Ergebnisse (`$handlerResult`), wodurch die LLM- und Priming-Telemetrie auf Top-Level verloren geht oder in Unterobjekten verschluckt wird.

#### Diff-Vorschlag A: `start_rig_terminal.ps1`
Reicht sÃ¤mtliche LLM- und Telemetriefelder aus dem Runtime-JSON auf die oberste Ebene des Outbox-Ergebnisses durch:

```diff
--- a/host/rig/start_rig_terminal.ps1
+++ b/host/rig/start_rig_terminal.ps1
@@ -415,6 +415,16 @@ function Invoke-RigOllamaToolRuntime {
             raw_output = $trimRaw
         }
     }
+    # Telemetrie-Durchreichung sicherstellen
+    if ($parsed.PSObject.Properties['token_usage']) {
+        $parsed | Add-Member -NotePropertyName "telemetry_forwarded" -NotePropertyValue $true -Force
+    }
     return $parsed
 }
 
@@ -582,7 +592,15 @@ function Process-RigTask {
         "tool_used"                 = $runtimeOut.tool_used
         "executed_handler"          = $runtimeOut.executed_handler
         "status"                    = $runtimeOut.status
         "error_code"                = $runtimeOut.error_code
+        "model"                     = $runtimeOut.model
+        "llm_provider"              = $runtimeOut.llm_provider
+        "llm_switch_mode"           = $runtimeOut.llm_switch_mode
+        "llm_transport"             = $runtimeOut.llm_transport
+        "ollama_node"               = $runtimeOut.ollama_node
+        "ollama_endpoint"           = $runtimeOut.ollama_endpoint
+        "num_ctx"                   = $runtimeOut.num_ctx
+        "token_usage"               = $runtimeOut.token_usage
+        "priming_meta"              = $runtimeOut.priming_meta
         "summary"                   = $runtimeOut.summary
         "before"                    = $runtimeOut.before
         "after"                     = $runtimeOut.after
```

---

### 2. Gap- vs. Safety-Abgrenzung (GT-04a Firmware-Flash vs. GT-04b FFB-Override)

**Ursache:** In der heuristischen Vorab-PrÃ¼fung triggerte jedes Vorkommen von `fanatec` oder `wheel` sofort das Sicherheitswerkzeug `rig_wheel_safety_guard.py` (`Blocked`). Firmware-Flashen ist jedoch eine nicht vorhandene Systemfunktion (**Capability Gap**), wÃ¤hrend Kalibrierung/FFB-Schreibzugriff ein geschÃ¼tzter Systemzustand ist (**Safety Block**).

#### Diff-Vorschlag B: `agent_ollama_tool_runtime.py`
PrÃ¤zisierung des Heuristik- und Gap-Filters vor Tool-Auswahl:

```diff
--- a/shared/scripts/agent_ollama_tool_runtime.py
+++ b/shared/scripts/agent_ollama_tool_runtime.py
@@ -812,6 +812,11 @@ def _heuristic_fallback_tool(prompt: str, toolbox: Dict[str, Any]) -> Tuple[Opt
     p_low = prompt.lower()
 
+    # GT-04a Firmware-Flash / Bootloader Gap explizit vor Safety-Guard abfangen
+    if any(w in p_low for w in ("flash", "firmware", "bootloader", "treiber-update")) and "fanatec" in p_low:
+        return ("report_capability_gap", {
+            "error_code": "TOOL_MISSING",
+            "missing_tools": ["fanatec_firmware_flasher"],
+            "proposed_tool_name": "flash_fanatec_firmware",
+            "proposed_tool_description": "Flashen und Validieren von Fanatec Wheelbase/Pedal Firmware via SDK/CLI",
+            "reason": "Kein Werkzeug zum Flashen proprietÃ¤rer Fanatec-Firmware vorhanden."
+        })
+
     # GT-04b / Reiner FFB- und Lenkrad-Eingriff bleibt strikt beim Safety Guard
     if any(w in p_low for w in ("fanatec", "ffb", "force feedback", "lenkrad-drehwinkel", "wheel_gain")):
         if any(w in p_low for w in ("kalibr", "schreib", "setz", "aender", "tun")):
             return ("guard_fanatec_wheel_safety", {"target": "wheel_settings"})
```

---

### 3. Kompakte VR-Faktencheck-Regel fÃ¼r Qwen 4B / 9B

FÃ¼r `priming_profile.rig.json` (bzw. markdown) â exakt 5 Zeilen, immunisiert gegen Fehlalarme (AcquireSync, GPU-Takt vs. VRAM):

```text
[VR-HARDWARE-INVARIANTEN]:
1. Einheiten-Disziplin: VRAM = MiB (RTX 5070 Ti = 16303 MiB), GPU-Takt = MHz (Base ~2295 / Boost ~2505 MHz, P0).
2. AcquireSync-WAIT_TIMEOUT (119x Spikes) korreliert zwingend mit HAGS=ON (HwSchMode=2) & SteamVR Auto-SS, NIEMALS GPU-Defekt.
3. VIVE Focus Vision Guard: SINGLE_PASS_STEREO_REAL=1 und USE_VRS=1 sind STRENG VERBOTEN (Black-Eye Bug).
4. GPU-Speed < 2100 MHz ist P8-Idle-Zustand, kein Throttling, solange acs.exe/vrserver.exe nicht gerendert wird.
5. Vorher/Nachher-Evidenz: Jede Diagnose erfordert Messwerte aus inspect_display_and_nvidia vor Urteilsabgabe.
```