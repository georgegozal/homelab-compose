# Pi-hole + Unbound (Docker Compose)

Network-wide DNS ad blocking with a **recursive** upstream ([Pi-hole Docker](https://github.com/pi-hole/docker-pi-hole), [Unbound guide](https://docs.pi-hole.net/guides/dns/unbound/), Unbound image [klutchell/unbound](https://hub.docker.com/r/klutchell/unbound) — distroless, multi-arch).

```text
LAN clients → Pi-hole :53 → Unbound :5335 (internal) → root DNS
Admin UI    → http://<pi-ip>:8080/admin
```

## Files

| File / dir | Purpose |
|------------|---------|
| `docker-compose.yml` | `pihole` + `unbound` services |
| `env.example` | Copy to `.env` (password, timezone, web port) |
| `unbound/custom.conf.d/` | Drop-in config (listens on **5335** for Pi-hole only) |
| `etc-pihole/` | Pi-hole data (created at runtime; use Teleporter backup/restore) |

## First-time setup on the Pi

1. **Stop native Pi-hole / Unbound** (they hold port 53 and 5335 on the host):

```bash
sudo systemctl stop pihole-FTL unbound
sudo ss -ulnp | grep -E ':53 |:5335 '
# should show nothing on 53 before starting Docker
```

2. **Clone / pull** this repo and configure:

```bash
cd ~/docker-apps/pi-hole
cp env.example .env
nano .env   # strong FTLCONF_webserver_api_password, TZ
chmod -R a+rX unbound/custom.conf.d   # klutchell/unbound runs as uid 101
docker compose up -d
docker compose ps
docker compose logs -f pihole
```

3. Open **`http://<PI_LAN_IP>:8080/admin`** and log in.

4. **Restore settings** from your old install: **Settings → Teleporter → Restore** (backup taken from the native GUI before shutdown). Then **Tools → Update Gravity**.

5. After restore, confirm **Settings → DNS**: only custom upstream **`unbound#5335`** (compose sets this via env; if Teleporter changed it to `127.0.0.1#5335`, fix to **`unbound#5335`** and save).

6. When satisfied for a few days:

```bash
sudo systemctl disable pihole-FTL unbound
# optional removal: pihole uninstall, sudo apt remove unbound
```

Router **DHCP DNS** should still point at the Pi’s **LAN IP** (unchanged for clients).

## Migrate from native Pi-hole (summary)

| Step | Action |
|------|--------|
| Before cutover | Teleporter **backup** from `http://<pi-ip>/admin` |
| Cutover | Stop `pihole-FTL` and `unbound`, start `docker compose up -d` |
| After | Teleporter **restore**, Update Gravity, verify blocking |
| DNS upstream | Must be **`unbound#5335`**, not `127.0.0.1#5335` |

## Environment

| Variable | Description |
|----------|-------------|
| `TZ` | Timezone for log rotation (e.g. `Europe/Rome`) |
| `FTLCONF_webserver_api_password` | Web admin password |
| `FTLCONF_webserver_paths_prefix` | Optional URL prefix for the admin UI behind a reverse proxy (e.g. **`/pihole`** → `http://<host>/pihole/admin/`). Omit in `.env` if you only use **`http://<pi-ip>:8080/admin`**. |
| `WEB_PORT` | Host port for admin (default **8080** → container 80) |

`FTLCONF_dns_upstreams` and `FTLCONF_dns_listeningMode` are set in compose (`unbound#5335`, `all`) so Pi-hole accepts LAN DNS on Docker bridge.

### Admin UI behind Caddy (`/pihole/admin/`)

Set **`FTLCONF_webserver_paths_prefix=/pihole`** in `.env` (see `env.example`), recreate Pi-hole, then proxy with **path strip** — Pi-hole still serves `/admin` and `/api` inside the container; the proxy removes the `/pihole` prefix before forwarding to **`host.docker.internal:${WEB_PORT}`** (default **8080**).

Pi-hole v6 returns **403** on **`/pihole/admin`** (no trailing slash). Redirects must target **`/pihole/admin/`**.

Enable the template in [Caddy](../caddy/):

```bash
cd ~/docker-apps/caddy/conf
ln -sf ../path-available/example-pihole.caddy path-enabled/pihole.caddy
cd ~/docker-apps/caddy && docker compose exec -w /etc/caddy caddy caddy reload
```

See `caddy/conf/path-available/example-pihole.caddy` for the `@piholeRoot` redirect + `strip_prefix` block.

Use the admin at **`http://<caddy-host>/pihole/admin/`**, not `http://<pi-ip>:8080/admin`, while the prefix is set.

Optional Pi-hole vars (`FTLCONF_*`) can be added to `.env` / compose per [Pi-hole Docker configuration](https://docs.pi-hole.net/docker/configuration/).

## Tests

From the Pi (after stack is up):

```bash
docker compose exec pihole dig @unbound -p 5335 pi-hole.net +short
docker compose exec pihole dig @127.0.0.1 pi-hole.net +short
```

From your laptop (Pi as DNS):

```bash
dig @<PI_LAN_IP> doubleclick.net +short   # often 0.0.0.0 when blocked
```

## Day-to-day

```bash
cd ~/docker-apps/pi-hole
docker compose up -d
docker compose down
docker compose pull && docker compose up -d
```

## Troubleshooting

| Issue | Check |
|-------|--------|
| `bind: address already in use` on 53 | Native Pi-hole still running: `sudo systemctl stop pihole-FTL` |
| Login OK but no blocking | Update Gravity; confirm upstream `unbound#5335` |
| Unbound fails to start | `docker compose logs unbound`; ensure `custom.conf.d` is world- or 101:102-readable; image is distroless (no shell in unbound container) |
| Slow or failed recursion | Test root reachability per [Pi-hole Unbound guide](https://docs.pi-hole.net/guides/dns/unbound/) |
| Permission errors in `etc-pihole` | `sudo chown -R 1000:1000 etc-pihole` or set `PIHOLE_UID` / `PIHOLE_GID` in compose |

Do not expose admin or DNS to the internet without hardening. Keep `ACCOUNT_REGISTRATION`-style public exposure off (Pi-hole is LAN-focused).
