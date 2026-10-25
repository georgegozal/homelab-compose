# Nextcloud (Docker Compose)

Personal cloud (files, calendar, contacts, …) — [nextcloud.com](https://nextcloud.com/) · [Official Docker image](https://hub.docker.com/_/nextcloud) · [Compose examples](https://github.com/nextcloud/docker/blob/master/README.md)

Stack: **`nextcloud` (Apache)** + **MariaDB** + **Redis** (upstream recommended baseline). Intended to sit **behind [Caddy](../caddy/)** on LAN or VPN — no TLS in this compose file.

## Nextcloud vs NextcloudPi (NCP)

| | **This stack (official Nextcloud Docker)** | **NextcloudPi (NCP)** |
|---|-------------------------------------------|------------------------|
| **What it is** | Standard Nextcloud in Compose; you manage updates like other apps here | Pi-focused “appliance” with web admin, backups, NCP tools |
| **Docker** | ✅ Supported upstream | ❌ **[NCP Docker discontinued](https://help.nextcloud.com/t/nextcloudpi-planning-to-discontinue-its-docker-version-with-nc-25/158895)** — image no longer maintained |
| **Pi** | Runs on **arm64** but **heavy** (RAM/CPU); fine on Pi 4/5 with modest use or as a trial | NCP **SD/USB image** or install script on Debian is still the NCP path — not this folder |
| **Stronger server** | ✅ Same compose, more headroom for users and apps | Usually overkill; use this stack or **[Nextcloud AIO](https://github.com/nextcloud/all-in-one)** if you want one managed container |

**Recommendation for docker-apps:** use **official Nextcloud** here. Use **NextcloudPi** only if you deliberately want the NCP **OS image / bare-metal** experience — do not use `ownyourbits/nextcloudpi` Docker.

## Pi vs dedicated server

| Host | Guidance |
|------|----------|
| **Raspberry Pi** | Possible for light personal use; prefer **SQLite-less** this stack needs **~1.5 GiB+ free RAM** with MariaDB. Avoid running next to Immich + Pi-hole if tight on memory. |
| **x86 / NAS** | Better default for Nextcloud as a daily driver. |

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | MariaDB + Redis + Nextcloud (Apache) |
| `env.example` | Copy to `.env` — passwords, paths, trusted domains |
| `html/` | Nextcloud data + config (gitignored) |
| `db/` | MariaDB data (gitignored) |

## Setup

```bash
cd ~/docker-apps/nextcloud
cp env.example .env
nano .env   # passwords, NEXTCLOUD_TRUSTED_DOMAINS, paths
mkdir -p "$NEXTCLOUD_DATA" "$MARIADB_DATA"
docker compose up -d
docker compose logs -f app
```

Open **`http://<HOST>:8091`** (or your `NEXTCLOUD_PORT`). First start creates the admin user from **`NEXTCLOUD_ADMIN_*`** in `.env`.

Add every hostname and LAN IP you will use to **`NEXTCLOUD_TRUSTED_DOMAINS`** (space-separated).

### Caddy (recommended)

Use a **hostname** vhost:

```bash
cd ~/docker-apps/caddy/conf
cp sites-available/nextcloud.caddy.example sites-available/nextcloud.caddy
ln -sf ../sites-available/nextcloud.caddy sites-enabled/nextcloud.caddy
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy reload
```

In **`nextcloud/.env`**, set for example:

```env
NEXTCLOUD_TRUSTED_DOMAINS=localhost 192.168.0.10 nextcloud.lan
OVERWRITEHOST=nextcloud.lan
OVERWRITEPROTOCOL=http
OVERWRITECLIURL=http://nextcloud.lan
```

Recreate Nextcloud: `docker compose up -d --force-recreate app`.

Path prefixes like `/nextcloud` are **possible** with manual `config.php` / proxy rules — not documented here; **hostname is simpler**.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f app
```

Back up **`html/`** and **`db/`** together. Use Nextcloud’s built-in backup apps or host snapshots.

Major upgrades: read [Nextcloud upgrade docs](https://docs.nextcloud.com/server/latest/admin_manual/maintenance/upgrade.html) and the [docker image notes](https://github.com/nextcloud/docker).

## Troubleshooting

| Symptom | Check |
|---------|--------|
| “Untrusted domain” | Add host to `NEXTCLOUD_TRUSTED_DOMAINS`, recreate `app` |
| Login loops behind Caddy | `OVERWRITEHOST` / `OVERWRITECLIURL`, `TRUSTED_PROXIES` |
| Port clash with Pi-hole | Pi-hole web often uses **8080** — default here is **8091** |
| Slow on Pi | Reduce apps; move to a stronger host; ensure Redis is up |
| Out of memory | MariaDB + Apache + PHP — not Pi-first; stop other heavy stacks |

## Ports

| Port | Service |
|------|---------|
| **8091** (default host) | Nextcloud web (maps to container 80) |
| **3306** | MariaDB (internal to compose network only) |
