#!/bin/bash
# KVM sunucusunda calisan bekci: nas-lab VM'si durursa ya da dosya paylasimina
# ulasilamazsa telefona bir kez bildirir, duzelince haber verir.
# VM'nin kendi uyarilari VM kapaliyken gidemez; bu betik o boslugu kapatir.
set -u
IP=192.168.122.50
S=${XDG_STATE_HOME:-$HOME/.local/state}/nas-watch; mkdir -p "$S"
TOPIC=$(cat "$HOME/.config/nas-watch/topic")

send() { curl -fsS -m 20 --retry 3 -H 'Title: NAS lab (sunucu)' -d "$1" "https://ntfy.sh/$TOPIC" >/dev/null && echo "gonderildi: $1"; }
check() {               # anahtar, mesaj, sorun var mi (0/1)
  local f=$S/$1.down
  if [ "$3" = 1 ]; then
    [ -e "$f" ] || { send "$2" && touch "$f"; }
  elif [ -e "$f" ]; then
    send "Duzeldi: $2" && rm -f "$f"
  fi
}
# virsh yerine ag: kullanici servisi libvirt soketine erisemeyebilir, ping her yerde calisir
vm_down()  { ! ping -c 2 -W 2 $IP >/dev/null 2>&1; }
smb_down() { ! timeout 5 bash -c "</dev/tcp/$IP/445" 2>/dev/null; }

# Kisa bir yeniden baslatma bos uyari uretmesin: sorun varsa 60 sn sonra tekrar bak
v=0; vm_down && { sleep 60; vm_down && v=1; }
check vm "nas-lab sanal makinesi yanit vermiyor" $v
if [ $v = 0 ]; then
  s=0; smb_down && { sleep 60; smb_down && s=1; }
  check smb "nas-lab dosya paylasimina (SMB) ulasilamiyor" $s
fi
exit 0
