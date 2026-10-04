# WireGuard (Docker Compose)

VPN server — [LinuxServer.io docs](https://docs.linuxserver.io/images/docker-wireguard/) · [Docker Hub: `linuxserver/wireguard`](https://hub.docker.com/r/linuxserver/wireguard)

Image: `lscr.io/linuxserver/wireguard:latest` (AMD64 + ARM64, including Raspberry Pi).

Good default on **Pi and low-CPU hosts** (lighter than typical OpenVPN setups).

## Find images on Docker Hub

1. Open [hub.docker.com](https://hub.docker.com) and search (e.g. `wireguard`).
2. Open a repo — check **Tags** (ARM64 for Pi), **Updated**, and **Pulls**.
3. Prefer maintained images with linked docs (here: LinuxServer.io).
4. Match the tag in compose to a tag you verified on Hub (we use `latest` from LSIO).

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Server mode per LSIO docs |
| `env.example` | Copy to `.env` — `PEERS`, `SERVERURL`, port |
| `config/` | Generated server + peer configs (gitignored) |

## Prerequisites

- Host kernel **WireGuard** support (`modprobe wireguard` if needed).
- Forward **UDP `SERVERPORT`** (default **51820**) on your router when clients connect from the internet.
- `SYS_MODULE` + `/lib/modules` mount are included for hosts that need to load the module.

## Setup

```bash
cd ~/docker-apps/wireguard
cp env.example .env
nano .env   # PEERS, SERVERURL if not using auto
docker compose up -d
docker compose logs -f wireguard
```

Peer configs and QR PNGs appear under `./config/peer_*` (or `peer1`, … if `PEERS` is a number). With `LOG_CONFS=true`, QR codes also print in the logs.

Show QR again:

```bash
docker compose exec wireguard /app/show-peer laptop phone
```

## Add peers

Increase or extend `PEERS` in `.env`, then recreate the container (see LSIO docs — existing keys are kept unless you delete peer folders).

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose restart wireguard
```

Do not commit `./config` — it contains private keys.
