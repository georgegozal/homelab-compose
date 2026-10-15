# Uptime Kuma (Docker Compose)

Self-hosted uptime monitoring — [GitHub](https://github.com/louislam/uptime-kuma) · [Wiki install](https://github.com/louislam/uptime-kuma/wiki/🔧-How-to-Install)

Image: `louislam/uptime-kuma:1` (AMD64 + ARM64).

## Setup

```bash
cd ~/docker-apps/uptime-kuma
cp env.example .env
docker compose up -d
```

First visit: `http://<HOST>:3001` — create the admin user immediately.

## What to monitor

Add HTTP(S) checks for stacks on this host or remote clients, for example:

- `http://<HOST>:8080/admin` (Pi-hole)
- `http://<HOST>:3000` (ConvertX)
- `http://<HOST>/it-tools/` (IT-Tools via Caddy)
- `http://<HOST>:3010` (Homepage)
- `https://<HOST>:9443` (Portainer)

Configure notification providers (Discord, email, etc.) in the UI.

## Data

SQLite and settings live in `./data` (gitignored). Back up this folder with your other compose data.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f uptime-kuma
```
