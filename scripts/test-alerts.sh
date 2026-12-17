trap 'mountpoint -q /mnt/backup || mount /mnt/backup; docker start cam1 >/dev/null' EXIT
t=$(date '+%F %T')
umount /mnt/backup
systemctl start nas-backup 2>/dev/null
mount /mnt/backup
docker stop cam1 >/dev/null; sleep 240
docker start cam1 >/dev/null; sleep 120
journalctl --since "$t" --no-pager -o short-iso | grep -oE 'gonderildi: .*|atlandi.*|curl: .*'
