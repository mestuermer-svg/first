> **Thema:** Heimnetzwerk (`192.168.178.0/24`), NetBird Mesh-VPN (`StrikerPi` als Routing-Peer), interne Port-Matrix, Mobilgeräte-Anbindung &amp; Antigravity Remote Control
> **Autor:** Michael Stürmer
> **Datum:** 04.12.2026

<!-- DOKU-SUBNAV-START -->
<details open>
<summary><b>🧭 Rubrik-Navigation &amp; Modul-Übersicht (08 Heimnetzwerk &amp; VPN)</b></summary>

**Zentrale:** [📚 Doku-Index](../README.md) · [📂 Rubrik 08 Heimnetzwerk &amp; VPN](./README.md) · **Verbund-Topologie:** [🧩 02/05 Verbund](../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)

**Module in `08_Heimnetzwerk_VPN/`:**
- 👉 **[01 • Heimnetzwerk (`192.168.178.0/24`), NetBird Mesh-VPN, StrikerPi Routing-Peer &amp; Antigravity Remote](./01_heimnetzwerk-netbird-vpn-und-remote.md)** *(aktuell)*

**Weitere Rubriken:** [🐧 01 Linux &amp; Bash](../01_Linux_Bash/README.md) · [🧩 02 VS Code &amp; MCP](../02_VSCode_Env/README.md) · [🐍 03 Python](../03_Python_Coding/README.md) · [🌐 04 JS/TS Web](../04_JS_TS_Web/README.md) · [🤖 05 Agents](../05_Agents/README.md) · [🏎️ 06 AC KN5 Modding](../06_AC_KN5_Modding/README.md) · [🥽 07 VR Engineering](../07_VR_Engineering/README.md)

</details>
<!-- DOKU-SUBNAV-END -->

<details>
<summary><b>Lernziele</b></summary>

* Die vollständige IP-, Host- und SSH-Alias-Topologie des Heimnetzwerks (`192.168.178.0/24` über Gateway `192.168.178.1`) sowie des NetBird WireGuard Overlays (`100.95.0.0/16`) sicher überblicken.
* Verstehen, warum **kein** eigener NetBird-Management-Server auf dem `StrikerPi` läuft, sondern der `StrikerPi` (`routing-peer.netbird.cloud`) als **Subnetz-Routing-Peer** gegen die **NetBird Cloud (`https://api.netbird.io:443`)** arbeitet und ohne FRITZ!Box-Portfreigabe ins Heimnetz routet.
* Client-Einstellungen (`Quantum resistance: false`, `Lazy connection`, Setup-Key vs. 24h-SSO-Ablauf, doppelte Windows-Profile `default` vs. `Nord5`, Windows-Firewall-Profil `wt0` und Android-Akkuoptimierung) sauber unterscheiden und warten.
* Die Architektur von **Antigravity Remote Control** (`https://antigravity.google.com` über Google-Reverse-Tunnel) sauber vom direkten VPN-Zugriff über **SSH (`:22`)**, **TightVNC (`:5900`)** und **RDP (`:3389`)** abgrenzen.

</details>

<details open>
<summary><b>Kernkonzepte</b></summary>

<details>
<summary>1.1 Heimnetz-Topologie (<code>192.168.178.0/24</code>) &amp; NetBird WireGuard Overlay (<code>100.95.0.0/16</code>)</summary>

In der Automatisierungstechnik trennt man Feldebene und Fernwartungs-VPN sauber über einen dedizierten Edge-Koppler. Genau diese Rolle übernimmt im Heimnetz der **`StrikerPi`** (`Raspberry Pi 4`, Arch Linux ARM): Er läuft 24/7 mit rund `5 W` und koppelt das verschlüsselte **NetBird-WireGuard-Overlay (`100.95.0.0/16`, `wt0`)** ohne jede Router-Portfreigabe in der FRITZ!Box (`192.168.178.1`, auch hinter DS-Lite/CGNAT) mit dem lokalen Heimnetz **`192.168.178.0/24`**.

