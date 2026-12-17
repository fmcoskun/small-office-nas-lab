cd /srv/nas
find accounting management shared -type f ! -name 'load*' -print0 | sort -z | xargs -0 sha256sum > /root/manifest.sha256
echo "Kontrol listesi: $(wc -l < /root/manifest.sha256) dosya"
echo "3 GB yaziliyor, bekle..."
head -c 3G /dev/urandom > shared/load1.bin
sync
systemd-run --quiet --unit=load-writer sh -c 'head -c 2G /dev/urandom > /srv/nas/shared/load2.bin'
systemctl start --no-block nas-backup
until pgrep -x restic >/dev/null; do sleep 0.2; done
sleep 3
echo ">>> SIMDI KES <<<"
