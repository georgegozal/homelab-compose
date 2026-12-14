# NGINX (Docker Compose)

Reverse proxy and static file server — [nginx documentation](https://nginx.org/en/docs/) · [Docker Hub `nginx`](https://hub.docker.com/_/nginx)

Image: **`nginx:stable-alpine`** by default (multi-arch including **arm64**). Override with `NGINX_IMAGE` in `.env`.

This stack mirrors the [Caddy](../caddy/) layout (`path-available` / `path-enabled`, static **`site/`** landing page). Use **one** of them on host port **80** at a time, or run NGINX on another port (see `.env`).

Official image notes used here:

- Mount **config directories** (or whole trees), not only a single `nginx.conf`, when you edit on the host ([customize configuration](https://hub.docker.com/_/nginx)).
- Static files: **`/usr/share/nginx/html`** ([hosting static content](https://hub.docker.com/_/nginx)).
- Reload with **`nginx -s reload`** after **`nginx -t`** (process stays in foreground via the image entrypoint).
- Optional **`NGINX_ENTRYPOINT_QUIET_LOGS=1`** to silence startup chatter ([entrypoint quiet logs](https://hub.docker.com/_/nginx)).
- Optional **`/etc/nginx/templates/*.template`** + `envsubst` for generated `conf.d` snippets ([environment variables in configuration](https://hub.docker.com/_/nginx)) — not required for this repo’s copy-from-`.example` workflow.

## Caddy vs NGINX on the same Pi

| Mode | What to do |
|------|------------|
| **Switch** | `docker compose stop` in `caddy/` (or `nginx/`), then `docker compose up -d` in the other — both default to **`:80`**. |
| **Side-by-side test** | In `nginx/.env`, set e.g. `NGINX_HTTP_PORT=8080`, keep Caddy on **80**. |
| **HTTPS** | Caddy: automatic ACME. NGINX: add certificates and `listen 443 ssl` in your own `sites-enabled/` snippets ([Beginner’s Guide](https://nginx.org/en/docs/beginners_guide.html)). |

Path snippets here are **examples** (Pi-hole, Miniflux). Copy [Caddy](../caddy/conf/path-available/) ideas into new `path-available/*.conf.example` files as you add apps.

## Layout

| Host path | Container path |
|-----------|----------------|
| `./conf/nginx.conf` | `/etc/nginx/nginx.conf` (copy from `nginx.conf.example`) |
| `./conf/proxy_params` | `/etc/nginx/proxy_params` (tracked; shared proxy headers for path snippets) |
| `./conf/conf.d/homelab.conf` | `/etc/nginx/conf.d/homelab.conf` (from `homelab.conf.example`) |
| `./conf/path-available/` | Templates (`*.conf.example` tracked) |
| `./conf/path-enabled/` | Enabled `location` snippets (gitignored) |
| `./conf/sites-available/` | Optional full `server { }` blocks (gitignored) |
| `./conf/sites-enabled/` | Enabled vhosts (gitignored) |
| `./site/index.html` | Landing page at `/` (from `index.html.example` or `index.list.html.example`) |

`homelab.conf` includes **`path-enabled/*.conf`** inside the default `:80` server, then serves **`site/`** for `/`.

## Setup

```bash
cd ~/Projects/homelab-compose/nginx
cp env.example .env
cp conf/nginx.conf.example conf/nginx.conf
cp conf/conf.d/homelab.conf.example conf/conf.d/homelab.conf
cp site/index.html.example site/index.html
# or: cp site/index.list.html.example site/index.html
docker compose up -d
docker compose logs -f nginx
```

Enable path routes (same apps as Caddy examples):

```bash
cd ~/Projects/homelab-compose/nginx/conf
cp path-available/pihole.conf.example path-enabled/pihole.conf
cp path-available/miniflux.conf.example path-enabled/miniflux.conf
cd ..
docker compose exec nginx nginx -t
docker compose exec nginx nginx -s reload
```

Quick check: `curl -sI http://127.0.0.1/ | head -1`

## Enable a hostname vhost

1. Add `conf/sites-available/myapp.conf` with a `server { listen 80; server_name myapp.lan; ... }` block.
2. Enable: `ln -sf ../sites-available/myapp.conf conf/sites-enabled/myapp.conf`
3. `docker compose exec nginx nginx -t && docker compose exec nginx nginx -s reload`

Point **`myapp.lan`** at the host (Pi-hole local DNS or `/etc/hosts`).

## Upstreams to other compose stacks

Compose sets **`host.docker.internal:host-gateway`** so `proxy_pass http://host.docker.internal:<port>` reaches published ports on the Linux host (same pattern as [Caddy](../caddy/README.md)).

Default bridge networks are per-project; upstream is the **host port** from each app’s `.env`.

## Ports

- **`NGINX_HTTP_PORT`** → container **80** (default **80**).
- **`NGINX_HTTPS_PORT`** → container **443** (default **443**; configure TLS yourself in `sites-enabled/`).

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose exec nginx nginx -t
docker compose exec nginx nginx -s reload
```

## Troubleshooting

| Issue | Check |
|-------|--------|
| `bind: address already in use` | Caddy or another service on **80** — stop it or change `NGINX_HTTP_PORT`. |
| `nginx: configuration test failed` | `docker compose exec nginx nginx -t`; typo in `path-enabled/` or `sites-enabled/`. |
| 502 Bad Gateway | Target container down or wrong port in `proxy_pass`. |
| `host.docker.internal` unknown | Recreate after compose changes: `docker compose up -d --force-recreate`. |

Extract the image’s default `nginx.conf` for reference:

```bash
docker run --rm --entrypoint=cat nginx:stable-alpine /etc/nginx/nginx.conf
```

(Docker Hub documents this `docker run --rm --entrypoint=cat` pattern.)
