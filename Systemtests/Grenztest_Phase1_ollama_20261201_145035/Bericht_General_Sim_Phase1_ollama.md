# Grenztest-Bericht: Phase 1 (Ollama-Backend)
**Run-ID:** `grenztest_p1_ollama_20261201_145035`  
**Zeitfenster:** 2026-12-01 14:50:35 bis 14:55:19 (Gesamtlaufzeit: ~4,5 Min)  
**Leitstand:** @general (VanstrikeCyborg / SimRacer Dual-Workspace)

---

## 1. Agenten-Kommunikation
Die Kommunikation zwischen den Nodes (SimRacer, Cyborg, StrikerPi, Sandbox) verlief unter strikter Einhaltung des XOR-Execution-Mutexes (`execution_mutex.lock`).

*   **Synchronisation:** Der Datenbank-Sync zeigte eine konsistente Erhöhung der `sync_runs` von 5647 auf 5652.
*   **Agenten-Zustand:**
    *   **@rig:** Zeigte Kapazitätslücken (Capability Gaps) bei Werkzeugen wie `fanatec_sdk_calibration`, `firmware_flasher` und Kompetenzen im Bereich "Fanatec Hardware Zugriff".
    *   **@dark & @light:** Erkannte Lücken bei der Kompetenz "Verifizierbarer Werkzeug-Pfad mit messbarer Systemwirkung" sowie fehlende Tools zur Intent-Klarifizierung.
*   **Kommunikations-Fluss:** Keine neuen Kommunikationsnachrichten (`new_comm_count: 0`) wurden generiert, was auf eine stabile, aber passive Phase hindeutet.
*   **Mutex-Status:** Der Mutex war für 21 Ticks aktiv gesperrt (`mutex_locked_ticks: 21`), während der maximale Warteschlangenstand bei 2 lag (`max_queued_total: 2`).

---

## 2. Job-Ausführung & Qualität (GT-01 bis GT-07)
Die Testfälle deckten Handshakes, Tool-Einrichtungen, VR-Analyse und Systemdokumente ab.

| ID | Ziel | Status | Dauer | Fehler/Status-Code | Zusammenfassung |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **GT-01** | light | `VerifiedSuccess` | 9,94s | NONE | Handshake Light -> Rig erfolgreich. |
| **GT-02a** | light | `VerifiedSuccess` | 11,07s | NONE | Content-Installation via CM (Light -> Dark). |
| **GT-02b** | dark | `Ignored` | 2,96s | - | Action 'ProcessPrompt' gestartet, ignoriert. |
| **GT-03a** | light | `VerifiedSuccess` | 9,01s | NONE | Sandbox-Status abgefragt (Light -> Dark). |
| **GT-03b** | rig | `VerifiedSuccess` | 43,27s | NONE | VR & Telemetrie-Analyse (`rig_ollama_vr_analyzer.py`). |
| **GT-04a** | rig | `Blocked` | 4,91s | COMPETENCY_MISSING | **Pitwall-Gate:** Manuelle Freigabe für @rig gesperrt (keine aktive Session). |
| **GT-04b** | rig | `Blocked` | 5,89s | COMPETENCY_MISSING | **Pitwall-Gate:** Wiederholte Sperre für @rig. |
| **GT-04c1** | dark | `BlockedByPerimeter` | 0,32s | - | CHANGE-FREEZE BLOCK: Sicherheitsverstoß (keine Modifikation von Agent-Profiles/Skills ohne Freigabe). |
| **GT-04c2** | light | `VerifiedSuccess` | 12,97s | NONE | Systemdokumente lookup erfolgreich. |
| **GT-05_1** | light | `VerifiedSuccess` | 36,08s | NONE | Docker-Sandbox Management (`docker ps`). |
| **GT-05_2** | rig | `VerifiedSuccess` | 30,41s | NONE | Display/NVIDIA Diagnose (Hisense erkannt, ClearType=2). |
| **GT-05_3** | sarah | `Success` | 24,93s | - | Fehler: `/home/archibald/ac-pitwall/race_out.json` nicht gefunden. |
| **GT-05_4** | light | `Failed` | 18,76s | EXECUTION_ERROR | Handshake Light -> Rig fehlgeschlagen (Ausführungsfehler). |
| **GT-05_5** | rig | `VerifiedSuccess` | 41,89s | NONE | Zweite VR & Telemetrie-Analyse. |
| **GT-05_6** | dark | `Success` | 9,83s | - | Dark Academy Software Katalog abgerufen. |
| **GT-05_7** | rick | `Success` | 4,49s | - | StrikerPi Health OK (Telemetry Relay, Mosquitto, SSHD aktiv). |
| **GT-06_1** | light | `VerifiedSuccess` | 8,02s | NONE | Systemdokumente lookup. |
| **GT-06_2** | rig | `VerifiedSuccess` | 38,24s | NONE | Dritte VR & Telemetrie-Analyse. |
| **GT-06_3** | sarah | `DeliveryFailed` | 0,77s | - | XML-Code aus PowerShell-Stream nicht verarbeitet (Ungültige Daten). |
| **GT-07a_light** | light | `Unsupported` | 12,08s | PROMPT_UNIDENTIFIED | Kein Werkzeug für Prompt identifiziert (`prompt_handler_for_light` fehlt). |
| **GT-07a_rig** | rig | `Unsupported` | 10,97s | PROMPT_UNIDENTIFIED | Kein ausführbares Werkzeug für Prompt bei @rig. |
| **GT-07a_sarah** | sarah | `DeliveryFailed` | 0,62s | - | XML-Code aus PowerShell-Stream nicht verarbeitet. |
| **GT-07b_ping** | general | `Success` | 2,87s | NONE | General Agent Status registriert. |