```mermaid
flowchart LR
    M["Smartphone (Nord / CPH2663)<br/>cph2663eea.netbird.cloud<br/>NetBird: 100.95.138.187"] -->|"Mobilfunk / Relay (fra1)"| NB["NetBird Cloud Control Plane<br/>api.netbird.io:443 &amp; signal.netbird.io:443"]
    M -.->|"WireGuard Overlay (100.95.0.0/16)"| PI["StrikerPi (24/7 Routing-Peer)<br/>routing-peer.netbird.cloud<br/>NetBird: 100.95.181.226 | LAN: .86 / .125"]
    M -.->|"WireGuard Overlay (Relay/P2P)"| CY["VanstrikeCyborg (Laptop)<br/>vanstrikecyborg.netbird.cloud<br/>NetBird: 100.95.101.63 | WLAN: .145 | LAN: .172"]
    PI <-->|"P2P WireGuard (:51820, ~8 ms)"| CY
    PI -->|"ip_forward=1 + MASQUERADE<br/>Route 192.168.178.0/24"| SR["SimRacer Host<br/>192.168.178.68 (Sandbox :2222 / :3390 / :8006)"]
    PI -->|"LAN 192.168.178.0/24"| AR["Archibald (Omarchy)<br/>192.168.178.98"]
```

**Verifizierte Knoten- &amp; IP-Matrix (`04.12.2026`):**

| Gerät / Peer | LAN-IP (`192.168.178.0/24`) | NetBird-IP &amp; FQDN | SSH-Alias (`~/.ssh/config`) | Rolle im Heimnetz &amp; VPN |
| :--- | :--- | :--- | :--- | :--- |
| **FRITZ!Box Gateway** | `192.168.178.1` | – | – | Standard-Gateway &amp; DHCP; **keine** eingehenden Portfreigaben nötig |
| **`StrikerPi`** (`RPi 4`) | `192.168.178.86` (`wlan0`)<br/>`192.168.178.125` (`end0`) | `100.95.181.226/16`<br/>`routing-peer.netbird.cloud` | `strikerpi` (`pi4`, `general-sim`)<br/>`strikerpi-ext` (via NetBird) | 24/7 Edge-Hub, **NetBird Subnetz-Routing-Peer**, Pitwall (`:8080`), Caddy (`:80`), MQTT (`:1883`) |
| **`VanstrikeCyborg`** | `192.168.178.145` (WLAN)<br/>`192.168.178.172` (LAN) | `100.95.101.63/16`<br/>`vanstrikecyborg.netbird.cloud` | `vanstrikecyborg` (`127.0.0.1`) | IDE-Leitstand, Ollama Failover (`:11434`), OpenSSH (`:22`), TightVNC (`:5900`) |
| **Smartphone (`CPH2663`)** | *(unterwegs: Mobilfunk)* | `100.95.138.187`<br/>`cph2663eea.netbird.cloud` | – | Mobiler NetBird-Client (Android) für externen VPN-Zugriff &amp; Pitwall/SSH/VNC |
| **`SimRacer` Host** | `192.168.178.68` | *(über StrikerPi Route `.0/24`)* | `simracer` (`Mike@.68:22`) | Sim-Host, RTX 5070 Ti Ollama (`:11434`), SSH (`:22`), RDP (`:3389`), Radio Bridge (`:8092`) |
| **`ac-win11-sandbox`** | `192.168.178.68` (Docker) | *(über StrikerPi Route `.0/24`)* | `ac-sandbox` (`Docker@.68:2222`) | Isolierte AC-Test-VM (`:2222` SSH, `:3390` RDP, `:8006` Web-VNC wenn aktiv) |
| **`Archibald`** | `192.168.178.98` | *(über StrikerPi Route `.0/24`)* | `archibald` (`omarchy`) | Pitwall-Display, `@sarah` Voice/STT (`UDP :9996`), SSH (`:22`) |

</details>

<details>
<summary>1.2 NetBird Cloud Control Plane &amp; StrikerPi Routing-Peer (Kernel-WireGuard + NAT)</summary>

Ein häufiges Missverständnis bei der App-Einrichtung lautet, der `StrikerPi` sei selbst der NetBird-Management-Server. Tatsächlich nutzt das Mesh die kostenlose **NetBird Cloud** als Control Plane, während der `StrikerPi` als **dauerhafter Routing-Peer** im Heimnetz arbeitet:

* **Control Plane (Cloud):**
  * Management: `https://api.netbird.io:443`
  * Signal-Server: `https://signal.netbird.io:443`
  * Relays (falls CGNAT/Mobilfunk direktes P2P verhindert): `stun:stun.netbird.io:443` / `:5555`, `turns:turn.netbird.io:443?transport=tcp` und WebSocket-Relays (`rels://streamline-de-fra1-*.relay.netbird.io:443`).
