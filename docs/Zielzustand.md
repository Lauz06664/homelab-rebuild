# Zielzustand

Wie das Homelab nach dem Rebuild aussehen soll — wird laufend nachgeführt, sobald sich was ändert.

---

## IP-Plan VLAN 30 (Server)

| IP | System | Zugriff |
|---|---|---|
| 192.168.30.1 | Gateway (UDM SE) | — |
| 192.168.30.10 | Proxmox-Host | proxmox.aitzets.com |
| 192.168.30.11 | LXC 101 — Nginx Proxy Manager | npm.aitzets.com |
| 192.168.30.12 | VM 110 — Home Assistant | ha.aitzets.com |
| 192.168.30.13 | LXC 100 — AdGuard Home | adguard.aitzets.com |
| 192.168.30.14 | Proxmox Backup Server | pbs.aitzets.com |
| 192.168.30.20 | Synology DS224+ | synology.aitzets.com |

Alle statisch vergeben, keine DHCP-Reservierungen.

**Ergänzung 28.11.2026 — VM 110 hat eine zweite NIC im IoT-VLAN:**

| IP | System | Hinweis |
|---|---|---|
| 192.168.178.121 | VM 110 — Home Assistant, `enp6s19` | `vmbr0` mit VLAN-Tag 178, DHCP mit UniFi-Fixed-IP (die einzige Reservierung in diesem Plan) |
| 192.168.178.210 | ioBroker (Raspberry Pi) | läuft bis zum Abschluss der Migration parallel |

