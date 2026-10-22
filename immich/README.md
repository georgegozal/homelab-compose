# Immich (Docker Compose)

Self-hosted photo and video backup (Google Photos–style) — [immich.app](https://immich.app/) · [Docker Compose install](https://docs.immich.app/install/docker-compose) · [Requirements](https://docs.immich.app/install/requirements)

Images: `ghcr.io/immich-app/immich-server` + machine-learning, Valkey, Immich Postgres (amd64 + arm64).

## Pi / low-RAM note (reference stack)

Upstream recommends **≥ 6 GiB RAM** (8 GiB preferred) and **≥ 2 CPU cores**. A ~3.5 GiB Raspberry Pi will struggle, especially with machine learning (smart search, face recognition).

This folder is still useful as a **copy-and-run reference** if you:

- Run Immich on a stronger host / mini PC, or
- Accept swapping / slow ML / disabling ML jobs on a Pi (see [requirements](https://docs.immich.app/install/requirements) — 4 GiB possible with ML features limited).

Prefer **SSD/NVMe** for `UPLOAD_LOCATION` and especially `DB_DATA_LOCATION`. Do not put Postgres on a network share.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | **Official** Immich release compose (do not rewrite casually) |
| `env.example` | Copy to `.env` — paths, `DB_PASSWORD`, `IMMICH_VERSION` |
| `library/` | Default upload location (gitignored) |
| `postgres/` | Default DB location (gitignored) |

Compose was downloaded from the Immich release artifact (aligned with **v3.x** / `IMMICH_VERSION=v3`). When upgrading, refresh **both** files from upstream:

```bash
cd ~/docker-apps/immich
wget -O docker-compose.yml https://github.com/immich-app/immich/releases/latest/download/docker-compose.yml
# merge any local .env changes; refresh env.example from example.env if desired
wget -O env.example https://github.com/immich-app/immich/releases/latest/download/example.env
```

## Setup

```bash
cd ~/docker-apps/immich
cp env.example .env
nano .env   # DB_PASSWORD, UPLOAD_LOCATION, DB_DATA_LOCATION, TZ
mkdir -p library postgres
docker compose up -d
docker compose logs -f
```

UI: **`http://<HOST>:2283`** (port fixed in upstream compose).

Create the first admin account in the browser, then use the Immich mobile app against the same URL (LAN or VPN).

### Storage tips

| Variable | Guidance |
|----------|----------|
| `UPLOAD_LOCATION` | Large disk path, e.g. `/path/to/photos/immich` |
| `DB_DATA_LOCATION` | Local SSD path; never NFS/SMB |
| `DB_PASSWORD` | `A-Za-z0-9` only |

Optional HW accel files (`hwaccel.transcoding.yml`, `hwaccel.ml.yml`) are documented upstream — download from the same release if you enable GPU/NPU later.

## Caddy (optional hostname)

Immich **does not support a URL path** (no `/immich`). Use a hostname:

```bash
cd ~/docker-apps/caddy/conf
cp sites-available/immich.caddy.example sites-available/immich.caddy
ln -sf ../sites-available/immich.caddy sites-enabled/immich.caddy
# Point immich.lan at the Caddy host (Pi-hole Local DNS or /etc/hosts)
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy reload
```

See [Immich reverse proxy](https://docs.immich.app/administration/reverse-proxy) (headers + large uploads).

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f immich-server
```

Read [upgrade notes](https://docs.immich.app/install/upgrading) and release changelogs before bumping `IMMICH_VERSION`. Upgrade mobile apps before a major server bump when Immich documents that requirement.

Back up **`UPLOAD_LOCATION`** and **`DB_DATA_LOCATION`** (and know how to restore Postgres). Library alone is not enough without the database.

## Troubleshooting

| Symptom | Check |
|---------|--------|
| OOM / killed containers on Pi | Stop other stacks; reduce ML jobs in Immich settings; move to a bigger host |
| DB errors / corruption risk | `DB_DATA_LOCATION` on local disk only |
| Mobile app won’t connect | Same URL as browser; reverse proxy must forward Immich headers / websockets |
| Uploads stall behind Caddy | Large body size / long timeouts — see upstream reverse-proxy docs |
