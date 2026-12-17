# PW dizisi calistirma sirasinda disaridan gelir
T=$(mktemp -d); trap 'rm -rf "$T"' EXIT
for u in "${!PW[@]}"; do printf 'username = %s\npassword = %s\n' "$u" "${PW[$u]}" > "$T/$u"; done
echo "test" > "$T/file.txt"
smb() { local u=$1 s=$2 c=$3; shift 3; smbclient "//127.0.0.1/$s" -A "$T/$u" "$@" -c "$c" </dev/null; }

for u in staff1 acct1 manager1; do
  for s in shared accounting management; do
    r=-; w=-; f="smb-test-$u.txt"
    smb $u $s ls >/dev/null 2>&1 && r=R
    smb $u $s "put $T/file.txt $f" >/dev/null 2>&1
    sudo test -e "/srv/nas/$s/$f" && { w=W; sudo rm -f "/srv/nas/$s/$f"; }
    printf '%-9s %-11s %s%s\n' "$u" "$s" "$r" "$w"
  done
done

echo "--- Reddedilmesi gerekenler"
smbclient //127.0.0.1/shared -N -c ls </dev/null >/dev/null 2>&1 && echo "Parolasiz: IZIN VAR" || echo "Parolasiz: RED"
smb staff1 shared ls --option='client max protocol=SMB2_10' >/dev/null 2>&1 && echo "Eski SMB2: IZIN VAR" || echo "Eski SMB2: RED"

echo "--- Tasima: 0600 izinli eski dosya mv ile shared'a"
F=/srv/nas/shared/legacy.txt
get() { rm -f "$T/out"; smb staff1 shared "get legacy.txt $T/out" >/dev/null 2>&1; [ -s "$T/out" ] && echo "IZIN VAR" || echo "RED"; }
echo "eski veri" | sudo tee /tmp/legacy.txt >/dev/null
sudo chown acct1:acct1 /tmp/legacy.txt; sudo chmod 600 /tmp/legacy.txt
sudo mv /tmp/legacy.txt $F
echo "Tasimadan sonra staff1 okuma: $(get)"
sudo chgrp nas-staff $F; sudo chmod 660 $F
echo "Duzeltmeden sonra staff1 okuma: $(get)"
sudo rm -f $F
