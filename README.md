# docker-apps

Self-hosted Docker Compose stacks for homelab / Raspberry Pi.

Each app lives in its own folder. Copy `env.example` to `.env`, adjust values, then run `docker compose up -d` from that folder.

| App | Purpose | Docs |
|-----|---------|------|
| [pi-samba](./pi-samba/) | LAN SMB file share | [pi-samba/README.md](./pi-samba/README.md) |
| [convertx](./convertx/) | Self-hosted file converter | [convertx/README.md](./convertx/README.md) |
| [pi-hole](./pi-hole/) | DNS ad blocking + Unbound | [pi-hole/README.md](./pi-hole/README.md) |

## On the Pi

```bash
git clone git@github.com:georgegozal/docker-apps.git
cd docker-apps/<app-name>
cp env.example .env
# edit .env
docker compose up -d
```

Do not commit `.env` files or runtime data directories.
