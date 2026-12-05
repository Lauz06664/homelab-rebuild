# Fortschritt

Chronologisches Protokoll vom Rebuild, neueste Einträge unten. Auch die Fehlschläge bleiben drin — die sind beim nächsten Mal meistens wertvoller als die Erfolge.

---

## 2026-08-18 — Vorbereitung, alte Installation gesichert

**Phase:** 0 (Vorbereitung)

**Gemacht:**
- 1 TB NVMe (Micron 2450, 2280) aus dem ASUS ROG Zephyrus G16 ausgebaut. Windows lag auf der Samsung 990 Pro 4 TB, Laptop läuft normal weiter.
- Kompatibilität geprüft: MSI H410M-A PRO nimmt 2242/2260/2280 auf, Key M, PCIe 3.0 x4. Passt. Platte ist PCIe 4.0, läuft also mit Gen3-Geschwindigkeit — irrelevant für diesen Einsatz.
- DHCP-DNS in allen fünf UniFi-VLANs von 192.168.30.13 auf 1.1.1.1 umgestellt, damit während des Umbaus kein Netzausfall entsteht.
- AdGuard-Konfiguration gesichert (`AdGuardHome.yaml`).
- NPM-Daten gesichert: `docker cp npm:/data` und `docker cp npm:/etc/letsencrypt`, gepackt als `npm-backup.tar.gz` (2,67 MB + 43 kB).
- Screenshots gemacht: Proxy-Host-Liste, Blocklisten, DNS-Rewrites, Upstream-DNS.

**Befunde aus den Backups:**
- Wildcard-Zertifikat `*.aitzets.com` + `aitzets.com`, ECDSA secp384r1, gültig bis 26.09.2026, ausgestellt per dns-01 über Cloudflare.
- Cloudflare-API-Token lag im Klartext in `Backup/npm-letsencrypt/credentials/credentials-1`. Ordner darf nirgends öffentlich landen.
- Alte IP-Vergabe vollständig rekonstruiert, wird beim Rebuild übernommen.

**Ergebnis:** Alle Konfigurationen gesichert. Alte Installation läuft noch, kann jederzeit abgeschaltet werden.

**Probleme:** Keine.

**Offen:**
- Lüfter (3× ARCTIC P12 Pro PST) und ARCTIC Fan Hub kommen Donnerstag, 20.08.2026. Können auch nachträglich eingebaut werden.
- Proxmox-ISO auf USB-Stick schreiben — mit Rufus im **DD-Modus**, nicht ISO-Modus.
- Phase 1 kann starten, sobald die NVMe im Server steckt.

---

## 2026-08-21 — Hardware eingebaut, Server bereit für Phase 1

**Phase:** 0 → 1 (Übergang)

**Gemacht:**
- 3× ARCTIC P12 Pro PST Lüfter und ARCTIC Fan Hub eingebaut.
- Micron 2450 NVMe SSD ins MSI H410M-A PRO eingebaut.
- Proxmox-Installer per Rufus im DD-Modus auf USB-Stick geschrieben (Rufus hat den DD-Modus automatisch erkannt und vorgeschlagen, da das Image ISOHybrid ist).
- Server vorübergehend ins Zimmer getragen für den Umbau.
- In UniFi den VLAN-Tag am genutzten Zimmer-Netzwerkport auf VLAN 30 (Server) umgestellt, damit der Server dort während der Installation im Server-VLAN hängt.

**Befehle:** Keine (Hardware-Einbau, Rufus-GUI, UniFi-Controller-UI).

**Ergebnis:** Server einsatzbereit für die Proxmox-Installation.

**Probleme:** Keine.

**Offen:**
- Klärungsbedarf: GTX 1650 im Server erwähnt, ist aber nicht im dokumentierten Hardware-Bestand (`i5-10500 ohne dedizierte GPU`). Muss geklärt werden, ob die Karte tatsächlich verbaut ist und ob sie bleibt oder raus soll.
- Nächster Schritt: Proxmox-Installation vom USB-Stick starten.
- Nicht vergessen: Zimmer-Port-VLAN nach Abschluss des Rebuilds wieder zurückstellen, falls der Server danach nicht dauerhaft dort steht.

---

## 2026-08-21 — BIOS: Lüfterkurve konfiguriert, Storage-Aufteilung entschieden

**Phase:** 1 (Vorbereitung Proxmox-Installation)

**Gemacht:**
- BIOS-Fan-Control für den System-1-Header (an dem der ARCTIC Fan Hub hängt) von **DC auf PWM** umgestellt. Die ARCTIC P12 Pro PST sind 4-Pin-PWM-Lüfter, Strom kommt über SATA direkt vom Netzteil — über den Mainboard-Header läuft nur noch das Steuersignal. Im DC-Modus hätte das BIOS versucht, die Spannung am Header zu regeln, die die Lüfter aber gar nicht mit Strom versorgt.
- Lüfterkurve gesetzt (Temperature Source: CPU Core, Header: System 1): 40 °C → 30 %, 55 °C → 50 %, 70 °C → 75 %, 85 °C → 100 %.
- Gespeichert (F10).
- Storage-Aufteilung final entschieden: EMTEC (240 GB SATA) bekommt ausschließlich ISOs/Templates, die 1 TB NVMe bekommt Proxmox selbst (`local`) plus alle VM-/LXC-Disks (`local-lvm`).
- GTX 1650 geklärt: war schon vor dem Rebuild verbaut, ist an keine VM vergeben, läuft aktuell ungenutzt mit. Keine GPU-Passthrough-Konfiguration im aktuellen Rebuild geplant, Entscheidung drin lassen/ausbauen steht noch aus.

**Befehle:** Keine (BIOS-GUI, MSI Hardware Monitor).

**Ergebnis:** Lüfterkurve reagiert jetzt korrekt auf das PWM-Signal statt (vermutlich) starr auf hoher Drehzahl zu laufen.

**Probleme:** Vorher stand der Modus auf DC — das war wahrscheinlich der Grund, warum der Systemlüfter-Header trotz 33 °C CPU-Temperatur mit 3030 U/min lief (PWM-Lüfter ohne sauberes PWM-Signal fallen oft auf eine hohe Standarddrehzahl zurück).

**Offen:**
- Nächster Schritt: Proxmox-Installation vom USB-Stick starten (BIOS-Boot-Menü F11, USB-Stick wählen), Zielplatte NVMe.

---

## 2026-08-21 — Proxmox VE installiert und erreichbar

**Phase:** 1

**Gemacht:**
- Proxmox VE per grafischem Installer auf der 1 TB NVMe (Micron 2450) installiert. Dateisystem: ext4/LVM (Standard, kein ZFS — bei 16 GB RAM keine ZFS-ARC-Reservierung sinnvoll).
- Beim Anlegen der neuen Volume-Group `pve` hat der Installer eine gleichnamige alte Volume-Group auf der EMTEC (`/dev/sda3`, Rest der alten, vor dem Rebuild dort laufenden Proxmox-Installation) erkannt und zur Umbenennung vorgeschlagen. Bestätigt (OK) → alte VG heißt jetzt `pve-OLD-DD5ED69A`. Unverändert vorhanden, nichts gelöscht — wird beim Einrichten der EMTEC als ISO-Storage überschrieben.
- Netzwerkkonfiguration im Installer: Hostname `proxmox.aitzets.com`, IP `192.168.30.10/24`, Gateway `192.168.30.1`.
- Nach Installation: USB-Stick entfernt, Server neu gestartet.
- BIOS-Bootreihenfolge geprüft — NVMe stand bereits automatisch an erster Stelle (UEFI hat sie offenbar selbst priorisiert), keine manuelle Anpassung nötig.

**Befehle:** Keine (grafischer Installer, BIOS-GUI).

**Ergebnis:** Proxmox-Weboberfläche unter `https://192.168.30.10:8006` erreichbar (Zertifikatswarnung normal, selbstsigniert). Host läuft im Server-VLAN (30) über den umgehängten Zimmer-Port — keine VLAN-Tags am Proxmox-Host/vmbr0 nötig, da der Switch-Port als Access-Port auf VLAN 30 konfiguriert ist.

**Probleme:** Kurzer Klärungsbedarf beim VG-Namenskonflikt (siehe oben) — unkritisch, Ursache war die alte EMTEC-Installation.

