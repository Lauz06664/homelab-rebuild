# configs/

Reale Konfigurationsauszüge statt reiner Beschreibungen — jede Datei ist im
tatsächlichen Format des jeweiligen Tools. Secrets/Tokens sind nirgends
enthalten; wo etwas fehlt (z. B. eine Zertifikats-ID, die AdGuard-eigenen
Upstream-Resolver), steht ein klar markierter Platzhalter statt einer
geratenen Angabe.

| Datei | Was |
|---|---|
| [`npm-proxy-ha.conf`](npm-proxy-ha.conf) | Nginx-Proxy-Manager-Konfiguration für `ha.aitzets.com`, inkl. WebSocket-Support |
| [`adguard-dns.yaml`](adguard-dns.yaml) | Auszug aus `AdGuardHome.yaml` — DNS-Rewrites und Upstream-Resolver |
| [`pbs-prune-verify.sh`](pbs-prune-verify.sh) | `proxmox-backup-manager`-Befehle für Prune (GFS) und Verify der Datastore `nas-backups` |
| [`npm-proxy-hosts.md`](npm-proxy-hosts.md) | Übersichtstabelle aller sieben Proxy-Hosts (nicht nur HA) |
| [`pbs-backup-job.md`](pbs-backup-job.md) | Hintergrund zum NFS→iSCSI-Umbau und zur Backup-Job-Konfiguration |
| [`homeassistant-reverse-proxy.md`](homeassistant-reverse-proxy.md) | Troubleshooting-Notiz zum HA-Reverse-Proxy-Verhalten ab 2026.8 |

Die `.md`-Dateien erklären das *Warum*, die anderen Dateien sind das *Was* —
beides bleibt bewusst nebeneinander stehen, eins ersetzt das andere nicht.
