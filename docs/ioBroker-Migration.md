# ioBroker → Home Assistant Migration

Phase 3. Ziel: Alle Geräte in Home Assistant (VM 110) verfügbar machen. **Die Automatisierungen bleiben vorerst bewusst auf dem ioBroker** — beide Systeme laufen parallel auf denselben Geräten, am ioBroker wird nichts verändert.

Stand: **28.11.2026** — Geräte-Migration abgeschlossen, Automatisierungen noch komplett auf ioBroker.

---

## Ausgangslage (Live-Bestandsaufnahme 28.11.2026)

Bewusst direkt an beiden Systemen erhoben (per SSH, nur lesend), nicht aus älteren Notizen.

### ioBroker

| | |
|---|---|
| Host | Raspberry Pi 4 (4 GB), Hostname `iobroker-neu`, 192.168.178.210 (IoT-VLAN) |
| OS | Raspbian 11 (Bullseye) — **ohne Sicherheitsupdates mehr** |
| js-controller | 7.2.5, Node.js 22 |
| Datenbank | jsonl (Objects + States), ~25.000 Objekte |
| Last | Load ~4, 2,5 von 3,7 GB RAM belegt — deutlich ausgelastet |
| Adapter | 58 installiert, davon die meisten aktiv |
| Automatisierungen | 61 Blockly-Skripte (60 aktiv), 198 Aliase (fast alle auf Shelly), 256 eigene Datenpunkte unter `0_userdata.0` |
| Node-RED | 1 Flow-Set: Huawei LUNA2000 per Modbus TCP (Dongle 192.168.178.24:502) → schreibt in `0_userdata.0.Huawei` |

### Home Assistant vorher

HA OS 18.2, Core 2026.8.3. Bereits eingebunden: 12 Shelly Gen1, 18 Shelly Gen2/3 (davon 14 Rollladen-2PM mit abgelaufener Authentifizierung), Hue, Google Cast, Synology, Apple TV, PlayStation, Met.no. Kein HACS, keine Automatisierungen, kaum Bereiche zugeordnet.

---

## Geräte-Mapping