**Offen:**
- EMTEC als reines ISO-/Template-Storage in Proxmox einbinden (dabei wird die Platte komplett neu formatiert, die alte `pve-OLD`-Volume-Group ist dann weg).
- Danach: LXC 100 (AdGuard) + LXC 101 (NPM) aus den Backups wiederherstellen.

---

## 2026-08-21 — EMTEC als ISO-Storage eingebunden

**Phase:** 1

**Gemacht:**
- Erster Versuch, `/dev/sda` (EMTEC) über Node → Disks → Wipe Disk zu löschen, schlug fehl: `disk/partition '/dev/sda3' has a holder (500)` — die alte Volume-Group `pve-OLD-DD5ED69A` war noch aktiv und blockierte den Zugriff.
- Zur Bestätigung `vgs` in der Proxmox-Shell ausgeführt: `pve` (952 GB, NVMe, neue Installation) und `pve-OLD-DD5ED69A` (222,57 GB, EMTEC, 19 Logical Volumes) waren beide vorhanden.
- Danach `vgremove -f pve-OLD-DD5ED69A` ausgeführt — die alte VG wurde nicht mehr gebraucht. Entfernt u. a. die alten VMs 102 und 105, die ohnehin ersatzlos wegfallen sollten.
- Danach `/dev/sda` über Node → Disks → Wipe Disk erfolgreich gewiped (Bestätigt: Serial 511200723236005108, 223,57 GiB).
- Directory-Storage angelegt: Disk `/dev/sda`, Filesystem `ext4`, Name `iso-storage`, automatisch unter `/mnt/pve/iso-storage` gemountet.
- Content-Typen auf **ISO image + Container template** eingeschränkt (Datacenter → Storage → iso-storage → Edit). Ursprünglich waren versehentlich auch Backup, Container und Snippets mit angehakt — beim ersten Speichern nicht bemerkt, beim zweiten Edit korrigiert.

**Befehle (auf dem Proxmox-Host, per Web-Shell):**
```
vgs
vgremove -f pve-OLD-DD5ED69A
```

**Ergebnis:** Storage-Übersicht in Proxmox zeigt jetzt genau den Zielzustand:
- `iso-storage` (EMTEC, ext4) → ISO image, Container template
- `local` (NVMe) → Backup, Import, ISO image, Container template (Proxmox-Standard)
- `local-lvm` (NVMe) → Disk image, Container

**Probleme:** Wipe Disk schlug beim ersten Versuch fehl wegen aktiver alter Volume-Group (siehe oben). Beim Einschränken der Content-Typen im Edit-Dialog wurden nicht alle Häkchen auf Anhieb richtig gesetzt — Ergebnis nach dem Speichern jedes Mal in der Storage-Übersicht kontrolliert, zweiter Edit-Durchgang war nötig.

**Offen:**
- LXC 100 (AdGuard) + LXC 101 (NPM) aus den Backups wiederherstellen.
- DHCP-DNS in UniFi weiterhin auf 1.1.1.1 — erst zurückstellen, wenn AdGuard wieder läuft.

---

## 2026-08-23 — CT 100 (AdGuard Home) angelegt, installiert, Konfiguration wiederhergestellt

**Phase:** 1

**Gemacht:**
- CT 100 angelegt: Debian 13 (Trixie), unprivilegiert, 1 Core, 512 MB RAM, 512 MB Swap, 4 GB Disk auf `local-lvm`, Netzwerk statisch `192.168.30.13/24`, Gateway `192.168.30.1`, Bridge `vmbr0`, kein VLAN-Tag (Switch-Port ist bereits Access-Port VLAN 30), Hostname `adguard`.
  - Beim Template-Download zuerst versehentlich `debian-13-standard_13.6-1_arm64.tar.zst` gezogen (Verwechslung durch die gefilterte Template-Liste, in der beide Architekturen sichtbar waren). Download gestoppt, Suchfeld geleert, aus der ungefilterten Liste (nur ein Debian-13-Eintrag) korrekt `_amd64` geladen.
  - Root-Passwort für CT 100 gesetzt.
- AdGuard Home installiert via offizielles Install-Skript (`curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v`).
  - `curl` fehlte im frischen Debian-13-Minimal-Template (`bash: curl: command not found`) — vorher `apt update && apt install -y curl` ausgeführt.
- AdGuard Home Service lief danach mit Standardkonfiguration (Setup-Wizard, Port 3000). Für die Wiederherstellung der alten Konfiguration Service gestoppt (`AdGuardHome -s stop`).
- Alte `AdGuardHome.yaml` (aus dem Backup, 5155 Bytes) auf den Proxmox-Host übertragen: mangels direktem Datei-Upload für einzelne Configs wurde die Datei Base64-kodiert (6876 Zeichen) und als Heredoc direkt ins Proxmox-Host-Shell-Terminal eingefügt (`cat > /tmp/adguard.b64 << 'EOF' ... EOF`).
- Auf dem Host dekodiert (`base64 -d /tmp/adguard.b64 > /tmp/AdGuardHome.yaml`) — Größe stimmte exakt mit dem Original überein (5155 Bytes), Inhalt stichprobenartig verglichen.
- Mit `pct push 100 /tmp/AdGuardHome.yaml /opt/AdGuardHome/AdGuardHome.yaml` in den Container geschoben (Zielpfad: gleiches Verzeichnis wie die Binary — im frischen Container war dort noch keine `AdGuardHome.yaml` vorhanden, sie wird normalerweise erst beim ersten Start angelegt).
- Service neu gestartet (`AdGuardHome -s start`), Status geprüft (`AdGuardHome -s status` → `running`).
- Verifiziert: `http://192.168.30.13:3000` zeigt direkt die normale Login-Seite (nicht den Erst-Einrichtungs-Wizard) — das bestätigt, dass die wiederhergestellte Konfiguration (inkl. Benutzer `laurenz`) übernommen wurde. Login selbst noch nicht getestet.

**Befehle (auf dem Proxmox-Host, per Web-Shell):**
```
apt update && apt install -y curl   # innerhalb CT 100, via pct exec
curl -s -S -L https://raw.githubusercontent.com/AdguardTeam/AdGuardHome/master/scripts/install.sh | sh -s -- -v   # innerhalb CT 100
pct exec 100 -- /opt/AdGuardHome/AdGuardHome -s stop
cat > /tmp/adguard.b64 << 'EOF'
<base64-Inhalt>
EOF
base64 -d /tmp/adguard.b64 > /tmp/AdGuardHome.yaml
pct push 100 /tmp/AdGuardHome.yaml /opt/AdGuardHome/AdGuardHome.yaml
pct exec 100 -- /opt/AdGuardHome/AdGuardHome -s start
pct exec 100 -- /opt/AdGuardHome/AdGuardHome -s status
```

**Ergebnis:** CT 100 läuft, AdGuard Home v0.107.79 aktiv auf `192.168.30.13:3000` mit der wiederhergestellten Original-Konfiguration (Blocklisten, Upstream-DNS, Rewrite `*.aitzets.com → 192.168.30.11`, Benutzer `laurenz`).

**Probleme:**
- Falsche Template-Architektur beim ersten Download-Versuch (siehe oben) — Ursache war die gefilterte Template-Liste, behoben durch Download aus der ungefilterten Liste.
- `curl` fehlte im Minimal-Template, nachinstalliert.
- Der Container wurde zwischenzeitlich durch einen Host-Neustart automatisch gestoppt (Bulk-Shutdown/-Start durch Proxmox) — vor dem Weiterarbeiten mit `pct start 100` wieder hochgefahren.

**Offen:**
- Login unter `192.168.30.13:3000` mit Benutzer `laurenz` bestätigen. — **erledigt, siehe Eintrag 23.08.2026 unten** (Login funktioniert).
- LXC 101 (Nginx Proxy Manager) aus `npm-backup.tar.gz` wiederherstellen (ID 101, IP 192.168.30.11, 1 GB RAM, 8 GB Disk laut Hardware-Tabelle) — inkl. Zertifikat und Cloudflare-Token, der nicht im Klartext dokumentiert werden darf.
- DHCP-DNS in UniFi weiterhin auf 1.1.1.1 — erst zurückstellen, wenn auch NPM wieder läuft und die Proxy-Kette getestet ist.