Grund: Xiaomi miio und Shelly Gen1 (CoIoT) funktionieren nur im selben Subnetz. Primär bleibt `enp6s18` (192.168.30.12, Default-Route) — Web-UI und NPM ändern sich nicht. Der Switch-Port des Proxmox-Hosts lässt VLAN 178 also getaggt durch, zusätzlich zum untagged VLAN 30. Details: [`ioBroker-Migration.md`](ioBroker-Migration.md#architekturentscheidung-ha-bekommt-ein-bein-ins-iot-vlan).

---

## Netzwerktopologie (UniFi)

**Dokumentiert am 24.08.2026** — das Netzwerk wurde nicht neu aufgebaut, ist aber jetzt genauso beschrieben wie der Rest der Infrastruktur. Reine Bestandsaufnahme, keine Änderungen am Netzwerk selbst.

### Physische Struktur

```
Internet (ISP: Normann Engineering, WAN1)
        │
        ▼
Dream Machine Special Edition (UDM SE) — 192.168.1.1, Gateway/Router/Firewall
        │  SFP+ 10 GbE, Port 11
        ▼
USW Pro Max 24 PoE — 192.168.1.96, STP Root
        │
        ├─ Port 17  → U7 Pro Unten (192.168.1.14) — Uplink 2,5 GbE
        ├─ Port 21  → U7 Outdoor Draußen (192.168.1.244) — Uplink FE (100 Mbit)
        └─ Port 22  → U7 Pro Oben (192.168.1.245) — Uplink FE (100 Mbit)
```

**Auffällig gegenüber dem bisherigen Stand in `Offene-Punkte.md`:** Nicht nur der U7 Outdoor, sondern auch der U7 Pro Oben hängt an einem FE-Port (100 Mbit) statt an 2,5 GbE wie U7 Pro Unten — beim Dokumentieren mit aufgefallen, nicht weiter untersucht (siehe `Offene-Punkte.md`, dort ergänzt).

**Korrektur 30.08.2026:** Der USW Flex Mini (Port 3, war seit rund 118 Tagen offline) wurde aus dem UniFi-Controller entfernt — bleibt als Ersatzteil in der Schublade statt wieder eingebunden zu werden. Port 3 an der USW Pro Max 24 PoE ist damit wieder frei.

### VLANs

| Name | VLAN ID | Subnet | Firewall-Zone | WLAN | DNS |
|---|---|---|---|---|---|
| Management | 1 | 192.168.1.0/24 | Internal | — (nur kabelgebunden, UniFi-Geräte selbst) | 192.168.30.13 (AdGuard) |
| Trusted | 10 | 192.168.10.0/24 | Internal | „Aitzets" (WPA2/WPA3, 2,4/5/6 GHz) | 192.168.30.13 |
| Guest | 20 | 192.168.20.0/24 | Hotspot | „Aitzets_Guest" (WPA2/WPA3, 2,4/5/6 GHz) | 192.168.30.13 |
| IoT | 178 | 192.168.178.0/24 | Internal (per Firewall-Regeln isoliert) | „Aitzets_IoT" (WPA2, nur 2,4 GHz) | 192.168.30.13 |
| Server | 30 | 192.168.30.0/24 | Internal | — (nur kabelgebunden, Proxmox-Infrastruktur) | 192.168.30.13 |

Die Zone „Hotspot" (Guest) ist von UniFi vordefiniert für nicht vertrauenswürdige Netze mit eingeschränktem Zugriff — Gäste haben nur Internet, keinen Zugriff auf interne Netze. Das IoT-VLAN läuft technisch in derselben Zone „Internal" wie Management/Trusted/Server, ist aber durch explizite Firewall-Regeln (siehe unten) von allem Internen abgeschottet bis auf eine schmale Ausnahme.

### Firewall-Zonenmodell (Kernregeln, vereinfacht)

- **Block IoT to All Internal** — Grundregel: IoT darf standardmäßig auf kein anderes internes Netz zugreifen.
- **Allow IoT to Server Limited** — Ausnahme davon: IoT darf das Server-VLAN auf einer begrenzten Portliste erreichen (u. a. Port 53/DNS — vermutlich für die Home-Assistant-Geräteintegration nötig).
- **Allow Management to IoT / Allow Management to Server** — von Management aus (UniFi-Verwaltung) ist alles erreichbar.
- **Allow Server to IoT** — Home Assistant (Server-VLAN) darf IoT-Geräte ansteuern.
- **Allow Trusted to IoT / Allow Trusted to Server** — Familiengeräte im Trusted-WLAN erreichen sowohl Smart-Home-Geräte als auch die Server-Dienste.
- Guest bleibt durch die Hotspot-Zone komplett isoliert, ohne dass dafür einzelne Block-Regeln nötig sind.

Kurz: IoT-Geräte sind das am stärksten eingeschränkte Netz (kein Zugriff auf andere Geräte, nur begrenzt auf den Server), Trusted und Management dürfen überallhin, Guest ist komplett abgeschottet außer Internet.

**Ausnahme seit 28.11.2026:** Home Assistant (VM 110) hat zusätzlich eine NIC direkt im IoT-VLAN und wird für diese Verbindung daher nicht von der UniFi-Firewall gefiltert. Bewusste Entscheidung für die Gerätekommunikation, siehe [`ioBroker-Migration.md`](ioBroker-Migration.md#architekturentscheidung-ha-bekommt-ein-bein-ins-iot-vlan).

### Geräteübersicht

| Gerät | Modell | IP | VLAN |
|---|---|---|---|
| Dream Machine Special Edition | UDM SE | 192.168.1.1 | Management |
| USW Pro Max 24 PoE | Switch | 192.168.1.96 | Management |
| U7 Pro Unten | Access Point | 192.168.1.14 | Management |
| U7 Pro Oben | Access Point | 192.168.1.245 | Management |
| U7 Outdoor Draußen | Access Point | 192.168.1.244 | Management |

Zum Zeitpunkt der Doku: 65 Geräte im IoT-VLAN (davon 62 über WLAN „Aitzets_IoT"), 8 im Trusted-VLAN, 6 im Server-VLAN — die Server-VLAN-Geräte sind die in „IP-Plan VLAN 30" oben gelisteten.

---

## Namensauflösung — wie es zusammenhängt

```
Client fragt "ha.aitzets.com"
        │
        ▼
AdGuard (192.168.30.13)
  Rewrite: *.aitzets.com → 192.168.30.11
        │
        ▼
NPM (192.168.30.11)
  Proxy-Host ha.aitzets.com → 192.168.30.12:80
  Wildcard-Zertifikat *.aitzets.com
        │
        ▼
Home Assistant (192.168.30.12:80)
```

**Voraussetzung:** DHCP-DNS in allen VLANs muss auf 192.168.30.13 zeigen. Steht während des Rebuilds auf 1.1.1.1 — nach Phase 1 zurückstellen.

**Wenn AdGuard aus ist, funktioniert kein `*.aitzets.com`-Name mehr.** Direkte IP-Zugriffe gehen weiter. Das ist der Preis dafür, dass AdGuard der einzige DNS ist.

---

## Proxy-Hosts in NPM

| Hostname | Ziel | Schema |
|---|---|---|
| adguard.aitzets.com | 192.168.30.13:3000 | http |
| ha.aitzets.com | 192.168.30.12:80 | http |
| npm.aitzets.com | 192.168.30.11:81 | http |
| proxmox.aitzets.com | 192.168.30.10:8006 | https |
| pbs.aitzets.com | 192.168.30.14:8007 | https |
| synology.aitzets.com | 192.168.30.20:5000 | http |
| unifi.aitzets.com | 192.168.1.1:443 | https |

Für Home Assistant zusätzlich **WebSocket-Support aktivieren**, sonst lädt die Oberfläche nicht sauber.

**Korrektur 23.08.2026:** Ursprünglich stand hier Port 8123 (alter HA-Standardport). Seit Home Assistant 2026.8 hört eine frische Installation standardmäßig auf **Port 80**, nicht mehr 8123 — bestätigt bei der VM-110-Neuinstallation. NPM entsprechend auf `:80` korrigiert.

**Entscheidung 24.08.2026 — HAOS-Image bleibt wie es ist:** VM 110 läuft mit dem `generic-x86-64`-Image, nicht mit der für Virtualisierung gedachten `ova`-Variante. HA zeigt deshalb dauerhaft die Reparatur-Warnung "Nicht unterstütztes System". Bewusst so belassen — funktioniert einwandfrei, ein Umstieg auf `ova`/qcow2 würde eine Neuinstallation der VM bedeuten und steht in keinem Verhältnis zum Nutzen. Nicht als offener Punkt behandeln, das ist eine getroffene Entscheidung.

**Wichtig für Home Assistant hinter NPM (ab HA 2026.8):** `trusted_proxies` / `use_x_forwarded_for` werden **nicht mehr** in `configuration.yaml` gesetzt — ein YAML-`http:`-Block wird beim Start ignoriert (Repair-Meldung "HTTP-YAML-Konfiguration wird nach Migration ignoriert"). Stattdessen: **Einstellungen → System → Netzwerk → HTTP-Server → Reverse-Proxy** → "X-Forwarded-For vertrauen" aktivieren, unter "Vertrauenswürdige Proxys" `192.168.30.11` eintragen, speichern. HA startet neu und zeigt danach ein Bestätigungsfenster ("Neue HTTP-Serverkonfiguration bestätigen") mit 5-Minuten-Timer — **muss aktiv bestätigt werden**, sonst macht HA die Änderung automatisch rückgängig (Aussperr-Schutz).

---

## Storage-Aufteilung

| Ort | Was |
|---|---|
| 1 TB NVMe — `local` | Proxmox-Betriebssystem (Installationsziel) |
| 1 TB NVMe — `local-lvm` | Alle VM- und LXC-Disks |
| EMTEC 240 GB | ISOs, Container-Templates — wird nach der Installation separat als Verzeichnis-Storage eingebunden |
| Synology iSCSI-LUN | **Nur** Backups — als lokales ext4 in der PBS-VM gemountet, dort als PBS-Datastore eingebunden (siehe unten, Korrektur 24.08.2026) |

Keine Betriebsdaten auf dem NAS. Keine Datenbank über NFS.

**Korrektur 21.08.2026:** Ursprünglich stand hier ISOs/Templates auf der NVMe — das widersprach der Hardware-Notiz ("EMTEC bleibt drin, für ISOs/Templates"). Bei der Installation entschieden: EMTEC bekommt ausschließlich ISOs/Templates, die NVMe bekommt Proxmox selbst plus alle VM-/LXC-Disks. So korrigiert.

---

## Backup

**Entscheidung 24.08.2026:** Statt reinem `vzdump` läuft die Sicherung über einen eigenen **Proxmox Backup Server (PBS)**, VM unter 192.168.30.14 (siehe IP-Plan). PBS dedupliziert und macht echte inkrementelle Backups — bei der hier gewählten GFS-Rotation (siehe unten) spart das gegenüber reinem vzdump erheblich Platz.

**Korrektur 24.08.2026 — NFS durch iSCSI ersetzt:** Ursprünglich sollte der PBS-Datastore auf einem NFS-Share der Synology liegen. Das ist strukturell gescheitert: Synologys Btrfs-ACL-Schicht lässt NFS-Schreibzugriff nur für UIDs zu, die zu einem echten Synology-Benutzerkonto gehören (oder root mit No-Root-Squash) — der PBS-Dienst läuft aber als eigener `backup`-User, unabhängig von POSIX-Rechten oder Eigentümer. Bestätigt an einem eigens angelegten, leeren Test-Share (gleicher Fehler). Stattdessen auf **iSCSI** umgestellt: Die Synology stellt über SAN Manager eine 500-GB-LUN bereit, die als zusätzliche virtuelle Disk (`pbs-iscsi` Storage) an die PBS-VM gehängt ist. Im Gast erscheint sie als stinknormale lokale Disk (`/dev/sdb`), formatiert mit ext4 und unter `/mnt/pbs-datastore` gemountet — komplett ohne NFS/ACL-Komplexität. Backups landen dadurch weiterhin physisch auf dem NAS, nur der Zugriffsweg ist ein anderer.

**Umfang:** LXC 100 (AdGuard), LXC 101 (NPM), VM 110 (Home Assistant) — alle drei werden gesichert. Der Proxmox-Host selbst wird **nicht** per Backup-Job gesichert (vzdump/PBS sichern Gäste, nicht den Host-Zustand); dafür reicht saubere Dokumentation hier in `Zielzustand.md`.

**Rotation (GFS — Grandfather-Father-Son):**
| Ebene | Aufbewahrung |
|---|---|
| Täglich | 7 Tage |
| Wöchentlich | 2–3 Wochen |
| Monatlich | 6 Monate |
| Jährlich | unbegrenzt |

Entspricht den PBS-Prune-Einstellungen `keep-daily=7`, `keep-weekly=3`, `keep-monthly=6`, `keep-yearly=all` (auf der Datastore selbst gesetzt, nicht im Proxmox-VE-Backup-Job — der Job hat kein eigenes Retention und nutzt damit automatisch die Datastore-Einstellung als Fallback). Backup-Job läuft täglich um 02:00 Uhr, Modus Snapshot, Storage `pbs-nas-backups`. Am 24.08.2026 einmal testweise ausgeführt und ein Restore (CT 100 → temporäre Test-ID, ohne Autostart) erfolgreich verifiziert.

**Synology intern**
- Konfigurationssicherung automatisch (läuft bereits)
- Hyper Backup ist installiert

**Offene Schwachstelle:** Proxmox, NAS und alle Backups stehen im selben Raum. Bei Wasserschaden, Brand oder Einbruch ist alles gleichzeitig weg — inklusive Familienfotos ab 2003. Aktuell keine Dringlichkeit (siehe `Offene-Punkte.md`) — kein Ort für ein Offsite-Backup bekannt, Daten nicht sensibel genug für sofortigen Handlungsdruck. Ein Auslagern via Hyper Backup kommt später.

---

## Zugriff von außen

**Es gibt keinen.** Kein Port-Forward, kein Tunnel, kein öffentlich erreichbarer Dienst.

Von unterwegs läuft alles über WireGuard auf der UDM SE. Am Handy mit **On-Demand-Regel**: VPN verbindet automatisch, außer im WLAN "Aitzets". Damit merken Nutzer im Alltag nichts davon.

Proxmox-Weboberfläche kommt unter keinen Umständen nach außen.

---

## Apps für die Familie

| App | Wer | Wofür |
|---|---|---|
| Synology Drive | alle | Dateien, wie Google Drive |
| Synology Photos | alle | Fotos, Handy-Autoupload |
| Home Assistant | alle | Smart Home, Dashboard „Zuhause" (Admins zusätzlich „Technik") |
| WireGuard | alle | einmal eingerichtet, läuft im Hintergrund |
| UniFi, Proxmox, NPM, PBS | nur ich | Administration |

---

## Runbooks — was tun wenn

### Kein Internet im Haus
1. Läuft der Proxmox-Host? AdGuard ist der einzige DNS.
2. Wenn der Host aus ist: In UniFi den DHCP-DNS temporär auf 1.1.1.1 stellen, dann funktioniert alles außer `*.aitzets.com`.
3. Wenn der Host läuft, aber AdGuard nicht: `pct start 100` auf dem Host.

### `*.aitzets.com` funktioniert nicht
1. AdGuard erreichbar unter 192.168.30.13:3000?
2. Ist der Rewrite `*.aitzets.com → 192.168.30.11` noch da?
3. NPM erreichbar unter 192.168.30.11:81?
4. Zeigt der DHCP-DNS auf 192.168.30.13 oder noch auf 1.1.1.1?

### Home Assistant erreicht ein Gerät im IoT-VLAN nicht (Xiaomi, Shelly Gen1 „Push-Update fehlgeschlagen")
1. Hat VM 110 noch ihre zweite NIC (`enp6s19`, 192.168.178.121)? In HA unter Einstellungen → System → Netzwerk.
2. Sind unter **Netzwerkadapter** beide Adapter aktiviert (Auto-Konfiguration aus)? Nach Änderung HA Core neu starten.
3. Nach Hardware-Änderungen an der VM in Proxmox: VM **herunterfahren und starten** — ein HA-Neustart übernimmt neue virtuelle Hardware nicht.

### Community-Integration installieren
HACS existiert ab HA 2026.11 nicht mehr. Stattdessen **Einstellungen → Marketplace** (eingebaut, kein GitHub-Login nötig). Vor dem Installieren prüfen, ob es inzwischen eine offizielle Core-Integration gibt (so geschehen bei Škoda).

### Home Assistant zeigt "400: Bad Request" über ha.aitzets.com
Reverse-Proxy-Vertrauen fehlt oder wurde zurückgesetzt (z. B. nach einem HA-Update). Beheben unter **Einstellungen → System → Netzwerk → HTTP-Server → Reverse-Proxy** — siehe oben unter "Proxy-Hosts in NPM". Nicht in `configuration.yaml` suchen, das greift seit HA 2026.8 nicht mehr.

### Zertifikatswarnung im Browser
Wildcard ist abgelaufen. In NPM unter SSL Certificates die Wildcard erneuern, DNS-Challenge über Cloudflare. Token liegt in Bitwarden.

### Ein Dienst ist kaputt
Auf dem Proxmox-Host unter Backup den letzten PBS-Snapshot des betroffenen Gasts zurückspielen (Datacenter → Storage → PBS → Backups des Gasts → Restore). Ein Dienst pro Gast heißt: nur dieser eine ist betroffen.

### PBS oder der NAS-Datastore ist nicht erreichbar
1. Läuft die PBS-VM (192.168.30.14)? `qm status <vmid>` auf dem Proxmox-Host.
2. Ist die iSCSI-Verbindung zur Synology aktiv? In der PBS-VM prüfen, ob `/mnt/pbs-datastore` noch gemountet ist (`df -h`, sollte `/dev/sdb` zeigen); in Proxmox VE unter Datacenter → Storage → `pbs-iscsi` den Status prüfen. Ohne NAS keine neuen Backups, laufender Betrieb ist davon nicht betroffen.
3. Backup-Jobs pausieren sich in dem Fall automatisch nicht — nach Behebung prüfen, ob nachgeholt werden muss oder der nächste reguläre Lauf reicht.

### Wartung, alle paar Monate
- Staubfilter an der Gehäusefront ausklopfen — bei einem 3U-Rack ist die Front der einzige Luftweg
- `pveversion` prüfen, Updates einspielen
- SMART-Werte der NVMe kontrollieren
- Prüfen, ob die PBS-Backups auf der Synology tatsächlich ankommen (PBS-Oberfläche → Datastore-Auslastung)