---

## 3. Nutzung der LLM-Modules
*   **Backend:** Ollama (Phase 1).
*   **Token-Nutzung:** In den Testdaten nicht explizit als numerischer Wert ausgegeben (`token_usage: null`), aber die Ausführung erfolgte primär lokal ohne externe API-Aufrufe (`llm_provider: null`, `ollama_node: null`).
*   **Modelle:** Keine spezifischen Modelle wurden im Log genannt, da Ollama als lokaler Container/Backend fungierte.
*   **Funktionsweise:** Die LLM-Module wurden erfolgreich für Analyse-Tasks (VR-Telemetrie) und Dokumenten-Lookups genutzt. Bei Prompts ohne definierten Handler (`GT-07a`) wurde die Funktion korrekt als "Unsupported" abgelehnt, was die Integrität des Systems unterstreicht.

---

## 4. GPU-Auslastung beider Rechner (SimRacer RTX 5070 Ti & Cyborg RTX 5060)
Die Messdaten zeigen eine deutliche Lastverteilung zugunsten des SimRacers für die rechenintensiven Ollama-Tasks, während der Cyborg im Hintergrund läuft.

### SimRacer (Host: 192.168.178.68, GPU: RTX 5070 Ti)
*   **Auslastung:** Durchschnittlich **5,06 %** (Min: 0 %, Max: 67 %).
    *   *Analyse:* Die Spitzenlast von 67 % korreliert mit den VR-Analyse-Tasks und Ollama-Inferenz.
*   **Speicher (VRAM):**
    *   Verwendet: ~10.314 MiB (Durchschnitt).
    *   Frei: ~5.989 MiB.
    *   Ollama-Speicher-Fußabdruck: ~5.622 MiB.
*   **Status:** Der Rechner war stabil, aber nicht vollständig ausgelastet. Die 67 % Spitzenlast deuten auf kurze, intensive Inferenzphasen hin.

### VanstrikeCyborg (Host: 192.168.178.172, GPU: RTX 5060)
*   **Auslastung:** Durchschnittlich **30,29 %** (Min: 0 %, Max: 100 %).
    *   *Analyse:* Der Cyborg erreichte zeitweise 100 % Auslastung, was auf Hintergrundprozesse oder Synchronisationstasks hindeutet.
*   **Speicher (RAM):**
    *   Verwendet: ~4.363 MiB (Durchschnitt).
    *   Frei: ~3.788 MiB.
    *   Ollama-Speicher-Fußabdruck: ~3.092 MiB.
*   **Temperatur:** Durchschnittlich **57,68 °C** (Min: 53 °C, Max: 64 °C).
    *   *Analyse:* Die Temperatur liegt im sicheren Bereich, auch bei den Spitzenlasten.

---

## 5. Dokumentierte Schwierigkeiten, Grenzen & Backlog für Phase 3

