# Host and Docker maintenance

Routine care for a homelab Pi or small server: disk space, container updates, logs, and reboots. Compose-specific app notes stay in each **`README.md`**.

## Disk usage

Host:

```bash
df -h
sudo du -xhd1 /var/lib/docker 2>/dev/null | sort -h
```

Docker:

```bash
docker system df
```

If **`/var/lib/docker`** grows without bound, old images and build cache are usual culprits.

## Prune (use carefully)

Remove **unused** images, stopped containers, and networks:

```bash
docker system prune
```

Add **unused volumes** only if you know no stack needs orphaned named volumes:

```bash
docker system prune --volumes
```

**Do not** prune aggressively on a production homelab before backups. Prefer removing specific images: `docker image ls`, then `docker rmi <id>`.

## Updating container images

Manual pattern per stack:

```bash
cd ~/Projects/homelab-compose/<app>
docker compose pull
docker compose up -d
```

There is no single “update all stacks” command in this repo — update what you run, test one app at a time on a Pi with limited RAM.

Optional: tools like **Diun** notify when upstream tags change; they do not replace reading release notes for databases (Postgres, MariaDB, Immich).

Host packages: [unattended-upgrades.md](./unattended-upgrades.md).

## Logs and SD card wear (Pi)

Systemd journal:

```bash
journalctl --disk-usage
```

Limit retention (example — edit **`/etc/systemd/journald.conf`**):

```ini
SystemMaxUse=100M
```

Then:

```bash
sudo systemctl restart systemd-journald
```

Docker container logs default to json-file; heavy loggers can fill disk — adjust logging driver or rotation in compose if needed.

## Monitoring stacks in this repo

- [glances](../glances/README.md) — live CPU/RAM  
- [grafana](../grafana/README.md) — metrics history  
- [scrutiny](../scrutiny/README.md) — disk SMART  
- [uptime-kuma](../uptime-kuma/README.md) — HTTP/TCP checks  

## When to reboot

- After **kernel** updates (`/var/run/reboot-required` on Debian: `cat /var/run/reboot-required` or `ls /var/run/reboot-required`).

  ```bash
  [ -f /var/run/reboot-required ] && cat /var/run/reboot-required
  ```

- When memory is fragmented and many stacks were restarted — occasional reboot on a busy Pi is acceptable.
- After changing **cgroup** or **Docker** versions (rare on stable apt installs).

Schedule reboots during quiet hours; `docker compose` stacks with `restart: unless-stopped` come back automatically.

## Backups (reminder)

Host docs do not replace a backup strategy. Back up at least:

- Each app’s **`data/`** / bind-mounted directories  
- **`/etc`** (ssh, fstab, ufw, fail2ban)  
- Local-only files: `.env`, Caddy `path-enabled/`, `Caddyfile`

A future **`docs/backups.md`** can document Restic/Borg; until then, treat backups as mandatory for Vaultwarden, Nextcloud, and Immich.

## Related

- [storage.md](./storage.md)  
- [docker.md](./docker.md)
