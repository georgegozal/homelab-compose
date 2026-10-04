# Vaultwarden (Docker Compose)

Bitwarden-compatible password server — [GitHub](https://github.com/dani-garcia/vaultwarden) · [Docker Hub: `vaultwarden/server`](https://hub.docker.com/r/vaultwarden/server) · [Compose wiki](https://github.com/dani-garcia/vaultwarden/wiki/Using-Docker-Compose)

Image: `vaultwarden/server:latest` (AMD64 + ARM64). Use official Bitwarden clients against your URL.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Minimal server; `./data` → `/data` |
| `env.example` | Copy to `.env` — `ADMIN_TOKEN`, `SIGNUPS_ALLOWED`, optional `DOMAIN` |

## Setup

```bash
cd ~/docker-apps/vaultwarden
cp env.example .env
nano .env   # ADMIN_TOKEN, then SIGNUPS_ALLOWED=false after signup
docker compose up -d
```

Default: `http://<HOST>:11001` — prefer **[Caddy](../caddy/)** with TLS and do not expose this port on the public internet without hardening.

Set `DOMAIN=https://your-hostname` in `.env` when Caddy terminates HTTPS (needed for attachments).

Admin UI: `https://your-hostname/admin` (token from `.env`).

**Security:** In [Caddy](../caddy/), you can restrict `/admin` to LAN or VPN source IPs so the admin token is not usable from the open internet.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f vaultwarden
```

Back up `./data` — it holds encrypted vaults and server state.
