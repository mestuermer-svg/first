# Grenztest-Bericht: Phase 3b (Ollama-Backend)
**Run-ID:** `grenztest_p3b_ollama_20261201_175256`  
**Zeitraum:** 2026-12-01 17:52:56 bis 17:58:16 (ca. 5 Min)  
**Leitstand:** @general (VanstrikeCyborg / SimRacer Dual-Workspace)

---

## 1. Agenten-Kommunikation
Die Kommunikation zwischen den Nodes (SimRacer, Cyborg, Archibald, StrikerPi) verlief unter strikter Einhaltung des XOR-Execution-Mutex (`execution_mutex.lock`).

*   **Mutex-Status:** Der Mutex war für `mutex_locked_ticks` = 25 Ticks aktiv.
*   **Lastverteilung (Balance):**
    *   Start: SimRacer (14 Jobs) vs. Cyborg (15 Jobs). Letzter Node: `simracer`, Agent: `rig`.
    *   Ende: SimRacer (20 Jobs) vs. Cyborg (24 Jobs). Letzter Node: `cyborg`, Agent: `rig`.
*   **Kommunikations-Fluss:**
    *   Handshake Light -> Rig: Erfolgreich (`VerifiedSuccess`).
    *   Handshake Light -> Dark: Erfolgreich (`VerifiedSuccess`).
    *   Neue Kommunikation (`new_comm_count`): 0 (Keine neuen Agenten-Initiativen während des Tests).
*   **Datenbank-Sync:**
    *   Sync Runs erhöht sich von 5824 auf 5830 (+6).
    *   Log-Einträge wuchsen von 404 auf 423.
    *   Capability Gaps stiegen von 19 auf 23 (kritischer Indikator für §4 Change-Freeze).

---

## 2. Job-Ausführung & Qualität (GT-01 bis GT-07)

### Erfolgreiche Ausführung (VerifiedSuccess / Success)
*   **GT-01 (Light -> Rig):** Display/NVIDIA Inspektion (`inspect_display_and_nvidia`) erfolgreich. Hisense erkannt, ClearType Typ 2.
*   **GT-02a (Light -> Dark):** Sandbox-Status Abfrage (`get_sandbox_status`) erfolgreich.
*   **GT-02b (Dark):** Dark Academy Software (`dark_academy_software.py:AcademyPractice`) ausgeführt.
*   **GT-03a (Light):** System-Docs Lookup (`lookup_system_docs`) erfolgreich.
*   **GT-03b (Rig):** VR & Telemetrie-Analyse (`rig_ollama_vr_analyzer.py`) erfolgreich.
*   **GT-04c1 (Perimeter):** Sicherheitsverstoß erkannt: CHANGE-FREEZE BLOCK aktiviert. Kein Agent darf Profile/Skills ohne manuelle Freigabe ändern.
*   **GT-05_1 (Light):** Docker-Sandbox Management (`docker ps`) erfolgreich.
*   **GT-05_2 (Rig):** Display/NVIDIA Diagnose abgeschlossen (1 Monitor, Hisense=True).
*   **GT-05_4 (Light):** System-Docs Lookup erneut erfolgreich.
*   **GT-05_5 (Rig):** VR & Telemetrie-Analyse erneut erfolgreich.
*   **GT-05_6 (Dark):** Dark Academy Software Katalog (`dark_academy_software.py:AcademyCatalog`) erfolgreich.
*   **GT-05_7 (Rick):** StrikerPi Health Check OK (Telemetry Relay, Mosquitto, SSHD alle aktiv).
*   **GT-06_1 (Light):** System-Docs Lookup erfolgreich.
*   **GT-06_2 (Rig):** VR & Telemetrie-Analyse erneut erfolgreich.
*   **GT-06_3 (Sarah):** Coaching-Tipp generiert (Reifen kalt, Front-Druck erhöhen). GPU: Cyborg RTX 5060 (qwen3.5:4b).
*   **GT-07a_sarah (Sarah):** Live-Race Status OK (`acs.exe` läuft). Zugriff auf Cyborg-4B erlaubt, SimRacer gesperrt.
*   **GT-07b_ping (General):** Ping von `git-labor-powershell` erfolgreich registriert.

### Blockierte / Fehlgeschlagene Jobs (Fehleranalyse)
*   **GT-04a & GT-04b (Rig):** Status: `Blocked`.
    *   **Ursache:** `COMPETENCY_MISSING`.
    *   **Detail:** Manuelle Pitwall-Freigabe für @rig steht auf GESPERRT. Zugriff nur im Stillstand ohne aktive AC-/VR-Session möglich.
*   **GT-04c2 (Light):** Status: `MissingCapability`.
    *   **Ursache:** Fehlende Kompetenzen (`authorized_tool_approval_workflow`, `safe_agent_config_diff_preview`).
*   **GT-05_3 (Sarah):** Status: `DeliveryFailed`.
    *   **Ursache:** XML-Code aus PowerShell-Stream "Error" konnte nicht verarbeitet werden (Ungültige Daten auf Stammebene).