* **Datenebene auf dem `StrikerPi` (`netbird.service` `v0.83.2`, Kernel-WireGuard `:51820`):**
  * **Dauerhafte Registrierung:** Per **Setup-Key** (kein 24-Stunden-Ablauf wie bei interaktivem SSO).
  * **Kernel-Forwarding (`/etc/sysctl.d/99-netbird-forward.conf`):** `net.ipv4.ip_forward = 1` sowie `rp_filter = 2` (`loose mode`) auf `wlan0` und `end0` (`all.rp_filter = 0`).
  * **Interface-unabhängiges NAT (`MASQUERADE`):** Die NetBird-Routing-Regeln (`NETBIRD-RT-FWD-IN` / `MASQUERADE`) leiten Pakete von externen Peers (`100.95.x.x`) automatisch über das aktive Heimnetz-Interface (`wlan0` oder `end0`) an `192.168.178.0/24` weiter.
  * **Pitwall-Client-Freigabe (`telemetry_relay.py`):** Die Methode `_is_lan_client_ip()` schließt den CGNAT-/NetBird-Adressbereich `100.64.0.0/10` explizit mit ein (`Commit d5cde7f`), sodass `:8080` und `/api/llm/gemini` über NetBird funktionieren, ohne den ungeschützten Dienst ins Internet zu stellen.

</details>

<details>
<summary>1.3 Client-Einrichtung (Smartphone, Profile, 24h-Ablauf &amp; Stolpersteine)</summary>

1. **Smartphone (Android / `cph2663eea.netbird.cloud`) einbinden:**
   * Offizielle **NetBird**-App installieren und den Standard-Management-Server **`https://api.netbird.io:443`** beibehalten *(nicht die IP des StrikerPi eintragen)*.
   * Mit **demselben NetBird-Konto** per SSO anmelden oder über `https://app.netbird.io` → **Setup Keys** per Key registrieren (`≡` → **Change Server** → `+ Add this device with a setup key`).
   * **OxygenOS / Android Akku-Optimierung:** In den Android-App-Einstellungen von NetBird Hintergrundaktivität erlauben bzw. Akku-Optimierung deaktivieren, damit der WireGuard-Tunnel im Standby aktiv bleibt.
   * **Test nur im Mobilfunk (WLAN aus!):** Solange das Handy im eigenen `192.168.178.0/24`-WLAN hängt, kollidiert das lokale Subnetz mit der VPN-Route; ein belastbarer VPN-Test erfolgt über 5G/LTE.
2. **Zwei Profile am Laptop (`default` vs. `Nord5`) &amp; doppelte Peers:**
   * `netbird profile list` auf `VanstrikeCyborg` zeigte am `04.12.2026` zwei Profile: `default *` (aktiv, `vanstrikecyborg.netbird.cloud` / `100.95.101.63`) und `Nord5` (inaktiv).
   * Unter Windows läuft immer nur **ein** Profil gleichzeitig — ein ungenutztes Zweitprofil blockiert das aktive Profil technisch nicht, erzeugt im Dashboard aber einen zusätzlichen `Idle`-Peer (hier `vanstrikecyborg-162-121.netbird.cloud` / `100.95.162.121`), der im Dashboard aufgeräumt werden kann.
3. **Verbindungs-Invarianten (`Quantum resistance` &amp; `Lazy connection`):**
   * **`Quantum resistance: false`:** Muss auf allen Geräten (`StrikerPi`, `VanstrikeCyborg`, Smartphone) identisch **AUS** sein; unterschiedliche Einstellungen verhindern den WireGuard-Handshake.
   * **`Lazy connection: true`:** Peers stehen im Ruhezustand auf `Status: Idle` (`0 B/0 B`) und bauen den WireGuard-Tunnel erst beim ersten Paket (z. B. `ping` oder Browser-Aufruf) auf. Über Mobilfunk kann der Tunnel dabei über den Relay (`Connection type: Relayed`, ~`330–550 ms` Latenz im Mobilfunk-Test) statt direkt P2P laufen.
4. **24-Stunden-Session-Ablauf verhindern (`Session expires`):**
   * Per SSO angemeldete Clients (am `04.12.2026` auf `VanstrikeCyborg` beobachtet: `Session expires: 2026-12-05T10:59:29Z`, ~24 h) werden nach Ablauf getrennt, wenn man länger unterwegs ist.
   * Abhilfe: In `https://app.netbird.io` → **Peers** für dauerhaft benötigte Geräte (`vanstrikecyborg.netbird.cloud`, Handy) **Session Expiration deaktivieren** oder mit einem Setup-Key ohne Ablauf registrieren.

