> **Thema:** Git, GitHub & Multi-Root-Workspaces in VS Code – Der 4-Stufen-Workflow, `.gitignore` & 5-Repo-Setup
> **Autor:** Michael Stürmer
> **Datum:** 30.11.2026 *(Aktualisiert: 5-Repo-Workspace, bereinigte `10+10`-Tasks, realer `.gitignore`-Schutz & Bare-Git StrikerPi)*

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (02 VS Code & MCP)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 02 VS Code & MCP](./README.md) · **Vorheriges:** [⬅️ 01 • VS Code Architektur, Sprachserver (LSP) & Remote](./01_vscode-architektur-lsp-und-remote.md) · **Nächstes:** [03 • MCP-Server, Ollama (:11434) & Ports (Archiv: Proxy) ➡️](./03_mcp-server-localhost-proxy-und-ports.md)

**Alle Module in `02_VSCode_Env/`:**
- [01 • VS Code Architektur, Sprachserver (LSP) & Remote](./01_vscode-architektur-lsp-und-remote.md)
- 👉 **[02 • Git, GitHub Workflow & Multi-Root Workspaces](./02_git-github-und-multi-root-workspaces.md)** *(aktuell)* · `Workspace`
- [03 • MCP-Server, Ollama (:11434) & Ports (Archiv: Proxy)](./03_mcp-server-localhost-proxy-und-ports.md) · `mcp.json`
- [04 • Gemini Ökosystem, Google AI Studio & API-Keys](./04_gemini-oekosystem-ai-studio-und-api-keys.md)
- [05 • 5-Knoten-Verbund, 7-Rollen-Registry & Parity](./05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)

