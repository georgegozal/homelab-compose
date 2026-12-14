# Scrutiny (Docker Compose)

SMART disk health dashboard — [GitHub](https://github.com/AnalogJ/scrutiny) · [README](https://github.com/AnalogJ/scrutiny/blob/master/README.md) · MIT license

Image: **`ghcr.io/analogj/scrutiny:*-omnibus`** (web UI + collector + InfluxDB data in one container). **linux/arm64** supported (Pi 5 64-bit).

Also on Docker Hub as [`analogj/scrutiny`](https://hub.docker.com/r/analogj/scrutiny); upstream publishes to **ghcr.io** — pin a tag like `v0.9.5-omnibus`, not rolling `latest-omnibus`.

## Files

| Path | Purpose |
|------|---------|
| `docker-compose.yml` | Omnibus stack; Compose merges **`docker-compose.override.yml`** automatically |
| `docker-compose.override.yml.example` | Template — copy to `docker-compose.override.yml` and list your disks |
| `docker-compose.override.yml` | Your device paths (gitignored; create from example) |
| `env.example` | Copy to `.env` — image tag, ports, cron |
| `config/` | Optional `scrutiny.yaml` / `collector.yaml` (gitignored) |
| `influxdb/` | SMART history database (gitignored) |

Same idea as **`env.example` → `.env`**, but for disks: **`docker-compose.override.yml.example` → `docker-compose.override.yml`**.

## Before you start

1. On the host: `sudo smartctl --scan` — note device paths (`/dev/sda`, `/dev/nvme0n1`, …).
2. Copy and edit `docker-compose.override.yml` with those paths (see Setup).
3. Install **`smartmontools`** on the host if missing (`smartctl` must work on the host first).
4. Some **USB enclosures** do not pass SMART — Scrutiny cannot fix that.

## Setup

```bash
cd ~/docker-apps/scrutiny
cp env.example .env
cp docker-compose.override.yml.example docker-compose.override.yml
nano docker-compose.override.yml   # your /dev/... paths
nano .env                         # ports, image tag if needed
docker compose up -d
docker compose logs -f scrutiny
```

Web UI: `http://<HOST>:8088` (or `SCRUTINY_WEB_PORT`). Omnibus runs the collector on schedule; first metrics may appear after the first run.

Force a collection run:

```bash
docker compose exec scrutiny /opt/scrutiny/bin/scrutiny-collector-metrics run
```

Test notifications (after configuring `config/scrutiny.yaml`):

```bash
curl -X POST http://localhost:8088/api/health/notify
```

## Ports

Default **8088** for the dashboard avoids clashing with **Pi-hole** on **8080**. Influx admin is exposed on **8086** as in upstream examples — bind to LAN only or firewall if you do not need it.

## Caddy path `/scrutiny/`

Path-based proxies need **both** env vars in `.env` (see `env.example`) — otherwise Scrutiny redirects the browser to `/web` instead of `/scrutiny/web`. Upstream: [TROUBLESHOOTING_REVERSE_PROXY.md](https://github.com/AnalogJ/scrutiny/blob/master/docs/TROUBLESHOOTING_REVERSE_PROXY.md).

After changing them: `docker compose up -d --force-recreate`. Enable [Caddy](../caddy/) path snippet:

```bash
cd ~/docker-apps/caddy/conf
cp path-available/scrutiny.caddy.example path-enabled/scrutiny.caddy
cd ~/docker-apps/caddy && docker compose exec -w /etc/caddy caddy caddy reload
```

Open **`http://<caddy-host>/scrutiny/web/`**.

## Config & alerts

Optional YAML in `./config/` — see [example.scrutiny.yaml](https://github.com/AnalogJ/scrutiny/blob/master/example.scrutiny.yaml) and [example.collector.yaml](https://github.com/AnalogJ/scrutiny/blob/master/example.collector.yaml). Notifications: Discord, ntfy, Telegram, webhooks, etc. ([README § Notifications](https://github.com/AnalogJ/scrutiny/blob/master/README.md#notifications)).

## Hub/spoke (optional)

Multiple servers: use separate **collector** containers and one **web** + **InfluxDB** — see [Hub/Spoke](https://github.com/AnalogJ/scrutiny/blob/master/README.md#hubspoke-deployment). This folder uses **omnibus** for a single host (Pi or client server).

## Day-to-day

```bash
docker compose pull && docker compose up -d
```

Back up **`config/`** and **`influxdb/`** if you care about history.

**Upgrading from an older checkout** that used `docker-compose.devices.yml` (pulled in via `include:`): rename it once, or Scrutiny starts without your disks:

```bash
mv docker-compose.devices.yml docker-compose.override.yml
docker compose up -d
```
