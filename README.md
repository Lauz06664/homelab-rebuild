# Homelab Rebuild

Kompletter Neuaufbau meines Home-Servers (Proxmox VE) von Grund auf — dokumentiert von der ersten Sicherung der Altdaten bis zum laufenden Betrieb. Kein Tutorial-Nachbau: eigene Architekturentscheidungen, eigene Fehler, eigene Lösungen — alles nachvollziehbar protokolliert.

## Warum dieses Repo

Die meisten Homelab-Projekte, die man online findet, zeigen nur das fertige Ergebnis. Hier ist bewusst auch der Weg dorthin dokumentiert: gescheiterte Ansätze, Fehlermeldungen, Entscheidungen unter Unsicherheit. Das Ziel war nie die maximale Lösung, sondern die, die in einem Jahr um 23 Uhr noch reparierbar ist — Nachvollziehbarkeit war deshalb von Anfang an Teil der Anforderung, nicht nachträglich draufgesetzt.

## Architektur

```mermaid
flowchart TB
    INET[Internet]
    UDM["UniFi Dream Machine SE<br/>Router / Firewall / VLANs"]
    PVE["Proxmox VE Host"]
    ADG["LXC · AdGuard Home<br/>DNS + Werbeblocker"]
    NPM["LXC · Nginx Proxy Manager<br/>Reverse Proxy + TLS"]
    HA["VM · Home Assistant OS<br/>Smart Home"]
    PBS["VM · Proxmox Backup Server"]
    NAS["Synology NAS<br/>iSCSI-LUN für Backups"]

    INET --> UDM --> PVE
    PVE --- ADG
    PVE --- NPM
    PVE --- HA
    PVE --- PBS
    ADG -. DNS-Rewrite .-> NPM
    NPM -- Reverse Proxy --> HA
    PBS -- täglich, GFS-Rotation --> NAS
```

Details zur physischen Netzwerktopologie: [`diagrams/netzwerktopologie.md`](diagrams/netzwerktopologie.md).

## Tech-Stack

| Bereich | Eingesetzt |
|---|---|
| Virtualisierung | Proxmox VE (LXC + KVM/QEMU) |
| Backup | Proxmox Backup Server, GFS-Rotation, iSCSI-Anbindung an NAS |
| DNS / Werbeblocker | AdGuard Home |
| Reverse Proxy / TLS | Nginx Proxy Manager, Let's Encrypt via DNS-01 (Cloudflare) |
| Smart Home | Home Assistant OS |
| Storage | Synology DSM, iSCSI (SAN Manager) |
| Netzwerk | UniFi (UDM SE, VLAN-Segmentierung, Zonen-Firewall) |
| Fernzugriff | WireGuard (kein Port-Forwarding, kein öffentlich erreichbarer Dienst) |

## Engineering-Highlights

Ein paar Stellen aus `docs/Fortschritt.md`, die über reines Klicken hinausgehen:

**NFS-Backend für PBS strukturell gescheitert, auf iSCSI umgestellt.** Der ursprüngliche Plan (PBS-Datastore über NFS auf der Synology) scheiterte an Synologys Btrfs-ACL-Schicht: NFS-Schreibzugriff wird dort strukturell nur für UIDs erlaubt, die zu einem echten Synology-Benutzerkonto gehören — unabhängig von POSIX-Rechten oder No-Root-Squash. Bestätigt durch einen eigens angelegten, leeren Test-Share (gleicher Fehler trat sofort wieder auf) und durch Recherche in Proxmox-Forum-Threads. Statt eine fragile UID-Anpassung zu versuchen, Architekturentscheidung getroffen: iSCSI-LUN statt NFS-Share — dadurch erscheint der Speicher im Gast als stinknormale lokale Disk, komplett ohne ACL-Komplexität.

