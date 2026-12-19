#!/bin/bash
# OptiPlex'ten calistirilir: bash host/install.sh KULLANICI@SUNUCU
# Bekciyi sunucuya kullanici servisi olarak kurar (sudo gerekmez, loginctl linger acik olmali).
set -euo pipefail
H=${1:?Kullanim: bash host/install.sh KULLANICI@SUNUCU}
cd "$(dirname "$0")"
TOPIC=$(awk -F'"' '/ntfy_topic/ {print $2}' "$HOME/.config/nas-lab/ntfy.yml")
[ -n "$TOPIC" ] || { echo "ntfy_topic bulunamadi" >&2; exit 1; }
ssh "$H" 'mkdir -p ~/.local/bin ~/.config/systemd/user ~/.config/nas-watch && chmod 700 ~/.config/nas-watch'
scp -q nas-watch.sh "$H":.local/bin/nas-watch
scp -q nas-watch.service nas-watch.timer "$H":.config/systemd/user/
printf '%s\n' "$TOPIC" | ssh "$H" 'umask 077; cat > ~/.config/nas-watch/topic; chmod 755 ~/.local/bin/nas-watch
  systemctl --user daemon-reload && systemctl --user enable --now nas-watch.timer'
ssh "$H" 'systemctl --user list-timers nas-watch.timer --no-pager | head -2'
