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
| `./conf/path-available/` | Path route snippets for **`:80`** (only `example-*` tracked) |
| `./conf/path-enabled/` | Enabled path snippets (gitignored; symlink from `path-available/`) |
| `./site/index.html.example` | Copy to `index.html` — simple homelab link page (gitignored) |
| `./site/` | `/srv` (static files; `index.html` at `/`) |
| `./docs/homelab.jpg` | Optional screenshot for this README (not mounted into the container) |

`Caddyfile.example`: **`:80`** runs **`import path-enabled/*`**, then static **`/srv`**, plus **`import sites-enabled/*`** for extra hostnames (e.g. `homepage.lan`).

TLS certificates and ACME state live in volume **`caddy_data`** (`/data`) — do not treat as a cache. Config cache may use **`caddy_config`** (`/config`).

## Setup

```bash
cd ~/docker-apps/caddy
cp env.example .env
cp conf/Caddyfile.example conf/Caddyfile
cp site/index.html.example site/index.html
docker compose up -d
docker compose logs -f caddy
```

Edit `conf/Caddyfile` for your LAN and customize `site/index.html` (links, sections). Reload Caddy after config changes; refresh the browser after HTML edits. Quick check: `curl -sI http://127.0.0.1/ | head -1`.

A static landing page avoids running a separate dashboard container (e.g. [Homepage](../homepage/)) if you only need links.

## Landing page

Path routes (Pi-hole, ConvertX, Scrutiny, …) stay on **`:80`**; **`site/index.html`** is the dashboard at **`/`** on your LAN IP or **`raspberrypi.local`**.

![Homelab landing page served by Caddy at /](docs/homelab.jpg)

Add or replace **`docs/homelab.jpg`** when you update the UI (screenshot for repo docs only — not served by Caddy).

## Enable a site (nginx-style)

Live vhosts are **gitignored** (`vaultwarden.caddy`, symlinks under `sites-enabled/`, etc.) — only **`example-*`** templates stay in the repo (like `.env` vs `env.example`).

1. **Hostname** vhost: copy `conf/sites-available/example-homepage.caddy` → edit → symlink into `conf/sites-enabled/` (optional; for proxying to another app on a `.lan` name).
2. **Path** on **`:80`** (e.g. [Scrutiny](../scrutiny/) at `/scrutiny/web/`, [Pi-hole](../pi-hole/) at `/pihole/admin/`): symlink the matching `conf/path-available/example-*.caddy` into `conf/path-enabled/`.
3. Symlink host vhosts into `conf/sites-enabled/`:

```bash
cd ~/docker-apps/caddy/conf
ln -sf ../sites-available/example-homepage.caddy sites-enabled/example-homepage.caddy
ln -sf ../path-available/example-scrutiny.caddy path-enabled/scrutiny.caddy
ln -sf ../path-available/example-pihole.caddy path-enabled/pihole.caddy
```

For `*.lan` hostnames, point DNS at the Caddy host (Pi-hole **Local DNS** or `/etc/hosts`).

4. Validate and **graceful reload** (official method):

```bash
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy validate
docker compose exec -w /etc/caddy caddy caddy reload
```

5. Disable: remove the symlink under `conf/sites-enabled/` or `conf/path-enabled/` and run `caddy reload` again.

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
