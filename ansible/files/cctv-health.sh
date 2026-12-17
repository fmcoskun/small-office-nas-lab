#!/bin/bash
# Son 2 dakikada kayit yazmayan kamerayi bir kez bildir, duzelince haber ver
set -u
MNT=/srv/cctv; S=/run/nas-notify
mkdir -p $S
mountpoint -q $MNT || { nas-notify "CCTV diski bagli degil" cctv-disk; exit 1; }
for d in $MNT/recordings/*/; do
  c=$(basename "$d"); down=$S/$c.down
  if [ -n "$(find "$d" -name '*.mp4' -size +0 -mmin -2 | head -1)" ]; then
    if [ -e "$down" ]; then nas-notify "$c yeniden kayit yapiyor" && rm -f "$down"; fi
  elif [ ! -e "$down" ]; then
    nas-notify "$c kayit yapmiyor" && touch "$down"
  fi
done
exit 0
