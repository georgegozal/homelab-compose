# Jellyfin (Docker Compose)

Self-hosted media server — [jellyfin.org](https://jellyfin.org/) · [Container install](https://jellyfin.org/docs/general/installation/container/) · [Hardware acceleration](https://jellyfin.org/docs/general/administration/hardware-acceleration/)

Image: **`jellyfin/jellyfin`** (amd64 + **arm64**). Official Debian-based image from Jellyfin.

## Pi vs stronger server

| Host | Expectation |
|------|-------------|
| **Raspberry Pi** | OK for **direct play** (client decodes). **Software transcode** is slow; 4K/heavy formats may stutter. Use Ethernet, pre-encoded files, or clients that support your codecs. |
| **Desktop / NAS / x86** | Better for **transcoding**; optional **`/dev/dri`** passthrough for VAAPI/QSV (see below). |

This stack is in the repo so you can run the **same compose** on a Pi today and move media to a bigger machine later.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Official-style: `config`, `cache`, read-only `/media` |
| `docker-compose.devices.yml.example` | Optional **`/dev/dri`** for hardware transcoding — copy to `docker-compose.override.yml` (gitignored) |
| `env.example` | Copy to `.env` — paths, port, `JELLYFIN_PUBLISHED_SERVER_URL` |
| `config/` | Server settings, DB (gitignored) |
| `cache/` | Transcode and image cache (gitignored) |

## Setup

```bash
cd ~/docker-apps/jellyfin
cp env.example .env
nano .env
mkdir -p "$JELLYFIN_CONFIG" "$JELLYFIN_CACHE"
# Put libraries under MEDIA_PATH (movies, music, etc.)
docker compose up -d
docker compose logs -f jellyfin
```

Open **`http://<HOST>:8096`**, complete the setup wizard, and add a library pointing at **`/media`** (container path).

### Libraries and Samba

`MEDIA_PATH` on the host is mounted read-only at **`/media`**. You can point it at a disk, USB mount, or a folder under your [Samba](../samba/) share — use the **host path**, not `smb://`.

### Published URL

Set **`JELLYFIN_PUBLISHED_SERVER_URL`** to how clients should reach the server (LAN IP + port or hostname). Matches [upstream `JELLYFIN_PublishedServerUrl`](https://jellyfin.org/docs/general/installation/container/).

| Access | Example |
|--------|---------|
| Host port | `http://192.168.0.10:8096` |
| Caddy hostname | `http://jellyfin.lan` |

### Caddy (optional hostname)

Prefer a **hostname** vhost (not a path prefix):

```bash
cd ~/docker-apps/caddy/conf
cp sites-available/jellyfin.caddy.example sites-available/jellyfin.caddy
ln -sf ../sites-available/jellyfin.caddy sites-enabled/jellyfin.caddy
# Point jellyfin.lan at the Caddy host (Pi-hole Local DNS or /etc/hosts)
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy reload
```

Set **`JELLYFIN_PUBLISHED_SERVER_URL=http://jellyfin.lan`** in Jellyfin `.env` and recreate.

**DLNA** discovery may need **`network_mode: host`** per [upstream](https://jellyfin.org/docs/general/installation/container/) — not enabled in this default bridge layout.

### Hardware transcoding (optional)

On a host with **`/dev/dri`** (typical Intel/AMD Linux):

```bash
cp docker-compose.devices.yml.example docker-compose.override.yml
```

Compose merges **`docker-compose.override.yml`** automatically (gitignored); no edit to `docker-compose.yml` needed.

Enable the matching encoder in Jellyfin **Dashboard → Playback → Transcoding**, then recreate: `docker compose up -d --force-recreate`.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f jellyfin
```

Back up **`config/`** (settings and library DB). **`cache/`** can be recreated but will re-transcode on demand.

When changing the image tag, read [Jellyfin releases](https://github.com/jellyfin/jellyfin/releases).

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Permission errors | `PUID`/`PGID` match owner of `config`, `cache`, and readable `MEDIA_PATH` |
| Plays then buffers | Client forcing transcode — check **Dashboard → Activity**; use direct play or a stronger server |
| HW transcode missing | `/dev/dri` mounted, drivers on host, correct accel in Jellyfin settings |
| Wrong links / discovery | `JELLYFIN_PUBLISHED_SERVER_URL` matches how you open the UI |
| Port in use | Change `JELLYFIN_PORT` in `.env` |

## Ports

| Port | Purpose |
|------|---------|
| **8096/tcp** | Web UI and API |
| **7359/udp** | Client discovery (optional) |
