# Proxmox Backup Server — Datastore & Backup-Job

Bereinigtes Beispiel ohne Secrets/Tokens/echte Hostnamen. Kontext: [`../docs/Fortschritt.md`](../docs/Fortschritt.md) (Eintrag 24.08.2026).

## Datastore auf einer iSCSI-LUN (statt NFS)

Nach einem gescheiterten NFS-Anlauf (Synology erlaubt NFS-Schreibzugriff strukturell nur für echte Benutzerkonten, nicht für den `backup`-System-User) auf eine iSCSI-LUN umgestellt. Im PBS-Gast erscheint die LUN als stinknormale lokale Disk:

```bash
# In der PBS-VM, nachdem die iSCSI-LUN als /dev/sdb sichtbar ist:
mkfs.ext4 -L pbs-datastore /dev/sdb
mount /dev/sdb /mnt/pbs-datastore   # danach dauerhaft per UUID in /etc/fstab
chown backup:backup /mnt/pbs-datastore

# Wichtig: non-root-Schreibzugriff VOR dem Anlegen der Datastore verifizieren
su backup -s /bin/bash -c 'touch /mnt/pbs-datastore/testfile && echo OK && rm /mnt/pbs-datastore/testfile'
```

## Datastore & Verify-Job (PBS-Shell)

```bash
proxmox-backup-manager user generate-token root@pam proxmoxve --comment "Proxmox VE storage integration"
proxmox-backup-manager acl update /datastore/nas-backups DatastoreAdmin --auth-id 'root@pam!proxmoxve'
proxmox-backup-manager cert info | grep -i fingerprint
```

Datastore-Retention (GFS — Grandfather-Father-Son), auf Datastore-Ebene gesetzt statt im Job, damit der Job als Fallback automatisch mitzieht:

| Ebene | Aufbewahrung |
|---|---|
| Täglich | 7 Tage |
| Wöchentlich | 2–3 Wochen |
| Monatlich | 6 Monate |
| Jährlich | unbegrenzt |

Verify-Job: Schedule täglich, "Skip Verified" aktiv, "Re-Verify After" 30 Tage — so werden nur neue oder ablaufende Snapshots tatsächlich neu geprüft, nicht jeden Tag der komplette Datastore.

## Backup-Job (Proxmox VE)

- Storage: PBS-Datastore
- Gäste: alle produktiven LXC/VMs — der PBS-Gast selbst wird bewusst **nicht** mit gesichert
- Zeitplan: täglich, nachts
- Retention im Job-Dialog **leer lassen**, damit die Datastore-GFS-Einstellung greift (vermeidet doppelte, potenziell widersprüchliche Konfiguration)

## Restore-Test

Restore grundsätzlich auf eine neue, freie Gast-ID und **ohne** automatischen Start testen, wenn der Originalgast noch läuft (z. B. bei einem DNS-Dienst, um keinen IP-Konflikt zu riskieren):

Datacenter → Storage → PBS-Storage → Backups → Restore → neue ID, "Start after restore" deaktiviert.
