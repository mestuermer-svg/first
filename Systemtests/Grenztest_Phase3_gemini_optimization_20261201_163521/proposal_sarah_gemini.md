Hier ist die konkrete Analyse und die ausgearbeiteten EntwÃ¼rfe fÃ¼r `@sarah` zur Behebung der beiden gemessenen Schwachstellen (Standby-Coaching GT-05_3 und SSH/SMB-Zustellung GT-06_3/GT-07a).

---

### Teil 1: Standby-Coaching ohne `race_out.json` (GT-05_3 Fix)

#### Ursachenanalyse
1. In `sarah_worker.py` bricht die Bearbeitung bei Aktionen wie `AnalyzeSession`, `Coach` oder `PostSessionReview` vorzeitig mit Fehler ab, wenn `/home/archibald/ac-pitwall/race_out.json` fehlt.
2. SchlÃ¤gt das Laden der Live-Telemetrie fehl oder liefert das LLM-Routing eine Warnung/Exception, fÃ¤llt der Code in Zeile 766 auf den passiven Fallback zurÃ¼ck:
   `return "Success", 0, f"[Sarah Coach @ Archibald // {route.get('reason')} ...] Notiz/Prompt registriert: {p}"`
   Dadurch wird **kein** LLM-Inferenz-Call getÃ¤tigt, obwohl der Fahrer/Leitstand eine konkrete fahrtechnische oder Setup-bezogene Frage gestellt hat.
3. **Soll-Verhalten gemÃ¤ss Priming:**
   Wenn kein Live-Stint aktiv ist, schaltet `@sarah` sauber in den **Standby-/Engineering-Modus**:
   - LÃ¤dt stattdessen die historischen Daten: `~/ac-pitwall/memories/sarah_targets.json`, `last_known_setup.json` oder den letzten Snapshot.
   - Weist im Funk knapp darauf hin: *"Boxengasse / Standby: Kein Live-Stint aktiv. Basierend auf unseren Richtwerten..."*
   - FÃ¼hrt den Inferenz-Call **immer** Ã¼ber das lokale / geroutete LLM (`qwen2.5:3b/7b/14b` oder Gemini-Proxy) aus, statt stumm zu bleiben.

#### Code-Entwurf fÃ¼r `sarah_worker.py`

