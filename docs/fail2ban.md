# Fail2ban on the homelab host

[Fail2ban](https://github.com/fail2ban/fail2ban) watches log files for signs of abuse (failed SSH passwords, repeated 401s, etc.) and **temporarily bans** the source IP using the host firewall (`nftables` or `iptables`).

It is **not** a Docker service in this repo: install it with the OS package manager on the Pi or server itself.

## When it helps

| Scenario | Worth enabling? |
|----------|-----------------|
| **SSH** reachable from the internet or a wide VPN | **Yes** — high value |
| **SSH** LAN-only, strong keys, no password login | Optional — low risk, still cheap to run |
| **Caddy / HTTP** on port 80/443 exposed to the internet | Consider filters or [CrowdSec](https://www.crowdsec.net/) later; SSH jail is the easy first step |
| Everything LAN-only behind WireGuard | Optional — many homelabs skip it |

Fail2ban does **not** replace good hygiene: key-based SSH, no default passwords, firewall (`ufw` / `nftables`), and keeping services off public ports when possible.

## Install (Debian / Raspberry Pi OS)

```bash
sudo apt update
sudo apt install -y fail2ban
sudo systemctl enable --now fail2ban
```

Check status:

```bash
sudo systemctl status fail2ban
sudo fail2ban-client status
```

## Basic configuration

Debian ships defaults in `/etc/fail2ban/jail.conf`. **Do not edit that file** — it is overwritten on upgrades. Use **`/etc/fail2ban/jail.local`** for overrides.

```bash
sudo install -m 0644 /dev/null /etc/fail2ban/jail.local
sudo nano /etc/fail2ban/jail.local
```

Minimal example — **SSH only**, sensible defaults:

```ini
[DEFAULT]
# Ban for 1 hour; 10 minutes window; 5 failures
bantime  = 1h
findtime = 10m
maxretry = 5
# Email requires MTA setup; leave empty on a Pi unless you configure mail
destemail = root@localhost
sender = fail2ban@<hostname>

[sshd]
enabled = true
port    = ssh
logpath = %(sshd_log)s
backend = %(sshd_backend)s
```

Apply:

```bash
sudo systemctl restart fail2ban
sudo fail2ban-client status sshd
```

### Harden SSH first (recommended)

Fail2ban helps after failed attempts; disabling password login stops most noise:

```bash
# /etc/ssh/sshd_config — verify or set:
# PasswordAuthentication no
# PermitRootLogin no
sudo systemctl reload ssh
```

Use **`ssh-copy-id your-user@<LAN-IP>`** before turning off passwords.

## Day-to-day

List jails and banned IPs:

```bash
sudo fail2ban-client status
sudo fail2ban-client status sshd
```

Unban one IP (replace `203.0.113.50`):

```bash
sudo fail2ban-client set sshd unbanip 203.0.113.50
```

Follow the log:

```bash
sudo journalctl -u fail2ban -f
```

## Optional: stricter SSH or repeat offenders

In `jail.local`, under `[sshd]`:

```ini
maxretry = 3
bantime  = 24h
```

**Recidive** jail (ban longer if the same IP keeps coming back) — add only if you understand your `findtime` / `bantime` interaction; see [Fail2ban wiki](https://github.com/fail2ban/fail2ban/wiki/How-to-configure-persistent-banning).

## Caddy and Docker (advanced)

Caddy in this repo usually runs **in a container**. Fail2ban on the **host** only sees Caddy logs if you:

- mount an **access log** to a host path and point a custom `filter.d` + `jail` at it, or  
- use a **log driver** / sidecar that writes to a host file.

That is service-specific and easy to get wrong (path, log format, `CLIENT_IP` behind proxy). For HTTP brute-force on a homelab, many people start with **SSH jail only**, then add **CrowdSec** or a cloud/WAF if the site is truly public.

If Caddy is **LAN-only** via WireGuard, HTTP jails are rarely worth the effort.

## Troubleshooting

| Symptom | Check |
|---------|--------|
| `fail2ban-client` shows no jails | `[sshd] enabled = true` in `jail.local`; `systemctl restart fail2ban` |
| SSH jail never bans | `logpath` matches your auth log (`/var/log/auth.log` on Debian); try `sudo fail2ban-client set sshd banip 203.0.113.1` then unban to test firewall |
| Locked yourself out | From console/LAN: unban IP or stop fail2ban: `sudo systemctl stop fail2ban` |
| Ban breaks something legitimate | Whitelist in `jail.local`: `ignoreip = 127.0.0.1/8 192.168.0.0/24` (use **your** LAN CIDR) |

Backend on recent Raspberry Pi OS may use **`systemd`** for sshd logs; if bans never trigger, set in `[sshd]`:

```ini
backend = systemd
```

(Only when the default backend does not see your SSH failures — see `man jail.conf`.)

## Related

- [ssh.md](./ssh.md) — keys and `sshd` before relying on bans  
- [firewall.md](./firewall.md) — limit who can reach SSH at all  

## References

- [Fail2ban documentation](https://fail2ban.readthedocs.io/)
- [Debian Fail2ban wiki](https://wiki.debian.org/Fail2ban)
