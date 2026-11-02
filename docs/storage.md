# Storage and bind mounts

Docker stacks in this repo often bind-mount host paths for media, Nextcloud data, Samba shares, and app state. Plan **disks, mount points, and ownership** on the host before filling in each app’s `.env`.

## Layout (example)

Use generic paths in git; on your machine you might use:

```text
/path/to/shares/media      → Jellyfin libraries
/path/to/shares/documents  → Nextcloud / Samba
/path/to/homelab-compose/<app>/data   → app state (often default in env.example)
```

See each app’s **`env.example`** for variable names.

## USB or NAS mounts

### Identify the device

```bash
lsblk -f
sudo blkid
```

Use **UUID** in `/etc/fstab`, not `/dev/sda1` (device names can change).

### Example `/etc/fstab` line

```fstab
UUID=xxxxxxxx-xxxx-xxxx-xxxx-xxxxxxxxxxxx  /path/to/shares  ext4  defaults,noatime,nofail,x-systemd.device-timeout=10  0  2
```

For **NFS**:

```fstab
192.168.0.20:/export/media  /path/to/shares/media  nfs  defaults,_netdev,nofail,x-systemd.device-timeout=10  0  0
```

`_netdev` and `nofail` help the Pi boot if the disk or NAS is offline.

Apply and test:

```bash
sudo mkdir -p /path/to/shares
sudo mount -a
df -h /path/to/shares
```

**Reboot once** to confirm mounts come up cleanly.

## Permissions and UIDs

Containers run as specific users (often numeric **UID/GID**). If the host directory is owned only by root, the container may fail to write.

Common approaches:

1. **Match ownership** to the UID/GID documented in the app README (many LinuxServer-style images use `PUID`/`PGID` in `.env`).
2. **ACL or group** — create a `media` group, add `your-user`, set group write on the share.

Example (adjust UID/GID to your app’s docs):

```bash
sudo chown -R 1000:1000 /path/to/shares/media
```

For **Samba**, see [samba/README.md](../samba/README.md) for share users — SMB permissions are separate from Unix modes.

## SD card vs external storage on Pi

- Keep **Docker images and heavy write workloads** off a small SD when possible (USB SSD boot, or bind-mount big data to USB/NAS).
- [Scrutiny](../scrutiny/README.md) and [maintenance.md](./maintenance.md) cover disk health and log growth.

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Container starts but empty library | Wrong bind path in `.env`; mount not present (`mount \| grep shares`) |
| Permission denied in logs | `ls -la` on host path; fix `chown` / `PUID`/`PGID` |
| Boot hangs waiting for disk | `nofail`, `_netdev`, correct UUID in `fstab` |
| Read-only filesystem | `dmesg`; failing USB power; run `fsck` offline if needed |
