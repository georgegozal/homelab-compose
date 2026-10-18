# Syncthing (Docker Compose)

Continuous file sync between your devices — [syncthing.net](https://syncthing.net/) · [Documentation](https://docs.syncthing.net/) · [Docker Hub `syncthing/syncthing`](https://hub.docker.com/r/syncthing/syncthing) · [Official Docker README](https://github.com/syncthing/syncthing/blob/main/README-Docker.md)

Image: **`syncthing/syncthing`** (multi-arch including **arm64** for Raspberry Pi).

Uses **host networking** so Syncthing sees real LAN IPs for discovery and fast local sync. Bridge mode often leaves nodes talking via relay only.

## vs [Samba](../samba/)

| | Samba | Syncthing |
|---|--------|-----------|
| Use | Open files on the LAN (`smb://…`) | Keep folders **in sync** across Pi, PC, phone |
| Typical access | While on LAN | Changes propagate when devices are online |

Both can coexist: Samba for browsing, Syncthing for mirroring a project folder.

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Official-style layout: host network, `/var/syncthing` + `/sync` mounts |
| `env.example` | Copy to `.env` — paths, `PUID`/`PGID`, optional GUI bind |
| `data/` | Syncthing config and database (gitignored) |

## One-time setup

```bash
cd ~/docker-apps/syncthing
cp env.example .env
nano .env
mkdir -p "$SYNCTHING_HOME" "$SYNC_FOLDER"
sudo chown -R "$USER:$USER" "$SYNCTHING_HOME" "$SYNC_FOLDER"
docker compose up -d
docker compose logs -f syncthing
```

Open the web UI:

- Default (secure): **`http://127.0.0.1:8384`** on the Pi only, or
- LAN: set **username and password** under **Actions → Settings → GUI**, then set listen address to `0.0.0.0:8384` (or `STGUIADDRESS=0.0.0.0:8384` in `.env` and recreate).

On another machine: install Syncthing, **Add remote device** with the Pi’s **Device ID** (shown in the web UI). Share a folder and map the Pi side to **`/sync`** (container path).

## Best practices (from upstream)

1. **Host network** — already set in this compose file; do not switch to published ports unless you accept worse LAN discovery.
2. **GUI** — if reachable beyond localhost, **always** set GUI user/password; prefer TLS for anything outside trusted LAN.
3. **Permissions** — `PUID`/`PGID` must match ownership of `SYNC_FOLDER` on the host.
4. **Folders** — in the UI, add **`/sync`** as the folder path for data you mount from the host; keep `SYNCTHING_HOME` for Syncthing’s own state under `/var/syncthing`.
5. **Send-only / receive-only** — use folder types when you want backup-style one-way sync.
6. **Do not expose** ports **22000** / **8384** on the public internet without VPN or strict firewall; prefer **[WireGuard](../wireguard/)** for remote access.
7. **Versioning / ignores** — configure in the folder settings (`.stversions`, ignore patterns) before syncing large trees like `node_modules`.

## Ports (host network)

Syncthing binds on the **host** directly:

| Port | Purpose |
|------|---------|
| **8384** | Web GUI |
| **22000** | Sync (TCP and UDP) |
| **21027/udp** | Local discovery |

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose restart
docker compose logs -f syncthing
```

After editing `.env` paths or `STGUIADDRESS`: `docker compose up -d --force-recreate`.

## Troubleshooting

| Issue | Fix |
|-------|-----|
| Slow sync on LAN | Confirm **host** network; check **Remote Devices** use LAN address, not relay |
| Permission errors | `chown -R PUID:PGID` on `SYNC_FOLDER` |
| GUI unreachable from laptop | Set GUI to listen on `0.0.0.0:8384` and set credentials; open `http://<pi-ip>:8384` |
| Healthcheck failing | Wait for first start; check `curl -s 127.0.0.1:8384/rest/noauth/health` on the Pi |

## Optional [Caddy](../caddy/) front door

The GUI uses WebSockets; reverse-proxying Syncthing is possible but fiddly. On a homelab Pi, **`http://<LAN-IP>:8384`** with GUI auth is the usual pattern (see [Caddy landing page](../caddy/site/index.html.example) port link).
