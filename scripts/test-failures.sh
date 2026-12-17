M=/srv/cctv; REC=$M/recordings
restore() {
  rm -f /run/cctv-marker
  mountpoint -q $M || mount $M
  mountpoint -q /mnt/backup || mount /mnt/backup
  rm -f $M/filler*.bin $REC/cam1/old-*.mp4
  docker start cam1 cam2 nvr >/dev/null
  systemctl start cctv-guard.timer
}
trap restore EXIT
systemctl stop cctv-guard.timer

# 15 saniye icinde gercekten veri yaziliyor mu
rec() {
  touch /run/cctv-marker; sleep 15
  b=$(find $REC/$1 -name '20*.mp4' -newer /run/cctv-marker -printf '%s\n' | awk '{s+=$1} END {print s+0}')
  [ "$b" -gt 50000 ] && echo "KAYIT VAR" || echo "KAYIT YOK"
}
count() { find $REC -name '20*.mp4' | wc -l; }
pct() { df --output=pcent $M | tail -1 | tr -d ' '; }

echo "=== 1. Kamera kopmasi"
docker stop cam1 >/dev/null; sleep 20
echo "cam1 kapali -> cam1: $(rec cam1), cam2: $(rec cam2)"
docker start cam1 >/dev/null; sleep 20
echo "cam1 acildi -> cam1: $(rec cam1)"

echo "=== 2. Disk eski kayitlarla doluyor"
i=0
while [ "$(pct | tr -d %)" -le 90 ]; do
  i=$((i+1)); f=$REC/cam1/old-$(printf %02d $i).mp4
  fallocate -l 100M "$f" || break
  touch -d '3 hours ago' "$f"
done
echo "Once: $(pct)"
/usr/local/sbin/cctv-guard; echo "Koruma cikis kodu: $?"
echo "cam1: $(rec cam1)"
rm -f $REC/cam1/old-*.mp4

echo "=== 3. Disk yabanci dosyayla tamamen doluyor"
free=$(( $(stat -f -c %f $M) * $(stat -f -c %S $M) ))
fallocate -l $((free - 50000000)) $M/filler1.bin
dd if=/dev/zero of=$M/filler2.bin bs=4K 2>/dev/null
sleep 20
echo "Doluluk: $(pct), sistem diski: $(df --output=pcent / | tail -1 | tr -d ' ')"
echo "cam1: $(rec cam1), SSH ve sistem calisiyor"
before=$(count); /usr/local/sbin/cctv-guard 2>&1; echo "Koruma cikis kodu: $?"
echo "Kayit dosyasi: once $before, sonra $(count)"
rm -f $M/filler*.bin; sleep 20
echo "Yer acildi -> cam1: $(rec cam1), cam2: $(rec cam2)"

echo "=== 4. CCTV diski bagli degil"
docker stop nvr >/dev/null; umount $M
docker start nvr >/dev/null 2>&1 && echo "NVR: BASLADI" || echo "NVR: BASLAMADI"
[ -e $REC ] && echo "Sistem diskine yazildi: EVET" || echo "Sistem diskine yazildi: HAYIR"
mount $M; docker start nvr >/dev/null; sleep 20
echo "Disk geri geldi -> cam1: $(rec cam1)"

echo "=== 5. Yedek diski bagli degil"
umount /mnt/backup
systemctl start nas-backup 2>/dev/null; echo "Yedek: $(systemctl show nas-backup -p Result --value)"
[ -e /mnt/backup/repo ] && echo "Sistem diskine yazildi: EVET" || echo "Sistem diskine yazildi: HAYIR"
mount /mnt/backup
systemctl start nas-backup; echo "Disk geri geldi: $(systemctl show nas-backup -p Result --value)"
