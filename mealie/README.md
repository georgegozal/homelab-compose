# Mealie (Docker Compose)

Self-hosted recipe manager and meal planner — [mealie.io](https://mealie.io/) · [SQLite install](https://docs.mealie.io/documentation/getting-started/installation/sqlite/) · [Backend config](https://docs.mealie.io/documentation/getting-started/installation/backend-config/)

Image: `ghcr.io/mealie-recipes/mealie` (amd64 + arm64). This stack uses **SQLite** (upstream default for small households). Use [Postgres](https://docs.mealie.io/documentation/getting-started/installation/postgres/) only if you outgrow it.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Matches [upstream SQLite Compose](https://docs.mealie.io/documentation/getting-started/installation/sqlite/) |
| `env.example` | Copy to `.env` — `BASE_URL`, port, `PUID`/`PGID`, `TZ` |
| `data/` | Recipes, SQLite DB, uploads (gitignored) |

## Setup

```bash
cd ~/docker-apps/mealie
cp env.example .env
nano .env   # BASE_URL, PUID/PGID, TZ
docker compose up -d
docker compose logs -f mealie
```

Open `http://<HOST>:9925` (or your `MEALIE_PORT`).

### First login

Default account (change immediately via the setup wizard):

| | |
|--|--|
| **Email** | `changeme@example.com` |
| **Password** | `MyPassword` |

Keep **`ALLOW_SIGNUP=false`** on the LAN; invite household members from the UI when needed.

### `BASE_URL`

Must match how you open Mealie (**no path prefix** — Mealie does not support `/mealie` subpaths):

| Access | Example `BASE_URL` |
|--------|--------------------|
| Host port | `http://192.168.0.10:9925` |
| Caddy hostname | `http://mealie.lan` |

### Caddy (optional hostname)

Use a **hostname** vhost, not a path route:

```bash
cd ~/docker-apps/caddy/conf
cp sites-available/mealie.caddy.example sites-available/mealie.caddy
ln -sf ../sites-available/mealie.caddy sites-enabled/mealie.caddy
# Point mealie.lan at the Caddy host (Pi-hole Local DNS or /etc/hosts)
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy reload
```

Set `BASE_URL=http://mealie.lan` in Mealie `.env` and recreate.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f mealie
```

When bumping the image tag in `.env` / compose, read the [release notes](https://github.com/mealie-recipes/mealie/releases) first (upstream prefers pinned `vX.Y.Z` over `latest`).

Back up **`./data`**. Admin UI also has backup/restore.

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Permission errors on `./data` | `PUID`/`PGID` match `id -u` / `id -g`; `sudo chown -R "$USER:$USER" data` |
| Broken UI behind proxy at `/mealie` | Unsupported — use host port or `mealie.lan` |
| High idle RAM | `MEALIE_MEMORY_LIMIT` (default **1000M**); lower if the Pi is tight |
| Dates/schedules wrong | Set `TZ` (e.g. `Europe/Rome`) |
