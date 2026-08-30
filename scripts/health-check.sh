#!/usr/bin/env bash
# Homelab Health-Check.
#
# Läuft am sinnvollsten auf der PBS-VM (192.168.30.14) — nur dort ist
# /mnt/pbs-datastore lokal eingehängt. AdGuard und NPM sind von überall im
# Server-VLAN aus per Netzwerk erreichbar.
#
# Prüft:
#   1. Antwortet AdGuard (192.168.30.13) auf DNS-Anfragen?
#   2. Ist NPM (192.168.30.11) auf dem Admin-Port erreichbar?
#   3. Ist /mnt/pbs-datastore gemountet?
#   4. Ist der jüngste PBS-Snapshot jünger als 48 Stunden?
#      (Backup-Job läuft laut ../docs/Fortschritt.md täglich um 02:00 —
#      48h Puffer fängt einen einzelnen ausgefallenen Lauf ab, ohne bei
#      jeder kleinen Zeitverschiebung sofort Alarm zu schlagen.)
#
# Exit-Code ist eine Bitmaske, damit auch mehrere gleichzeitige Probleme im
# einzelnen Rückgabewert erkennbar bleiben (Werte addieren sich):
#   0  = alles OK
#   1  = AdGuard antwortet nicht (oder Rewrite *.aitzets.com zeigt falsch)
#   2  = NPM nicht erreichbar
#   4  = /mnt/pbs-datastore nicht gemountet
#   8  = letzter Snapshot fehlt oder ist älter als 48h
# Beispiel: 6 bedeutet NPM down UND Mount fehlt gleichzeitig.
# Wichtig: Fehlt der Mount (4), wird Check 4 nur übersprungen, nicht separat
# als "8" mitgezählt — 4 impliziert dann automatisch, dass der Snapshot-Status
# unbekannt ist, es wird nichts behauptet, was gar nicht geprüft wurde.

set -euo pipefail

ADGUARD_IP="192.168.30.13"
NPM_IP="192.168.30.11"
NPM_ADMIN_PORT="81"
PBS_MOUNT="/mnt/pbs-datastore"
MAX_SNAPSHOT_AGE_HOURS=48

EXIT_CODE=0

echo "== Homelab Health-Check =="

# --- 1. AdGuard: antwortet DNS UND stimmt der Rewrite noch? ---
# Nicht nur auf irgendeine Antwort prüfen, sondern gegen den erwarteten
# Rewrite-Ziel-Wert (siehe configs/adguard-dns.yaml, ../docs/Zielzustand.md).
# Der wahrscheinlichere Fehlerfall ist nicht "AdGuard tot", sondern "AdGuard
# lebt, aber der Rewrite ist weg" — das würde eine reine
# Leer-Antwort-Prüfung nicht erkennen.
NPM_REWRITE_TARGET="192.168.30.11"
echo -n "[1/4] AdGuard DNS (${ADGUARD_IP})... "
ANSWER=$(dig +short +time=2 +tries=1 "@${ADGUARD_IP}" ha.aitzets.com A 2>/dev/null) || true
if [[ "$ANSWER" == "$NPM_REWRITE_TARGET" ]]; then
  echo "OK ($ANSWER)"
elif [[ -n "$ANSWER" ]]; then
  echo "FEHLER — antwortet, aber Rewrite zeigt auf ${ANSWER} statt ${NPM_REWRITE_TARGET}"
  EXIT_CODE=$((EXIT_CODE + 1))
else
  echo "FEHLER — keine Antwort"
  EXIT_CODE=$((EXIT_CODE + 1))
fi

# --- 2. NPM: Admin-Port erreichbar? (reines Bash, kein curl nötig) ---
echo -n "[2/4] NPM erreichbar (${NPM_IP}:${NPM_ADMIN_PORT})... "
if timeout 3 bash -c "exec 3<>/dev/tcp/${NPM_IP}/${NPM_ADMIN_PORT}" 2>/dev/null; then
  echo "OK"
else
  echo "FEHLER — Port nicht erreichbar"
  EXIT_CODE=$((EXIT_CODE + 2))
fi

# --- 3. PBS-Datastore gemountet? ---
echo -n "[3/4] ${PBS_MOUNT} gemountet... "
if mountpoint -q "$PBS_MOUNT"; then
  echo "OK"
  MOUNT_OK=1
else
  echo "FEHLER — nicht gemountet"
  EXIT_CODE=$((EXIT_CODE + 4))
  MOUNT_OK=0
fi

# --- 4. Jüngster Snapshot jünger als 48h? ---
# PBS legt Snapshots unter <datastore>/<typ>/<id>/<ISO-Zeitstempel>Z ab
# (z.B. ct/100/2026-08-24T02:00:00Z) — direkt im Dateisystem geprüft statt
# über ein CLI-Kommando, das ist robuster gegen Versionsunterschiede.
echo -n "[4/4] Letzter PBS-Snapshot < ${MAX_SNAPSHOT_AGE_HOURS}h... "
if [[ "$MOUNT_OK" -eq 1 ]]; then
  NEWEST=$(find "$PBS_MOUNT" -mindepth 3 -maxdepth 3 -type d -regextype posix-extended \
    -regex '.*/[0-9]{4}-[0-9]{2}-[0-9]{2}T[0-9]{2}:[0-9]{2}:[0-9]{2}Z' \
    -printf '%T@\n' 2>/dev/null | sort -rn | head -1) || true

  if [[ -z "${NEWEST:-}" ]]; then
    echo "FEHLER — kein Snapshot gefunden"
    EXIT_CODE=$((EXIT_CODE + 8))
  else
    NOW=$(date +%s)
    AGE_HOURS=$(( (NOW - ${NEWEST%.*}) / 3600 ))
    if (( AGE_HOURS <= MAX_SNAPSHOT_AGE_HOURS )); then
      echo "OK (${AGE_HOURS}h alt)"
    else
      echo "FEHLER — ${AGE_HOURS}h alt"
      EXIT_CODE=$((EXIT_CODE + 8))
    fi
  fi
else
  # Kein zusätzliches "+8" hier — der fehlende Mount ist bereits über Check 3
  # (Bit 4) im Exit-Code erfasst. Ein zweites Bit zu setzen würde behaupten,
  # der Snapshot sei geprüft und zu alt, obwohl er gar nicht geprüft wurde.
  echo "übersprungen (Mount fehlt bereits, siehe Check 3 — Bit 4 deckt das ab)"
fi

echo "== Ergebnis: Exit-Code ${EXIT_CODE} =="
exit "$EXIT_CODE"
