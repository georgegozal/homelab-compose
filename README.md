# docker-apps

Self-hosted Docker Compose stacks for homelab, Raspberry Pi, and client servers.

Each app lives in its own folder. Copy `env.example` to `.env`, adjust values (use **your** paths and hostnames — templates are placeholders), then run `docker compose up -d` from that folder. Some stacks also ship **`*.yaml.example` / `*.yml.example`** (copy to the same name without `.example`) — see each app’s README.

## Apps

| App | Purpose | Docs |
|-----|---------|------|
| [samba](./samba/) | LAN SMB file share | [samba/README.md](./samba/README.md) |
| [syncthing](./syncthing/) | Encrypted folder sync (Pi ↔ PC ↔ phone) | [syncthing/README.md](./syncthing/README.md) |
| [convertx](./convertx/) | Self-hosted file converter | [convertx/README.md](./convertx/README.md) |
| [it-tools](./it-tools/) | Developer / IT utilities (hash, JSON, cron, etc.) | [it-tools/README.md](./it-tools/README.md) |
| [pi-hole](./pi-hole/) | DNS ad blocking + Unbound | [pi-hole/README.md](./pi-hole/README.md) |
| [vaultwarden](./vaultwarden/) | Password manager (Bitwarden-compatible) | [vaultwarden/README.md](./vaultwarden/README.md) |
| [miniflux](./miniflux/) | RSS / Atom feed reader | [miniflux/README.md](./miniflux/README.md) |
| [mealie](./mealie/) | Recipes, meal plans, shopping lists | [mealie/README.md](./mealie/README.md) |
| [immich](./immich/) | Photo/video library (heavy — not Pi-first) | [immich/README.md](./immich/README.md) |
| [jellyfin](./jellyfin/) | Media server (direct play on Pi; transcode on stronger hosts) | [jellyfin/README.md](./jellyfin/README.md) |
| [nextcloud](./nextcloud/) | Personal cloud (official Docker — not NextcloudPi) | [nextcloud/README.md](./nextcloud/README.md) |

## Management / ops

| App | Purpose | Docs |
|-----|---------|------|
| [homepage](./homepage/) | Dashboard & links to services | [homepage/README.md](./homepage/README.md) |
| [uptime-kuma](./uptime-kuma/) | Uptime monitoring & alerts | [uptime-kuma/README.md](./uptime-kuma/README.md) |
| [portainer](./portainer/) | Docker management UI | [portainer/README.md](./portainer/README.md) |
| [grafana](./grafana/) | Metrics (Grafana + Prometheus) | [grafana/README.md](./grafana/README.md) |
| [glances](./glances/) | Live host / Docker resource monitor | [glances/README.md](./glances/README.md) |
| [scrutiny](./scrutiny/) | Disk SMART health dashboard | [scrutiny/README.md](./scrutiny/README.md) |
| [caddy](./caddy/) | Reverse proxy (sites-available / sites-enabled) | [caddy/README.md](./caddy/README.md) |
| [nginx](./nginx/) | Reverse proxy (alternative to Caddy; same path pattern) | [nginx/README.md](./nginx/README.md) |

## Networking

| App | Purpose | Docs |
|-----|---------|------|
| [wireguard](./wireguard/) | WireGuard VPN (Pi-friendly) | [wireguard/README.md](./wireguard/README.md) |

## Host (outside Docker)

| Topic | Docs |
|-------|------|
| Bootstrap, Docker, SSH, firewall, maintenance | [docs/README.md](./docs/README.md) |

## Deploy

```bash
git clone git@github.com:georgegozal/homelab-compose.git
cd homelab-compose/<app-name>
cp env.example .env
# edit .env
docker compose up -d
```

Do not commit `.env` files or runtime data directories.

## Pre-commit checks

Hooks block live files (`.env`, `conf/Caddyfile`, `path-enabled/*`), real home paths and LAN IPs, and validate templates with `docker compose config`, `caddy validate`/`fmt` and `nginx -t` (Docker required). The same checks run in GitHub Actions on push to `main`. Details: [docs/research/pre-commit-checks.md](./docs/research/pre-commit-checks.md).

```bash
python3 -m venv ~/.venvs/pre-commit && ~/.venvs/pre-commit/bin/pip install pre-commit
~/.venvs/pre-commit/bin/pre-commit install
~/.venvs/pre-commit/bin/pre-commit run --all-files
```
