export RESTIC_REPOSITORY=/mnt/backup/repo RESTIC_CACHE_DIR=/var/cache/restic
export RESTIC_PASSWORD_FILE=/etc/nas-backup/restic-password
REC=/srv/cctv/recordings
boot=$(awk '/^btime/ {print $2}' /proc/stat)

echo "=== 1. Kesilen yedegin son satirlari"
journalctl -b -1 -u nas-backup --no-pager -o cat | tail -2
echo "Geride kalan restic kilidi: $(ls /mnt/backup/repo/locks | wc -l)"

echo "=== 2. Servisler kendiliginden acildi mi"
for m in /srv/nas /mnt/backup /srv/cctv; do mountpoint -q $m && echo "$m: BAGLI" || echo "$m: BAGLI DEGIL"; done
for s in smbd docker fail2ban nas-backup.timer cctv-guard.timer; do echo "$s: $(systemctl is-active $s)"; done
docker ps --format '{{.Names}}: {{.Status}}'

echo "=== 3. Dosya butunlugu"
cd /srv/nas && sha256sum -c --quiet /root/manifest.sha256 && echo "$(wc -l < /root/manifest.sha256) dosya: SAGLAM"
btrfs scrub start -B /srv/nas | grep -Ei 'error|status'
btrfs device stats /srv/nas | awk '$2 != 0 {bad=1; print} END {if (!bad) print "Disk hata sayaclari: 0"}'

echo "=== 4. Kesinti anindaki kayitlar"
for c in cam1 cam2; do
  find $REC/$c -name '20*.mp4' ! -newermt "@$boot" -printf '%T@ %f\n' | sort -n | tail -2 | cut -d' ' -f2 | while read -r f; do
    d=$(docker exec nvr ffprobe -v error -show_entries format=duration -of csv=p=0 "/recordings/$c/$f" </dev/null 2>&1 | tail -1)
    echo "$c $f: $(stat -c %s "$REC/$c/$f") bayt, sure: $d"
  done
  echo "$c su an: $(find $REC/$c -name '20*.mp4' -size +0 -newermt '-10 seconds' | grep -q . && echo KAYIT VAR || echo KAYIT YOK)"
done

echo "=== 5. Sonraki yedek, elle mudahale etmeden"
systemctl start nas-backup 2>/dev/null
echo "Sonuc: $(systemctl show nas-backup -p Result --value)"
journalctl -b -u nas-backup --no-pager -o cat | tail -12
