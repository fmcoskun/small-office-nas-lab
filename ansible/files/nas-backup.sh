#!/bin/bash
# Snapshot al, restic ile yedekle, eskileri temizle, depoyu kontrol et
set -euo pipefail
export RESTIC_REPOSITORY=/mnt/backup/repo
export RESTIC_PASSWORD_FILE=/etc/nas-backup/restic-password
export RESTIC_CACHE_DIR=/var/cache/restic

NAS=/srv/nas
SNAP=$NAS/.snapshots
WORK=$SNAP/backup
SHARES="shared accounting management"
KEEP=7

# Disk bagli degilse sistem diskine yazma, hata ver
for m in "$NAS" /mnt/backup; do
  mountpoint -q "$m" || { echo "HATA: $m bagli degil" >&2; exit 1; }
done

exec 9>/run/nas-backup.lock
flock -n 9 || { echo "HATA: baska bir yedek calisiyor" >&2; exit 1; }
# Elektrik kesintisinden kalan sahipsiz kilidi temizle
restic unlock

cleanup() {
  for s in $SHARES; do
    if [ -d "$WORK/$s" ]; then btrfs subvolume delete "$WORK/$s" >/dev/null; fi
  done
}
trap cleanup EXIT

install -d -m 0700 "$SNAP"
TS=$(date +%Y%m%d-%H%M%S)
mkdir -p "$WORK" "$SNAP/$TS"
cleanup

for s in $SHARES; do
  btrfs subvolume snapshot -r "$NAS/$s" "$SNAP/$TS/$s" >/dev/null
  btrfs subvolume snapshot -r "$NAS/$s" "$WORK/$s" >/dev/null
done

restic backup --tag daily "$WORK/shared" "$WORK/accounting" "$WORK/management"
restic forget --tag daily --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune
restic check --read-data-subset=5%

# Yalniz son $KEEP yerel snapshot kalsin
ls -1d "$SNAP"/20* | head -n -"$KEEP" | while read -r old; do
  for s in $SHARES; do
    if [ -d "$old/$s" ]; then btrfs subvolume delete "$old/$s" >/dev/null; fi
  done
  rmdir "$old"
done
echo "TAMAM: $TS"

# Olu adam anahtari: adres tanimliysa disaridaki izleme servisine "bitti" de.
# Sinyal gelmezse uyariyi o servis gonderir. Gonderilemezse yedek yine basarili sayilir.
HC=/etc/nas-backup/healthcheck-url
if [ -s "$HC" ]; then
  curl -fsS -m 10 --retry 3 -o /dev/null "$(cat "$HC")" || echo "UYARI: olu adam sinyali gonderilemedi" >&2
fi
