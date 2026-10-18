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

- **On the Pi:** **`http://127.0.0.1:8384`**
- **From your laptop (no open LAN GUI yet):** SSH tunnel, then open **`http://localhost:8384`**:

  ```bash
  ssh -L 8384:127.0.0.1:8384 george@192.168.1.242
  ```

- **LAN browser (`http://<pi-ip>:8384`):** In **Actions → Settings → GUI**, set **username and password first**, then change listen address to **`0.0.0.0:8384`** (or `STGUIADDRESS=0.0.0.0:8384` in `.env` and `docker compose up -d --force-recreate`). Password before `0.0.0.0` avoids a briefly unprotected GUI on the network.

The official **Docker** image often listens on **`0.0.0.0:8384`** from the first start — set a GUI password immediately on first login.

### Pair devices and share a folder

1. Install Syncthing on the laptop ([syncthing.net/downloads](https://syncthing.net/downloads)).
2. **Actions → Show ID** on each side; **Add remote device** on both and accept the pairing (mutual trust).
3. **Add folder** on the Pi with path **`/sync`** (host path = `SYNC_FOLDER` in `.env`, e.g. a subfolder under [Samba](../samba/) `SHARE_PATH`).
4. **Sharing** tab → enable the laptop; accept the folder on the laptop and point it at your external drive path (e.g. `/media/you/Disk/Work`).

The Pi works well as an **always-on hub**: two devices that are never online at the same time can both sync via the Pi.

Further reading: [Syncthing docs — Getting started](https://docs.syncthing.net/intro/getting-started.html) · [GUI listen address](https://docs.syncthing.net/users/config.html#gui) · [Firewall ports](https://docs.syncthing.net/users/firewall.html).

## Best practices (from upstream)

1. **Host network** — already set in this compose file; do not switch to published ports unless you accept worse LAN discovery.
2. **GUI** — if reachable beyond localhost, **always** set GUI user/password; prefer TLS for anything outside trusted LAN.
3. **Permissions** — `PUID`/`PGID` must match ownership of `SYNC_FOLDER` on the host.
4. **Folders** — in the UI, add **`/sync`** as the folder path for data you mount from the host; keep `SYNCTHING_HOME` for Syncthing’s own state under `/var/syncthing`.
5. **Send-only / receive-only** — use folder types when you want backup-style one-way sync.
6. **Internet / router** — sync can use **relay servers** without port forwarding; **8384** (GUI) should not be forwarded on the router. Optional forward of **22000** TCP/UDP can improve direct sync speed. Remote admin: **[WireGuard](../wireguard/)** or SSH tunnel, not naked **8384** on WAN.
7. **Versioning / ignores** — configure in the folder settings (`.stversions`, `.stignore`) before syncing large trees like `node_modules`.
8. **Storage** — large libraries on a Pi belong on **SSD/USB** (not only microSD) if you sync photos or big archives.
9. **Receive Only** on the Pi — useful for phone → Pi backup folders that must not push back to the phone.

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
| High CPU on first sync | Normal — Syncthing hashes all files once; load drops after the initial scan |
| **Out of Sync** | Usually permissions — `chown -R PUID:PGID` on `SYNC_FOLDER`; check `ufw` allows **22000** and **21027/udp** on LAN |
| Won’t connect after reboot | `docker compose ps` / `docker compose up -d` (not `systemctl syncthing@…` — that is the **APT** install, not this stack) |

## Docker vs APT on the Pi

This repo uses **Docker** (`network_mode: host`, same idea as [Syncthing’s Docker README](https://github.com/syncthing/syncthing/blob/main/README-Docker.md)). Guides that install **`apt install syncthing`** + **`syncthing@user.service`** (e.g. community [Raspberry Pi Syncthing setup](https://raspberry.tips/en/raspberrypi-einsteiger/raspberry-pi-syncthing-setup)) match on concepts (device ID, folders, GUI password, relays) but use **systemd** and paths like `/home/pi/...` instead of **`/sync`** and **`docker compose`**. Do not run both installs on the same Pi without changing ports.

## Optional [Caddy](../caddy/) front door

The GUI uses WebSockets; reverse-proxying Syncthing is possible but fiddly. On a homelab Pi, **`http://<LAN-IP>:8384`** with GUI auth is the usual pattern (see [Caddy landing page](../caddy/site/index.html.example) port link).
