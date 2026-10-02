# ConvertX (Docker Compose)

Self-hosted file converter — [GitHub](https://github.com/C4illin/ConvertX) · [Docker Hub](https://hub.docker.com/r/c4illin/convertx)

Image: `ghcr.io/c4illin/convertx` (`:latest` on each release; `:main` tracks main branch).

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Same layout as upstream deployment docs |
| `env.example` | Copy to `.env` and edit |
| `data/` | Runtime DB and uploads (gitignored) |

## One-time setup on the Pi

```bash
cd ~/docker-apps/convertx
cp env.example .env
nano .env
```

Set a strong `JWT_SECRET`, confirm `PUID` / `PGID` (`id -u`, `id -g`), and set `HTTP_ALLOWED=true` if you will use `http://<pi-ip>:3000` (not localhost or HTTPS).

```bash
docker compose up -d
docker compose logs -f convertx
```

Visit `http://<PI_LAN_IP>:3000` and **create your account immediately**. Do not leave the service running unconfigured — the first registrant gets in.

### Login over HTTP

Upstream warning: if login fails, use **localhost**, **HTTPS**, or set **`HTTP_ALLOWED=true`**. LAN access via the Pi’s IP is plain HTTP, so `HTTP_ALLOWED=true` in `.env` is normal for homelab use.

### Permissions

`PUID` and `PGID` must match the user that owns `./data`. If you see *unable to open database file*:

```bash
sudo chown -R "$USER:$USER" data
```

## Environment variables

All optional upstream; **`JWT_SECRET` is strongly recommended** (fixed secret across restarts).

| Name | Default | Description |
|------|---------|-------------|
| `JWT_SECRET` | random UUID if unset | Signs session JWTs |
| `PUID` | 0 (root) | UID the app runs as after init chown |
| `PGID` | same as `PUID` | GID for the app process |
| `UMASK` | 002 (when `PUID` set) | File creation mask |
| `ACCOUNT_REGISTRATION` | false | Allow new user sign-ups |
| `HTTP_ALLOWED` | false | Allow non-HTTPS HTTP (local/LAN) |
| `ALLOW_UNAUTHENTICATED` | false | Use converter without login |
| `AUTO_DELETE_EVERY_N_HOURS` | 24 | Purge old files; `0` disables |
| `WEBROOT` | | e.g. `/convert` for subpath hosting |
| `BRANDING` | ConvertX | Header title (max 26 chars) |
| `FFMPEG_ARGS` | | e.g. `-hwaccel vaapi` ([hw accel](https://github.com/C4illin/ConvertX/issues/190)) |
| `FFMPEG_OUTPUT_ARGS` | | e.g. `-preset veryfast` |
| `HIDE_HISTORY` | false | Hide history page |
| `LANGUAGE` | en | BCP 47 tag for dates |
| `UNAUTHENTICATED_USER_SHARING` | false | Shared history for anonymous users |
| `MAX_CONVERT_PROCESS` | 0 | Concurrent conversions; `0` = unlimited |
| `PORT` | 3000 | **In-container** listen port (compose maps host `3000`) |

Add any of these to `.env` as needed. See [Docker Hub readme](https://hub.docker.com/r/c4illin/convertx) for the canonical list.

> Never expose the service to the internet with `ALLOW_UNAUTHENTICATED` or `ACCOUNT_REGISTRATION` enabled unless you fully trust every visitor.

## Day-to-day

```bash
cd ~/docker-apps/convertx
docker compose up -d
docker compose down
docker compose pull && docker compose up -d
```

Equivalent `docker run` (upstream):

```bash
docker run -p 3000:3000 -e PUID=1000 -e PGID=1000 -v ./data:/app/data ghcr.io/c4illin/convertx
```
