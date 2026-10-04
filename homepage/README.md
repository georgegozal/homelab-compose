# Homepage (Docker Compose)

Application dashboard — [GitHub](https://github.com/gethomepage/homepage) · [Docs](https://gethomepage.dev/)

Image: `ghcr.io/gethomepage/homepage:latest` (AMD64 + ARM64).

Runs on any Docker host (Pi, client server, VPS). **No built-in login** — use LAN only, VPN, or a reverse proxy with auth if exposed beyond trusted networks.

## Files

| File / folder | Purpose |
|---------------|---------|
| `docker-compose.yml` | Official layout; Docker socket mounted read-only for discovery |
| `env.example` | Copy to `.env` — `HOST`, `HOMEPAGE_ALLOWED_HOSTS`, port |
| `config/` | YAML config (`services.yaml`, `settings.yaml`, `docker.yaml`, `widgets.yaml`) |

## One-time setup

```bash
cd ~/docker-apps/homepage
cp env.example .env
nano .env
```

Set `HOST` to this machine’s LAN IP (`hostname -I`). Set `HOMEPAGE_ALLOWED_HOSTS` to every URL you will type in the browser, **including port** (e.g. `localhost:3010,192.168.1.242:3010`).

Default host port is **3010** so it does not clash with ConvertX on **3000** on the same host.

```bash
docker compose up -d
docker compose logs -f homepage
```

Open `http://<HOST>:3010` (or your `HOMEPAGE_PORT`).

## Customize links

Edit `config/services.yaml`. Placeholders like `{{HOMEPAGE_VAR_HOST}}` are filled from `HOST` via `HOMEPAGE_VAR_HOST` in compose.

For secrets in YAML, use env vars prefixed with `HOMEPAGE_VAR_` or `HOMEPAGE_FILE_` — see [installation](https://gethomepage.dev/installation/#with-docker).

## Docker label discovery

Containers can be auto-added with labels — see [Docker service discovery](https://gethomepage.dev/configs/docker/#automatic-service-discovery). `config/docker.yaml` already points at the local socket.

## Optional Pi-hole widget

Uncomment and set `HOMEPAGE_VAR_PIHOLE_*` in `.env`, then add a `widget:` block under Pi-hole in `services.yaml` per [Pi-hole widget docs](https://gethomepage.dev/widgets/services/pihole/).

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose restart
docker compose down
```

After editing `config/*.yaml`, restart Homepage or wait for the config reload interval.

## Troubleshooting

| Issue | Fix |
|-------|-----|
| “Host header” / blank page | Add the exact host:port to `HOMEPAGE_ALLOWED_HOSTS` |
| Docker widgets empty | Confirm socket mount; running as root or user in `docker` group |
| Wrong links | Update `HOST` in `.env` and matching entries in `services.yaml` |