</details>

<details>
<summary>1.4 Verifizierte interne Port-Matrix &amp; Weiterleitungen (StrikerPi, Cyborg &amp; SimRacer)</summary>

Am **`04.12.2026`** vom **`StrikerPi`** aus gegen `VanstrikeCyborg` (LAN &amp; NetBird) und `SimRacer` sowie auf dem `StrikerPi` selbst (`ss -tulpn` &amp; `/etc/caddy/conf.d/*.caddy`) verifizierte Ports:

| Host | Ziel-Adresse | Port &amp; Protokoll | Dienst / Weiterleitung | Status (`04.12.2026`) &amp; Hinweis |
| :--- | :--- | :--- | :--- | :--- |
| **`StrikerPi`** | `100.95.181.226` / `.86` | `80` (TCP) | **Caddy Reverse Proxy** | Bedient `/pitwall/` (`/srv/pitwall/web`), `/docs/`, `/`, proxyt `/api/*`, `/ws/*`, `/health` &rarr; `127.0.0.1:8081`, `/api/linux/*` &rarr; `:8085`, `/mqtt*` &rarr; `:9001` *(Update 08.12.2026)* |
| **`StrikerPi`** | `100.95.181.226` / `.86` | `8080` (TCP) | **Caddy Pitwall Frontend** (`-> 127.0.0.1:8081`) | **OPEN** (`/health` = `healthy`, erlaubt `100.64.0.0/10`; Uvicorn intern `127.0.0.1:8081`) |
| **`StrikerPi`** | `100.95.181.226` / `.86` | `22`, `1883`, `9001` (TCP) | OpenSSH &amp; Mosquitto MQTT/WS | **OPEN** (`ssh strikerpi-ext` von unterwegs) |
| **`VanstrikeCyborg`** | `192.168.178.145` &amp; `100.95.101.63` | `22` (TCP) | OpenSSH Server (`sshd`) | **OPEN** (für SSH &amp; SSH-Portforwarding) |
| **`VanstrikeCyborg`** | `192.168.178.145` &amp; `100.95.101.63` | `5900` (TCP) | TightVNC Server (`tvnserver`) | **OPEN** (Desktop-Fernsteuerung über VPN) |
| **`VanstrikeCyborg`** | `192.168.178.145` &amp; `100.95.101.63` | `11434` (TCP) | Ollama Server | **OPEN** (`OLLAMA_HOST=0.0.0.0:11434`) |
| **`SimRacer`** | `192.168.178.68` | `22`, `3389`, `11434` (TCP) | OpenSSH, Windows RDP &amp; Ollama | **OPEN** (Ping vom Pi `1,17 ms`, via Route `.0/24` erreichbar) |
| **`SimRacer` (AC Server Option)** | `192.168.178.68` | `9600` (UDP/TCP), `8081` (TCP) | `acServer.exe` / CM / AssettoServer | **Frei** (`08.12.`); ideal für 2-PC-LAN-Rennen + optional NetBird-Peer oder FRITZ!Box-Forwarding |
| **`SimRacer` Sandbox** | `192.168.178.68` | `8006` (TCP) | QEMU Web-VNC (`ac-win11-sandbox`) | `CLOSED/FILTERED` solange die Docker-Sandbox gestoppt ist |

