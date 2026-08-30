#!/usr/bin/env bash
# PBS: Prune- (GFS-Retention) und Verify-Job für die Datastore "nas-backups"
# als proxmox-backup-manager-Befehle statt nur als Web-UI-Beschreibung.
#
# ACHTUNG: Auf dem echten PBS (VM 111, 192.168.30.14) wurde das ursprünglich
# über die Web-Oberfläche eingerichtet (siehe ../docs/Fortschritt.md,
# Eintrag 24.08.2026), nicht über exakt diese Befehle. Die Werte (Datastore-
# Name, Retention-Zahlen, Verify-Einstellungen) sind real und entsprechen dem
# aktuellen Stand. Das Grundgerüst der Befehle (`create <id> --store <string>
# --schedule <calendar-event>`) ist am 30.08.2026 gegen die echte Usage-
# Ausgabe von `proxmox-backup-manager prune-job` / `verify-job` auf dem PBS
# geprüft und bestätigt — die einzelnen Options-Flags (--keep-daily,
# --ignore-verified, --outdated-after) sind nicht Zeile für Zeile gegen
# `--help`-Output verifiziert, vor dem echten Ausführen also nochmal kurz
# gegenlesen.

set -euo pipefail

DATASTORE="nas-backups"

# --- Prune: GFS-Retention (Grandfather-Father-Son) ---
# Täglich 7, wöchentlich 3, monatlich 6 — keep-yearly bewusst nicht gesetzt
# (unbegrenzt), siehe ../docs/Fortschritt.md.
proxmox-backup-manager prune-job create prune-nas-backups \
  --store "$DATASTORE" \
  --schedule "daily" \
  --keep-daily 7 \
  --keep-weekly 3 \
  --keep-monthly 6

# --- Verify: täglich, bereits geprüfte Snapshots überspringen ---
# Re-Verify nach 30 Tagen, damit nicht jeden Tag der komplette Datastore neu
# geprüft wird, sondern nur neue oder ablaufende Snapshots.
proxmox-backup-manager verify-job create verify-nas-backups \
  --store "$DATASTORE" \
  --schedule "daily" \
  --ignore-verified true \
  --outdated-after 30
