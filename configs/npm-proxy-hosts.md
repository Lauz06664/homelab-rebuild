# Nginx Proxy Manager — Proxy-Hosts

Kontext: [`../docs/Zielzustand.md`](../docs/Zielzustand.md#proxy-hosts-in-npm).

| Hostname | Ziel | Schema |
|---|---|---|
| adguard.aitzets.com | DNS-Host:3000 | http |
| ha.aitzets.com | HA-Host:80 | http |
| npm.aitzets.com | NPM-Host:81 | http |
| proxmox.aitzets.com | Proxmox-Host:8006 | https |
| pbs.aitzets.com | PBS-Host:8007 | https |
| synology.aitzets.com | NAS-Host:5000 | http |
| unifi.aitzets.com | Controller-Host:443 | https |

Für Home Assistant zusätzlich **WebSocket-Support aktivieren**, sonst lädt die Oberfläche nicht sauber.

## Namensauflösung — Prinzip

```mermaid
sequenceDiagram
    participant C as Client
    participant D as DNS (AdGuard)
    participant N as Reverse Proxy (NPM)
    participant S as Zieldienst

    C->>D: Anfrage "ha.aitzets.com"
    D-->>C: Rewrite → IP von NPM
    C->>N: HTTPS-Request Host: ha.aitzets.com
    N->>S: Forward an internen Dienst
    S-->>C: Antwort über NPM mit gültigem TLS-Zertifikat
```

Voraussetzung: Der DHCP-DNS in allen VLANs muss auf den DNS-Host zeigen — sonst funktioniert kein `*.aitzets.com`-Name mehr (direkte IP-Zugriffe funktionieren trotzdem weiter).

## Zertifikat

Wildcard-Zertifikat, ausgestellt per DNS-01-Challenge (Cloudflare-API). Der API-Token liegt ausschließlich im Passwortmanager, nie im Klartext im Repo oder in Konfigurationsdateien.
