# Portainer CE (Docker Compose)

Docker management UI — [Docs](https://docs.portainer.io/) · [Install on Linux](https://docs.portainer.io/start/install-ce/server/docker/linux)

Image: `portainer/portainer-ce:latest` (AMD64 + ARM64).

**Treat like root access** — bind to LAN/VPN only or protect with a reverse proxy and strong credentials.

## Setup

```bash
cd ~/docker-apps/portainer
cp env.example .env
docker compose up -d
```

Open `https://<HOST>:9443`, accept the self-signed cert on first visit, and create the admin user.

Choose **Get Started** → **Local** environment to manage the Docker engine on this host.

## Notes

- Mounts the Docker socket — required for container management.
- State is in the named volume `portainer_data` (not in this repo).
- For client servers, same compose; restrict network exposure per site policy.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f portainer
```
