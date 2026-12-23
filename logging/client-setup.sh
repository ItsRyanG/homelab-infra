#!/usr/bin/env bash
# Ship this host's journal to VictoriaLogs. Run as root on Proxmox, Debian or
# Rocky:  ssh root@<host> 'bash -s' < logging/client-setup.sh
set -euo pipefail

url="${LOG_URL:-http://192.168.2.82:9428/insert/journald}"

if command -v apt-get >/dev/null; then
  # Proxmox without a subscription fails on its enterprise repos; the package
  # comes from Debian, so carry on.
  apt-get update -qq || echo "warning: some repositories failed to update" >&2
  apt-get install -y -qq systemd-journal-remote
else
  dnf install -y -q systemd-journal-remote
fi

mkdir -p /etc/systemd/journal-upload.conf.d /etc/systemd/system/systemd-journal-upload.service.d
printf '[Upload]\nURL=%s\n' "$url" > /etc/systemd/journal-upload.conf.d/victorialogs.conf
# Keep retrying through log server restarts instead of hitting the start limit.
printf '[Unit]\nStartLimitIntervalSec=0\n[Service]\nRestart=always\nRestartSec=30\n' \
  > /etc/systemd/system/systemd-journal-upload.service.d/restart.conf

systemctl daemon-reload
systemctl enable systemd-journal-upload
systemctl restart systemd-journal-upload
sleep 5
systemctl is-active systemd-journal-upload
