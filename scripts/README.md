# scripts/

Ausführbare Werkzeuge statt nur Beschreibungen.

| Datei | Was |
|---|---|
| [`health-check.sh`](health-check.sh) | Prüft AdGuard-DNS, NPM-Erreichbarkeit, PBS-Mount und Snapshot-Alter |

```bash
./health-check.sh; echo "Exit-Code: $?"
```

Läuft am sinnvollsten auf der PBS-VM (192.168.30.14) — nur dort ist der
PBS-Datastore-Mount lokal sichtbar. Der Exit-Code ist eine Bitmaske (Details
im Kommentar am Skriptanfang) — `0` heißt alles gut, jeder andere Wert zeigt,
welche Checks im Einzelnen fehlgeschlagen sind.
