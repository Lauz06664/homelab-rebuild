# Offene Punkte

Alles, was auffällt, aber gerade nicht drankommt, landet hier statt im laufenden System.

---

## Nach Phase 1 zwingend erledigen

- [x] **DHCP-DNS zurückstellen.** ~~In allen fünf UniFi-VLANs von 1.1.1.1 wieder auf 192.168.30.13.~~ Erledigt am 23.08.2026. `*.aitzets.com` löst wieder auf, geprüft für adguard/npm/proxmox/synology/unifi.
- [x] **Backup aufsetzen und testweise zurückspielen.** ~~In Arbeit seit 24.08.2026 — Proxmox Backup Server statt reinem vzdump, siehe `Zielzustand.md` → Backup.~~ Erledigt am 24.08.2026: PBS-Datastore auf iSCSI-LUN (nach gescheitertem NFS-Anlauf, siehe `Fortschritt.md`), Backup-Job mit GFS-Rotation für LXC 100/101 und VM 110 angelegt, ein realer Lauf erfolgreich durchgeführt, Restore von CT 100 auf Test-ID erfolgreich verifiziert.

---

## Aufräumarbeiten aus dem Backup-Umbau (24.08.2026)

- [x] **Ungenutzter Synology-Share aus dem gescheiterten NFS-Anlauf löschen.** ~~Leerer Shared Folder `pbs-backup` (samt NFS-Regel), der beim ersten, verworfenen PBS-NFS-Versuch angelegt wurde.~~ Erledigt am 24.08.2026 (DSM verlangte dafür das Konto-Kennwort). In der Ordnerliste bestätigt verschwunden.
- [x] **Zusätzliche host-spezifische NFS-Regel am ursprünglichen `backups`-Share zurücknehmen.** ~~Testweise mit `squash="Keine Zuordnung"` für 192.168.30.14 ergänzt, während die NFS-Ursache eingegrenzt wurde.~~ Erledigt am 24.08.2026 — Regel entfernt, ging ohne Passwortabfrage.
- [x] **Verify-Jobs für die PBS-Datastore `nas-backups` einrichten.** ~~Aktuell zeigen alle Snapshots "Verify State: None"~~ Erledigt am 24.08.2026 — täglicher Verify-Job angelegt (Skip Verified an, Re-Verify nach 30 Tagen), Testlauf erfolgreich (alle drei Gruppen "All OK", 0 Fehler, 25s Dauer).

---

## Sicherheit / Belastbarkeit

- [ ] **Backup außer Haus.** Proxmox, NAS und alle Sicherungen stehen im selben Raum. Ein Wasserschaden oder Einbruch trifft alles gleichzeitig, inklusive Familienfotos ab 2003. Hyper Backup ist auf der Synology bereits installiert. **Zurückgestellt (Entscheidung 24.08.2026):** aktuell kein bekannter Ort dafür, Daten nicht sensibel genug für Zeitdruck — kommt später, wenn sich das ändert.
- [ ] **Cloudflare-Token in Bitwarden ablegen**, sobald NPM neu steht. Aktuell liegt er nur im Backup-Ordner im Klartext.
- [ ] **Zertifikatserneuerung Ende September.** Wildcard läuft am 26.09.2026 ab. In NPM den Cloudflare-Token hinterlegen und die Erneuerung einmal manuell durchlaufen lassen, damit klar ist, dass es funktioniert.

---

## Netzwerk-Aufräumarbeiten

- [ ] **U7 Outdoor UND U7 Pro Oben** hängen an einem FE-Port mit 100 Mbit, nur U7 Pro Unten an 2,5 GbE. Beim Dokumentieren am 24.08.2026 aufgefallen, dass es zwei Access Points betrifft, nicht nur einer wie ursprünglich vermerkt. Kabel oder Port prüfen (USW Pro Max 24 PoE, Ports 21 und 22). **Hinweis (30.08.2026):** Nach einem Neustart der APs zeigen sie kurzzeitig 2,5G Linkspeed, das sinkt dann aber mit der Zeit wieder ab — deutet eher auf ein Auto-Negotiation-/Kabel-Problem hin als auf einen fix auf FE eingestellten Port. **Update (30.08.2026):** APs neu gestartet, beide zeigen jetzt wieder 2,5 GbE. Nach bisherigem Muster nur vorübergehend — bleibt offen, bis die eigentliche Ursache (Kabel/Port) geklärt ist, sonst sinkt es erfahrungsgemäß wieder ab.
- [x] **USW Flex Mini** war offline (IP 192.168.178.176, IoT-VLAN, laut UniFi-Verlauf bereits seit rund 118 Tagen). ~~Entweder wieder einbinden oder aus dem Controller entfernen.~~ Erledigt am 30.08.2026 — aus dem UniFi-Controller entfernt. Das Gerät selbst bleibt als Ersatzteil in der Schublade, falls irgendwo mal ein zusätzlicher Switch gebraucht wird.
- [x] **UniFi-Konfiguration dokumentieren.** ~~Das Netzwerk wird nicht neu gemacht, sollte aber genauso beschrieben sein wie der Rest.~~ Erledigt am 24.08.2026 — VLANs, physische Topologie, Firewall-Zonenmodell und WLANs in `Zielzustand.md` unter „Netzwerktopologie (UniFi)" festgehalten.

