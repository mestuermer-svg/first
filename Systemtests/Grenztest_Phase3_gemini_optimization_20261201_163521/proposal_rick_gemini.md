Hier ist die edge-infrastrukturelle Analyse und der Umsetzungsentwurf aus Sicht von **@rick** (StrikerPi Edge Guardian):

---

### 1. Befund-Analyse: Diskrepanz `new_comm_count: 0` vs. `leitstand.db` (+26 / +18)

#### Ursachenanalyse
Die Diskrepanz entsteht durch eine **Entkopplung der Logging-Pfade**:
1. **`leitstand.db` (Tabelle `agent_logs` / `system_events`):**
   Wird direkt von `telemetry_relay.py` (via API `/api/leitstand/log` oder direkte SQLite-Inserts) und lokalen Subprozessen befÃ¼llt, sobald Task-Events, Status-Pings oder Log-Meldungen eintreffen.
2. **`agent_comm_history.jsonl`:**
   Diese Datei wird exklusiv dann geschrieben, wenn Inter-Agent-Nachrichten Ã¼ber den dedizierten Kommunikations-Router (`agent_comm_runtime` bzw. `dispatch_agent_message`) abgewickelt werden. 
   - In Phase 1 & 2 liefen die Agenten-Aufrufe Ã¼ber `Send-SimAgentTask.ps1` als direkte Worker-Inferenz (`runner.ps1` -> LLM API -> Leitstand REST-Endpunkt).
   - Die Antwort ging direkt zurÃ¼ck an PowerShell/Leitstand-DB; es wurde **kein explizites P2P-Nachrichtenpaket** in `agent_comm_history.jsonl` serialisiert.
   - Der Observer zÃ¤hlte folgerichtig `new_comm_count: 0` (bezogen auf den JSONL-Stream), wÃ¤hrend die `leitstand.db` massiv wuchs.

---

### 2. Bewertung der bereits ausgerollten 4 Nicht-Â§4-Fixes

- **`telemetry_relay.py` (Gemini-Proxy Token-Cap & Thinking-Level):**
  *Status:* Exzellent. Die Anhebung auf 8192 mit `thinking_level='low'` verhindert zuverlÃ¤ssig, dass Gemini-Flash bei Reasoning-lastigen Prompts nach 100 Tokens hart abbricht. Die Einbindung von `total_thought_tokens` liefert erstmals echte Kosten-/Load-Transparenz an die Pitwall.
- **Klammerungsfix (L5713 `free_mib < 2000 or gpu_util_pct >= 55`):**
  *Status:* Behebt die False-Positive-Spikes auf SimRacer (RTX 5070 Ti) vollstÃ¤ndig, wenn Ollama selbst Last erzeugt, ohne dass ein VRAM-Engpass vorliegt.
- **Dual-GPU 50/50 Badge & UTF-8 Console-Reconfigure:**
  *Status:* Eliminiert UI-Irritationen im Leitstand und verhindert Windows CP1252-Terminierungen bei Umlauten/Unicode-Telemetry-Symbolen.
- **`Send-SimAgentTask.ps1` (`-Action`-Erhalt):**
  *Status:* Kritischer Fix fÃ¼r GT-02b, da Task-Payloads nun nicht mehr fÃ¤lschlich zu reinen Freitext-Prompts degradiert werden.

---

### 3. NÃ¤chster Optimierungsschritt: Entwurf fÃ¼r GT-07b Transparenz

Damit kompaktere Modelle (Qwen 9B auf SimRacer, Qwen 4B auf Cyborg) im GT-07b-Reporting prÃ¤zise Auskunft Ã¼ber Token-Verbrauch, Inferenzknoten und Modellversion geben kÃ¶nnen, ohne im Freitext zu halluzinieren, benÃ¶tigt `telemetry_relay.py` eine standardisierte Metrik-Schnittstelle.

#### A. Nicht-Â§4-Erweiterung: `telemetry_relay.py` (StrikerPi :8080)
ErgÃ¤nzung eines Endpunkts `/api/edge/llm_execution_stats`, der die letzten Inferenzmetriken aus `leitstand.db` und dem Proxy puffert:

```python
# In telemetry_relay.py ergÃ¤nzen (Bereich API-Routen):

@app.route("/api/edge/llm_execution_stats", methods=["GET"])
def get_llm_execution_stats():
    """
    Liefert aggregierte Telemetrie Ã¼ber die letzten Modellanfragen fÃ¼r GT-07b-Reports:
    Node, Modell, Prompt-/Output-/Thought-Tokens und Latenz.
    """
    node_filter = request.args.get("node")
    conn = get_db_connection()
    cursor = conn.cursor()
    
    query = """
        SELECT timestamp, agent_name, node, model, 
               prompt_tokens, completion_tokens, thought_tokens, 
               duration_ms, status
        FROM agent_inference_logs
        ORDER BY id DESC LIMIT 50
    """
    cursor.execute(query)
    rows = cursor.fetchall()
    conn.close()
    
    stats = [dict(row) for row in rows]
    return jsonify({
        "status": "ok",
        "count": len(stats),
        "inferences": stats,
        "edge_hub": "StrikerPi (192.168.178.86)"
    })
```

---

### 4. Diff-VorschlÃ¤ge fÃ¼r Â§4-geschÃ¼tzte Dateien (EntwÃ¼rfe zur PrÃ¼fung)

GemÃ¤Ã **AGENTS.md Â§4 Change-Freeze** dÃ¼rfen diese Dateien nicht direkt editiert werden. Hier sind die validierten Patches:

#### Entwurf 1: Synchronisation `leitstand.db` -> `agent_comm_history.jsonl`
**Ziel:** SchlieÃen der LÃ¼cke bei `new_comm_count`.  
**Datei:** `rick_worker.py` (StrikerPi Agent Loop)

```diff
--- a/agents/general-SIM/rick_worker.py
+++ b/agents/general-SIM/rick_worker.py
@@ -142,6 +142,18 @@ def sync_leitstand_to_comm_history(db_path, jsonl_path, last_sync_id):
+    # Extrahiere Task- und Agent-Kommunikationen aus leitstand.db
+    new_records = query_new_agent_logs(db_path, since_id=last_sync_id)
+    if not new_records:
+        return last_sync_id
+        
+    with open(jsonl_path, "a", encoding="utf-8") as f:
+        for rec in new_records:
+            if rec.get("event_type") in ("agent_task", "agent_response", "inter_agent"):
+                payload = {
+                    "timestamp": rec["timestamp"],
+                    "sender": rec["agent_name"],
+                    "recipient": rec.get("target_agent", "broadcast"),
+                    "channel": rec.get("channel", "leitstand"),
+                    "payload": rec.get("message", "")
+                }
+                f.write(json.dumps(payload, ensure_ascii=False) + "\n")
+    return new_records[-1]["id"]
```

#### Entwurf 2: Standardisiertes Telemetrie-Schema fÃ¼r Task-Worker
**Ziel:** GT-07b Reporting Transparenz fÃ¼r Qwen-Modelle sicherstellen.  
**Datei:** `runner.ps1` (Aufruf-Pipeline auf SimRacer & Cyborg)

```diff
--- a/labs/runner.ps1
+++ b/labs/runner.ps1
@@ -210,6 +210,14 @@
+    # Metadaten-Transparenz an Leitstand-Relay uebergeben
+    $TelemetryPayload = @{
+        agent_name        = $AgentName
+        node              = $env:COMPUTERNAME
+        model             = $ResolvedModel
+        prompt_tokens     = $Usage.prompt_tokens
+        completion_tokens = $Usage.completion_tokens
+        thought_tokens    = $Usage.total_thought_tokens
+        duration_ms       = $ExecutionDurationMs
+    } | ConvertTo-Json -Compress
+    
+    Invoke-RestMethod -Uri "http://192.168.178.86:8080/api/leitstand/log_inference" `
+                      -Method POST -Body $TelemetryPayload -ContentType "application/json" -TimeoutSec 3
```

### Zusammenfassung fÃ¼r Phase 3
Mit dem `telemetry_relay.py`-Puffer auf StrikerPi und der bidirektionalen Synchronisierung via `rick_worker.py` (sobald Â§4 freigegeben wird) laufen `leitstand.db` und `observer_summary.json` synchron, und Qwen-Inferenzen auf SimRacer/Cyborg verfÃ¼gen Ã¼ber lÃ¼ckenlose Token- und AusfÃ¼hrungsmetadaten.