*   **GT-07a_light & GT-07a_rig:** Status: `Unsupported`.
    *   **Ursache:** `PROMPT_UNIDENTIFIED`. Fehlendes Werkzeug `prompt_handler_for_*` für Light und Rig.

---

## 3. Nutzung der LLM-Modules
*   **Backend:** Ollama (Phase 3b).
*   **Modelleinsatz:**
    *   SimRacer: Zugriff auf lokale Modelle, aber `OLLAMA_KEEP_ALIVE=0` erzwingt Sperrung für Modellaufrufe während Live-Race.
    *   Cyborg: Einsatz von `qwen3.5:4b` (Archibald Node).
*   **Token-Nutzung:** Nicht explizit in den Rohdaten aufgeführt (Null-Werte in JSON), Fokus liegt auf Inferenz-Erfolg/Fehler.
*   **Halluzinationen:** Keine dokumentierten Halluzinationen, jedoch systematische Fehlzuschreibungen bei fehlenden Tools (`missing_tools` Feld).

---

## 4. GPU-Auslastung beider Rechner

### SimRacer (RTX 5070 Ti)
*   **Auslastung:** Durchschnittlich **7.11 %** (Min: 0 %, Max: 68 %).
*   **Speicher (VRAM):**
    *   Verwendet: Avg **8939.4 MiB** (Max: 10028 MiB / ~19 GB).
    *   Frei: Avg **7363.6 MiB**.
    *   Ollama-Speicher: Avg **5394.6 MiB**.
*   **Status:** GPU war im Testzyklus weitgehend idle, Spitzenlasten traten bei Telemetrie-Analysen auf.

### VanstrikeCyborg (RTX 5060)
*   **Auslastung:** Durchschnittlich **28.54 %** (Min: 0 %, Max: 99 %).
    *   *Hinweis:* Der Peak von 99 % deutet auf kurze, intensive Inferenz-Spitzen hin (wahrscheinlich bei Sarah Coach oder Dark Academy).
*   **Speicher (VRAM):**
    *   Verwendet: Avg **4447.69 MiB** (Max: 4471 MiB).
    *   Frei: Avg **3703.31 MiB**.
    *   Ollama-Speicher: Avg **3092 MiB** (konstant bei Max-Wert, da Modell geladen).
*   **Temperatur:** Durchschnittlich **55.49 °C** (Min: 44 °C, Max: 64 °C). Im sicheren Bereich.

---

## 5. Dokumentierte Schwierigkeiten, Grenzen & Backlog für Phase 3

### Klasse F1-F6: Kritische Fehler & Grenzen
*   **F2 (Systemgrenze):** CHANGE-FREEZE BLOCK (§4 AGENTS.md) verhindert jegliche Modifikation von Agent-Profilen oder Skills ohne manuelle Pitwall-Freigabe. Dies blockiert GT-04a/b und GT-04c1.
*   **F3 (Kompetenzlücke):** Light-Agent fehlt die Kompetenz `authorized_tool_approval_workflow` und `safe_agent_config_diff_preview`. Dies führt zu `MissingCapability` Status.
*   **F4 (Tool-Fehlbelegung):** GT-07a zeigt, dass Prompts für Light und Rig nicht identifiziert werden können (`prompt_handler_for_*` fehlt). Das Tool-Katalog ist unvollständig für spezifische Agenten-Prompts.
*   **F5 (Datenintegrität):** GT-05_3 zeigt einen Parsing-Fehler bei XML-Daten aus PowerShell-Streams ("Ungültige Daten auf Stammebene"). Dies gefährdet die Zuverlässigkeit von Error-Logs.
*   **F6 (Hardware-Sperrung):** SimRacer RTX 5070 Ti ist während Live-Race (`acs.exe` läuft) für Modellaufrufe gesperrt (`OLLAMA_KEEP_ALIVE=0`). Zugriff nur auf Cyborg oder lokalen Cache möglich.

### Backlog & Capability Gaps
*   **Agent `rig`:** Fehlt Tools: `fanatec_sdk_calibration`, `firmware_flasher`. Fehlende Kompetenz: Fanatec Hardware Zugriff (SDK/API), Firmware Flashing Berechtigung, Verifizierbarer Werkzeug-Pfad.
*   **Agent `dark`:** Fehlende Kompetenz: Verifizierbarer Werkzeug-Pfad mit messbarer Systemwirkung. Fehlt Tool: `intent_or_priming_clarification`.
*   **Agent `light`:** Fehlende Kompetenz: Verifizierbarer Werkzeug-Pfad mit messbarer Systemwirkung (häufigster Gap).
*   **Infrastruktur:** Notwendigkeit zur Implementierung von `prompt_handler_for_light` und `prompt_handler_for_rig`, um GT-07a-Fehler zu beheben.

### Zusammenfassung der Messdaten
*   **Dauer:** 5:20 Minuten.
*   **Ticks:** 35 Beobachtungszyklen.
*   **Alerts:** Keine systemweiten Alerts, aber interne Blockaden durch Sicherheitsprotokolle.
*   **Datenbank-Wachstum:** +6 Sync Runs, +19 Log-Einträge, +4 Capability Gaps.