---

## Verlässlichkeit nach Stromausfall (30.08.2026)

Beim letzten Stromausfall vor ein paar Tagen zwei Lücken bemerkt:

- [x] **VMs/LXC starten nicht automatisch mit dem Host.** ~~Proxmox selbst kam nach dem händischen Einschalten hoch, aber CT 100, CT 101 und VM 110 nicht.~~ Erledigt am 30.08.2026 — bei allen vier Gästen "Start at boot" aktiviert, inkl. Start-Reihenfolge: CT 100 (AdGuard, order=1, 30s Anlaufzeit bevor der nächste startet, da AdGuard der einzige DNS ist), CT 101 (NPM, order=2), VM 110 (Home Assistant, order=3), VM 111 (PBS, order=4 — bewusst mit aufgenommen, obwohl PBS selbst nicht gesichert wird, damit nach einem Host-Neustart auch der nächste planmäßige Backup-Lauf wieder funktioniert).
- [ ] **Host schaltet sich nach Stromrückkehr nicht selbst wieder ein.** Musste händisch am Server eingeschaltet werden. **Niedrige Priorität (Entscheidung 30.08.2026):** Stromausfälle kommen nur alle paar Jahre vor, Server steckt aktuell im Rack und soll dafür nicht extra raus. Details und Lösung stehen unten unter "Zu klären, sobald der Server offen ist".

---

## Ausdrücklich zurückgestellte Dienste

Diese wurden bewusst nicht eingeplant. Wenn einer davon doch soll: eigener Beschluss, nicht nebenbei mitbauen.

| Dienst | Warum zurückgestellt |
|---|---|
| **Paperless-ngx** | Löst ein echtes Problem (Dokumente wiederfinden). Der stärkste Kandidat für später — aber erst, wenn das Grundgerüst mehrere Wochen stabil läuft. |
| Uptime Kuma | HA kann Ausfälle melden. Doppelt gemoppelt. |
| Homepage / Homarr | HA ist der Knotenpunkt. |
| Jellyfin | Netflix und Disney+ sind vorhanden, eigene Medien werden nicht regelmäßig geschaut. |
| Vaultwarden | War leer, wird nicht genutzt. Bitwarden.eu läuft. |
| Dockge / Portainer | Ein Dienst pro LXC heißt: keine Docker-Verwaltungsoberfläche nötig. |
| Tailscale, cloudflared | Nichts von außen erreichbar. WireGuard auf der UDM genügt. |

---

## Phase 3 — ioBroker → HA Migration

Details, Geräte-Mapping und Entscheidungen: [`ioBroker-Migration.md`](ioBroker-Migration.md).

