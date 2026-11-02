# Host documentation

Guides for software that runs **on the Linux host**, not inside the Compose stacks in this repo.

Use these when you harden or operate the machine that runs Docker (Raspberry Pi, small VPS, etc.). App-specific setup stays in each app’s **`README.md`**.

Suggested order for a **new machine**: [bootstrap.md](./bootstrap.md) → [docker.md](./docker.md) → optional hardening → app READMEs.

| Doc | Description |
|-----|-------------|
| [bootstrap.md](./bootstrap.md) | Checklist: OS → Docker → clone repo → Caddy / Pi-hole |
| [docker.md](./docker.md) | Docker Engine, Compose plugin, non-root `docker` group |
| [ssh.md](./ssh.md) | Keys, `sshd` hardening |
| [fail2ban.md](./fail2ban.md) | Block repeated failed logins (SSH) |
| [storage.md](./storage.md) | USB/NAS mounts, `fstab`, bind-mount permissions |
| [unattended-upgrades.md](./unattended-upgrades.md) | Automatic security updates |
| [firewall.md](./firewall.md) | UFW basics for LAN / exposed services |
| [maintenance.md](./maintenance.md) | Disk, prune, image updates, logs, reboots |

**Placeholders:** examples use `<LAN-IP>`, `your-user`, and generic paths — not a specific operator’s machine.