---

## 2026-08-23 — DNS zurückgestellt, CT 101 (NPM) angelegt und mit Docker wiederhergestellt

**Phase:** 1

**Gemacht:**
- Login unter `192.168.30.13:3000` (AdGuard) bestätigt — funktioniert.
- DHCP-DNS in UniFi von 1.1.1.1 zurück auf 192.168.30.13 gestellt, da AdGuard bestätigt lief. `*.aitzets.com`-Namen liefen zu diesem Zeitpunkt noch nicht, da NPM fehlte — akzeptierter Zwischenzustand.
- Beim Vorbereiten von CT 101 aufgefallen: Das für CT 100 heruntergeladene Debian-13-Template lag entgegen der Planung auf `local` (NVMe) statt auf `iso-storage` (EMTEC) — `pveam list iso-storage` und das Cache-Verzeichnis dort waren leer, das Template fand sich unter `/var/lib/vz/template/cache/`. Nicht sofort behoben (nur 130 MB, keine Dringlichkeit), als offener Punkt vermerkt.
- CT 101 angelegt: Debian 13 (Trixie, amd64, Storage `local` fürs Template), unprivilegiert, 2 Cores, 1024 MB RAM, 512 MB Swap, 8 GB Disk auf `local-lvm`, Netzwerk statisch `192.168.30.11/24`, Gateway `192.168.30.1`, `vmbr0`, kein VLAN-Tag, Firewall an, Nesting aktiviert, Hostname `npm`.
  - Root-Passwort gesetzt.
- Docker Engine + Compose-Plugin installiert (offizielles Docker-Install-Skript, `curl | sh`). Mit `docker run --rm hello-world` bestätigt, dass Docker im unprivilegierten LXC mit nur `nesting=1` sauber läuft (kein `keyctl` nötig).
- `npm-backup.tar.gz` über den regulären Proxmox-Storage-Upload (Datacenter → iso-storage → CT Templates → Upload) auf den Host übertragen, von dort per `pct push` in CT 101 (`/root/npm-backup.tar.gz`) und dort nach `/opt/npm/` entpackt (`npm-data/`, `npm-letsencrypt/`, Eigentümer uid/gid 1000 wie vom Docker-Image erwartet). Temporäre Kopien auf Host und im Container danach gelöscht.
- `docker-compose.yml` unter `/opt/npm/docker-compose.yml` angelegt (Image `jc21/nginx-proxy-manager:latest`, Ports 80/81/443, Volumes `./npm-data:/data` und `./npm-letsencrypt:/etc/letsencrypt`), mit `docker compose up -d` gestartet.
- Log-Kontrolle: NPM hat die alte SQLite-Datenbank und alle 13 Proxy-Host-Configs aus dem Backup übernommen, das Zertifikat für `*.aitzets.com` beim Start automatisch geprüft (kein Renewal nötig, da erst am 26.09.2026 fällig), Certbot-Cloudflare-Plugin installiert (nötig für die künftige DNS-Challenge-Erneuerung). Backend läuft, Login-Seite unter `192.168.30.11:81` zeigt normalen Login (kein Ersteinrichtungs-Wizard) — bestätigt, dass die Wiederherstellung sauber gegriffen hat.

**Befehle (auf dem Proxmox-Host, per Web-Shell):**
```
pct push 101 /mnt/pve/iso-storage/template/cache/npm-backup.tar.gz /root/npm-backup.tar.gz
pct exec 101 -- mkdir -p /opt/npm
pct exec 101 -- tar -xzf /root/npm-backup.tar.gz -C /opt/npm
pct exec 101 -- bash -c "cd /opt/npm && docker compose up -d"
```

**Ergebnis:** CT 101 läuft, NPM erreichbar unter `192.168.30.11:81` mit dem wiederhergestellten Datenbestand (Proxy-Hosts, Zertifikat, Nutzer-Login).

**Probleme:**
- Debian-Template lag auf falschem Storage (siehe oben) — funktional egal, aber weicht vom dokumentierten Storage-Plan ab.
- Sonst keine.

**Offen:**
- Login unter `192.168.30.11:81` bestätigen. — **erledigt, siehe Eintrag 23.08.2026 unten**.
- Die 7 Proxy-Hosts für nicht im Rebuild enthaltene Dienste entfernen. — **erledigt**.
- `npm.aitzets.com`-Ziel korrigieren. — **erledigt**.
- Die anderen 5 im Scope befindlichen Proxy-Hosts durchtesten. — **erledigt**.
- Debian-Template von `local` auf `iso-storage` verschieben, um dem dokumentierten Storage-Plan zu entsprechen (niedrige Priorität, weiterhin offen).
- VM 110 (Home Assistant) noch komplett offen — kein Backup, Neuaufbau nötig.

---

## 2026-08-23 — NPM aufgeräumt, Proxy-Kette komplett verifiziert, Phase 1 abgeschlossen

**Phase:** 1

**Gemacht:**
- Login unter `192.168.30.11:81` bestätigt.
- In NPM die 7 Proxy-Hosts für nicht im Rebuild enthaltene Dienste gelöscht (alte Zusatzdienste aus der vorigen Installation, nicht Teil des aktuellen Scopes). Übrig: genau die 6 geplanten Hosts.
- Bei `npm.aitzets.com` das Ziel von `npm:81` (alter Docker-Netzwerk-Name) auf `192.168.30.11:81` (IP) korrigiert und gespeichert.
- Zertifikat geprüft: `*.aitzets.com` / `aitzets.com`, Let's Encrypt über Cloudflare, Status "In Use", gültig bis 26.09.2026 — vollständig aus dem Backup übernommen, keine Neubeantragung nötig.
- End-to-End getestet (Browser → DNS-Rewrite über AdGuard → NPM-Proxy → Zieldienst, jeweils per HTTPS mit gültigem Zertifikat): `adguard.aitzets.com`, `npm.aitzets.com`, `proxmox.aitzets.com`, `synology.aitzets.com`, `unifi.aitzets.com` — alle fünf laden korrekt die jeweilige Login-Seite. `ha.aitzets.com` bewusst nicht getestet, da VM 110 noch nicht existiert (erwartetes Verhalten, kein Fehler).
- DHCP-DNS in UniFi war bereits im vorigen Eintrag zurückgestellt worden; mit den obigen Tests ist das jetzt vollständig bestätigt.

**Ergebnis:** LXC 100 (AdGuard) und LXC 101 (NPM) sind vollständig wiederhergestellt und funktional verifiziert. Alle drei im Scope befindlichen Web-Oberflächen mit vorhandenem Backend (AdGuard, NPM, sowie indirekt Proxmox/Synology/UniFi als bestehende externe Dienste) sind über `*.aitzets.com` erreichbar.

**Probleme:** Keine.

**Offen:**
- VM 110 (Home Assistant) — einziger noch fehlender Baustein aus dem Scope. Kein Backup vorhanden, Neuaufbau von Grund auf.
- vzdump-Backup nach Synology einrichten und einmal testweise zurückspielen.
- Debian-Template von `local` auf `iso-storage` verschieben (niedrige Priorität).
- Zertifikatserneuerung Ende September nicht vergessen.

---

## 2026-08-23 — VM 110 (Home Assistant) aufgesetzt, Phase 1 komplett abgeschlossen

**Phase:** 1