**Windows-Besonderheiten auf `VanstrikeCyborg`:**
* **Heimnetz-Routing ohne NetBird auf dem Laptop:** Steht `VanstrikeCyborg` im Heimnetz (`192.168.178.145`), muss NetBird dort **nicht** zwingend laufen, sofern der `StrikerPi` (`100.95.181.226`) den Quell-Peer für `192.168.178.0/24` weiterleitet (`ip_forward=1` + `MASQUERADE`) — das Ziel ist dann `192.168.178.145` (statt `100.95.101.63`).
* **Verifizierter Blocker im Ist-Stand (`04.12.2026` — `NETBIRD-RT-FWD-IN`):** Eine Live-Prüfung auf `StrikerPi` (`nft list chain ip filter NETBIRD-RT-FWD-IN` / `iptables -L NETBIRD-RT-FWD-IN`) ergab, dass aktuell **nur `100.95.101.63` (`vanstrikecyborg.netbird.cloud`)** als Quelle für `192.168.178.0/24` freigegeben ist; alle anderen `wt0`-Weiterleitungen fallen auf `-A FORWARD -i wt0 -j DROP`. Damit das Smartphone (`cph2663eea.netbird.cloud`, `100.95.138.187`) über den `StrikerPi` auf `192.168.178.145` oder `192.168.178.68` routen kann, muss `cph2663eea` in `https://app.netbird.io` unter **Networks (`192.168.178.0/24`) / Access Control** in die freigegebene Gruppe aufgenommen werden.
* Es sind **keine** lokalen `netsh interface portproxy`-Weiterleitungen erforderlich, da NetBird direkt über `100.95.101.63` (`wt0`) bzw. das Heimnetz erreicht wird.
* Das virtuelle Interface **`wt0`** wird unter Windows standardmäßig als **`NetworkCategory: Public`** geführt. `OpenSSH-Server-In-TCP` gilt nur für **`Private`** (`WLAN` `.145` greift über `StrikerPi`-NAT), während **`TightVNC Server`** (`:5900`) aktuell für **`Any` (inkl. `Public`) mit `Edgeausnahme: Ja`** und `ollama.exe` (`:11434`) für `Private` + `Public` offen stehen.

</details>

<details>
<summary>1.5 Antigravity Remote Control (<code>antigravity.google.com</code>) vs. VPN-Direktzugriff</summary>

Für die Steuerung von **Google Antigravity** vom Android-Smartphone außerhalb des Heimnetzes gibt es zwei technisch getrennte Wege:

1. **Offizielles Antigravity Remote Control (`https://antigravity.google.com` / PWA):**
   * Auf `VanstrikeCyborg` ist in `AppData\Roaming\Antigravity\User\settings.json` bereits **`"remoteControlEnabled": true`** (`"remoteControlHostname": "vanstrikecyborg-frozen-nebula"`) aktiv.
   * **Funktionsweise:** Die Antigravity-Desktop-App (bzw. optional der Hintergrunddienst `agy remote-control start`) baut einen **ausgehenden Reverse-Tunnel zu Google** auf — dieser Weg benötigt **kein** NetBird VPN, setzt aber voraus, dass `VanstrikeCyborg` eingeschaltet/wach mit dem Internet verbunden bleibt und am Smartphone **dasselbe Google-Konto** im Browser (oder als Home-Screen-PWA) angemeldet ist.
2. **Lokale Antigravity-Ports (`127.0.0.1`) &amp; Drittanbieter-/VPN-Remote:**
   * Alle lokalen Antigravity-/`agy`-/`language_server`-Sockets auf `VanstrikeCyborg` (`53668`, `53669`, `58690`, `60532`, `64561`) lauschen **ausschließlich auf `127.0.0.1` (Loopback)** und **nicht** auf `0.0.0.0` oder `100.95.101.63`.
   * Eine direkte Verbindung einer externen App auf `100.95.101.63:<Antigravity-Port>` scheitert daher. Über NetBird sind stattdessen zwei saubere Wege offen:
     * **SSH-Tunnel über Port `22`:** Lokalen Zielport (`127.0.0.1:<Port>`) per `ssh -L` durch das VPN tunneln.
     * **Desktop-Steuerung:** Über **TightVNC (`100.95.101.63:5900`)** direkt auf `VanstrikeCyborg` oder per **RDP (`192.168.178.68:3389`)** auf `SimRacer`.

</details>

<details>
<summary>1.6 Sicherheit (Security) &amp; Betriebssicherheit (Safety) im Heimnetz und VPN</summary>

Die Überprüfung der Firewall-, SSH-, Dienst- und NetBird-Konfiguration am `04.12.2026` trennt zwischen bereits wirksamen Schutzmaßnahmen und offenen Härtungspunkten:

