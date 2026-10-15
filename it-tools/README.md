# IT-Tools (Docker Compose)

Collection of handy utilities for developers and IT — [GitHub](https://github.com/corentinth/it-tools) · [Live demo](https://it-tools.tech/)

This stack **builds a local image** with `BASE_URL=/it-tools/` so Caddy can serve the app at **`http://<host>/it-tools/`** on port 80. The upstream `ghcr.io/corentinth/it-tools` image only supports `/` at the site root.

## Setup

```bash
cd ~/docker-apps/it-tools
cp env.example .env
docker compose up -d --build
```

First build clones the repo and runs `pnpm build` (several minutes on a Pi).

## URLs

| How you reach it | URL |
|------------------|-----|
| Via Caddy (recommended) | `http://<CADDY_HOST>/it-tools/` |
| Direct to container port | `http://<HOST>:8089/it-tools/` |

No volumes or first-run wizard — the UI is ready after the container starts.

## Port

Default host port **8089** avoids clashing with **Pi-hole** on **8080** and **Scrutiny** on **8088** in this monorepo. Change `IT_TOOLS_PORT` in `.env` if needed; update the `reverse_proxy` port in `conf/Caddyfile` to match.

## Caddy (optional path `/it-tools/`)

Add to your local `conf/Caddyfile` inside the `:80` block (before `file_server`, or wrap static files in a trailing `handle { ... }`):

```caddyfile
redir /it-tools /it-tools/ permanent
handle /it-tools* {
	reverse_proxy host.docker.internal:8089
}
```

Then validate and reload Caddy. Open **`http://<caddy-host>/it-tools/`**. Without this block, use the direct URL on port **8089** only.

## Day-to-day

```bash
docker compose build --pull && docker compose up -d
docker compose logs -f it-tools
```

> The app has no built-in login. Keep it on LAN or put it behind your reverse proxy with access controls if you expose it beyond trusted networks.