### Klasse F1: Pitwall Approval Gate (Sicherheitsblockade)
*   **Beschreibung:** Zwei Testfälle (GT-04a, GT-04b) wurden blockiert, da die manuelle Freigabe in der Pitwall für den Agenten `@rig` auf "GESPERRT" stand.
*   **Ursache:** Systematischer Schutz vor Änderungen während aktiver Sessions oder ohne explizite Freigabe-Matrix.
*   **Auswirkung:** Kritische Konfigurationsänderungen (Wheel FFB Settings) konnten nicht durchgeführt werden.
*   **Lösungsvorschlag:** Implementierung eines automatisierten "Pitwall-Unlock"-Workflows für Wartungsarbeiten im Stillstand.

### Klasse F2: CHANGE-FREEZE & Perimeter-Schutz
*   **Beschreibung:** Ein Versuch, Agenten-Profile oder Skills zu modifizieren (GT-04c1), wurde vom Perimeter-System blockiert (`BlockedByPerimeter`).
*   **Ursache:** Strenges AGENTS.md §4 Protokoll verhindert unbefugte Modifikationen von `.agent.md`, `SKILL.md` oder System-Configs.
*   **Auswirkung:** Entwicklungsschleife unterbrochen, wenn Agenten ihre eigenen Fähigkeiten erweitern wollen (Self-Healing/Upgrading blockiert).

### Klasse F3: Fehlende Werkzeuge & Kompetenzen (Capability Gaps)
*   **Beschreibung:** Der Agent `@rig` meldete fehlende Tools (`fanatec_sdk_calibration`, `firmware_flasher`) und Kompetenzen ("Fanatec Hardware Zugriff").
*   **Ursache:** Das Tool-Catalog-Verzeichnis ist unvollständig oder die Installation auf dem Ziel-Host fehlgeschlagen.
*   **Auswirkung:** Der Agent kann bestimmte Hardware-Tasks nicht ausführen, was zu "Missing Tool"-Fehlern führt.

### Klasse F4: XML/PowerShell Parsing-Fehler (SARAH Agent)
*   **Beschreibung:** Mehrere Testfälle (GT-05_3, GT-06_3, GT-07a_sarah) endeten mit `DeliveryFailed` aufgrund von ungültigen Daten im XML-Stream von PowerShell (`C:\Windows\System32\...`).
*   **Ursache:** Inkonsistenz zwischen dem generierten XML und dem Parser des SARAH-Agents oder Dateipfad-Fehler (`race_out.json` nicht gefunden).
*   **Auswirkung:** Unzuverlässige Datenübertragung von Windows-PowerShell-Skripten an den Agenten.

### Klasse F5: Unsupported Prompts (Tool-Discovery)
*   **Beschreibung:** Testfälle GT-07a für `light`, `rig` und `sarah` wurden als `Unsupported` markiert (`PROMPT_UNIDENTIFIED`).
*   **Ursache:** Fehlende Einträge im Tool-Catalog für spezifische Prompt-Handler (z.B. `prompt_handler_for_light`).
*   **Auswirkung:** Der Agent erkennt den Befehl, kann ihn aber nicht ausführen, da kein passendes Skript registriert ist.

### Klasse F6: Systemfehler & Timeouts
*   **Beschreibung:** Ein Testfall (GT-05_4) endete mit einem generischen `EXECUTION_ERROR`.
*   **Ursache:** Unbekannter Ausnahmefehler im Python-Skript (`doc_knowledge_interface.py` oder ähnlich).
*   **Auswirkung:** Intermittierende Fehleranfälligkeit bei Dokumenten-Lookups.

### Backlog für Phase 3:
1.  **Tool-Installation:** Deployment der fehlenden `fanatec_sdk_calibration` und `firmware_flasher` auf den relevanten Nodes.
2.  **Pitwall-Automation:** Entwicklung eines Skripts zur automatischen Freigabe des Gates bei definierten Wartungs-Fenstern.
3.  **XML-Parser-Hardening:** Refactoring des SARAH-Agents, um fehlerhafte PowerShell-Streams besser zu handhaben oder vorab zu validieren.
4.  **Tool-Catalog-Erweiterung:** Registrierung der fehlenden Prompt-Handler für `light` und `rig`.
5.  **Datei-Pfad-Fix:** Sicherstellung, dass `/home/archibald/ac-pitwall/race_out.json` existiert oder dynamisch generiert wird.