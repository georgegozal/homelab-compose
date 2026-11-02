# Unattended upgrades (Debian / Raspberry Pi OS)

Install **security updates** automatically so a homelab Pi or server is not left unpatched for months. This is host-level configuration — not a Docker container.

## Install

```bash
sudo apt update
sudo apt install -y unattended-upgrades apt-listchanges
```

On Raspberry Pi OS / Debian, the package often enables a default config; verify it is active:

```bash
sudo systemctl status unattended-upgrades
```

## Configure

Main config: **`/etc/apt/apt.conf.d/50unattended-upgrades`**

Typical goal: security updates from the distro, not every package bump on a fragile lab:

- Ensure **`"${distro_id}:${distro_codename}-security"`** is in **`Allowed-Origins`** (default on Debian).
- Optional: set **`Automatic-Reboot`** to `false` on a homelab you prefer to reboot manually after kernel updates.

Enable the periodic run: **`/etc/apt/apt.conf.d/20auto-upgrades`**

```text
APT::Periodic::Update-Package-Lists "1";
APT::Periodic::Unattended-Upgrade "1";
APT::Periodic::AutocleanInterval "7";
```

Dry-run (what would be upgraded):

```bash
sudo unattended-upgrades --dry-run --debug
```

## Docker caveat

**Unattended-upgrades updates the host kernel and system packages**, not your container images. Container updates remain **`docker compose pull`** / your manual process — see [maintenance.md](./maintenance.md).

After a **kernel** update, schedule a reboot when convenient.

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Nothing ever upgrades | `20auto-upgrades` values; `systemctl status unattended-upgrades`; `/var/log/unattended-upgrades/` |
| Service broke after upgrade | Pin package: `man apt_preferences`; test upgrades on a non-prod host first |

## Related

- [bootstrap.md](./bootstrap.md)  
- [maintenance.md](./maintenance.md)
