#!/bin/bash
# Disk %85'i gecerse %80'e inene kadar en eski kayitlari sil
set -u
MNT=/srv/cctv; HIGH=85; LOW=80
mountpoint -q $MNT || { echo "HATA: $MNT bagli degil" >&2; exit 1; }
usage() { df --output=pcent $MNT | tail -1 | tr -dc 0-9; }
[ "$(usage)" -le $HIGH ] && exit 0

# Son 2 dakikada yazilan dosyaya dokunma
mapfile -t files < <(find $MNT/recordings -name '*.mp4' -mmin +2 -printf '%T@ %p\n' | sort -n | cut -d' ' -f2-)
n=0
for f in "${files[@]}"; do
  [ "$(usage)" -le $LOW ] && break
  rm -f "$f"; n=$((n+1))
done
echo "$n eski kayit silindi, doluluk %$(usage)"
[ "$(usage)" -le $HIGH ] || { echo "HATA: disk hala dolu" >&2; exit 1; }