| Bereich | Ist-Stand (`04.12.2026`) | Bewertung &amp; konkrete Empfehlung |
| :--- | :--- | :--- |
| **FRITZ!Box / Router-Perimeter** | Keine eingehenden Portfreigaben (`:8080`, `:22`, `:5900`, `:11434` nicht im Internet) | **Stark:** Zugriff ausschließlich über NetBird WireGuard (`wt0`) bzw. Google-Reverse-Tunnel |
| **`StrikerPi` NetBird-Firewall (`wt0`)** | `INPUT` und `FORWARD` auf `wt0` enden auf `DROP`; NetBird `SSH/VNC Server: Disabled` | **Stark:** Default-Deny aktiv; aber `cph2663eea` (`100.95.138.187`) gezielt für `192.168.178.0/24` in `app.netbird.io` freigeben |
| **`StrikerPi` SSH (`sshd -T`)** | `PermitRootLogin yes`, **`PasswordAuthentication yes`**, `PubkeyAuthentication yes` | **Härten:** Da `id_ed25519`-Keys eingerichtet sind, in `/etc/ssh/sshd_config` auf `PasswordAuthentication no` (bzw. `PermitRootLogin prohibit-password`) umstellen |
| **Unauthentifizierte LAN-/VPN-Dienste** | Pitwall (`:8080`, `_is_lan_client_ip` erlaubt `100.64.0.0/10`), Mosquitto (`:1883`/`:9001` `allow_anonymous true`), Ollama (`:11434`) | **Strikte ACL-Pflicht:** In `app.netbird.io` Access Control strikt auf eigene Geräte begrenzen; ungenutzten Doppel-Peer `vanstrikecyborg-162-121.netbird.cloud` entfernen |
| **`VanstrikeCyborg` TightVNC &amp; Firewall** | `TightVNC Server` (`:5900`) steht auf **`Any` (`Public`) + `Edgeausnahme: Ja`**; `wt0` ist `Public` | **Härten:** Starkes VNC-Passwort sicherstellen und Regel von `Any` auf `Private` + bekannte VPN-IPs (`100.95.0.0/16` / `192.168.178.0/24`) einschränken; im Laptop-Client *Block inbound* nutzen, wenn keine eingehenden Dienste nötig sind |
| **Antigravity &amp; Caddy Loopback-Bindung** | Antigravity-Ports (`53668`..`64561`) &amp; `gitlabor-api` (`:8085`) binden nur an `127.0.0.1` | **Stark:** Keine direkte Angriffsfläche im LAN oder VPN |
| **Safety (`SimRacer` 90-Hz-VR)** | `SimRacer` (`192.168.178.68`) `:11434` &amp; `:3389` über Route erreichbar; Sandbox `:8006` gestoppt | **Betriebsschutz:** Von unterwegs keine schweren Ollama- oder Docker-Sandbox-Lasten auf `.68` starten, während vor Ort VR-SimRacing läuft |

</details>

</details>

<details>
<summary><b>Übungsaufgaben</b></summary>

1. **Übung 1 – Vollständigen NetBird-Status &amp; Routing-Check durchführen:**
   Prüfe auf `VanstrikeCyborg` die aktiven Profile, Peers und die Erreichbarkeit des `StrikerPi` über NetBird:
   ```powershell
   netbird profile list
   netbird status --detail | Select-String -NotMatch "Key|Secret|Token"
   Invoke-RestMethod -Uri "http://100.95.181.226:8080/health" -TimeoutSec 5
   ```
2. **Übung 2 – `StrikerPi` Routing-Peer &amp; internes Ziel-Port-Audit über VPN prüfen:**
   Verbinde dich über den NetBird-Alias `strikerpi-ext` (`100.95.181.226`) und kontrolliere `ip_forward`, Subnetz-Route und die offenen Ports auf `VanstrikeCyborg` und `SimRacer`:
   ```bash
   ssh strikerpi-ext "systemctl is-active netbird; sysctl net.ipv4.ip_forward net.ipv4.conf.wlan0.rp_filter; netbird status"
   ```
3. **Übung 3 – Mobilfunk-Failover verifizieren:**
   Schalte am Smartphone das Heim-WLAN ab, aktiviere NetBird im Mobilfunknetz, öffne `http://100.95.181.226:8080/health` sowie `http://192.168.178.86:8080/` und prüfe danach auf `VanstrikeCyborg` mit `ping 100.95.138.187` und `netbird status --detail`, ob `cph2663eea.netbird.cloud` von `Idle` auf `Connected` wechselt.

</details>

<details>
<summary><b>Weiterführende Links &amp; Quellen</b></summary>

