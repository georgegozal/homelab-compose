# IT-Tools (Docker Compose)

Collection of handy utilities for developers and IT — [GitHub](https://github.com/corentinth/it-tools) · [Live demo](https://it-tools.tech/)

Image: `ghcr.io/corentinth/it-tools:latest` (also on [Docker Hub](https://hub.docker.com/r/corentinth/it-tools) as `corentinth/it-tools`).

## Setup

```bash
cd ~/docker-apps/it-tools
cp env.example .env
docker compose up -d
```

Open `http://<HOST>:8089` (or whatever you set for `IT_TOOLS_PORT`).

No volumes or first-run wizard — the UI is ready after the container starts.

## Port

Default host port **8089** avoids clashing with **Pi-hole** on **8080** and **Scrutiny** on **8088** in this monorepo. Change `IT_TOOLS_PORT` in `.env` if needed.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f it-tools
```

Upstream one-liner (maps host **8080**):

```bash
docker run -d --name it-tools --restart unless-stopped -p 8080:80 ghcr.io/corentinth/it-tools:latest
```

> The app has no built-in login. Keep it on LAN or put it behind your reverse proxy with access controls if you expose it beyond trusted networks.
