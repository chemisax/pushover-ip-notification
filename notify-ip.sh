#!/usr/bin/env bash
# Sends a Pushover notification listing this machine's local IPv4 addresses.
# Intended to run once at boot (see pushover-ip.service).
#
# Required env: PUSHOVER_TOKEN, PUSHOVER_USER
# Optional env:
#   MACHINE_NAME     Name shown in the notification (default: system hostname)
#   SSH_USER         If set, adds an "ssh user@ip" hint (default: none)
#   EXCLUDE_IFACES   Regex of interfaces to skip (default: docker/veth/bridge/virbr)
#   WAIT_SECONDS     How long to wait for an address at boot (default: 60)
#   SEND_RETRIES     Attempts to reach Pushover (default: 5)

set -euo pipefail

: "${PUSHOVER_TOKEN:?PUSHOVER_TOKEN is not set}"
: "${PUSHOVER_USER:?PUSHOVER_USER is not set}"

MACHINE_NAME="${MACHINE_NAME:-$(hostname)}"
EXCLUDE_IFACES="${EXCLUDE_IFACES:-^(docker|veth|br-|virbr)}"
WAIT_SECONDS="${WAIT_SECONDS:-60}"
SEND_RETRIES="${SEND_RETRIES:-5}"

# Prints "iface ip" per line for global-scope IPv4 addresses.
list_addrs() {
  ip -4 -o addr show scope global \
    | awk '{split($4, a, "/"); print $2, a[1]}' \
    | grep -Ev "$EXCLUDE_IFACES" || true
}

# At boot DHCP may not have finished yet, so wait for at least one address.
addrs=""
for ((i = 0; i < WAIT_SECONDS; i++)); do
  addrs="$(list_addrs)"
  [[ -n "$addrs" ]] && break
  sleep 1
done

if [[ -z "$addrs" ]]; then
  message="No IP addresses found after ${WAIT_SECONDS}s."
else
  message="$(while read -r iface ip; do
    if [[ -n "${SSH_USER:-}" ]]; then
      echo "$iface: $ip  (ssh ${SSH_USER}@${ip})"
    else
      echo "$iface: $ip"
    fi
  done <<<"$addrs")"
fi

for ((try = 1; try <= SEND_RETRIES; try++)); do
  if curl -fsS --max-time 15 \
      --form-string "token=${PUSHOVER_TOKEN}" \
      --form-string "user=${PUSHOVER_USER}" \
      --form-string "title=${MACHINE_NAME} booted" \
      --form-string "message=${message}" \
      https://api.pushover.net/1/messages.json >/dev/null; then
    echo "Notification sent."
    exit 0
  fi
  echo "Send attempt ${try}/${SEND_RETRIES} failed; retrying..." >&2
  sleep $((try * 3))
done

echo "Failed to send notification." >&2
exit 1
