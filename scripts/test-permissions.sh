#!/bin/bash
# Her kullanici icin gercek okuma ve yazma denemesi
R=/srv/nas
for u in staff1 acct1 manager1; do
  for s in shared accounting management; do
    r=-; w=-; f="$R/$s/.test-$u"
    sudo -u "$u" ls "$R/$s" </dev/null >/dev/null 2>&1 && r=R
    sudo -u "$u" touch "$f" </dev/null 2>/dev/null && { w=W; sudo rm -f "$f"; }
    printf '%-9s %-11s %s%s\n' "$u" "$s" "$r" "$w"
  done
done

echo "--- Yeni dosya izinleri devraliyor mu"
f=$R/accounting/inherit-test.txt
sudo -u acct1 touch "$f" </dev/null
sudo -u manager1 cat "$f" </dev/null >/dev/null 2>&1 && echo "manager1 okuma: IZIN VAR" || echo "manager1 okuma: RED"
sudo -u manager1 touch "$f" </dev/null 2>/dev/null && echo "manager1 yazma: IZIN VAR" || echo "manager1 yazma: RED"
sudo getfacl -p "$f"
sudo rm -f "$f"

echo "--- RAID1"
sudo btrfs filesystem df $R
findmnt $R
