# Bootstrap a new homelab host

Ordered checklist from a fresh **Debian / Ubuntu / Raspberry Pi OS** install to a running [homelab-compose](https://github.com/georgegozal/homelab-compose) setup. Adjust order if the machine is LAN-only vs internet-facing.

## 1. Base OS

- Flash **64-bit** Raspberry Pi OS or install Debian/Ubuntu.
- Set hostname, timezone, and static DHCP or reserved IP (optional but helpful).
- Update:

  ```bash
  sudo apt update && sudo apt full-upgrade -y
  ```

## 2. SSH access

- Create/use a non-root user with `sudo`.
- Prefer **SSH keys** — see [ssh.md](./ssh.md).

## 3. Docker

Follow [docker.md](./docker.md) (Engine + Compose plugin + `docker` group).

## 4. Clone this repository

```bash
mkdir -p ~/Projects
cd ~/Projects
git clone git@github.com:georgegozal/homelab-compose.git
# or HTTPS: git clone https://github.com/georgegozal/homelab-compose.git
cd homelab-compose
```

## 5. Optional host hardening (recommended before exposing services)

| Step | Doc |
|------|-----|
| Automatic security updates | [unattended-upgrades.md](./unattended-upgrades.md) |
| Firewall | [firewall.md](./firewall.md) |
| SSH hardening + Fail2ban | [ssh.md](./ssh.md), [fail2ban.md](./fail2ban.md) |

Skip or defer on a **LAN-only lab** with no inbound ports from the internet.

## 6. Storage (if using USB/NAS paths)

Mount disks and set permissions **before** pointing `.env` bind mounts at them — [storage.md](./storage.md).

## 7. First stacks (typical order)

1. **DNS (optional but common):** [pi-hole](../pi-hole/README.md) — set router DHCP DNS to `<LAN-IP>` when ready.
2. **Reverse proxy:** [caddy](../caddy/README.md) **or** [nginx](../nginx/README.md) — only one should bind host port **80** by default. Caddy example:

   ```bash
   cd ~/Projects/homelab-compose/caddy
   cp env.example .env
   cp conf/Caddyfile.example conf/Caddyfile
   cd conf
   cp path-available/pihole.caddy.example path-enabled/pihole.caddy
   # add more path-enabled snippets as you deploy apps
   docker compose up -d
   ```

   NGINX: see [nginx/README.md](../nginx/README.md) (`nginx.conf.example`, `path-enabled/*.conf`).

3. **Other apps** — one folder at a time: `cp env.example .env`, edit, `docker compose up -d`. Enable matching Caddy **`path-enabled`** snippets when the app uses a subpath.

## 8. Day-two

- [maintenance.md](./maintenance.md) — disk, updates, logs  
- [uptime-kuma](../uptime-kuma/README.md) — monitoring (Compose stack, not host doc)

## Troubleshooting

- **Port 80 in use** — stop other web servers; only one listener on `:80` (usually Caddy).
- **502 from Caddy** — app not running or wrong `host.docker.internal` port; see app README and [caddy/README.md](../caddy/README.md).
- **Out of memory on Pi** — start fewer heavy stacks (Immich, Nextcloud, Jellyfin transcode); see [maintenance.md](./maintenance.md).