**Gemacht:**
- Offizielles HAOS-Image für `generic-x86-64` über die GitHub-Releases-API ermittelt (`haos_generic-x86-64-18.2.img.xz`) — die zunächst vermutete `.qcow2`-URL existiert für dieses Board nicht (404), nur die `haos_ova-*`-Variante gibt es als qcow2. Auf dem Proxmox-Host heruntergeladen und entpackt.
- VM 110 angelegt: UEFI/OVMF-Firmware, `q35`-Maschinentyp, 2 Cores, 4096 MB RAM, `local-lvm`, Netzwerk `vmbr0`. Disk-Image importiert (`qm importdisk`, Format raw) und auf 32 GB vergrößert (Headroom für künftige Add-ons/Snapshots).
- VM gestartet, über die Proxmox-noVNC-Konsole in der eingeschränkten HAOS-CLI (`ha >`-Prompt) die statische IP `192.168.30.12/24` gesetzt (Gateway `192.168.30.1`, DNS `192.168.30.13`) — direkt fix vergeben, keine Abhängigkeit von einer DHCP-Reservierung.
- Ersteinrichtung (Admin-Account) im Browser durchgeführt.
- **Wichtige Erkenntnis:** Diese HA-Version (2026.8.3) hört standardmäßig auf **Port 80**, nicht mehr auf den früher üblichen 8123 — bestätigt per direktem curl-Test von beiden Ports.
- NPM-Proxy-Host `ha.aitzets.com` (war aus dem Backup mit Websocket-Support bereits vorhanden) auf Forward Port `80` korrigiert. Danach zunächst `502 Bad Gateway`, nach dem Port-Fix dann `400: Bad Request`.
- `400: Bad Request` als das bekannte HA-Verhalten "Reverse-Proxy nicht als vertrauenswürdig markiert" identifiziert. Erster Lösungsversuch über `configuration.yaml` (`http: use_x_forwarded_for / trusted_proxies`) — dabei zunächst einen YAML-Syntaxfehler durch Editor-Autoindent verursacht (HA ging in den Recovery-Modus), dann sauber korrigiert und gespeichert. Trotzdem weiterhin `400: Bad Request` nach Neustart.
- Ursache gefunden: **Seit Home Assistant 2026.8 wird `http:` aus `configuration.yaml` beim Start ignoriert** — die Einstellung ist in die Oberfläche gewandert. Behoben unter **Einstellungen → System → Netzwerk → HTTP-Server → Reverse-Proxy**: "X-Forwarded-For vertrauen" aktiviert, `192.168.30.11` als vertrauenswürdiger Proxy eingetragen, gespeichert und die HA-eigene Bestätigungsabfrage (5-Minuten-Aussperr-Schutz) bestätigt. Der nun überflüssige `http:`-Block wieder aus `configuration.yaml` entfernt (Repair-Meldung dazu bestätigte das Ignorieren).
- `Zielzustand.md` um die neue Vorgehensweise (UI statt YAML) und einen passenden Runbook-Eintrag ergänzt, damit das bei einem künftigen HA-Update nicht erneut gesucht werden muss.
- Für die `configuration.yaml`-Bearbeitung kurz das offizielle "File editor"-Add-on installiert (einzige verfügbare Möglichkeit ohne SSH/Terminal-Add-on) und nach Abschluss wieder deinstalliert — nur als temporäres Werkzeug genutzt, keine Dauer-Ergänzung des Scopes.
- End-to-End getestet: `https://ha.aitzets.com/` lädt über DNS-Rewrite → NPM → HA sauber die HA-Login-Seite mit gültigem Wildcard-Zertifikat.
- Beim Testen eine Repair-Meldung "Nicht unterstütztes System – Falsches Betriebssystem-Image für die Virtualisierung" bemerkt (HA erkennt, dass die `generic-x86-64`-Variante statt der für VMs gedachten `ova`-Variante läuft). Funktional ohne Auswirkung, als offener Punkt vermerkt statt eigenmächtig neu zu installieren.

**Befehle (Proxmox-Host-Shell):**
```
curl -s https://api.github.com/repos/home-assistant/operating-system/releases/latest | grep browser_download_url | grep -i generic-x86
wget -q https://github.com/home-assistant/operating-system/releases/download/18.2/haos_generic-x86-64-18.2.img.xz && unxz haos_generic-x86-64-18.2.img.xz
qm create 110 --name homeassistant --memory 4096 --cores 2 --sockets 1 --net0 virtio,bridge=vmbr0,firewall=1 --ostype l26 --machine q35 --bios ovmf --scsihw virtio-scsi-pci
qm set 110 --efidisk0 local-lvm:1,efitype=4m,pre-enrolled-keys=0
qm importdisk 110 /root/haos_generic-x86-64-18.2.img local-lvm --format raw
qm set 110 --scsi0 local-lvm:vm-110-disk-1
qm set 110 --boot order=scsi0
qm resize 110 scsi0 32G
qm start 110
```
HAOS-Konsole (`ha >`-Prompt):
```
network update eth0 --ipv4-method static --ipv4-address 192.168.30.12/24 --ipv4-gateway 192.168.30.1 --ipv4-nameserver 192.168.30.13
core restart
```

**Ergebnis:** VM 110 (Home Assistant) vollständig aufgesetzt, statisch vernetzt, über `https://ha.aitzets.com/` erreichbar. Damit sind **alle drei Dienste aus dem Scope (LXC 100 AdGuard, LXC 101 NPM, VM 110 Home Assistant) fertig aufgebaut und über `*.aitzets.com` verifiziert — Phase 1 ist komplett abgeschlossen.**

**Probleme:**
- HAOS-Image ist die `generic-x86-64`-Variante statt der für Virtualisierung vorgesehenen `ova`-Variante (siehe oben).
- `configuration.yaml`-Bearbeitung über den Browser-Editor lieferte beim ersten Versuch fehlerhaftes YAML durch Autoindent-Verdopplung — beim zweiten Versuch durch zeilenweises Löschen/Neuschreiben sauber gelöst.

**Offen:**
- HAOS-Image-Variante ggf. später auf `ova`/qcow2 umstellen (niedrige Priorität, eigener Beschluss nötig).
- vzdump-Backup für VM 110 einrichten (Teil des ohnehin offenen Backup-Punkts für alle drei Gäste).
- vzdump-Backup nach Synology einrichten und einmal testweise zurückspielen.
- Debian-Template von `local` auf `iso-storage` verschieben (niedrige Priorität).
- Zertifikatserneuerung Ende September nicht vergessen.

---

## 2026-08-24 — PBS-Datastore: NFS strukturell gescheitert, auf iSCSI umgestellt, Backup-Job mit GFS erstellt, Restore getestet

**Phase:** Nach Phase 1 (Backup)

**Vorbemerkung:** Die PBS-VM (111, `192.168.30.14`) wurde bereits in einer früheren Sitzung angelegt und installiert — das ist an dieser Stelle nicht mehr im Detail dokumentiert, da der Eintrag dazu versäumt wurde. Ab hier läuft die Doku wieder lückenlos mit.

