# Miniflux (Docker Compose)

Minimalist RSS / Atom feed reader — [miniflux.app](https://miniflux.app/) · [Docker docs](https://miniflux.app/docs/docker.html) · [Configuration](https://miniflux.app/docs/configuration.html)

Images: `miniflux/miniflux` (amd64 + arm64) and `postgres:17-alpine`.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Miniflux + Postgres (matches [upstream Compose](https://miniflux.app/docs/docker.html)) |
| `env.example` | Copy to `.env` — passwords, `BASE_URL`, port |
| `data/pgdata/` | Postgres data (gitignored; do not mount `data/` itself — see upstream Postgres 17 note) |

## Setup

```bash
cd ~/docker-apps/miniflux
cp env.example .env
nano .env   # POSTGRES_PASSWORD, ADMIN_PASSWORD, BASE_URL
mkdir -p data/pgdata
docker compose up -d
docker compose logs -f miniflux
```

Open `http://<HOST>:8085` (or your `MINIFLUX_PORT` / Caddy path). Log in with `ADMIN_USERNAME` / `ADMIN_PASSWORD`.

Then set **`CREATE_ADMIN=0`** in `.env` and recreate so the bootstrap admin env vars are not left enabled:

```bash
# edit .env → CREATE_ADMIN=0
docker compose up -d
```

### First feeds

1. In the UI: **Feeds → Add subscription**.
2. Paste a feed URL (many sites expose `/feed`, `/rss`, or `/atom.xml`; browsers sometimes show an orange RSS icon).
3. Miniflux polls on a schedule; open **Unread** to read.

### `BASE_URL`

Must match how you reach the app (scheme + host + optional path, **no trailing slash**):

| Access | Example `BASE_URL` |
|--------|--------------------|
| Host port | `http://192.168.0.10:8085` |
| Caddy path `/miniflux` | `http://192.168.0.10/miniflux` |

Wrong `BASE_URL` breaks cookies and generated links — fix `.env` and recreate.

### Caddy (optional)

Path proxy (**do not** `strip_prefix` — Miniflux serves under the path in `BASE_URL`):

```bash
cd ~/docker-apps/caddy/conf
cp path-available/miniflux.caddy.example path-enabled/miniflux.caddy
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy reload
```

Set `BASE_URL=http://<HOST>/miniflux` in Miniflux `.env` and recreate Miniflux.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f miniflux
```

Back up **`./data`** (Postgres). SQL dump alternative:

```bash
docker compose exec -T db pg_dump -U miniflux miniflux > miniflux-backup.sql
```

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Container unhealthy / DB errors | `POSTGRES_PASSWORD` set; `mkdir -p data/pgdata`; `docker compose logs db` |
| `initdb: ... directory exists but is not empty` | Remove failed init: `docker compose down`, `rm -rf data/pgdata/*`, ensure compose mounts **`data/pgdata`** not `data/` (`.gitkeep` breaks Postgres 17) |
| Login / cookie issues | `BASE_URL` matches the URL in the browser |
| `invalid port` parsing `DATABASE_URL` | Old `postgres://` URL + `/` or `@` in password — pull latest compose (libpq form) and recreate `miniflux` |
| High RAM on Pi | Keep `WORKER_POOL_SIZE` / `DATABASE_MAX_CONNS` modest (see `env.example`) |

Official FAQ (Pi binaries, backups): [miniflux.app/faq.html](https://miniflux.app/faq.html).