**Home Assistant hinter Reverse Proxy — Konfigurationsort hat sich verschoben.** Ab HA 2026.8 wird `trusted_proxies`/`use_x_forwarded_for` nicht mehr aus `configuration.yaml` gelesen (wird beim Start stillschweigend ignoriert), sondern muss über die UI unter Netzwerk-Einstellungen gesetzt werden — inklusive eines 5-Minuten-Bestätigungsfensters als Aussperrschutz. Ohne dieses Wissen sieht das Problem wie ein klassischer Proxy-Header-Fehler aus; die eigentliche Ursache war eine Verhaltensänderung zwischen HA-Versionen.

**Subnetz-gebundene Smart-Home-Protokolle über VLAN-Grenzen.** Bei der ioBroker-Migration ließ sich der Saugroboter (Xiaomi miio) aus dem Server-VLAN nicht ansprechen — Token korrekt, Ping ok, trotzdem keine Antwort. Mit einem miio-Hello-Paket (UDP 54321) von beiden Seiten getestet: aus dem Server-VLAN Stille, aus dem IoT-VLAN sofort Antwort. Dieselbe Ursache (lokales Subnetz bzw. Multicast) erklärte die Shelly-Gen1-Warnungen. Lösung: Home Assistant bekam eine zweite NIC im IoT-VLAN — mit dokumentiertem Preis (HA sitzt dort an der Firewall vorbei).

**Non-root-Schreibzugriff vor dem Aufbau verifizieren, nicht danach.** Aus dem NFS-Fehlschlag mitgenommen: beim iSCSI-Aufbau wurde der Schreibzugriff des `backup`-Users explizit getestet (`su backup -s /bin/bash -c 'touch ... && rm ...'`), bevor die PBS-Datastore überhaupt angelegt wurde — statt es erst beim ersten echten Backup-Lauf zu bemerken.

Mehr davon, inklusive aller Fehlversuche und Umwege: [`docs/Fortschritt.md`](docs/Fortschritt.md).

## Struktur

```
docs/
  Fortschritt.md       Laufendes Protokoll — jeder Schritt, jeder Fehler, chronologisch
  Zielzustand.md        Sollzustand der Architektur — wird bei jeder Änderung nachgeführt
  Offene-Punkte.md      Bekannte Lücken und aufgeschobene Entscheidungen
  ioBroker-Migration.md Phase 3: Bestandsaufnahme, Geräte-Mapping ioBroker → HA, Entscheidungen
diagrams/
  netzwerktopologie.md  Physische Verkabelung, VLANs, Firewall-Zonenmodell
configs/
  ...                   Echte Konfigurationsauszüge (NPM, AdGuard, PBS) + Hintergrund-Docs, siehe configs/README.md
scripts/
  health-check.sh        Health-Check für AdGuard/NPM/PBS, siehe scripts/README.md
```

## Status

Grobarchitektur (Proxmox, Backup, Netzwerk-Dokumentation, Reliability-Fixes) steht. **Phase 3 (ioBroker → Home Assistant) läuft:** Seit 28.11.2026 sind alle Geräte in Home Assistant, seit 29.11.2026 sind auch Dashboard und Automatisierungen nachgebaut — Letztere noch hinter Gruppenschaltern, bis die ioBroker-Skripte gestoppt werden. Offen: Umschalten, Huawei und das Abschalten des ioBroker — siehe [`docs/ioBroker-Migration.md`](docs/ioBroker-Migration.md) und `docs/Offene-Punkte.md`.

## Über mich

Laurenz Aitzetmüller — HTL Wels, HIT-Programm. Dieses Projekt ist Teil meiner Vorbereitung auf ein IT-Praktikum und ein Informatikstudium.

Das Homelab selbst — Planung, Konfiguration, Troubleshooting, alle Entscheidungen — habe ich komplett selbst gemacht. Beim Schreiben der Dokumentation in diesem Repo habe ich mir von KI helfen lassen.

## Lizenz

MIT — siehe [`LICENSE`](LICENSE). Die Dokumentation beschreibt eine private Infrastruktur; IP-Adressen und Hostnamen sind aus dem privaten Adressraum (RFC 1918) bzw. beispielhaft und nicht direkt von außen erreichbar.