**Gemacht:**
- Ursprünglich geplant: PBS-Datastore auf einem NFS-Share der Synology. Dafür auf der Synology einen Share angelegt, NFS-Regel mit `squash="Keine Zuordnung"` (kein Root-Squash) gesetzt, in der PBS-VM mit `mount` eingebunden.
- Trotz `no_root_squash`, 777-Rechten und korrektem `chown backup:backup` konnte der PBS-Prozess (läuft als Nutzer `backup`, nicht root) auf dem gemounteten Share nichts schreiben (`Permission denied`). Zur Eingrenzung einen komplett neuen, leeren Synology-Share ausschließlich für diesen Test angelegt — derselbe Fehler trat sofort wieder auf, auch für den root-User der eigentlich Vollzugriff haben sollte.
- Das widerlegte die erste Vermutung (alte Berechtigungs-Historie des ursprünglichen Shares) und zeigte: Synologys Btrfs-ACL-Schicht erlaubt NFS-Schreibzugriff strukturell nur für UIDs, die zu einem echten Synology-Benutzerkonto gehören (oder root via No-Root-Squash) — unabhängig von POSIX-Rechten, Eigentümer oder der "Erweiterte Berechtigungen"-Einstellung. Per Websuche (Proxmox-Forum, Derek Seamans Guide, yba.dev) bestätigt: das ist ein bekanntes, strukturelles Synology-NFS-Verhalten, kein Konfigurationsfehler.
- Abgewogen zwischen einer fragilen UID-Anpassung und einem kompletten Architekturwechsel — für **iSCSI** entschieden, weil es das ACL-Problem komplett umgeht (die LUN erscheint im Gast als stinknormale lokale Disk) und damit besser zum Leitsatz passt ("die Version, die ich in einem Jahr um 23 Uhr noch reparieren kann").
- **Umsetzung iSCSI:**
  - Synology SAN Manager: LUN `pbs-datastore` angelegt (500 GB, thin-provisioned, auf Volume 1/Btrfs), automatisch erzeugtem iSCSI-Target zugewiesen, Zugriff "Alle zulassen".
  - Proxmox VE: neue Storage `pbs-iscsi` (Typ iSCSI, Portal 192.168.30.20, Target auto-erkannt, "Use LUNs directly").
  - Der PBS-VM (111) die LUN als zusätzliche Hard Disk (scsi1) über `pbs-iscsi` hinzugefügt.
  - In der PBS-VM erscheint die LUN als `/dev/sdb` — mit `mkfs.ext4 -L pbs-datastore /dev/sdb` formatiert (**Hinweis:** der erste Versuch wurde vom Sicherheits-Classifier des Ausführungstools blockiert, siehe unten) und unter `/mnt/pbs-datastore` gemountet, Eintrag per UUID in `/etc/fstab` (die alten NFS-Zeilen vorher entfernt).
  - Eigentümer auf `backup:backup` gesetzt und **diesmal vor dem Anlegen der Datastore getestet**: `su backup -s /bin/bash -c 'touch /mnt/pbs-datastore/testfile && ... && rm ...'` — erfolgreich. Aus der Erfahrung mit dem NFS-Fehlschlag diesmal die Lehre gezogen, non-root-Zugriff zuerst zu verifizieren statt es erst beim Backup-Lauf zu merken.
  - Alte, kaputte PBS-Datastore (zeigte noch auf den toten NFS-Pfad) über die PBS-Shell entfernt, neue Datastore `nas-backups` unter `/mnt/pbs-datastore` per PBS-Weboberfläche angelegt, GC/Prune-Schedule täglich, GFS-Werte `keep-daily=7`, `keep-weekly=3`, `keep-monthly=6`, `keep-yearly` leer (unbegrenzt) — identisch zur ursprünglichen Planung.
  - API-Token für die Proxmox-VE-Anbindung erzeugt (`root@pam!proxmoxve`) und Rolle `DatastoreAdmin` auf `/datastore/nas-backups` vergeben. Token ins Proxmox-VE-Storage-Dialogfeld eingetragen.
  - Proxmox VE: neue Storage `pbs-nas-backups` (Typ Proxmox Backup Server) mit dem Token als Login angelegt, TLS-Fingerprint aus `proxmox-backup-manager cert info` übernommen. Status nach dem Speichern: "available".
  - Backup-Job angelegt (Datacenter → Backup): Storage `pbs-nas-backups`, Gäste 100 (adguard), 101 (npm), 110 (homeassistant) ausgewählt — 111 (PBS selbst) bewusst **nicht** mit eingeschlossen. Zeitplan täglich 02:00 Uhr. Retention-Feld im Job selbst leer gelassen, damit die GFS-Einstellungen der Datastore greifen (im Job steht seitdem "Fallback from storage config") — vermeidet doppelte, potenziell widersprüchliche Konfiguration an zwei Stellen.
  - Job sofort testweise per "Run now" ausgeführt: alle drei Gäste liefen erfolgreich durch (`TASK OK`), Datastore zeigte danach 2 CT-Gruppen + 1 VM-Gruppe mit je einem Snapshot, 4,01 GB von 500,44 GB belegt.
  - **Restore-Test:** Backup von CT 100 (adguard, kleinstes Backup) über Datacenter → Storage → `pbs-nas-backups` → Backups → Restore auf eine neue, freie ID (102) zurückgespielt — bewusst **ohne** automatischen Start, um keinen IP-/DNS-Konflikt mit dem laufenden Original (adguard ist der einzige DNS im Netz) zu riskieren. Restore lief sauber durch (`TASK OK`), Test-Container danach wieder gelöscht (`CT 102 - Destroy: OK`).

**Befehle (PBS-VM-Shell, iSCSI-Teil):**
```
mkfs.ext4 -L pbs-datastore /dev/sdb
mount /dev/sdb /mnt/pbs-datastore   # danach dauerhaft per UUID in /etc/fstab
chown backup:backup /mnt/pbs-datastore
su backup -s /bin/bash -c 'touch /mnt/pbs-datastore/testfile && echo NONROOT_WRITE_OK && rm /mnt/pbs-datastore/testfile'
proxmox-backup-manager datastore remove nas-backups   # alte, kaputte NFS-Datastore
proxmox-backup-manager user generate-token root@pam proxmoxve --comment "Proxmox VE storage integration"
proxmox-backup-manager acl update /datastore/nas-backups DatastoreAdmin --auth-id 'root@pam!proxmoxve'
proxmox-backup-manager cert info | grep -i fingerprint
```

**Ergebnis:** PBS-Datastore `nas-backups` läuft stabil auf einer iSCSI-LUN der Synology (lokales ext4 im Gast, keine NFS-Komplexität mehr). Backup-Job mit GFS-Rotation für alle drei Gäste (100/101/110) eingerichtet, ein realer Lauf erfolgreich durchgeführt und ein Restore erfolgreich getestet — der ursprünglich geforderte Restore-Test ist damit erledigt.

**Probleme:**
- Synologys NFS+ACL-Verhalten hat den ursprünglich geplanten Ansatz strukturell unmöglich gemacht (siehe oben) — kein Konfigurationsfehler, sondern eine Eigenschaft von DSM.
- `mkfs.ext4 /dev/sdb` wurde beim ersten Versuch vom Sicherheits-Classifier des Ausführungstools blockiert ("Blocked by classifier"), zweiter Versuch lief durch.
- Die PBS-Weboberfläche bot an keiner Stelle (Datastore-Übersicht, Rechtsklick, Breadcrumb) eine sichtbare Löschen-Funktion für eine Datastore — über die PBS-Shell (`proxmox-backup-manager datastore remove`) gelöst.
- Beim Aufräumversuch des nun ungenutzten Synology-Shares aus dem NFS-Anlauf forderte DSM das Admin-Passwort — an dieser Stelle abgebrochen, siehe Offen.

**Offen:**
- Aufräumen auf der Synology — siehe Eintrag unten (24.08.2026 — Aufräumarbeiten).
- Verify-Jobs für die PBS-Datastore sind noch nicht eingerichtet (Verify State aktuell "None" bei allen Snapshots) — optionaler nächster Schritt, kein Muss.

---

## 2026-08-24 — Aufräumarbeiten nach dem NFS→iSCSI-Umbau abgeschlossen

**Phase:** Nach Phase 1 (Backup)

**Gemacht:**
- Host-spezifische NFS-Testregel (`squash="Keine Zuordnung"` für 192.168.30.14) am ursprünglichen Synology-Share `backups` entfernt — über Systemsteuerung → Freigegebener Ordner → `backups` → Bearbeiten → NFS-Berechtigungen. Ging ohne Passwortabfrage, da nur eine Rechte-Änderung und keine destruktive Aktion.
- Der leere, ungenutzte Shared Folder `pbs-backup` aus dem verworfenen NFS-Anlauf wurde gelöscht (DSM verlangte dafür das Konto-Kennwort).
- Verschwinden von `pbs-backup` in der Ordnerliste verifiziert (6 statt vorher 7 Einträge).

**Ergebnis:** Beide Altlasten aus dem gescheiterten NFS-Anlauf sind beseitigt. Von den ursprünglichen Aufräumpunkten ist nur noch das optionale Einrichten von PBS-Verify-Jobs offen (kein Muss).

**Probleme:** Keine.

**Offen:**
- Verify-Jobs für die PBS-Datastore `nas-backups` optional einrichten. — Erledigt, siehe Eintrag unten.

---

## 2026-08-24 — PBS-Verify-Job eingerichtet

**Phase:** Nach Phase 1 (Backup)

**Gemacht:**
- In PBS unter Datastore `nas-backups` → Verify Jobs einen Verify-Job angelegt: Schedule täglich, "Skip Verified" aktiv, "Re-Verify After" 30 Tage (PBS-Standardwerte übernommen — sinnvoll, da so nur neue oder ablaufende Snapshots tatsächlich neu geprüft werden, nicht jeden Tag alle).
- Sofort testweise per "Run now" ausgeführt: alle drei Gruppen (ct/100, ct/101, vm/110) liefen durch, 0 Fehler, 25 Sekunden Dauer, Status "OK".
- In der Content-Ansicht der Datastore verifiziert: "Verify State" steht jetzt bei allen drei Gruppen auf "All OK" (vorher "None").

