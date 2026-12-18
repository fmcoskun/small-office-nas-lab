#!/bin/bash
# Paylasim diski bagli degilse veya RAID1 eksik ya da hataliysa bir kez bildir, duzelince haber ver
set -u
S=/run/nas-notify
mkdir -p $S
check() { # anahtar, mesaj, sorun (0 yok, 1 var)
  local f=$S/$1.down
  if [ "$3" = 1 ]; then
    [ -e "$f" ] || { nas-notify "$2" && touch "$f"; }
  elif [ -e "$f" ]; then
    nas-notify "Duzeldi: $2" && rm -f "$f"
  fi
}
m=0; mountpoint -q /srv/nas || m=1
check nas-mount "NAS paylasimlari bagli degil, dosyalara erisilemiyor" $m
r=0
if [ $m = 0 ]; then
  btrfs filesystem show /srv/nas | grep -qi missing && r=1
  btrfs device stats --check /srv/nas >/dev/null || r=1
fi
check nas-raid "RAID1 diskinde sorun var: eksik disk veya okuma hatasi" $r
exit 0
