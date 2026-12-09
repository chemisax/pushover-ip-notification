# pushover-ip-notification

Sends a [Pushover](https://pushover.net) notification at boot containing the
machine's local IP addresses.

## Why

This is for homelab servers that move around: different networks, different
locations, sometimes only briefly. Setting a fixed IP address isn't practical
(or even possible) when you don't control the network the machine lands on, and
the server is headless, with no monitor or keyboard to read its address from.

So each time the machine boots on a new network, it tells you the address DHCP
gave it. You get a push notification with the IP and can SSH straight in,
without digging through a router's lease table you may not have access to.

## How it works

- `notify-ip.sh` lists global-scope IPv4 addresses per interface (via `ip`),
  skipping loopback and container/virtual interfaces (docker, veth, bridges).
- At boot DHCP may not have finished, so it waits up to 60s for an address.
- It posts the list to the Pushover API with `curl`, retrying on failure.
  The notification title is `<machine name> booted`.
- `pushover-ip.service` is a systemd oneshot unit that runs after
  `network-online.target`.

Example notification:

    Title:   homelab booted
    Message: eth0: 192.168.1.42  (ssh pi@192.168.1.42)

## Requirements

`bash`, `iproute2` (`ip`), `curl`, `systemd`, and a Pushover account with an
application token (create one at pushover.net/apps/build).

## Install

    sudo ./install.sh
    sudo nano /etc/pushover-ip.env      # add PUSHOVER_TOKEN and PUSHOVER_USER
    sudo systemctl start pushover-ip.service   # test it now

It then runs automatically on every boot. Check logs with
`journalctl -u pushover-ip.service`.

## Configuration

Set in `/etc/pushover-ip.env` (see `.env.example`):

| Variable          | Required | Default                        | Purpose                                  |
|-------------------|----------|--------------------------------|------------------------------------------|
| `PUSHOVER_TOKEN`  | yes      |                                | Pushover application token               |
| `PUSHOVER_USER`   | yes      |                                | Pushover user (or group) key             |
| `MACHINE_NAME`    | no       | system hostname                | Name shown in the notification           |
| `SSH_USER`        | no       |                                | Adds an `ssh user@ip` hint               |
| `EXCLUDE_IFACES`  | no       | `^(docker\|veth\|br-\|virbr)`  | Regex of interfaces to skip              |
| `WAIT_SECONDS`    | no       | `60`                           | Max wait for an address at boot          |
| `SEND_RETRIES`    | no       | `5`                            | Attempts to reach Pushover               |

## Notes

- IPv4 only, by design: it's meant to give you something to type into `ssh`.
- Credentials live in `/etc/pushover-ip.env` (mode 600), never in the repo.