- [x] **Geräte nach HA übernehmen.** Erledigt am 28.11.2026 — alle erreichbaren Geräte laufen parallel in HA, ioBroker unverändert. Funkstandard-Frage hat sich erledigt: kein Zigbee im Einsatz, alles WLAN/LAN/Cloud.
- [x] **Automatisierungen in HA nachbauen.** Erledigt am 29.11.2026 — 27 Automationen, alle hinter fünf Gruppenschaltern „HA steuert …" (alle aus). Details: [`ioBroker-Migration.md`](ioBroker-Migration.md#automatisierungen-29112026).
- [x] **Gruppe Licht umgeschaltet** (01.12.2026, 19:48): 13 ioBroker-Skripte gestoppt (`Licht.*` außer `Anwesenheit`, plus `Shelly_Button`), „HA steuert: Licht" an. `Garagentor` (Warnblinken vor dem Schließen) bleibt bis zur Haustechnik im ioBroker.
- [x] **Restliche Gruppen umgeschaltet** (05.12.2026, 10:48): Rollläden, Haustechnik, Roboter, Sprachbefehle. 15 weitere ioBroker-Skripte gestoppt. Im ioBroker laufen nur noch Huawei/PV/Heizstab/Go-e, `Alexa_Sprachausgabe` (für PV-Ansagen), `RL-Schieberegler` (nur VIS) und reine Zähler/Anzeigen.
- [ ] **Optional:** Warnblinken des Garagenlichts vor dem nächtlichen Schließen (gab es im ioBroker, in HA nicht nachgebaut).
- [x] **2× Shelly Button1 in HA eingebunden** (29.11.). CoIoT-Empfänger dafür von fest ioBroker auf Multicast umgestellt, damit ioBroker und HA die Klicks parallel bekommen. Getestet. `Shelly_Button` im ioBroker bleibt bis zur Umschaltung der Licht-Gruppe aktiv.
- [x] **Shelly Waschmaschine in HA eingebunden** (29.11.), Sensor „Waschmaschine läuft" hängt an der Leistung des Plus 1PM.
- [x] **Google-Kalender (IoT-Kalender) in HA** — erledigt 29.11.2026, eigenes Google-Cloud-Projekt, App veröffentlicht (sonst läuft die Anmeldung alle 7 Tage ab).
- [x] **Dashboard „Zuhause"** als Standard für alle, Benutzer angelegt (1 Admin, 2 Standard), kiosk-mode für Nicht-Admins — 28.11.2026.
- [ ] **Huawei LUNA2000 (PV/Batterie).** Bleibt vorerst am ioBroker (Node-RED, Modbus TCP). Der Dongle erlaubt praktisch nur eine Modbus-Verbindung — erst mit den PV-Automatisierungen umziehen oder einen Modbus-Proxy davorsetzen.
- [x] ~~**Fronius meldet seit 25.11.2026 keinen Ertrag**~~ (Fehlercode 738) → Schnee auf den Modulen, kein Defekt.
- [ ] **Standort in der HA-App am Handy freigeben**, sonst kennt HA die Anwesenheit nicht (betrifft das Licht nach Einstrahlung).
- [ ] **Bereiche/Räume in HA anlegen** und alle Geräte zuordnen (aktuell fast alles ohne Bereich).
- [ ] **ioBroker-Pi abschalten**, sobald nichts mehr davon abhängt. Läuft auf Raspbian 11 ohne Sicherheitsupdates und ist ausgelastet — nicht mehr aufrüsten.
- [ ] **Defekte Skript-Teile im ioBroker** (bestand schon vorher, unabhängig von HA): zwei Skripte referenzieren `alexa2.0` (existiert nicht), eines `hue.0` (Adapter deaktiviert). Beim Umzug nach HA gleich richtig machen statt reparieren.
- [ ] **Offline-Geräte klären:** Meross Luftraum Lampe / Repeater-Steckdose, Shelly Gen1 Dimmer und 2× Shelly 2.5 „Ersatz". Wieder in Betrieb nehmen (dann in HA übernehmen) oder ausmustern. NAS-Steckdose und Bluetooth-Taster Kinderzimmer 1 gibt es nicht mehr → ausgemustert.
- [ ] **Tapo-Kamerakonto** für RTSP-Live-Bild bei beiden Tapo-Kameras anlegen, falls das Live-Bild in HA nicht lädt.
- [ ] **HA im IoT-VLAN absichern/prüfen.** VM 110 hängt seit 28.11.2026 zusätzlich direkt im IoT-VLAN (bewusste Entscheidung, siehe Migrations-Doku). HAOS hat durch Docker `ip_forward=1` — prüfen, dass HA nicht als Router zwischen VLAN 30 und 178 missbraucht werden kann.
- **Multi-User-Dashboards mit kiosk-mode.** Konzept steht (eigener HA-User pro Person, non-admin, eigenes Default-Dashboard, kiosk-mode für gesperrte Sidebar). Zwei Vorbehalte: Dashboard-Benutzerbeschränkungen verstecken nur, sie schützen nicht — ein Non-Admin kommt per URL trotzdem woanders hin. Und kiosk-mode ist eine Community-Erweiterung, kann bei HA-Updates brechen. **Update 28.11.2026:** HACS gibt es ab HA 2026.11 nicht mehr — Community-Erweiterungen kommen jetzt über den eingebauten Marketplace.

~~**Goodnotes → Synology über WebDAV.**~~ Abgeblasen (Entscheidung 24.08.2026), nicht mehr geplant.

---

## Zu klären, sobald der Server offen ist

- [ ] **BIOS: "Restore After AC Power Loss" aktivieren**, damit der Host nach einem Stromausfall selbst wieder hochfährt. Board ist ein MSI H410M-A PRO (kein Server-Board, kein IPMI/BMC) — deshalb nicht per Fernzugriff möglich, nur direkt am Server. Beim Boot Entf-Taste drücken → BIOS → meist unter *Settings → Advanced → Power Management Setup* → Einstellung "Restore After AC Power Loss" (manchmal "AC Back"/"Power Loss Control") von "Power Off" auf "Power On" stellen, speichern (F10).
- [ ] Modell und Zustand der EMTEC prüfen — 6.764 Betriebsstunden, SMART war sauber. Bleibt als Zweitplatte drin, ist aber kein Verlass mehr.
- [ ] Netzteil: Sliger CX3150a nimmt SFX/SFX-L. Reicht die Leistung für drei zusätzliche Lüfter über SATA-Strom? Bei einem i5-10500 ohne GPU praktisch immer ja.
- [ ] **GTX 1650 steckt bereits im Server**, war in keiner Hardware-Liste dokumentiert und ist an keine VM/keinen Dienst vergeben. Läuft aktuell ungenutzt mit. Entscheidung nötig: drinlassen (kein Problem, zieht nur etwas Leerlauf-Strom) oder ausbauen (einfacher, ein Teil weniger das ausfallen kann — passt besser zum Leitsatz). Nicht Teil des aktuellen Dienste-Plans, also keine GPU-Passthrough-Konfiguration einplanen, ohne dass das separat beschlossen wird.
