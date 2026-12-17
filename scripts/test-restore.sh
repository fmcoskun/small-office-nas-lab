export RESTIC_REPOSITORY=/mnt/backup/repo RESTIC_CACHE_DIR=/var/cache/restic
export RESTIC_PASSWORD_FILE=/etc/nas-backup/restic-password
R=/srv/nas; T=$(mktemp -d /var/tmp/restore.XXXX); trap 'rm -rf "$T"' EXIT
D=$T/data/srv/nas/.snapshots/backup

restic snapshots
restic check --read-data
restic restore latest --target "$T/data" --verify

echo "--- Canli veri ile karsilastirma"
for s in shared accounting management; do
  for side in live restored; do
    [ $side = live ] && p=$R/$s || p=$D/$s
    ( cd "$p" && find . -type f -print0 | sort -z | xargs -0 sha256sum ) > "$T/$side.sum"
    ( cd "$p" && find . -print0 | sort -z | xargs -0 getfacl -n ) > "$T/$side.acl"
  done
  n=$(wc -l < "$T/live.sum")
  cmp -s "$T/live.sum" "$T/restored.sum" && c=AYNI || c=FARKLI
  cmp -s "$T/live.acl" "$T/restored.acl" && a=AYNI || a=FARKLI
  echo "$s: $n dosya, icerik $c, izinler $a"
done

echo "--- Yanlislikla silme, Btrfs snapshot'tan donus"
F=accounting/invoices-2026-01.csv
before=$(sha256sum < $R/$F)
rm $R/$F
last=$(ls -1d $R/.snapshots/20* | tail -1)
cp -a "$last/$F" "$R/$F"
[ "$before" = "$(sha256sum < $R/$F)" ] && echo "Dosya geri geldi: AYNI" || echo "SORUN VAR"

echo "--- Yedek parolasi kaybolursa"
echo yanlis > "$T/wrong"
restic --password-file "$T/wrong" snapshots >/dev/null 2>&1 && echo "Yanlis parola: ACILDI" || echo "Yanlis parola: ACILAMADI"
