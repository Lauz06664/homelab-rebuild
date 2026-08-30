# Home Assistant hinter einem Reverse Proxy (ab HA 2026.8)

Kein Secret in dieser Datei — nur ein Konfigurations-Hinweis, der reale Recherchezeit gespart hätte.

## Symptom

`400: Bad Request` beim Aufruf von Home Assistant über einen Reverse Proxy, obwohl der Proxy-Host korrekt eingerichtet ist.

## Ursache

Home Assistant markiert den Proxy nicht als vertrauenswürdig. Der naheliegende Fix wäre `configuration.yaml`:

```yaml
http:
  use_x_forwarded_for: true
  trusted_proxies:
    - <IP des Reverse-Proxy>
```

**Das funktioniert ab HA 2026.8 nicht mehr** — der `http:`-Block wird beim Start stillschweigend ignoriert (die zugehörige Repair-Meldung bestätigt das). Die Einstellung ist in die Oberfläche gewandert.

## Lösung

Einstellungen → System → Netzwerk → HTTP-Server → Reverse-Proxy:

1. "X-Forwarded-For vertrauen" aktivieren
2. Unter "Vertrauenswürdige Proxys" die IP des Reverse Proxy eintragen
3. Speichern — HA startet neu und zeigt ein Bestätigungsfenster mit 5-Minuten-Timer
4. **Aktiv bestätigen**, sonst macht HA die Änderung automatisch wieder rückgängig (Aussperrschutz)

Der jetzt überflüssige `http:`-Block kann aus `configuration.yaml` entfernt werden.
