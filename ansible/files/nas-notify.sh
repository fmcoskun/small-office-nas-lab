#!/bin/bash
# Kullanim: nas-notify MESAJ [ANAHTAR]
# ANAHTAR verilirse ayni uyari saatte en fazla bir kez gider
set -u
msg=$1; key=${2:-}; S=/run/nas-notify
mkdir -p $S
if [ -n "$key" ] && [ -n "$(find $S -name "$key.sent" -mmin -60)" ]; then
  echo "atlandi (son 1 saatte gonderildi): $msg"; exit 0
fi
curl -fsS -m 20 --retry 3 -H 'Title: NAS lab' -d "$msg" \
  "https://ntfy.sh/$(cat /etc/nas-notify/topic)" >/dev/null || exit 1
if [ -n "$key" ]; then touch "$S/$key.sent"; fi
echo "gonderildi: $msg"
