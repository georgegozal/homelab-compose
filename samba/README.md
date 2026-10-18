# Samba (Docker Compose)

LAN SMB file share — runs on any Docker host (Pi, client server, NAS box).

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Samba container + mounts |
| `env.example` | Copy to `.env` and fill in secrets |

## One-time setup

1. Copy this repo to the host (git clone, `scp`, etc.):

```bash
git clone git@github.com:georgegozal/docker-apps.git
# or: scp -r docker-apps USER@your-host:~/
```

2. On the server:

```bash
cd ~/docker-apps/samba
cp env.example .env
nano .env   # set SAMBA_PASSWORD (and paths if needed)
```

3. Ensure Docker + Compose are available:

```bash
docker --version
docker compose version
```

If missing:

```bash
curl -fsSL https://get.docker.com | sh
sudo usermod -aG docker $USER
# log out and back in, then continue
```

4. Start:

```bash
mkdir -p /path/to/shares   # same as SHARE_PATH in .env
docker compose up -d
docker compose ps
docker compose logs -f samba   # Ctrl+C to stop following
```

5. Note the Pi LAN IP:

```bash
hostname -I
```

## Connect from the laptop

Prefer the **LAN IP** from `hostname -I` (e.g. `192.168.0.10`).  
Ignore Docker/VPN-looking addresses like `10.0.0.1` / `10.0.1.1`.

`smb://raspberrypi.local/shares` may fail in the file manager (e.g. Thunar
“Failed to mount Windows share: Invalid argument”) even when the share is fine.
Using the IP usually works; reason is unclear (mDNS / SMB client quirks).

**File manager:**

```text
smb://192.168.0.10/shares
```

User: value of `SAMBA_USER` in `.env`  
Password: value of `SAMBA_PASSWORD`

**Mount in terminal:**

```bash
sudo mkdir -p /mnt/pi
sudo mount -t cifs //192.168.0.10/shares /mnt/pi \
  -o username=YOUR_SAMBA_USER,uid=$(id -u),gid=$(id -g)
```

Unmount:

```bash
sudo umount /mnt/pi
```

## Mounts (customize)

In `.env` (absolute paths only — Compose does **not** expand `~`):

```bash
SHARE_PATH=/home/USER/shares
SHARE_PATH=/home/USER/Downloads
SHARE_PATH=/mnt/usb/backup
```

In `docker-compose.yml`, the bind is:

```yaml
volumes:
  - ${SHARE_PATH:?Set SHARE_PATH in .env}:/mount
```

To add a second share later:

1. Add another volume, e.g. `- /mnt/media:/media`
2. Add another `-s` in `command`, e.g.  
   `-s "media;/media;yes;no;no;${SAMBA_USER}"`

Then:

```bash
docker compose up -d
```

## Day-to-day commands

```bash
cd ~/docker-apps/samba
docker compose up -d          # start
docker compose down           # stop & remove container
docker compose restart        # restart
docker compose logs -f samba  # logs
docker compose pull && docker compose up -d   # update image
```

## Firewall (if enabled)

Allow Samba on the Pi LAN interface:

```bash
sudo ufw allow from 192.168.0.0/16 to any app Samba
# or:
sudo ufw allow 445/tcp
sudo ufw allow 139/tcp
```

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Can't connect / Invalid argument | Use LAN **IP**, not `raspberrypi.local` |
| Can't connect | `hostname -I`, same Wi‑Fi/LAN, ports 445/139 |
| Auth failed | `.env` user/password; recreate: `docker compose up -d --force-recreate` |
| Permission denied writing | `USERID`/`GROUPID` match Pi user (`id -u`, `id -g`); folder writable |
| Container exits | `docker compose logs samba` |

### Test with smbclient (laptop)

```bash
sudo apt install -y smbclient
smbclient -L //192.168.0.10 -U YOUR_SAMBA_USER
smbclient //192.168.0.10/shares -U YOUR_SAMBA_USER
```

If `smbclient` works but Thunar still fails with “Invalid argument”, pin SMB dialects
on the laptop:

```bash
mkdir -p ~/.smb
cat > ~/.smb/smb.conf <<'EOF'
[global]
client min protocol = SMB2
client max protocol = SMB3
EOF
```

Then retry `smb://192.168.0.10/shares`.

Windows tip: File Explorer → `\\192.168.0.10\shares`
