# Paylasim diski ve RAID1 uyarilarini gercek ariza ile dene
trap 'mountpoint -q /srv/nas || mount /srv/nas; systemctl start smbd' EXIT
t=$(date '+%F %T')
wait_for() { for i in $(seq 30); do journalctl --since "$t" -u nas-health --no-pager -o cat | grep -q "$1" && return 0; sleep 5; done; echo "ZAMAN ASIMI: $1"; }

echo "=== 1. Paylasim diski baglantisi kopuyor"
systemctl stop smbd; umount /srv/nas
wait_for "gonderildi: NAS paylasimlari"
mount /srv/nas; systemctl start smbd
wait_for "gonderildi: Duzeldi: NAS paylasimlari"

echo "=== 2. Ikinci diskte sessiz bozulma"
F=/srv/nas/shared/photo-8.bin; D=$(readlink -f /dev/disk/by-id/virtio-data3)
L=$(filefrag -v $F | awk '$1=="0:" {gsub(/\.\./,"",$4); print $4}')
P=$(btrfs-map-logical -l $((L*4096)) -b 4096 $D | awk -v d="$D" '$0 ~ d {for(i=1;i<=NF;i++) if($i=="physical") print $(i+1)}' | head -1)
head -c 4096 /dev/urandom | dd of=$D bs=4096 seek=$((P/4096)) oflag=direct conv=notrunc status=none
echo 3 > /proc/sys/vm/drop_caches
for i in 1 2 3 4 5 6; do cat $F >/dev/null; echo 3 > /proc/sys/vm/drop_caches; done
btrfs device stats /srv/nas | grep -v ' 0$'
wait_for "gonderildi: RAID1"
btrfs scrub start -B /srv/nas | grep -i 'error summary'
btrfs device stats -z /srv/nas >/dev/null
wait_for "gonderildi: Duzeldi: RAID1"
journalctl --since "$t" -u nas-health --no-pager -o cat | grep -E 'gonderildi|atlandi|curl'