**Ergebnis:** PBS prüft die Backups jetzt automatisch täglich auf Konsistenz. Der zuvor offene, optionale Punkt ist damit erledigt — der Backup-Umbau ist nun vollständig inklusive Monitoring der eigenen Backup-Integrität.

**Probleme:** Keine.

**Offen:** Keine (im Themenbereich Backup).

---

## 2026-08-24 — UniFi-Netzwerktopologie dokumentiert

**Phase:** Nach Phase 1 (Netzwerk-Aufräumarbeiten)

**Gemacht:**
- Durch die UniFi-Oberfläche gegangen (Devices-Liste, Networks/VLAN-Einstellungen, Policy Table/Firewall, Topology/Infrastructure-Ansicht, WiFi-Einstellungen) und den bestehenden Netzwerkaufbau erfasst — keine Änderungen am Netzwerk selbst, bewusst nur dokumentiert.
- Neuen Abschnitt "Netzwerktopologie (UniFi)" in `Zielzustand.md` ergänzt: physische Verkabelung (Internet → UDM SE → USW Pro Max 24 PoE → Access Points/Switches inkl. Portnummern), VLAN-Tabelle mit Firewall-Zone und WLAN-Zuordnung, Firewall-Zonenmodell in Prosa (IoT ist per Default gegen alle internen Netze geblockt, mit einer schmalen Ausnahme für begrenzten Zugriff aufs Server-VLAN; Management/Trusted dürfen überallhin; Guest ist über die vordefinierte Hotspot-Zone komplett isoliert), Geräteübersicht.
- Dabei zwei Korrekturen zum bisherigen Kenntnisstand gefunden: (1) nicht nur der U7 Outdoor, sondern auch der U7 Pro Oben hängt an einem 100-Mbit-FE-Port statt 2,5 GbE; (2) der USW Flex Mini ist laut UniFi-Verlauf nicht erst kürzlich, sondern bereits seit rund 118 Tagen offline.

**Ergebnis:** Das Netzwerk ist jetzt in `Zielzustand.md` genauso dokumentiert wie der Rest der Infrastruktur. Die beiden offenen Netzwerkpunkte (FE-Ports, USW Flex Mini) bleiben bewusst unangetastet — das war nicht Teil dieser Runde.

**Probleme:** Keine.

**Offen:**
- U7 Outdoor + U7 Pro Oben: FE-Port-Ursache klären (Kabel oder Switch-Port).
- USW Flex Mini: wieder einbinden oder aus dem Controller entfernen.

---

## 2026-08-30 — Start at boot konfiguriert, erste Version vorbereitet

**Phase:** Nach Phase 1 (Verlässlichkeit / Vorbereitung erste Version)

**Gemacht:**
- Nach einem Stromausfall ein paar Tage zuvor aufgefallen: Der Host läuft nach Stromrückkehr nicht automatisch wieder hoch (musste händisch eingeschaltet werden), und die Gäste starten nach dem Einschalten nicht automatisch mit.
- In Proxmox VE bei allen vier Gästen "Start at boot" aktiviert und eine sinnvolle Startreihenfolge gesetzt: CT 100 (adguard) zuerst, mit 30 Sekunden Vorlauf bevor der nächste Gast startet (AdGuard ist der einzige DNS im Netz, muss zuerst stehen), dann CT 101 (npm), danach VM 110 (homeassistant), zuletzt VM 111 (pbs) — PBS bekommt bewusst ebenfalls Start at boot, obwohl es selbst nicht Teil des Backup-Jobs ist, damit nach einem Host-Neustart auch der nächste planmäßige Backup-Lauf wieder funktioniert.
- Die BIOS-seitige Ursache (Host startet nach AC-Stromverlust nicht selbst wieder) bewusst zurückgestellt statt sofort behoben: Stromausfälle kommen nur alle paar Jahre vor, und der Server müsste dafür extra aus dem Rack — steht jetzt als niedrig priorisierter Punkt in `Offene-Punkte.md`, wird erledigt, sobald der Server ohnehin aus anderem Grund offen ist.
- Repo-Struktur für die erste veröffentlichte Version vorbereitet: README mit Architekturüberblick, Tech-Stack und ein paar ausgewählten technischen Highlights aus diesem Protokoll, Doku-Ordner, Netzwerk-Diagramme, ein paar bereinigte Konfigurationsbeispiele.

**Ergebnis:** Beide aus dem Stromausfall aufgefallenen Lücken sind bearbeitet — eine vollständig behoben (Gäste starten jetzt automatisch und in sinnvoller Reihenfolge mit), die andere bewusst und begründet zurückgestellt statt hastig nachgeholt.

**Probleme:** Keine.

**Offen:**
- BIOS: "Restore After AC Power Loss" aktivieren, sobald der Server ohnehin offen ist (siehe `Offene-Punkte.md`).
- U7 Outdoor/U7 Pro Oben FE-Port-Ursache weiterhin offen, mit dem zusätzlichen Hinweis, dass die Linkspeed nach einem AP-Neustart kurzzeitig 2,5G zeigt und dann über die Zeit absinkt (deutet eher auf Auto-Negotiation/Kabelqualität als auf einen starr konfigurierten Port hin).
- HA final einrichten und ioBroker-Migration folgen in der nächsten Phase, bewusst nicht Teil dieser ersten Version.

---

## 2026-08-30 — USW Flex Mini entfernt, APs neu gestartet

**Phase:** Nach Phase 1 (Netzwerk-Aufräumarbeiten)

**Gemacht:**
- Den seit rund 118 Tagen offline stehenden USW Flex Mini aus dem UniFi-Controller entfernt, statt ihn wieder einzubinden. Das Gerät selbst bleibt als Ersatzteil in der Schublade, falls irgendwo mal ein zusätzlicher Switch gebraucht wird.
- Die beiden betroffenen Access Points (U7 Outdoor, U7 Pro Oben) neu gestartet — beide zeigen danach wieder 2,5 GbE Linkspeed statt der zuvor beobachteten 100 Mbit (FE).

**Ergebnis:** `Zielzustand.md` und `Offene-Punkte.md` entsprechend aktualisiert — USW Flex Mini aus Topologie und Geräteliste raus, Port 3 an der USW Pro Max 24 PoE ist wieder frei. Der FE-Port-Punkt bleibt trotz aktuell wieder guter Linkspeed offen: nach dem bereits dokumentierten Muster (2,5G direkt nach Neustart, sinkt dann über die Zeit wieder ab) ist das vermutlich kein dauerhafter Fix, sondern nur ein Reset des Auto-Negotiation-Zustands.

**Probleme:** Keine.

**Offen:**
- Beobachten, ob die Linkspeed bei U7 Outdoor/U7 Pro Oben wieder absinkt — falls ja, spricht das für ein Kabel- statt ein reines Software-/Firmware-Problem, dann Kabel/Port tauschen.

---

## 2026-11-28 — ioBroker → HA: Geräte-Migration (Automatisierungen bleiben auf ioBroker)

**Phase:** 3 (ioBroker-Migration, Teil 1: Geräte)

