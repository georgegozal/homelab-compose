# Docker Engine and Compose (Debian / Ubuntu / Raspberry Pi OS)

Install [Docker Engine](https://docs.docker.com/engine/) and the **Compose v2 plugin** on the host that runs the stacks in this repo. Raspberry Pi OS is Debian-based — use the same steps on **arm64** (64-bit) images.

Do **not** rely on the old standalone `docker-compose` Python package; use **`docker compose`** (plugin).

## Prerequisites

- 64-bit **Debian**, **Ubuntu**, or **Raspberry Pi OS** (Bookworm or newer recommended)
- A user with `sudo`
- SSH access (local console or network)

## Install from Docker’s apt repository

Official guide: [Install Docker Engine on Debian](https://docs.docker.com/engine/install/debian/) (Ubuntu has a parallel page).

Summary:

```bash
sudo apt update
sudo apt install -y ca-certificates curl
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.asc] \
  https://download.docker.com/linux/debian \
  $(. /etc/os-release && echo "${VERSION_CODENAME}") stable" \
  | sudo tee /etc/apt/sources.list.d/docker.list > /dev/null

sudo apt update
sudo apt install -y docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
```

**Ubuntu:** use `https://download.docker.com/linux/ubuntu` in the `curl` URL and `docker.list` line instead of `debian`.

Enable and start Docker:

```bash
sudo systemctl enable --now docker
sudo systemctl status docker
```

### Optional: convenience script

Docker publishes [https://get.docker.com/](https://get.docker.com/). Read the script before piping to `sh` if you use it; the apt repo steps above are easier to audit for a homelab doc.

## Run Docker without sudo

Add your login user to the `docker` group:

```bash
sudo usermod -aG docker your-user
```

**Log out and back in** (or reboot) so the group membership applies. A new SSH session is enough if you use `newgrp docker` for a quick test.

Verify as **your-user** (not root):

```bash
docker run --rm hello-world
docker compose version
```

Expected: hello-world prints a success message; compose reports `v2.x`.

## Troubleshooting

| Problem | Fix |
|---------|-----|
| `permission denied` on `/var/run/docker.sock` | Group change not active — reconnect SSH or reboot; confirm `groups` includes `docker` |
| `docker: command not found` | Package install failed or PATH issue — reinstall `docker-ce-cli` |
| `docker compose` unknown | Install **`docker-compose-plugin`**, not legacy `docker-compose` |
| Service won’t start | `sudo journalctl -u docker -e`; on Pi, check disk space and SD card health |

## Next steps

- [bootstrap.md](./bootstrap.md) — clone this repo and bring up first stacks  
- Per-app setup — each folder’s **`README.md`** (e.g. [caddy](../caddy/README.md), [pi-hole](../pi-hole/README.md))