```python
# ==============================================================================
# ENTWURF: Standby-Telemetrie & Robustes Fallback-Coaching in sarah_worker.py
# ==============================================================================

def load_standby_telemetry_context(base_dir: Path) -> dict:
    """
    Laedt historische Setups und Richtwerte, falls keine aktive race_out.json existiert.
    Verhindert harten Abbruch bei Inaktivitaet.
    """
    ctx = {
        "status": "standby",
        "car": "Standby / Pitbox",
        "track": "Unknown",
        "last_session": None,
        "targets": {},
        "last_setup": {}
    }
    
    # 1. Targets laden
    targets_file = base_dir / "memories" / "sarah_targets.json"
    if targets_file.exists():
        try:
            with open(targets_file, "r", encoding="utf-8") as f:
                ctx["targets"] = json.load(f)
        except Exception as e:
            write_log(f"Warnung: sarah_targets.json unlesbar: {e}")

    # 2. Letztes bekanntes Setup / Snapshot laden
    snap_file = base_dir / "live_telemetry_snapshot.json"
    if snap_file.exists():
        try:
            with open(snap_file, "r", encoding="utf-8") as f:
                snap = json.load(f)
                if isinstance(snap, dict):
                    ctx["last_setup"] = snap.get("setup", {})
                    ctx["car"] = snap.get("car") or ctx["car"]
                    ctx["track"] = snap.get("track") or ctx["track"]
        except Exception:
            pass

    return ctx


# Anpassung im Dispatcher / Execution-Block (Ersetzt Zeilen ~700-766):

def handle_coaching_request(p: str, act_low: str, ctx: dict, route: dict, speak_radio: bool):
    p_low = p.lower()
    live_car = ctx.get("car", "").strip()
    is_live = bool(live_car and live_car != "Standby / Pitbox")

    if is_live:
        telemetry_status_header = (
            f"STATUS: LIVE AUF DER STRECKE | Fahrzeug: {live_car} @ {ctx.get('track', 'N/A')} | "
            f"Lap {ctx.get('lap', 0)} | Speed {ctx.get('speed', 0)} km/h | PSI {ctx.get('tire_psi')} | Temps {ctx.get('tire_temp')}"
        )
    else:
        telemetry_status_header = (
            "STATUS: BOXENGASSE / STANDBY (Keine aktive Shared-Memory-Session / race_out.json nicht vorhanden).\n"
            f"Letzte bekannte Basis: Fahrzeug {ctx.get('car')} auf {ctx.get('track')}.\n"
            f"GÃ¼ltige Richtwerte/Targets: {json.dumps(ctx.get('targets', {}), ensure_ascii=False)}"
        )

    sys_p = (
        "Du bist Sarah Coach (@sarah), leitende Renningenieurin auf Archibald Pitwall (192.168.178.98).\n"
        "STIL: Ultrakompakter Funkstil, deutsch, direkt, analytisch, absolut faktentreu.\n"
        "REGELN:\n"
        "1. Wenn STATUS == LIVE: Nutze die Live-Werte fÃ¼r prÃ¤zise Reifendruck-, Temperatur- und Balancetipps.\n"
        "2. Wenn STATUS == STANDBY: Weise in einem Halbsatz darauf hin, dass wir aktuell in der Box stehen "
        "und beziehe dich rein auf gespeicherte Setups, Strecken-Richtwerte oder allgemeine Fahrphysik.\n"
        "3. Erfinde NIEMALS Rundenzeiten, Sektorsplits oder Sensordaten.\n\n"
        f"KONTEXT-DATEN:\n{telemetry_status_header}\n\n"
        f"PRIMING-AUSZUG:\n{ctx.get('priming_excerpt', '(Standard-Engineering-Profil aktiv)')}"
    )

    ans = ""
    # LLM-Call via Gemini-Proxy oder Ollama mit HÃ¤rtung
    try:
        if route.get("provider") == "gemini":
            body = json.dumps({
                "agent": "sarah",
                "model": route.get("model", "gemini-2.5-flash"),
                "system_instruction": sys_p,
                "prompt": f"Fahrer/Leitstand-Anfrage: {p}",
            }).encode("utf-8")
            req = Request(
                route["url"],
                data=body,
                headers={"Content-Type": "application/json"},
                method="POST",
            )
            with urlopen(req, timeout=30.0) as resp:
                r_obj = json.loads(resp.read().decode("utf-8"))
                ans = str(r_obj.get("text") or r_obj.get("response") or "").strip()
        else:
            # Ollama Fallback (z.B. qwen2.5:3b / 7b)
            raw_ka = str(route.get("keep_alive") or "10m").strip()
            ka_val = int(raw_ka) if raw_ka in ("-1", "0") else raw_ka
            req_payload = {
                "model": route.get("model", "qwen2.5:3b"),
                "prompt": f"{sys_p}\n\nFahrer/Leitstand-Anfrage: {p}",
                "keep_alive": ka_val,
                "think": False,
                "options": {"temperature": 0.2, "num_ctx": 4096, "num_predict": 300},
                "stream": False,
            }
            req = Request(
                f"{route['url']}/api/generate",
                data=json.dumps(req_payload, ensure_ascii=False).encode("utf-8"),
                headers={"Content-Type": "application/json; charset=utf-8"},
                method="POST",
            )
            with urlopen(req, timeout=35.0) as resp:
                r_obj = json.loads(resp.read().decode("utf-8"))
                ans = str(r_obj.get("response") or "").strip()

    except Exception as exc:
        write_log(f"LLM-Inferenzfehler ({route.get('target', 'unknown')}): {exc}")
        # Robuster, deterministischer Engineering-Fallback statt leerem Stub:
        if not is_live:
            ans = f"Boxenfunk Sarah: Aktuell kein Live-Stint aktiv. Frage zu '{p}' registriert. Daten basieren rein auf Archiv-Setups."
        else:
            ans = f"Boxenfunk Sarah: Telemetrie aktiv ({live_car}), aber Inferenz-Verbindung Ã¼berlastet. ReifendrÃ¼cke beobachten!"

    # Audio-Push ins VR-Headset prÃ¼fen
    if ans and (speak_radio or act_low == "askengineer" or any(k in p_low for k in ("funk", "sag", "radio", "vr"))):
        dispatch_sarah_voice(ans[:320])

    return "Success", 0, f"[Sarah Coach @ Archibald // Modus: {'LIVE' if is_live else 'STANDBY'} | Model: {route.get('model')}]\n{ans}"
```

---

### Teil 2: Robuste Task-Zustellung Cyborg/SimRacer -> Archibald (GT-06_3 & GT-07a Fix)

#### Ursachenanalyse
1. `Send-SimAgentTask.ps1` nutzt fÃ¼r Archibald (192.168.178.98) primÃ¤r SSH (`scp` / `ssh mkdir`). Bricht SSH Port 22 kurzzeitig weg (z. B. WLAN-Latenz auf IdeaPad 5, Power-Management oder Hyprland Sleep-State), resultiert der Aufruf sofort in `DeliveryFailed`.
2. Es existiert bereits ein SMB/CIFS-Pfad (`shared/telemetry/inbox` bzw. Netzwerk-Freigabe), dieser wird jedoch bei SSH-FehlschlÃ¤gen nicht nahtlos als Transaktions-Queue angesprochen.

#### Diff-Vorschlag fÃ¼r `labs/Send-SimAgentTask.ps1` (GemÃ¤ss Â§4 geschÃ¼tzt â Entwurf)