**Weitere Rubriken:** [🐧 01 Linux & Bash](../01_Linux_Bash/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Den **4-Stufen-Workflow von Git** (Working Directory $\rightarrow$ Staging $\rightarrow$ Lokaler Commit $\rightarrow$ GitHub / StrikerPi Bare-Git Remote Sync) sicher über die VS Code Oberfläche (`Strg + Shift + G`) und die Shell beherrschen.
* Die physische Speicherung im versteckten **`.git`-Ordner** verstehen und große Binärdateien (`.kn5`, `.bank`, `.dds`, `.exe`), Runtime-Caches und Geheimnisse konsequent per **`.gitignore`** schützen.
* Den **5-Repo Multi-Root-Workspace (`git-labor.code-workspace`)** inklusive seiner bereinigten **`10+10`-Task-Architektur**, Einstellungs-Hierarchie (`applyToAllProfiles`) und dem Unterschied zu **GitHub Codespaces** sicher konfigurieren.
* Unfertige Arbeitsstände mit **`git stash`** verlustfrei zwischenspeichern, die **gängigsten Git-Funktionen** (`switch`, `diff`, `restore`, `reset` vs. `revert`) anwenden und **Merge-Konflikte** im visuellen 3-Way-Editor von VS Code auflösen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Das Grundprinzip: Die 4 Stufen deiner Dateien in Git</summary>

Ähnlich wie in der Automatisierungstechnik (Offline-Projekt auf dem Programmiergerät vs. Online-Stand auf der Steuerung) trennt Git lokale Arbeitsschritte strikt vom Cloud- bzw. Bare-Git-Server:

```mermaid
flowchart LR
    A["1. Arbeitsbereich (Working Directory): Normale Dateien (Strg+S)"] -->|"+ Stage (git add)"| B["2. Warenkorb (Staged Changes): Auswahl für Paket"]
    B -->|"Commit (Strg+Enter / git commit)"| C["3. Lokales Archiv (.git): Versioniert auf deiner SSD"]
    C -->|"Sync Changes (git pull & push)"| D["4. GitHub / StrikerPi Bare-Git: Online gesichert"]
```

1. **Stufe 1 – Arbeitsverzeichnis (*Working Directory*):** Du bearbeitest und speicherst Dateien mit `Strg + S`. Es existiert noch kein Git-Schnappschuss.
2. **Stufe 2 – Bereitstellungsbereich (*Staging Area*):** Mit Klick auf **`+`** (oder `git add`) wählst du aus, welche Änderungen in den nächsten Commit gehören.
3. **Stufe 3 – Lokales Repository (`.git`):** Mit einer klaren Nachricht (z. B. `docs: VS-Code-Kapitel aktualisiert`) und **`Strg + Enter`** wird ein Prüfsummen-gesicherter Snapshot lokal auf deiner SSD gespeichert.
4. **Stufe 4 – Remote-Synchronisation (*Push / Pull*):** Erst **Sync Changes** überträgt die lokalen Commits zu GitHub (`origin/main`) bzw. in `5_StrikerPi-Hub` an das Bare-Git-Repository `/srv/git/simrig.git` auf dem StrikerPi.

</details>

<details>
<summary>1.2 Physische Speicherorte: Klartext vs. <code>.git</code>-Datenbank &amp; <code>.gitignore</code>-Schutz</summary>

* **Sichtbarer Projektordner:** Alle Arbeitsdateien (`.md`, `.py`, `.ts`, `.json`) liegen unverschlüsselt im Klartext auf deiner Festplatte.
* **Versteckter Ordner `.git\objects`:** Hier speichert Git alle historischen Versionen komprimiert und mit SHA-Prüfsummen (*Blobs*, *Trees*, *Packfiles*).
* **Goldene Regel (100-MB-Limit & `.gitignore`):**
  GitHub lehnt Uploads ab, sobald eine einzelne Datei größer als **100 MB** ist (z. B. `.kn5`-3D-Modelle, `.img`-VM-Images oder Installer). Zudem würden Electron-/VS-Code-Caches oder Python-`.venv`-Ordner das Repo unnötig aufblähen. Die produktive [`.gitignore`](../../.gitignore) schließt daher gezielt aus:
  ```gitignore
  # Python & Node Umgebungen
  .venv/
  __pycache__/
  node_modules/

  # VS Code, Electron & MCP Runtime Caches
  Cache/
  Code Cache/
  agentPlugins/
  agentSessionData/
  **/.vscode/gemini-mcp/

  # Schwere VM-Images, Installer & AC-Binärdateien (GitHub 100-MB-Schutz)
  ac-sandbox/storage/
  *.img
  *.iso
  *.qcow2
  *.kn5
  *.bank
  *.dds
  *.acd
  *.exe
  !ac-sandbox/shared/cm-github-sync/07_Content_Manager_Binary/Content Manager.exe
  ```

</details>

<details>
<summary>1.3 Multi-Root-Workspaces (<code>git-labor.code-workspace</code>) vs. Ordner-Settings</summary>

In unserem zentralen Workspace [`git-labor.code-workspace`](../../git-labor.code-workspace) auf `VanstrikeCyborg` sind aktuell **fünf** eigenständige Git-Repositories unter einem Dach gebündelt (`VanstrikeCyborg` fungiert als Single-Writer; `SimRacer` greift per Read-Only-SMB-Share `Cyborg-GitLabor-RO` bzw. `git pull` zu):

| Ordner im Workspace | Pfad / Remote-Ziel | Zweck |
| :--- | :--- | :--- |
| **`1_Git-Labor`** | `.` (`mestuermer-svg/first`) | Doku (`7` Rubriken), Labs (`01`–`07`), Notebooks & Agent-Bridge |
| **`2_Local-Cyborg`** | `../../../local_Cyborg` (`mestuermer-svg/local_Cyborg`) | Lokale Cyborg-Systemdokumentation & Hardware-Notizen |
| **`3_AC-CM-CSP-Lab`** | `../ac-cm-csp-sandbox` (`mestuermer-svg/ac-cm-csp-sandbox`) | Modulares Assetto-Corsa-/CM-/CSP-Konfigurationsarchiv |
| **`4_Assetto-Corsa-Content`** | `../assetto-corsa-content` (`mestuermer-svg/assetto-corsa-content`) | SimRacing-Doku, `ac-sandbox` & Live-Skripte |
| **`5_StrikerPi-Hub`** | `../strikerpi-hub` (`strikerpi/simrig.git`) | StrikerPi Relay (`:8080`), SQLite-Leitstand (`/opt/general-sim/`) & Registry |

Bei den Einstellungen und Tasks gilt folgende Hierarchie:

| Ebene | Datei / Speicherort | Konkreter Inhalt (Stand `30.11.2026`) |
| :--- | :--- | :--- |
| **1. User / Global** | `%APPDATA%\Code\User\settings.json` | Theme, `workbench.settings.applyToAllProfiles` (für Agents Window `profiles/builtin/agents`), `settingsSync.ignoredExtensions` (`26` gesperrte Alt-IDs), `settingsSync.ignoredSettings` (`17` Maschinen-Keys), globale Ollama-Defaults. |
| **2. Multi-Root Workspace** | [`git-labor.code-workspace`](../../git-labor.code-workspace) | `5` Folder, `antigravity.serverPort: 0`, `docker.context: "simracer"`, `chat.agentFilesLocations`, `markdown.styles: [".vscode/doku-minimap.css"]`, **`10` Agenten-Tasks** (inkl. `@cyborg`, `@general-sim` & `-ClientMode` SSH-Direktstarts) und `5` Terminal-Profile. |
| **3. Einzel-Ordner (Folder)** | [`.vscode/settings.json`](../../.vscode/settings.json) bzw. `assetto-corsa-content/.vscode/tasks.json` | In `git-labor`: `python-envs.pythonProjects` (`venv` + `uv`), `chat.mcp.serverSampling`, `git.autofetch: true`. In `assetto-corsa-content`: **`10` Infrastruktur-Tasks** (Sandbox Start/Stop/VNC, Archibald & StrikerPi Wake/Sleep; bereinigt am `28.11.`). |

</details>

<details>
<summary>1.4 Lokaler Workspace vs. GitHub Codespaces</summary>

| Merkmal | Lokaler Multi-Root-Workspace (`git-labor.code-workspace`) | GitHub Codespaces (Cloud-Container) |
| :--- | :--- | :--- |
| **Wo läuft VS Code?** | Direkt lokal auf deinem PC (`VanstrikeCyborg`). | Auf einer virtuellen Linux-Maschine in der GitHub-Cloud. |
| **Zugriff auf lokale Hardware & LAN** | **Vollständig:** Zugriff auf lokale Laufwerke (`C:\`), Ollama (`127.0.0.1:11434` & SimRacer `.68:11434`), SMB-Shares und SSH-Ziele. | **Isoliert in der Cloud:** Kein direkter Zugriff auf dein lokales LAN oder SimRacer-Hardware. |
| **Typischer Einsatzzweck** | **Standard-Arbeitsplatz (95 %):** Volle Performance, alle 5 Repos gleichzeitig geöffnet. | **Unterwegs / Mobil:** Schnelles Bearbeiten eines einzelnen Repos im Browser (oder extern per NetBird VPN auf den Heimverbund). |

</details>

<details>
<summary>1.5 Bewährte Git-Konfiguration &amp; Spickzettel</summary>

Eine saubere globale `C:\Users\strik\.gitconfig` vermeidet Probleme mit dem Benutzernamen, veralteten Branch-Namen (`master` statt `main`) oder SSL-Backends unter Windows:

```ini
[user]
    name = mestuermer-svg
    email = m.e.stuermer@gmail.com
[init]
    defaultBranch = main
[push]
    autoSetupRemote = true
[http]
    sslBackend = schannel
```

| Aktion | Tastenkürzel / UI | Terminal-Befehl |
| :--- | :--- | :--- |
| **Source Control öffnen** | `Strg + Shift + G` | `git status -sb` |
| **Alle Änderungen vormerken** | `+` bei *Changes* | `git add .` |
| **Commit erstellen** | `Strg + Enter` im Nachrichtenfeld | `git commit -m "typ: Beschreibung"` |
| **Mit GitHub synchronisieren** | Blauer Button *Sync Changes* | `git pull ; git push` |
| **Letzte 10 Commits prüfen** | *Graph* in Source Control | `git log --oneline -n 10` |

</details>

<details>
<summary>1.6 <code>git stash</code> – Die temporäre Zwischenablage für unterbrechungsfreies Arbeiten</summary>

In der industriellen Praxis (vergleichbar mit einer Notfall-Störung an einer SPS-Anlage, während du gerade mitten im Entwurf eines neuen Funktionsbausteins steckst) musst du häufig sofort den Branch wechseln oder dringende Remote-Änderungen per `git pull` laden. Ohne Commit verweigert Git diesen Wechsel oder riskiert Konflikte mit unfertigem Code.

**`git stash`** dient als sichere „Schreibtisch-Schublade“: Der Befehl räumt das Arbeitsverzeichnis auf, sichert unfertige Änderungen (Modifikationen sowie optional neue, untracked Dateien) in einem temporären Stapel (*Stash Stack*) und setzt das Repository auf den Stand des letzten sauberen Commits (`HEAD`) zurück.

```mermaid
flowchart TD
    A["Aktive Änderungen im Arbeitsverzeichnis (unfertiger Code)"] -->|"git stash push -m WIP"| B[("Stash-Zwischenablage stash@{0}")]
    A -->|"Arbeitsverzeichnis sauber (HEAD)"| C["Anderen Branch auschecken oder git pull"]
    C -->|"Arbeit beendet, zurück auf Branch"| D["Bereit für Weiterarbeit"]
    B -.->|"git stash pop"| D
```

#### Die wichtigsten Stash-Befehle

| Befehl | Zweck | Typischer Anwendungsfall |
| :--- | :--- | :--- |
| `git stash` | Sichert alle modifizierten, getrackten Dateien. | Schneller Arbeitsplatz-Reset vor Branch-Wechsel. |
| `git stash push -m "WIP: Feature"` | Sichert mit präziser Notiz. | **Best Practice:** Eindeutiges Wiederfinden bei mehreren Stashes. |
| `git stash -u` *(oder `--include-untracked`)* | Sichert auch neue, noch nicht getrackte Dateien. | Wenn neue Skripte/Dateien im Projekt angelegt wurden. |
| `git stash list` | Listet alle abgelegten Stashes auf (`stash@{0}`, `stash@{1}`). | Schneller Überblick über alle geparkten Stände. |
| `git stash pop` | Stellt den neuesten Stash wieder her und **löscht** ihn aus der Liste. | Direkte Fortsetzung der unterbrochenen Arbeit. |
| `git stash apply` | Stellt den Stash wieder her, **behält** ihn aber in der Liste. | Wenn derselbe Stand auf mehreren Test-Branches geprüft werden soll. |
| `git stash drop stash@{0}` | Löscht einen bestimmten Stash-Eintrag gezielt. | Bereinigen nicht mehr benötigter Zwischenstände. |
| `git stash clear` | Löscht den gesamten Stash-Speicher restlos. | Kompletter Frühjahrsputz im lokalen Arbeitsverzeichnis. |

#### VS Code GUI-Bedienung
In VS Code lässt sich `git stash` vollständig ohne Shell bedienen:
1. Öffne die **Source Control** Ansicht (`Strg + Shift + G`).
2. Klicke oben rechts auf das Drei-Punkte-Menü (**`...`**).
3. Navigiere zu **Stash** $\rightarrow$ wähle z. B. **Stash (Include Untracked)** oder **Pop Latest Stash...**.

</details>

<details>
<summary>1.7 Die essenziellen Git-Funktionen im Entwickler-Alltag</summary>

Im professionellen Alltag genügen einfaches `add` und `commit` oft nicht. Git bietet präzise Werkzeuge, um Branches zu verwalten, Arbeitsstände zu vergleichen und Fehler sicher zu revidieren:

#### 1. Branching & Switching (Arbeiten in isolierten Zweigen)
Anstatt mit dem historisch überladenen `git checkout` zu arbeiten, trennt modernes Git (ab v2.23) Datei-Operationen (`restore`) und Branch-Operationen (`switch`):

* **Neuen Branch erstellen und sofort hineinwechseln:**
  ```bash
  git switch -c feature/neue-messlogik
  ```
* **Zu einem bestehenden Branch wechseln:**
  ```bash
  git switch main
  ```
* **Alle Branches auflisten (lokal und remote):**
  ```bash
  git branch -a
  ```
* **Einen Branch löschen:**
  ```bash
  # Sicher löschen (nur wenn Änderungen bereits gemergt wurden)
  git branch -d feature/altes-feature
  # Erzwingen (auch bei ungemergten Änderungen)
  git branch -D feature/abgebrochener-versuch
  ```

#### 2. Inspektion & Vergleich (`diff` & `status`)
Vor jedem Commit und Push solltest du genau wissen, was geändert wurde:

* **Schnelle Statusübersicht im Terminal:**
  ```bash
  git status -sb
  ```
* **Differenz im Arbeitsverzeichnis (noch nicht gestaged):**
  ```bash
  git diff
  ```
* **Differenz im Warenkorb (bereits gestaged vs. letzter Commit):**
  ```bash
  git diff --staged
  ```
* **Kompakter Commit-Baum über alle Branches:**
  ```bash
  git log --graph --oneline --all -n 15
  ```

#### 3. Remote-Abgleich: `git fetch` vs. `git pull`

| Befehl | Was passiert im Hintergrund? | Risiko für lokale Arbeit | Wann einsetzen? |
| :--- | :--- | :--- | :--- |
| **`git fetch origin`** | Lädt alle neuen Commits, Branches und Tags vom Server in deinen lokalen `.git`-Speicher, fasst aber dein Arbeitsverzeichnis **nicht** an. | **Kein Risiko** (0 % Konfliktpotenzial). | **Immer zuerst:** Um zu prüfen, was Kollegen gepusht haben, bevor man selbst weiterarbeitet. |
| **`git pull`** | Führt intern automatisch zwei Schritte aus: `git fetch` + `git merge origin/<branch>`. | **Möglich:** Kann zu unerwarteten Merge-Konflikten im Arbeitsverzeichnis führen. | Wenn du auf einem sauberen Stand bist und die Remote-Stände direkt einbinden willst. |

#### 4. Undo-Strategien: Änderungen sicher zurücknehmen

| Situation | Empfohlener Befehl | Auswirkung |
| :--- | :--- | :--- |
| **Datei ungestaged verwerfen** | `git restore <datei>` | Setzt die Datei auf den Stand des letzten Commits zurück. Nicht gespeicherte Änderungen gehen verloren! |
| **Datei aus dem Staging entfernen** | `git restore --staged <datei>` | Nimmt die Datei aus dem Staging-Bereich (`git add`), lässt deine geschriebenen Codezeilen aber intakt. |
| **Letzten Commit rückgängig machen (lokal)** | `git reset --soft HEAD~1` | Der Commit-Schnappschuss verschwindet, aber alle Änderungen bleiben sauber im Staging-Warenkorb erhalten. |
| **Letzten Commit & Staging verwerfen** | `git reset --mixed HEAD~1` | Default bei `git reset`. Änderungen bleiben im Arbeitsverzeichnis ungestaged erhalten. |
| **Kompletten Arbeitsstand zerstören** | `git reset --hard HEAD~1` | **Achtung Gefahr!** Setzt Commit, Staging und Arbeitsdateien unwiderruflich auf den vorherigen Stand zurück. |
| **Öffentlichen Commit zurückrollen** | `git revert <commit-hash>` | **Kollaborativer Standard:** Erstellt einen neuen Gegen-Commit, der die Änderungen exakt aufhebt, ohne die Git-Historie für andere Entwickler zu zerstören. |

</details>

<details>
<summary>1.8 Git-Workflows &amp; Konfliktlösung in der Praxis</summary>

In professionellen Teams und anspruchsvollen Automatisierungsprojekten ist ein stabiler Workflow Pflicht: Der Branch `main` repräsentiert stets die lauffähige „Produktionsanlage“. Direkte Änderungen auf `main` sind tabu.

#### 1. Der Feature-Branch-Workflow (GitHub Flow)

```mermaid
gitGraph
    commit id: "v1.0 (Produktion)"
    branch feature/sensoren
    checkout feature/sensoren
    commit id: "feat: Sensortreiber"
    commit id: "test: Filterfunktion"
    checkout main
    commit id: "docs: Doku-Update"
    checkout feature/sensoren
    commit id: "fix: Glaettung"
    checkout main
    merge feature/sensoren id: "PR #12 Gemergt"
    commit id: "v1.1 (Release)"
```

Der standardisierte Lebenszyklus einer Funktionserweiterung:
1. **Ausgangspunkt aktualisieren:**
   ```bash
   git switch main
   git pull
   ```
2. **Eigenen Isolations-Branch anlegen:**
   ```bash
   git switch -c feature/sensorauswertung
   ```
3. **Schrittweise entwickeln & committen:**
   Kleine, logische Einheiten mit aussagekräftigen Nachrichten committen:
   ```bash
   git commit -m "feat: Mittelwertfilter fuer Analogeingaenge ergaenzt"
   ```
4. **Auf GitHub veröffentlichen:**
   ```bash
   git push -u origin feature/sensorauswertung
   ```
5. **Pull Request (PR) erstellen:**
   Auf GitHub.com einen PR gegen `main` öffnen, Code-Review durchführen und CI-Tests (z. B. `pytest`) abwarten.
6. **Merge & Aufräumen:**
   Nach erfolgreichem Merge wird der Feature-Branch auf GitHub gelöscht und lokal aufgeräumt:
   ```bash
   git switch main
   git pull
   git branch -d feature/sensorauswertung
   ```

#### 2. Zusammenführen: `merge` vs. `rebase`

* **`git merge <branch>`:** Führt zwei Historien zusammen und erzeugt einen expliziten **Merge-Commit**. Vorteil: Die exakte Zeithistorie bleibt nachvollziehbar. Nachteil: Bei vielen Branches entstehen unübersichtliche Verzweigungen.
* **`git rebase <ziel-branch>`:** Nimmt deine neuen Commits und verpflanzt sie virtuell an das aktuelle Ende des Ziel-Branches. Vorteil: Schnurgerade, lineare Historie ohne Merge-Bubbles.
* **Die Goldene Rebase-Regel:** *Rebase niemals einen Branch, den du bereits auf GitHub mit anderen geteilt hast!* (Da sich alle Commit-Hashes verändern).

#### 3. Merge-Konflikte im VS Code 3-Way Merge Editor lösen

Ein Merge-Konflikt entsteht, wenn in zwei Branches **dieselbe Datei in denselben Zeilen** unterschiedlich geändert wurde. Git kann nicht erraten, welcher Stand gültig ist, und markiert den Konflikt:

```text
<<<<<<< HEAD (Current Change - dein aktueller Stand)
messwert = sensor.read_fast()
=======
messwert = sensor.read_with_filter()
>>>>>>> feature/sensorauswertung (Incoming Change)
```

**Konfliktbehebung in VS Code (Der 3-Klick-Weg):**
1. Öffne die betroffene Datei. VS Code bietet direkt über dem Konflikt vier intuitive Schnellaktionen:
   * **Accept Current Change:** Behält deinen lokalen Stand.
   * **Accept Incoming Change:** Übernimmt den Stand aus dem Ziel-Branch.
   * **Accept Both Changes:** Behält beide Blöcke.
   * **Compare Changes:** Zeigt einen direkten Side-by-Side-Diff.
2. Für komplexe Konflikte klicke unten rechts auf **Resolve in Merge Editor** (3-Wege-Vergleich: *Current*, *Result*, *Incoming*).
3. Nach Auswahl des gewünschten Codes die Datei speichern (`Strg + S`), stagen (`+` bzw. `git add <datei>`) und den Merge-Commit abschließen:
   ```bash
   git commit -m "merge: Konflikt in Sensorauswertung behoben"
   ```

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Die 4 Stufen prüfen:** Du speicherst eine Datei mit `Strg + S` und schließt VS Code. Warum ist diese Änderung noch nicht auf GitHub.com sichtbar und welche drei Schritte fehlen noch?
2. **Große-Dateien-Schutz:** Du legst einen neuen Ordner `downloads/` mit einer 250 MB großen `.zip`-Datei im Projekt ab. Wie verhinderst du per `.gitignore`, dass Git versucht, diese Datei hochzuladen?
3. **Multi-Root-Einbindung:** Wie sieht der JSON-Eintrag unter `"folders"` in `git-labor.code-workspace` aus, wenn du neben den 5 bestehenden Ordnern ein neues Nachbarverzeichnis `C:\Users\strik\mein-testprojekt` einbinden möchtest?
4. **Notfall-Branch-Wechsel mit Stash:** Du hast zwei bestehende Skripte bearbeitet und eine neue Hilfsdatei angelegt. Plötzlich musst du auf `main` wechseln, um einen dringenden Fix zu testen. Mit welchen Befehlen sicherst du deinen kompletten Stand (inkl. neuer Datei), wechselst den Branch und holst deine Arbeit danach wieder zurück?
5. **Reset vs. Revert:** Du hast versehentlich einen fehlerhaften Commit bereits auf GitHub gepusht. Welchen Befehl (`git reset` oder `git revert`) musst du wählen, um das Problem im Team sauber zu beheben, und was ist der technische Grund?
6. **Feature-Branch-Zyklus:** Nenne die 5 wichtigsten Terminal-Befehle, um von `main` ausgehend ein neues Feature zu entwickeln, hochzuladen und nach dem Merge den lokalen Branch zu bereinigen.
7. **Fetch vs. Pull:** Warum ist `git fetch origin` vor einem `git switch` oder `git merge` sicherer als ein blindes `git pull`?

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* [VS Code Version Control (Git) Dokumentation](https://code.visualstudio.com/docs/sourcecontrol/overview)
* [VS Code 3-Way Merge Editor](https://code.visualstudio.com/docs/sourcecontrol/overview#_3way-merge-editor)
* [VS Code Multi-Root Workspaces Guide](https://code.visualstudio.com/docs/editor/multi-root-workspaces)
* [Systemänderungen 28.11.2026 (Bereinigung der `10+10`-Workspace- &amp; Repo-Tasks)](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-28.md)
* [Git Stash Dokumentation (Offiziell)](https://git-scm.com/docs/git-stash)
* [Pro Git Book (Deutsch)](https://git-scm.com/book/de/v2)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

* **`Strg + S` ist noch kein Commit:** Erst *Stage (`+`)* $\rightarrow$ *Commit (`Strg+Enter`)* $\rightarrow$ *Sync Changes* sichert deinen Stand auf GitHub bzw. StrikerPi Bare-Git (`/srv/git/simrig.git`).
* **Keine Binärriesen in Git:** Dateien über 50–100 MB (`.kn5`, `.img`, `.exe`), Runtime-Caches und Geheimnisse (`.env`) gehören immer in die `.gitignore`.
* **5-Repo Multi-Root & Single-Writer:** `git-labor.code-workspace` bündelt `git-labor`, `local_Cyborg`, `ac-cm-csp-sandbox`, `assetto-corsa-content` und `strikerpi-hub` inkl. `10` bereinigter Agenten-Tasks; `VanstrikeCyborg` ist führender Schreiber.
* **Klare Einstellungs-Hierarchie:** Globale Vorlieben (plus `applyToAllProfiles` für das Agents Window) in User-`settings.json`, Repo-übergreifende Regeln in `.code-workspace`, Repo-spezifische Details in `.vscode/settings.json`.
* **`schannel` unter Windows:** Bei SSL-Fehlern mit Git for Windows sorgt `git config --global http.sslBackend schannel` für die Nutzung des nativen Windows-Zertifikatsspeichers.
* **`git stash` rettet unfertige Arbeit:** Mit `git stash -u` parkst du unfertigen Code (inkl. untracked files) verlustfrei in der Zwischenablage, um sofort sauber Branches zu wechseln oder ohne Konflikte zu pullen.
* **`main` ist Produktionslinie & `git switch`/`restore`:** Entwickle Features isoliert mit `git switch -c feature/<name>`; `git fetch` prüft gefahrlos, `git revert <hash>` rollt geteilte Commits sauber zurück, und der VS Code 3-Way Merge Editor löst Konflikte visuell.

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
<li>└─ <a href="../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md">05 • 5-Knoten-Verbund, 7-Rollen-Registry &amp; Parity</a></li>
</ul>
</div>
<div class="doku-arch-card r3">
<div class="doku-arch-card-title">🐍 <a href="../03_Python_Coding/README.md">03_Python_Coding (Python, uv &amp; GenAI SDK)</a></div>
<ul class="doku-arch-lines">
<li>├─ <a href="../03_Python_Coding/01_python-setup-uv-venv-und-notebooks.md">01 • Python Setup: uv, .venv, Pylance &amp; Notebooks</a> <a class="doku-arch-badge" href="../../notebook-agent-environments/agent_demo.ipynb">.ipynb</a></li>
<li>├─ <a href="../03_Python_Coding/02_gemini-api-python-sdk-und-interactions.md">02 • Google GenAI SDK (google-genai) &amp; Interactions API</a></li>
<li>├─ <a href="../03_Python_Coding/03_python-automatisierung-datenanalyse-und-tests.md">03 • Automatisierung, Datenanalyse &amp; pytest</a> <a class="doku-arch-badge" href="../../labs/03_python/sensor_demo.py">sensor_demo.py</a></li>
<li>└─ <a href="../03_Python_Coding/04_python-labor-skripte-architektur-und-datenfluss.md">04 • Python-Labor &amp; Skript-Architektur</a> <a class="doku-arch-badge" href="../../labs/03_python/README.md">Lab 03</a></li>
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
