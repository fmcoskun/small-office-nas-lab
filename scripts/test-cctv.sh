docker ps --format '{{.Names}}: {{.Status}}'
P=$(awk '/pass:/ {gsub(/"/,"",$2); print $2}' /opt/cctv/nvr.yml)

echo "--- Kayitlar (tamamlanmis son dosya)"
for c in cam1 cam2; do
  f=$(ls -1t /srv/cctv/recordings/$c/*.mp4 | sed -n 2p)
  echo "$c: $(ls /srv/cctv/recordings/$c | wc -l) dosya, son: $(basename "$f")"
  docker exec nvr ffprobe -v error -show_entries stream=codec_name,width,height:format=duration -of default=nw=1 "/recordings/$c/$(basename "$f")"
done

echo "--- Canli izleme"
probe() { docker exec nvr ffprobe -v error -rtsp_transport tcp "$1" >/dev/null 2>&1 && echo "IZIN VAR" || echo "RED"; }
echo "Parola ile: $(probe "rtsp://viewer:$P@127.0.0.1:8560/cam1")"
echo "Parolasiz:  $(probe rtsp://127.0.0.1:8560/cam1)"

echo "--- Dinlenen portlar"
ss -ltnH | awk '{print $4}' | grep -E ':(8554|8555|8560|8888)$'
echo "--- Disk"
df -h /srv/cctv
systemctl is-active cctv-guard.timer
