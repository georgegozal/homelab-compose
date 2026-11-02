# Host firewall (UFW)

A simple **default-deny inbound** firewall on the Linux host limits exposure when SSH, HTTP, or WireGuard face the LAN or internet. Docker publishes container ports through **iptables/nftables** rules of its own — UFW still helps for **host services** (SSH, Pi-hole DNS, WireGuard interface).

This doc uses **`ufw`** on Debian/Ubuntu/Raspberry Pi OS. Advanced setups may use **`nftables`** directly instead.

## Install and defaults

```bash
sudo apt install -y ufw
sudo ufw default deny incoming
sudo ufw default allow outgoing
```

Do **not** enable UFW until you allow SSH (or you have console access).

## Example: LAN-only homelab

Replace `192.168.0.0/24` with **your** LAN CIDR.

```bash
# SSH from LAN only
sudo ufw allow from 192.168.0.0/24 to any port 22 proto tcp comment 'SSH LAN'

# Caddy HTTP (if other LAN devices hit the Pi on port 80)
sudo ufw allow from 192.168.0.0/24 to any port 80 proto tcp comment 'HTTP LAN'

# Pi-hole DNS from LAN (if Pi-hole runs on host port 53 — see pi-hole compose)
# sudo ufw allow from 192.168.0.0/24 to any port 53

# WireGuard (UDP port from wireguard .env, often 51820)
# sudo ufw allow 51820/udp comment 'WireGuard'
```

Enable:

```bash
sudo ufw enable
sudo ufw status verbose
```

## Docker interaction

- Published ports (`ports:` in compose) are forwarded by Docker. UFW rules for those ports may still be needed depending on version and `DEFAULT_FORWARD_POLICY`.
- If a service should be **LAN-only**, prefer binding publish to the LAN IP in compose (e.g. `192.168.0.10:8080:8080`) or front everything with **Caddy** on `:80` and keep app ports unpublished.

When something “works without UFW but breaks with UFW”, check **`sudo ufw status numbered`** and Docker’s published ports with **`ss -tlnp`**.

## Internet-facing servers

Stricter pattern:

- SSH from specific IPs or via **VPN only** ([wireguard](../wireguard/README.md)).
- Allow **80/443** for Caddy if public HTTPS.
- No wide-open admin ports (Portainer, etc.) on `0.0.0.0`.

Combine with [ssh.md](./ssh.md) and [fail2ban.md](./fail2ban.md).

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Locked out of SSH | Console access; `sudo ufw disable` from local session |
| LAN can’t reach web UI | Missing allow rule for port or wrong subnet |
| WireGuard connects but no LAN | May need PostUp/iptables in WireGuard config — see wireguard README |

## Related

- [bootstrap.md](./bootstrap.md)