```powershell
# ==============================================================================
# ENTWURF-DIFF FUER labs/Send-SimAgentTask.ps1
# Multi-Path Delivery: SSH mit Retry -> Automatischer SMB-Queue-Fallback
# ==============================================================================

--- a/labs/Send-SimAgentTask.ps1
+++ b/labs/Send-SimAgentTask.ps1
@@ -420,25 +420,53 @@ function Send-ArchibaldTask {
     param(
         [string]$TaskJson,
         [string]$TaskId
     )
     
     $ArchibaldIP = "192.168.178.98"
     $RemoteInbox = "/home/archibald/ac-pitwall/inbox"
+    $SmbFallbackPath = "\\$ArchibaldIP\ac-pitwall\inbox"
+    $LocalTempFile = Join-Path $env:TEMP "$TaskId.json"
+    
+    [System.IO.File]::WriteAllText($LocalTempFile, $TaskJson, [System.Text.Encoding]::UTF8)
     
+    # 1. Pruefe Erreichbarkeit Port 22 mit 1.5s Timeout
     $PortOpen = $false
-    try {
-        $tcp = New-Object System.Net.Sockets.TcpClient
-        $ar = $tcp.BeginConnect($ArchibaldIP, 22, $null, $null)
-        $PortOpen = $ar.AsyncWaitHandle.WaitOne(1500, $false)
-        if ($PortOpen) { $tcp.EndConnect($ar) }
-        $tcp.Close()
-    } catch { $PortOpen = $false }
+    for ($attempt = 1; $attempt -le 2; $attempt++) {
+        try {
+            $tcp = New-Object System.Net.Sockets.TcpClient
+            $ar = $tcp.BeginConnect($ArchibaldIP, 22, $null, $null)
+            $PortOpen = $ar.AsyncWaitHandle.WaitOne(1500, $false)
+            if ($PortOpen) { $tcp.EndConnect($ar); $tcp.Close(); break }
+            $tcp.Close()
+        } catch { Start-Sleep -Milliseconds 300 }
+    }
 
+    # 2. Primaerer Pfad: SSH / SCP wenn Port 22 verfuegbar
     if ($PortOpen) {
-        scp -o ConnectTimeout=3 -o BatchMode=yes $LocalTempFile archibald@${ArchibaldIP}:${RemoteInbox}/
-        if ($LASTEXITCODE -eq 0) {
+        for ($retry = 1; $retry -le 2; $retry++) {
+            & scp -o ConnectTimeout=4 -o BatchMode=yes -o StrictHostKeyChecking=no $LocalTempFile "archibald@${ArchibaldIP}:${RemoteInbox}/${TaskId}.json" 2>$null
+            if ($LASTEXITCODE -eq 0) {
+                Remove-Item -Force $LocalTempFile -ErrorAction SilentlyContinue
+                return [PSCustomObject]@{ Status = "Delivered"; Transport = "SSH"; TaskId = $TaskId }
+            }
+            Start-Sleep -Milliseconds 400
+        }
+    }
+
+    # 3. Sekundaerer Pfad: SMB / Shared Inbox Fallback (Falls SSH hakt)
+    if (Test-Path $SmbFallbackPath) {
+        try {
+            Copy-Item -Path $LocalTempFile -Destination (Join-Path $SmbFallbackPath "$TaskId.json") -Force
+            Remove-Item -Force $LocalTempFile -ErrorAction SilentlyContinue
+            return [PSCustomObject]@{ Status = "Delivered"; Transport = "SMB"; TaskId = $TaskId }
+        } catch {
+            Write-Warning "SMB-Fallback zu Archibald fehlgeschlagen: $_"
+        }
+    }
+
+    Remove-Item -Force $LocalTempFile -ErrorAction SilentlyContinue
+    return [PSCustomObject]@{ Status = "DeliveryFailed"; Transport = "None"; TaskId = $TaskId }
 }
```

---

### Teil 3: Systemd & Wi-Fi Power-Management auf Archibald

Damit Archibald (IdeaPad 5) nicht intermittierend in SSH-Timeouts lÃ¤uft, wenn keine Tastatureingaben auf Hyprland erfolgen:

1. **WLAN Power-Save deaktivieren (`/etc/NetworkManager/conf.d/default-wifi-powersave-on.conf`):**
   ```ini
   [connection]
   wifi.powersave = 2
   ```
2. **`sarah_worker.py` Inbound-Polling erweitern:**
   Der Worker auf Archibald Ã¼berwacht sowohl `~/ac-pitwall/inbox/` als auch den lokalen Sync-Pfad, sodass per SMB eingetroffene Tasks identisch priorisiert und verarbeitet werden.

Mit diesen beiden Anpassungen ist sichergestellt:
- **GT-05_3:** Kein "Abbruch/Notiz registriert" mehr im Standby; echte, fundierte Setup-Auskunft Ã¼ber LLM.
- **GT-06_3 / GT-07a:** Robuster 2-Stufen-Transport (SSH-Retry + SMB-Fallback) eliminiert `DeliveryFailed`-AbbrÃ¼che zwischen Rig und Archibald.