**Gemacht:**
- Live-Bestandsaufnahme beider Systeme per SSH, rein lesend — bewusst nicht aus alten Notizen. ioBroker: 58 Adapter, ~60 Geräte, 61 Blockly-Skripte, Node-RED für Huawei per Modbus. Details und vollständiges Mapping: [`ioBroker-Migration.md`](ioBroker-Migration.md).
- Grundregel für die ganze Phase: **am ioBroker wird nichts verändert**, die Automatisierungen laufen dort weiter. HA bekommt die Geräte parallel.
- HA-Backup `vor-Core-Update-2026-11-28`, dann HA Core 2026.8.3 → 2026.11.3 per `ha core update`.
- 7 fehlende Shellys (Gen2/3) per IP eingebunden, 14 Rollladen-Shellys (2PM Gen3) mit Gerätepasswort neu authentifiziert.
- HACS installieren wollen — der offizielle Installer bricht ab 2026.11 bewusst ab, HACS ist durch den eingebauten **Marketplace** ersetzt. Darüber Meross LAN, go-e APIv2 Connect und Kia Uvo installiert. Škoda über die neue offizielle Core-Integration statt des abgekündigten MySkoda.
- Core-Integrationen eingerichtet: Amazon Devices (Alexa), myUplink (NIBE), Husqvarna Automower, Reolink, LG webOS TV, Ping (überwacht den ioBroker-Pi), TP-Link (2 Tapo-Kameras).
- Saugroboter: Roborock-Integration scheiterte („No account was found") — der S7 hängt an der Mi-Home-App, nicht an der Roborock-App. Xiaomi-Cloud-Login aus HA scheiterte ebenfalls. Lokal über Xiaomi Miio mit Token versucht → „Verbindung fehlgeschlagen".
- Ursache eingegrenzt: miio-Geräte antworten nur auf Anfragen aus dem eigenen Subnetz. Per UDP-Hello-Test bestätigt (aus VLAN 30 keine Antwort, aus VLAN 178 sofort). Dieselbe Ursache steckte hinter den 12 Shelly-Gen1-Meldungen „Push-Update fehlgeschlagen" (CoIoT-Multicast).
- VM 110 eine zweite NIC gegeben: `vmbr0`, VLAN-Tag 178, VirtIO, Firewall aus. Erst nach Herunterfahren + Starten der VM in Proxmox sichtbar (HA-Neustart reicht nicht). `enp6s19` bekam 192.168.178.121, in UniFi als Fixed IP reserviert. In HA beide Netzwerkadapter aktiviert (Auto-Konfiguration aus).
- Tapo-Kamera: ONVIF/RTSP-Ports zu, TP-Link-Integration mit `Device response did not match our challenge` abgelehnt. Behoben durch **Tapo Lab → Drittanbieter-Kompatibilität** in der Tapo-App.

**Ergebnis:** Alle erreichbaren Geräte aus dem ioBroker sind in HA, zusätzlich eine zweite Tapo-Kamera, die im ioBroker nie eingebunden war. HA zeigt keine Reparaturmeldungen mehr. ioBroker unverändert, Automatisierungen laufen dort weiter.

**Probleme:**
- Mehrere Wege führten ins Leere (HACS, MySkoda, Roborock, Xiaomi-Cloud-Login, ONVIF) — jeweils Ursache gefunden statt weiterprobiert.
- Proxmox-Hardwareänderung erst nach Kaltstart der VM aktiv.

**Offen:**
- Huawei LUNA2000 bleibt am ioBroker (Modbus nur eine Verbindung).
- Automatisierungen, Dashboards, Abschalten des ioBroker-Pis — siehe `Offene-Punkte.md`.

---

## 2026-11-28 (abends) — Dashboard, Benutzer, HA-OS-Update

**Phase:** 3 (ioBroker-Migration, Teil 2: Oberfläche)

**Gemacht:**
- Marketplace mit GitHub verbunden, darüber Mushroom, Power Flow Card Plus und kiosk-mode installiert. Blocks for HA (Blockly-Add-on) installiert, Auto-Update aus.
- HA OS 18.2 → 18.4. Geräte-Firmware (Shelly & Co.) bewusst nicht aktualisiert.
- Dashboard „Zuhause" gebaut: Gliederung nach Stockwerk und Bereich, pro Raum gemischt Licht/Rollläden/Kameras/Geräte. Huawei über Platzhalter-Sensoren mit Demowerten (wie ein ioBroker-Alias).
- Benutzer angelegt (1 Admin, 2 Standard), Dashboard als systemweiten Standard gesetzt, kiosk-mode blendet für Nicht-Admins Seitenleiste und Menü aus. Am Handy mit einem Standardbenutzer getestet.

**Probleme:**
- Das OS-Update blieb auf `version_pending` stehen, erst `ha host reboot` hat es aktiviert.
- Ein YAML-Dashboard lässt sich nicht als Standard-Dashboard setzen → in den UI-Modus umgezogen (Core gestoppt, `.storage`-Dateien getauscht, `lovelace:`-Block aus `configuration.yaml` entfernt).
- Ohne GitHub-Verbindung lief der Marketplace ins Rate-Limit.

**Offen:** kiosk-mode versteckt nur, per URL kommt man trotzdem auf andere Seiten (Einstellungen bleiben für Nicht-Admins gesperrt).

---

## 2026-11-29 — ioBroker → HA: Automatisierungen nachgebaut (noch nicht scharf)

**Phase:** 3 (ioBroker-Migration, Teil 3: Automatisierungen)

**Gemacht:**
- Alle 59 Blockly-Skripte und die verwendeten Datenpunkte am ioBroker rein lesend ausgewertet und eingeteilt: nachbauen / entfällt (HA kann es schon oder reine VIS-Anzeige) / hängt am Huawei / nicht möglich.
- 27 HA-Automationen plus Helfer, Rollladen-Skripte und Template-Sensoren (Paket `iobroker_migration.yaml`) angelegt. Startwerte aus den ioBroker-Datenpunkten per Einmal-Automation übernommen.
- Fünf Gruppenschalter „HA steuert …" als Bedingung in jeder Automation — alle aus, damit nie ioBroker und HA gleichzeitig dasselbe Gerät steuern.
- Alexa-Sprachbefehle auf die Ereignisse der Core-Integration Amazon Devices umgestellt (erkannter Sprachtext statt `alexa2`-History).
- Google Calendar eingebunden (eigenes Google-Cloud-Projekt, App veröffentlicht), Kalender-Automationen auf Terminbeginn statt Text-Parsing.
- Telegram-Benachrichtigungen durch Push über die HA-App ersetzt.

**Probleme:**
- Automationen mit Kalender-Trigger lassen sich nicht einrichten, solange der Kalender fehlt — und reißen dabei die übrigen Trigger derselben Automation mit. Deshalb „Aufstehen" in Kalender-Teil und Wecker/Sonnenaufgang-Teil getrennt.
- Eigener Denkfehler: „noch dunkel?" mit `next_rising` geprüft — nach Sonnenaufgang ist das schon der morgige Wert. Vor dem Scharfschalten gefunden und korrigiert.
- YAML-Merge-Keys (`<<: *anker`) erzeugten in HA Warnungen „duplicate key" → ausgeschrieben.
- Der Google-Kalender heißt in HA anders als erwartet (Tippfehler im Kalendernamen) → Entität in den Automationen angepasst statt umbenannt.
- Nebenbefund: Zwei ioBroker-Skripte („Aufstehen", „Licht abschalten") liefen schon länger nicht mehr, weil ihr Quellskript deaktiviert war.

**Offen:**
- Gruppen umschalten (erst wenn alles passt).
- Huawei → HA, danach Heizstab, Go-e-Überschussladen, PV-Ansagen.

---

## 2026-11-29 (nachmittags) — Shelly-Buttons und Waschmaschine in HA

**Phase:** 3 (ioBroker-Migration)

**Gemacht:**
- 2× Shelly Button1 und den Shelly Plus 1PM der Waschmaschine über die Shelly-Integration in HA eingebunden.
- Template-Sensor „Waschmaschine läuft" auf die tatsächliche Leistungs-Entität des Plus 1PM umgestellt (der vorher angenommene Name gab es nicht). Config-Check und Neustart ohne Fehler.

- Beide Buttons getestet: `shelly.click` kommt in HA an, die Batterie-Sensoren sind angelegt. Der ioBroker bekommt die Klicks weiterhin.

**Probleme:**
- Bei beiden Buttons war als CoIoT-Empfänger fest der ioBroker eingetragen. Gen1-Shellys können nur einen festen Empfänger haben, deshalb kam in HA nichts an, auch keine Entitäten. Nach Absprache auf Multicast umgestellt (`/settings?coiot_peer=mcast`, im kurzen Wachfenster nach einem Tastendruck). Ein leerer Wert wird von der Firmware ignoriert. Jetzt empfangen ioBroker und HA die Klicks parallel. Die übrigen Gen1-Shellys nutzten schon Multicast.
- Das Relais der Waschmaschine war beim Einbinden aus. Nicht verändert, wird geklärt.
- Ein Button hat nur noch 20 % Batterie.

---

## 2026-11-30 — Fronius und Licht nach Einstrahlung

**Phase:** 3 (ioBroker-Migration)

**Gemacht:**
- Alle 58 aktiven ioBroker-Skripte noch einmal gegen HA abgeglichen. Einzige echte Lücke außerhalb des Huawei: das Einschalten der Stehlampen bei trübem Tag über den Einstrahlungssensor.
- Fronius-Wechselrichter samt Sensor Card per REST in HA eingebunden (Paket `fronius.yaml`).
- Automation `mig_licht_einstrahlung` gebaut, wie alles andere hinter dem Schalter „HA steuert Licht" (aus).

**Probleme:**
- Eigene Fehleinordnung: Der Einstrahlungssensor hängt am Fronius, nicht am Huawei. Beim Abgleich gefunden.
- Die Sensor Card liefert Latin-1 statt UTF-8 → REST-Abruf brach mit `UnicodeDecodeError` ab, behoben mit `encoding: ISO-8859-1`.
- Die Handy-Anwesenheit im ioBroker ist seit Tagen eingefroren. In HA übernimmt das die HA-App, die aber noch keinen Standort liefert.
- Der Fronius meldet seit 25.11. keinen Ertrag und den Fehlercode 738.

**Offen:**
- Fronius-Störung prüfen, Standortfreigabe in der HA-App.

---

## 2026-12-01 — Infrastruktur in HA, Dashboards neu gestaltet

**Phase:** 3 (Home Assistant)

**Gemacht:**
- AdGuard Home, UniFi Network und Proxmox VE in HA eingebunden, jeweils mit eigenem, eingeschränktem Zugang (UniFi: lokaler Benutzer, Proxmox: `pve`-Benutzer mit API-Token). Zugangsdaten hat der Besitzer selbst eingegeben.
- Zwei Dashboards statt einem:
  - **Zuhause** (alle Benutzer): Übersicht, Erdgeschoss, Obergeschoss, Draußen, Energie.
  - **Technik** (nur Admins, von HA gesperrt statt nur ausgeblendet): Homelab (Server, Netzwerk, Backups, DNS, Updates), Automationen (die fünf „HA steuert …"-Schalter und alle Automations-Einstellungen), Geräte (Batterien, Fronius, Wäsche) und die Unterseite Rollladen-Einstellungen.
- Optik: eigenes Theme „Aitzets" (dunkel, abgerundete Karten, Verläufe), per Start-Automation als Standard gesetzt. Neue Karten aus dem Marketplace: ApexCharts (Verläufe, Tagesbalken, Ringdiagramme), Mini Graph (Kurven in Kacheln), card-mod (Farbverläufe einzelner Karten, als `frontend: extra_module_url` geladen).
- Stockwerke mit Kopfzeile (Lichter an, offene Rollläden) und Knöpfen „Alle hoch / Alle runter / Licht aus"; Räume so angeordnet, dass keine Lücken mehr entstehen.

**Probleme:**
- Das Dashboard liegt im UI-Modus (`.storage`). Änderungen per Datei nur bei gestopptem Core; ein Neustart-Befehl hing beim ersten Versuch, weil die Verbindung zum Laptop abbrach (HA selbst lief weiter).
- card-mod griff als normale Ressource nicht auf alle Mushroom-Karten → als Frontend-Modul geladen.
- Sektionen über drei Spalten haben ein 36er-Raster, nicht 12 – sonst werden Kopfzeilen zu schmal.

**Offen:**
- Anwesenheit über UniFi (Handys in UniFi benennen), dann in die Einstrahlungs-Automation einbauen.
- Mähroboter meldet „Fehler".

---

## 2026-12-01 (abends) — Gruppe Licht an HA übergeben

**Phase:** 3 (ioBroker-Migration, Umschaltung)

**Gemacht:**
- Test vorab: HA empfängt die Alexa-Sprachereignisse (erkannter Text pro Echo).
- Im ioBroker 13 Skripte gestoppt (nicht gelöscht): `Licht.Aufstehen`, `Klo_oben`, `Klo_unten`, `Licht_Außenbeleuchtung`, `Licht_Garage`, `Licht_Kugeln`, `Licht_Lounge`, `Licht_Sonnenuntergang`, `Licht_Speisekammer`, `Licht_Wohnzimmer_Deckenlampe`, `Licht_abschalten`, `Sonnenuntergang` und `Shelly_Button`. Per CLI `iobroker object set … common.enabled=false`, im Log des JavaScript-Adapters bestätigt. Ausnahme von der Regel „am ioBroker nichts ändern" – auf ausdrücklichen Wunsch, nur für diese Skripte.
- In HA „HA steuert: Licht" eingeschaltet; alle 13 Licht-Automationen aktiv, Log sauber.

**Zurück, falls nötig:** Schalter in HA aus, die 13 Skripte im ioBroker wieder starten.

**Offen:**
- Ein paar Tage beobachten (Abendlicht, Kugeln, 22:57 Licht aus, Aufstehlicht, Buttons), danach die übrigen Gruppen.
- Nebenbei geklärt: Fronius ohne Ertrag = Schnee; Mähroboter „Fehler" = im Winterquartier; der USW Flex Mini ist im Einsatz (Büro), nicht in der Schublade.

---

## 2026-12-05 — Restliche Gruppen an HA übergeben

**Phase:** 3 (ioBroker-Migration, Umschaltung)

**Vorab geprüft:** Gruppe Licht lief vier Tage sauber (laut Ereignisprotokoll u. a. 6× Aufstehlicht, 6× Abendlicht, 4× „Licht abschalten", 4× Shelly-Buttons).

**Gemacht:**
- Im ioBroker 15 Skripte gestoppt (nicht gelöscht), wieder auf ausdrücklichen Wunsch: `RL.RL-oben`, `RL.RL-unten`, `RL.RL-Kinderzimmer_1`, `RL.RL_Zugabe`, `RL.RL-Westseite`, `RL.RL-Check`, `RL.Rolltor_Hütte`, `Pumpe`, `Luftentfeuchter`, `Garagentor`, `Staubsaugroboter`, `Mähroboter_Automower_430x`, `Waschmaschine`, `Wäschetrockner`, `Alexa_Garage`. Im Log bestätigt.
- In HA „HA steuert" für Rollläden, Haustechnik, Roboter und Sprachbefehle eingeschaltet – damit steuert HA alle fünf Gruppen. Alle Automationen aktiv, Log sauber.

**Bewusst weiter im ioBroker:** Huawei/PV, Heizstab, Go-e, PV-Ansagen (inkl. `Alexa_Sprachausgabe`), PV-Ertragsmail, `RL-Schieberegler` (nur VIS) und reine Zähler/Anzeigen – bis zum Huawei-Umzug bzw. bis der Pi abgeschaltet wird.

**Unterschied zu vorher:** Vor dem nächtlichen Schließen des Garagentors blinkt kein Licht mehr (optional nachrüstbar). Der Mähroboter ist eingewintert; die HA-Automation greift nur bei aktivem Zeitplan bzw. April–September.

**Zurück, falls nötig:** Gruppe in HA (Technik → Automationen) auf ioBroker stellen und die zugehörigen Skripte wieder starten.

**Als Nächstes:** Huawei → HA, danach ioBroker-Pi abschalten.

---

## 2026-12-05 (abends) — Fehler beim abendlichen Rollladen-Schließen behoben

**Problem:** Um 17:30 sind Esszimmer Süd/Tür, Luftraum unten und alle Wohnzimmer-Rollläden nicht gefahren. Der Shelly von Esszimmer Süd hat einen Befehl mit einem RPC-Fehler abgelehnt; HA bricht ein Skript beim ersten Fehler ab, also kamen die restlichen Rollläden gar nicht mehr dran. Der ioBroker hatte solche Einzelfehler einfach übergangen.

**Behoben:**
- Alle Rollladen-Befehle und Skript-Aufrufe laufen mit `continue_on_error` – ein einzelner Ausfall stoppt die anderen nicht mehr.
- Abendliches Schließen (oben und unten) mit zweitem Durchgang nach 60 s für Nachzügler.
- Nebenbei gefunden: Die Push-Benachrichtigungen gingen nie raus – die Dienste heißen bei der HA-App `notify.mobile_app_…`, nicht `notify.<gerät>`. Korrigiert. Test-Push an beide Handys kam an.
- Die sechs offenen Rollläden mit dem reparierten Skript geschlossen, ohne Fehler.