* Rubrik-Übersicht: [`08_Heimnetzwerk_VPN/README.md`](./README.md) · Verbund-Referenz: [`05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md`](../02_VSCode_Env/05_multi-workspace-netzwerk-mcp-und-agenten-verbund.md)
* Ursprüngliches NetBird-Inbetriebnahmeprotokoll (`26.11.2026`): [`SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md`](../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-11-26.md)
* StrikerPi Caddy- &amp; Systemd-Konfiguration: [`03_arch-linux-omarchy-und-remote-ssh.md`](../01_Linux_Bash/03_arch-linux-omarchy-und-remote-ssh.md) · [`strikerpi-hub/README.md`](../../../strikerpi-hub/README.md)
* Offizielle NetBird-Dokumentation: [docs.netbird.io](https://docs.netbird.io) · NetBird Dashboard: [app.netbird.io](https://app.netbird.io)
* Google Antigravity Remote Control: [antigravity.google/docs/remote-control](https://antigravity.google/docs/remote-control) · Web-Dashboard: [antigravity.google.com](https://antigravity.google.com)

</details>

<details>
<summary><b>Chips &amp; Kernaussagen</b></summary>

`192.168.178.0/24` · `NetBird Cloud (api.netbird.io:443)` · `StrikerPi 100.95.181.226 (Routing-Peer)` · `VanstrikeCyborg 100.95.101.63` · `Smartphone 100.95.138.187` · `ip_forward=1 & MASQUERADE` · `Quantum resistance: false` · `Session Expiration deaktivieren` · `Antigravity Remote (antigravity.google.com)`

- **Merksatz 1:** Der `StrikerPi` ist kein NetBird-Management-Server, sondern der **24/7-Routing-Peer** in der NetBird Cloud — alle Clients melden sich an `https://api.netbird.io:443` im selben Konto an und erreichen über ihn das Subnetz `192.168.178.0/24` ganz ohne FRITZ!Box-Portfreigabe.
- **Merksatz 2:** Bei `Lazy connection: true` bleiben entfernte Peers auf `Idle`, bis Traffic fließt; bei aktivem Heim-WLAN darf der Mobilfunk-VPN-Test nicht gegen das eigene `192.168.178.0/24`-WLAN laufen, und für Dauerbetrieb sollte *Session Expiration* im NetBird-Dashboard deaktiviert sein.
- **Merksatz 3:** Offizielles **Antigravity Remote Control** (`https://antigravity.google.com`) funktioniert per Google-Reverse-Tunnel unabhängig vom VPN; direkter VPN-Zugriff auf `VanstrikeCyborg` nutzt **SSH (`:22`)** oder **TightVNC (`:5900`)**, weil lokale Antigravity-Ports strikt an `127.0.0.1` gebunden sind.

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
.doku-arch-card.r8 { border-left-color: #14b8a6; border-top-color: #14b8a6; }
.doku-arch-card-title { font-weight: 700; font-size: 0.93em; margin-bottom: 7px; padding-bottom: 5px; border-bottom: 1px dashed rgba(148, 163, 184, 0.26); }
.doku-arch-card-title a { color: #f8fafc !important; text-decoration: none !important; display: block; }
.doku-arch-card-title a:hover { color: #93c5fd !important; }
.doku-arch-lines { list-style: none; margin: 0; padding: 0; font-size: 0.84em; line-height: 1.5; }
.doku-arch-lines li { margin: 3px 0; padding: 2px 6px; border-radius: 5px; white-space: normal; }
.doku-arch-lines li:hover { background: rgba(59, 130, 246, 0.16); }
.doku-arch-lines a { color: #cbd5e1 !important; text-decoration: none !important; display: inline; }
.doku-arch-lines a:hover { color: #93c5fd !important; text-decoration: underline !important; }
.doku-arch-badge { display: inline-block; font-size: 0.74em; padding: 0 6px; margin-left: 5px; border-radius: 999px; background: rgba(59, 130, 246, 0.22); color: #bfdbfe !important; border: 1px solid rgba(96, 165, 250, 0.4); }
details.doku-minimap { position: fixed; bottom: 18px; right: 18px; z-index: 9999; width: 320px; max-height: 76px; overflow: hidden; background: rgba(15, 23, 42, 0.93); border: 1px solid rgba(96, 165, 250, 0.62); border-radius: 14px; box-shadow: 0 10px 30px rgba(0, 0, 0, 0.65); backdrop-filter: blur(10px); transition: width 0.18s ease, max-height 0.18s ease, border-color 0.18s ease; font-family: var(--vscode-font-family, sans-serif); }
details.doku-minimap:hover { border-color: #93c5fd; }
details.doku-minimap[open] { width: min(920px, 94vw); max-height: 84vh; overflow-y: auto; padding-bottom: 10px; border-radius: 14px; }
details.doku-minimap > summary { cursor: pointer; list-style: none; padding: 8px 13px; font-weight: 700; font-size: 0.84em; color: #f8fafc; background: linear-gradient(90deg, rgba(37, 99, 235, 0.45), rgba(30, 41, 59, 0.92)); border-bottom: 1px solid rgba(148, 163, 184, 0.24); display: flex; align-items: center; justify-content: space-between; user-select: none; }
details.doku-minimap > summary::-webkit-details-marker { display: none; }
details.doku-minimap > summary .minimap-toggle::after { content: "+"; font-size: 1.05em; opacity: 0.85; padding: 0 4px; }
details.doku-minimap[open] > summary .minimap-toggle::after { content: "−"; }
details.doku-minimap .minimap-preview-strip { display: flex; gap: 4px; padding: 6px 10px 8px 10px; font-size: 0.7em; color: #cbd5e1; justify-content: space-between; flex-wrap: nowrap; }
details.doku-minimap[open] .minimap-preview-strip { display: none; }
details.doku-minimap .minimap-preview-strip span { display: inline-flex; align-items: center; gap: 3px; background: rgba(30, 41, 59, 0.92); padding: 2px 6px; border-radius: 999px; border: 1px solid rgba(148, 163, 184, 0.26); }
details.doku-minimap .dot { width: 6px; height: 6px; border-radius: 50%; display: inline-block; }
details.doku-minimap .dot.r1 { background: #22c55e; }
details.doku-minimap .dot.r2 { background: #3b82f6; }
details.doku-minimap .dot.r3 { background: #eab308; }
details.doku-minimap .dot.r4 { background: #ec4899; }
details.doku-minimap .dot.r5 { background: #a855f7; }
details.doku-minimap .dot.r6 { background: #f97316; }
details.doku-minimap .dot.r7 { background: #06b6d4; }
details.doku-minimap .dot.r8 { background: #14b8a6; }
details.doku-minimap .minimap-body { padding: 4px 12px 6px 12px; }
</style>
<details class="doku-minimap">
<summary><span>🗺️ Doku-Minimap (8 Rubriken &amp; Labs)</span><span class="minimap-toggle" title="Klicken zum Vergrößern / Einklappen"></span></summary>
<div class="minimap-preview-strip"><span><i class="dot r1"></i>Linux</span><span><i class="dot r2"></i>VSCode</span><span><i class="dot r3"></i>Python</span><span><i class="dot r4"></i>JS</span><span><i class="dot r5"></i>Agents</span><span><i class="dot r6"></i>KN5</span><span><i class="dot r7"></i>VR</span><span><i class="dot r8"></i>VPN</span></div>
<div class="minimap-body">
<div class="doku-arch-flow">
<div class="doku-arch-root"><span>🏛️ <a href="../README.md">VanstrikeCyborg — git-labor Doku-Index</a></span> · <a href="../../README.md">Repo-README</a> · <a href="../../AGENTS.md">AGENTS.md</a> · <a href="../../notebook-agent-environments/README.md">Notebooks</a> · <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md">Letztstand 04.12.</a></div>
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
<li>├─ <a href="../05_Agents/06_agentenverbund-kommunikation-und-testlaeufe.md">06 • Verbund-Kommunikation &amp; Test-Suite T1–T7</a></li>
<li>└─ <a href="../05_Agents/SYSTEM_ARCHITEKTUR_AENDERUNGEN_2026-12-04.md">Letztstand 04.12. (GPU-Profile, Whitelist &amp; VR-Check)</a></li>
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
<div class="doku-arch-card r8">
<div class="doku-arch-card-title">🌐 <a href="./README.md">08_Heimnetzwerk_VPN (NetBird &amp; Remote)</a></div>
<ul class="doku-arch-lines">
<li>└─ <a href="./01_heimnetzwerk-netbird-vpn-und-remote.md">01 • Heimnetz 192.168.178.0/24, NetBird &amp; Remote</a> <a class="doku-arch-badge" href="./01_heimnetzwerk-netbird-vpn-und-remote.md">VPN</a></li>
</ul>
</div>
</div>
</div>
</div>
</details>
<!-- DOKU-MINIMAP-END -->
