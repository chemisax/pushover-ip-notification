#!/usr/bin/env bash
# Installs the script and systemd unit. Run with sudo.
set -euo pipefail
cd "$(dirname "$0")"

install -m 755 notify-ip.sh /usr/local/bin/notify-ip.sh
install -m 644 pushover-ip.service /etc/systemd/system/pushover-ip.service

if [[ ! -f /etc/pushover-ip.env ]]; then
  install -m 600 .env.example /etc/pushover-ip.env
  echo "Created /etc/pushover-ip.env - edit it and add your Pushover token and user key."
fi

systemctl daemon-reload
systemctl enable pushover-ip.service
echo "Installed. Test with: sudo systemctl start pushover-ip.service"