| ioBroker-Adapter | Geräte | HA-Integration | Status |
|---|---|---|---|
| `shelly.0` (Gen1, CoAP) | 12× Shelly 1 (Licht) | Shelly (Core) | ✅ |
| `shelly.0` | 2× Button, 1× Dimmer, 2× Shelly 2.5 „Ersatz" | — | 💤 offline (Buttons schlafen, Dimmer seit 05/2024, 2.5er seit 2025) |
| `shelly.1` (Gen2/3, MQTT) | 14× 2PM Gen3 (Rollläden), Rolltor (Plus 2PM), 3× Mini Gen3, Plug S Gen3, Plus 1, 3× Plus 1PM, Pro 3 (Heizstab) | Shelly (Core) | ✅ — 7 neu per IP eingebunden, 14 Rollläden neu authentifiziert |
| `shelly.1` | Plus 1PM Waschmaschine | Shelly (Core) | ✅ in HA seit 29.11. |
| `meross.0` | Garagentor, Licht Esszimmer, Luftentfeuchter Bad, Wohnzimmer Lampe, Pumpen-Schalter | Meross LAN (Marketplace) | ✅ |
| `meross.0` | Luftraum Lampe, NAS-Steckdose, Repeater-Steckdose | Meross LAN | 💤 offline |
| `go-e.0` | go-e Wallbox | go-e APIv2 Connect (Marketplace), lokal | ✅ |
| `vw-connect.0` | Škoda Enyaq | Škoda (Core, neu seit 2026.11) | ✅ |
| `bluelink.0` | Kia E-Niro | Kia Uvo / Hyundai Bluelink (Marketplace) | ✅ |
| `alexa2.1` | Echo-Geräte | Amazon Devices (Core) | ✅ |
| `myuplink.0` | NIBE SMO S40 (Wärmepumpe) | myUplink (Core) | ✅ |
| `husqvarna-automower.0` | Automower 430X | Husqvarna Automower (Core) | ✅ (im ioBroker getrennt) |
| `reolink.0/.1` | 2 Kameras | Reolink (Core) | ✅ |
| `onvif.0` | Tapo C520WS | TP-Link Smart Home (Core) | ✅ — zusätzlich Tapo C325WB gefunden, die im ioBroker gar nicht eingebunden war |
| `mihome-vacuum.0` | Roborock S7 (`roborock.vacuum.a15`, Mi-Home-App) | Xiaomi Miio (Core), lokal mit Token | ✅ |
| `chromecast.0` | Google Home, LG TV | Google Cast, LG webOS TV (Core) | ✅ |
| `hue.0` | — | Philips Hue (Core) | ✅ (war in HA schon da, ioBroker-Adapter deaktiviert) |
| `ping.0` | — | Ping (Core) | ✅ HA pingt den ioBroker-Pi („ioBroker Erreichbarkeit") |
| Node-RED Modbus | Huawei LUNA2000 | — | ⏸️ bleibt am ioBroker, siehe unten |
| `tapo.0` | Tapo-Steckdosen | — | ❌ existieren nicht mehr |
| `fritzdect`, `tr-064` ×6 | — | — | ⏸️ bewusst nicht migriert (Adapter laufen, liefern im ioBroker aber keine Datenpunkte) |
| `telegram.1`, `ical.0/.1`, `email` | — | — | ⏸️ bewusst nicht migriert |
| `awattar`, `fuelpricemonitor`, Wetter (`yr`, `openweathermap`, `weatherunderground`) | — | Met.no in HA vorhanden | ⏸️ erst relevant, wenn die Automatisierungen umziehen |
| `vis`, `vis-2`, `iqontrol`, `flot`, `history` | Visualisierung/Historie | HA-Dashboards, Recorder | ⏸️ kommt mit den Dashboards |

---

## Was dabei gemacht wurde

1. **Backup vor jeder Änderung:** HA-Backup `vor-Core-Update-2026-11-28`, danach Core **2026.8.3 → 2026.11.3**.
2. **Fehlende Shellys per IP eingebunden** (HA lag im Server-VLAN und konnte sie nicht selbst entdecken), Geräte mit den ioBroker-Namen benannt.
3. **14 Rollladen-Shellys (2PM Gen3) neu authentifiziert** — die Geräte haben ein Gerätepasswort, HA kannte es nicht mehr („Authentifizierung abgelaufen").
4. **HACS gibt es ab HA 2026.11 nicht mehr.** Der offizielle Installer bricht auf 2026.11+ bewusst ab — ersetzt durch den eingebauten **Marketplace** (Einstellungen → Marketplace, kein GitHub-Login nötig). Darüber: Meross LAN, go-e APIv2 Connect, Kia Uvo.
5. **MySkoda (Community) ist End-of-Life** — stattdessen die offizielle Škoda-Integration aus Core 2026.11.
6. **Zweite Netzwerkkarte für VM 110 im IoT-VLAN 178** — siehe nächster Abschnitt.
7. **Tapo-Kamera:** ONVIF (2020) und RTSP (554) waren zu, der ioBroker hatte die Kamera schon seit 04/2026 verloren. TP-Link-Integration scheiterte zuerst mit `Device response did not match our challenge`, bis in der Tapo-App **Tapo Lab → Drittanbieter-Kompatibilität** aktiviert war.

---

## Architekturentscheidung: HA bekommt ein Bein ins IoT-VLAN

**Problem:** Zwei Gerätetypen sprechen nur mit Clients im **eigenen Subnetz**:

- **Xiaomi miio** (Saugroboter): Gerät antwortet auf Anfragen aus fremden Subnetzen schlicht nicht. Getestet mit einem miio-Hello-Paket (UDP 54321): aus dem Server-VLAN keine Antwort, vom ioBroker-Pi im IoT-VLAN sofort Antwort.
- **Shelly Gen1 (CoIoT)**: Status-Updates kommen per Multicast im lokalen Netz. HA im Server-VLAN bekam sie nicht → 12 Reparaturmeldungen „Push-Update fehlgeschlagen", HA musste pollen. Der Shelly-eigene Workaround (CoIoT-Peer auf HA umstellen) war keine Option, weil dann der ioBroker die Updates verliert.

**Lösung:** VM 110 hat eine zweite NIC: `vmbr0`, **VLAN-Tag 178**, VirtIO, Proxmox-Firewall aus.

| Interface | Netz | Adresse | Rolle |
|---|---|---|---|
| `enp6s18` | Server (VLAN 30) | 192.168.30.12, statisch | Primär — Web-UI, NPM, Default-Route (Metric 100) |
| `enp6s19` | IoT (VLAN 178) | 192.168.178.121, UniFi-Fixed-IP | Gerätekommunikation, Discovery (Metric 101) |

In HA unter **Einstellungen → System → Netzwerk → Netzwerkadapter** die Auto-Konfiguration abgeschaltet und beide Adapter aktiviert, danach Core-Neustart. Ergebnis: Saugroboter antwortet, die Gen1-Reparaturmeldungen sind weg.

**Stolperstein:** Ein HA-Neustart reicht für neue Proxmox-Hardware nicht — die VM muss in Proxmox **heruntergefahren und neu gestartet** werden.

**Preis der Entscheidung:** HA ist jetzt *dual-homed* und sitzt damit an der Firewall vorbei direkt im IoT-Netz. Die Regel „Block IoT to All Internal" schützt HA nicht mehr vor IoT-Geräten. Bewusst in Kauf genommen: HA steuert diese Geräte ohnehin, und der ioBroker-Pi sitzt seit jeher genauso im IoT-VLAN. Achtung: Auf HAOS ist `net.ipv4.ip_forward=1` gesetzt (kommt von Docker). Solange kein Gerät HA als Gateway nutzt, wird darüber nichts zwischen den VLANs geroutet — es bleibt aber ein Punkt, den man kennen sollte (siehe `Offene-Punkte.md`).

---

## Bewusst offen / Risiken

- **Huawei LUNA2000 bleibt am ioBroker.** Der Modbus-Dongle erlaubt praktisch nur eine Verbindung, die hält Node-RED. Ein paralleler Zugriff aus HA (Huawei Solar) würde die PV-Skripte im ioBroker stören. Erst angehen, wenn die PV-Automatisierungen umziehen (oder per Modbus-Proxy).
- **Automatisierungen:** 61 Blockly-Skripte laufen weiter auf dem ioBroker. Sie hängen v. a. an `shelly.0/.1`, `meross.0`, `go-e.0`, `alexa2.1`, Wetter, `ping`, `ical` und an `alias.0`/`0_userdata.0` — diese Adapter dürfen bis zum Umzug nicht abgeschaltet werden.
- **Bereits defekte Skript-Teile im ioBroker** (unabhängig von HA): zwei Skripte referenzieren `alexa2.0` (Instanz existiert nicht, nur `.1`/`.2`), eines `hue.0` (Adapter deaktiviert).
- **Raspbian 11 auf dem ioBroker-Pi** ist ohne Sicherheitsupdates — ein Grund mehr, den Pi nach dem Umzug abzuschalten statt aufzurüsten.
- **Tapo-Live-Bild:** RTSP braucht in der Tapo-App ein eigenes Kamerakonto pro Kamera.
- **Offline-Geräte** (siehe Mapping) bei Wiederauftauchen in HA übernehmen oder endgültig ausmustern.

---

## Dashboard, Benutzer und Erweiterungen (28.11.2026)

- **HA OS 18.2 → 18.4** (Core blieb 2026.11.3). Shelly- und andere Geräte-Firmware bewusst nicht angefasst. Das OS-Update blieb zuerst auf `version_pending` stehen und wurde erst mit `ha host reboot` aktiv.
- **Marketplace mit GitHub verbunden** (sonst läuft man schnell ins GitHub-Rate-Limit). Darüber installiert: Mushroom 5.3, Power Flow Card Plus 0.6, kiosk-mode 16.
- **Blocks for HA** (Blockly-Editor als Add-on, experimentell) installiert, Auto-Update aus. Wird für die Migration bewusst *nicht* genutzt — siehe unten.
- **Dashboard „Zuhause"**: nach Stockwerk/Bereich gegliedert (Übersicht, Erdgeschoss, Obergeschoss, Draußen, Energie & Technik), in jedem Raum gemischt Licht, Rollläden, Kameras und Geräte — ausdrücklich keine reinen Licht- oder Kameraseiten. Optimiert für Handy und Tablet (Hand + Wand), Laptop zweitrangig.
- **Huawei als Platzhalter:** Weil der Wechselrichter am ioBroker bleibt, nutzt das Dashboard eigene Template-Sensoren (`sensor.pv_leistung`, `sensor.batterie_ladestand`, …) mit Demowerten — dieselbe Idee wie ein ioBroker-Alias. Kommt Huawei Solar nach HA, werden nur die Templates umgehängt, das Dashboard bleibt unverändert.
- **Benutzer:** 1 Admin + 2 Standardbenutzer. Das Dashboard ist systemweiter Standard. Dafür musste es vom YAML- in den UI-Modus (YAML-Dashboards lassen sich nicht als Standard setzen). kiosk-mode blendet für Nicht-Admins Seitenleiste und Menü aus.
- **Vorbehalt:** kiosk-mode *versteckt* nur. Wer eine URL direkt eintippt (z. B. `/history`), kommt trotzdem hin — die Einstellungen bleiben für Nicht-Admins aber gesperrt.

---

## Automatisierungen (29.11.2026)

**Ausgangslage:** 59 Blockly-Skripte im ioBroker (58 aktiv) plus ein Node-RED-Flow (nur Huawei-Modbus, keine Logik). Alle Skripte und Datenpunkte wurden rein lesend ausgewertet (Auslöser, Aktionen, verwendete Adapter, aktuelle Einstellwerte).

**Einteilung:**

| Gruppe | Anzahl | Umgang |
|---|---|---|
| Nachgebaut in HA | ~25 Skripte → 27 Automationen | siehe unten |
| Entfällt, HA kann es schon / war nur Anzeige für VIS | ~14 | z. B. Shelly-Online-Check (HA zeigt „nicht verfügbar"), Uhrzeit, Zähler für Heizung/Warmwasser (→ Energie-Dashboard), Strom-/Spritpreis-Texte, Radio-Fernbedienung, Schieberegler |
| Hängt am Huawei | ~5 | Heizstab, Go-e-Überschussladen, PV-Ansagen, tägliche PV-Ertragsmail — kommt mit dem Huawei-Umzug |
| Nicht möglich / Gerät fehlt | 3 | Alexa-Erinnerungen (in HA nicht auslesbar), Bluetooth-Taster und NAS-Steckdose (Geräte gibt es nicht mehr) |

**Aufbau in HA:**

- Automationen in `automations.yaml` (IDs `mig_*`) — damit bleiben sie im UI-Editor bearbeitbar.
- Helfer (Schalter, Positionen, Verzögerungen), Rollladen-Skripte und Template-Sensoren in einem Paket `packages/iobroker_migration.yaml`. Die ioBroker-Einstellwerte (welche Rollläden schließen, Zielpositionen, Wochenplan Saugroboter, Verzögerungen) übernimmt eine Einmal-Automation beim ersten Start.
- **Kein Blocks for HA:** ioBroker-Blockly lässt sich nicht importieren, übersetzen muss man ohnehin. Normale HA-Automationen sind im UI sichtbar, stabil und nicht experimentell.

**Architekturentscheidung: Gruppenschalter gegen Doppelsteuerung.** Solange ioBroker und HA parallel laufen, dürfen nie beide dasselbe Gerät steuern (z. B. würde „Alexa, Garagentor" das Tor öffnen *und* gleich wieder schließen). Jede Automation hat deshalb als Bedingung einen von fünf Schaltern — *HA steuert: Licht / Rollläden / Haustechnik / Roboter / Sprachbefehle* —, alle starten **aus**. Umschalten pro Gruppe: erst die ioBroker-Skripte stoppen, dann den Schalter in HA einschalten. Rückweg genauso einfach. Verworfen: `initial_state: false` (setzt sich bei jedem Neustart zurück) und Automationen einzeln deaktivieren (zu viele Handgriffe, fehleranfällig).

**Was sich gegenüber ioBroker ändert:**

- **Alexa-Sprachbefehle** laufen über die Core-Integration *Amazon Devices*: Jeder Echo hat ein Ereignis mit dem erkannten Sprachtext (`voice_command`) — der direkte Ersatz für `alexa2 … History.summary`. Antworten gehen an den Echo, der den Befehl gehört hat.
- **Kalender:** ioBroker schnitt die Termine jede Minute als Text aus dem iCal-Adapter heraus (Uhrzeit per String-Position). HA nutzt die Google-Calendar-Integration und reagiert direkt auf den Terminbeginn („Rollläden", „Rollladen LZ", „Aufstehen", „Licht abschalten"). Nebenbefund: „Aufstehen" und „Licht abschalten" liefen im ioBroker schon länger nicht mehr, weil ihr Quelltext-Skript deaktiviert war — in HA funktionieren sie wieder.
- **Wetterfaktor:** Der ioBroker-Wert „Wetterberechnung" ((Bewölkung + Luftfeuchte) / 2) ist ein Template-Sensor auf Basis von met.no.
- **Hitzeschutz Westseite:** ioBroker nutzte den UV-Index von Weather Underground, met.no liefert keinen. Ersatz: ≥ 25 °C und ≤ 40 % Bewölkung (Mai–August).
- **Rollläden unten abends:** gleiche Absicht (45 min nach Sonnenuntergang, nicht vor 17:30, nicht nach 20:00), aber ohne den ioBroker-Nebeneffekt, dass nach 20 Uhr alle „schließen"-Schalter dauerhaft ausgehen.
- **Laufzeitüberwachung Rollläden:** statt 14 Kopien derselben Funktion eine Automation über alle Rollläden (Laufzeit aus `last_changed` von `opening/closing` bis zum Endzustand).
- **Benachrichtigungen:** Telegram → Push über die HA-App an zwei Handys.
- **Fehler beim Nachbau gefunden und behoben:** Die Prüfung „ist es morgens noch dunkel?" verglich zuerst mit `next_rising` — das ist nach Sonnenaufgang schon der *morgige* Sonnenaufgang, das Licht wäre also auch am hellen Vormittag angegangen. Jetzt wird auf den heutigen Sonnenaufgang zurückgerechnet.

---

### Nachtrag 30.11.2026: Fronius und Licht nach Einstrahlung

Beim Abgleich aller 58 aktiven Skripte fiel auf, dass der Einstrahlungssensor nicht am Huawei hängt, sondern an der **Sensor Card des Fronius-Wechselrichters**. Der Teil „Stehlampen an, wenn es tagsüber trüb wird" war damit falsch als Huawei-abhängig eingeordnet.

- **Fronius in HA** als Paket `packages/fronius.yaml` über die Solar API v1 (REST, jede Minute): PV-Leistung, Ertrag heute/Jahr/gesamt (für das Energie-Dashboard geeignet), Einstrahlung und die beiden Temperaturfühler der Sensor Card. Die Core-Integration „Fronius" kann keine Sensor Card, deshalb REST.
- **Stolperstein:** Die Sensor Card schickt das °-Zeichen in Latin-1, HA erwartet UTF-8 → `encoding: ISO-8859-1` am REST-Abruf.
- **Automation `mig_licht_einstrahlung`** (Gruppe Licht): ab 2 h nach Sonnenaufgang bis Sonnenuntergang, Einstrahlung sinkt auf ≤ 6 W/m², Wohnzimmer- oder Luftraum-Stehlampe aus, jemand daheim → freigegebene Stehlampen an, Push-Meldung.
- **Anwesenheit:** ioBroker pingte Handys an, die Werte sind seit Tagen eingefroren (Ping-Adapter liefert nichts mehr). In HA zählt das Handy mit der HA-App. Solange die App keinen Standort liefert, wird Anwesenheit angenommen, damit die Automation nicht ins Leere läuft.
- **Nicht übernommen:** das ioBroker-Gegenstück „ab 15 W/m² wieder aus". Es prüfte nur nachts (nach Sonnenuntergang oder vor Sonnenaufgang), wo die Einstrahlung nie so hoch ist — hatte also nie eine Wirkung.

## Plan: Huawei LUNA2000 → HA (Bestandsaufnahme 05.12.2026)

Rein lesend erhoben, der Dongle selbst wurde nicht abgefragt (nur eine Modbus-Verbindung möglich).

### Ist-Zustand im ioBroker

- **Node-RED** (2 Flows) spricht per Modbus TCP mit dem Huawei-SDongle (Port 502, Unit 1). Rund 38 Register werden alle 5 s bzw. 60 s gelesen und als `0_userdata.0.Huawei.*` abgelegt (Wechselrichter, Zähler am Netzanschluss, Batterie).
- Node-RED kann auch in die Batterie **schreiben** (Entladegrenze, max. Lade-/Entladeleistung, Betriebsmodus). Diese Datenpunkte wurden **nie benutzt** → wird nicht übernommen.
- Abhängige Skripte:

| Skript | Was es tut |
|---|---|
| `Huawei_Wechselrichter` | Hausverbrauch = Huawei + Fronius + kleine PV „Lounge PM" − Netz − Batterie; „bereinigte" Batterieleistung |
| `Huawei_Batteriespeicher` | kWh im Akku; „Akku-Hochrechnung" = ab welchem Ladestand der Heizstab darf (Okt–März: 100 %, Sommer abhängig von Wetter und Resttageszeit) |
| `Heizstab` | 3 Stufen (1,5 / 3 / 4,5 kW) nach 10-min-Mittel des Überschusses + Akku-Ladeleistung. Nur wenn freigegeben, Wallbox lädt nicht, Akku ≥ Hochrechnung (oder Akku lädt mit ≥ 7 kW) und Speicherfühler ≤ 50 °C / ≤ 45 °C. Bei > 500 W Netzbezug sofort eine Stufe zurück. |
| `Go-e` | Ladestrom 6–16 A nach Überschuss (Tabelle, alle 10 min), wenn „Ladestrom berechnen" an. Der Sprachbefehl „Wallbox" funktionierte wegen eines Vergleichsfehlers nie. |
| `PV_Sprachausgabe` | Alexa: „Verbrauch/Photovoltaik" und „Akku" |
| `PV-Energieverbrauch` | Tageswerte sichern, am Monatsersten Mail mit Gesamtertrag |

### Ziel in HA

**Etappe 1 – Daten (ein Umschalt-Termin)**
1. Integration **Huawei Solar** (Marketplace, `wlcrs/huawei_solar`) vorbereiten.
2. Umschalten in einem Rutsch: Node-RED-Huawei-Flow im ioBroker stoppen **und** gleichzeitig `Heizstab`, `Go-e`, `PV_Sprachausgabe`, `Huawei_*`, `PV-Energieverbrauch` stoppen (die hätten sonst keine Daten mehr). Heizstab-Ausgänge vorher aus. Dann Integration in HA einrichten.
3. Die Demo-Sensoren im Dashboard auf die echten Huawei-Werte umstellen; Hausverbrauch wie bisher aus Huawei + Fronius + Lounge PM.
4. Energie-Dashboard: Netzbezug/-einspeisung (Zähler), Solar (Huawei, Fronius, Lounge PM), Batterie.

**Etappe 2 – Logik (wenn die Daten ein paar Tage stimmen)**, hinter neuem Gruppenschalter „HA steuert: Energie":
5. Heizstab 1:1 nachbauen (gleiche Stufen, Fühler `…temperatur_3` ≤ 50 °C und `…temperatur_4` ≤ 45 °C, Akku-Hochrechnung als Template-Sensor).
6. Go-e: statt der Tabelle den **eingebauten PV-Überschussmodus** der Wallbox nutzen – die go-e-Integration schickt Netz-, PV- und Akku-Leistung an die Wallbox, die regelt dann selbst (feiner als alle 10 min).
7. Alexa: „Verbrauch/Photovoltaik", „Akku" und (repariert) „Wallbox ein/aus" in die Sprachbefehle.
8. Monatsertrag als Push statt Mail.

Zwischen Etappe 1 und 2 laufen Heizstab und Überschussladen nicht automatisch. Im Winter unkritisch: Der Heizstab darf von Oktober bis März ohnehin erst bei vollem Akku.

**Danach:** ioBroker-Pi abschalten, offene Updates einspielen.

## Nächste Schritte

1. ~~Fehlende Geräte in HA: 2× Shelly Button1, Shelly Waschmaschine~~ → am 29.11. eingebunden.
2. Gruppen umschalten — erst wenn alles passt, dann zuerst *Licht*, danach den Rest gemeinsam (einige ioBroker-Skripte gehören zu zwei Gruppen).
3. Huawei LUNA2000 nach HA, dann Heizstab, Go-e-Überschussladen und PV-Ansagen nachbauen.
4. Bereiche (Räume) in HA anlegen und Geräte zuordnen.
5. ioBroker-Pi abschalten.
