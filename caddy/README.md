# Caddy (Docker Compose)

Reverse proxy and automatic HTTPS — [Caddy docs](https://caddyserver.com/docs/) · [Docker Hub `caddy`](https://hub.docker.com/_/caddy)

Image: **`caddy:2-alpine`** by default (multi-arch including ARM64). Override with `CADDY_IMAGE` in `.env`.

Follows the **official Docker Compose example**: mount **`conf/`** at **`/etc/caddy`**, persist **`/data`** and **`/config`**, optional static files in **`site/`** → **`/srv`**.

> Do **not** mount only `Caddyfile` at `/etc/caddy/Caddyfile`. Editors that change inodes (e.g. vim save) break in-container reload until recreate — see [Docker Hub notes](https://hub.docker.com/_/caddy).

## Layout

| Host path | Container path |
|-----------|----------------|
| `./conf/` | `/etc/caddy/` |
| `./conf/Caddyfile` | `/etc/caddy/Caddyfile` (local; copy from `Caddyfile.example`) |
| `./conf/Caddyfile.example` | Template for `Caddyfile` |
| `./conf/sites-available/` | `/etc/caddy/sites-available/` (only `example-*` tracked; your `*.caddy` are gitignored) |
| `./conf/sites-enabled/` | `/etc/caddy/sites-enabled/` (gitignored — symlinks and enabled sites stay local) |
| `./site/` | `/srv` (static files, optional) |

`Caddyfile.example` includes **`:80`** path routes (e.g. `/it-tools/`) plus static **`/srv`**, and **`import sites-enabled/*`** for extra hostnames (e.g. `homepage.lan`).

TLS certificates and ACME state live in volume **`caddy_data`** (`/data`) — do not treat as a cache. Config cache may use **`caddy_config`** (`/config`).

## Setup

```bash
cd ~/docker-apps/caddy
cp env.example .env
cp conf/Caddyfile.example conf/Caddyfile
docker compose up -d
docker compose logs -f caddy
```

Edit `conf/Caddyfile` for your LAN (remove `/it-tools` blocks if unused, change upstream ports). Quick check: put `index.html` in `./site/`, then `curl -s http://127.0.0.1/`.

## Enable a site (nginx-style)

Live vhosts are **gitignored** (`vaultwarden.caddy`, symlinks under `sites-enabled/`, etc.) — only **`example-*`** templates stay in the repo (like `.env` vs `env.example`).

1. Copy a template: `cp conf/sites-available/example-homepage.caddy conf/sites-available/homepage.caddy` — edit hostnames and upstreams.
2. Symlink into `conf/sites-enabled/`:

```bash
cd ~/docker-apps/caddy/conf
ln -sf ../sites-available/example-homepage.caddy sites-enabled/example-homepage.caddy
```

For `*.lan` hostnames, point DNS at the Caddy host (Pi-hole **Local DNS** or `/etc/hosts`).

3. Validate and **graceful reload** (official method):

```bash
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy validate
docker compose exec -w /etc/caddy caddy caddy reload
```

4. Disable: remove the symlink under `conf/sites-enabled/` and run `caddy reload` again.

## Ports & capabilities

- **80**, **443**, **443/udp** (HTTP/3) published on the host.
- **`NET_ADMIN`** is optional but recommended by upstream for HTTP/3 UDP buffer tuning.

## Automatic HTTPS

Point a public DNS **A/AAAA** record at this host, add a site block with your domain in `sites-enabled/`, and ensure ports 80/443 reach Caddy. See [Automatic HTTPS](https://caddyserver.com/docs/automatic-https).

## Upstreams to other compose stacks

Default bridge networks are per-project. Use host LAN IP + published port, a shared external network, or a shared external Docker network.

Compose sets **`host.docker.internal:host-gateway`** so site blocks can use `reverse_proxy host.docker.internal:<published-port>` on Linux (e.g. Vaultwarden on **11001**, IT-Tools on **8089**). Recreate Caddy after changing `extra_hosts`: `docker compose up -d --force-recreate`.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose exec -w /etc/caddy caddy caddy reload
```
