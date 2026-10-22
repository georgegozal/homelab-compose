# Glances (Docker Compose)

Cross-platform system monitor (CPU, RAM, disks, network, Docker) — [GitHub](https://github.com/nicolargo/glances) · [Docker docs](https://glances.readthedocs.io/en/latest/docker.html) · [Docker Hub](https://hub.docker.com/r/nicolargo/glances)

Image: `nicolargo/glances:latest-full` (Alpine “full” tag, amd64 + arm64). Lighter than Grafana for a quick host glance; complements [Uptime Kuma](../uptime-kuma/) / [Grafana](../grafana/).

## Files

| File | Purpose |
|------|---------|
| `docker-compose.yml` | Host PID + host network web UI (upstream pattern) |
| `env.example` | Copy to `.env` — `GLANCES_OPT`, `TZ` |
| `glances.conf.example` | Optional config (password, refresh) |

## Setup

```bash
cd ~/docker-apps/glances
cp env.example .env
docker compose up -d
docker compose logs -f glances
```

Open **`http://<HOST>:61208`** (`network_mode: host` — port is fixed at **61208**).

### What you get

- Live host CPU / memory / load / temperatures (when available)
- Disk and network rates
- Docker container list via mounted `docker.sock` (read-only)

### Security

The container can **see all Docker containers** via the socket and reads host root as `/rootfs` (ro). Keep Glances on **LAN / VPN only** — do not publish `:61208` to the open internet without a password and reverse-proxy controls.

Glances has no real login of its own for casual use. Prefer protecting it at **Caddy** with HTTP basic auth (same idea as in the local **deployer** app’s proxy docs: the proxy asks for the password so nothing has to change inside the app). Optionally you can also set a Glances-native password in `glances.conf` (see below).

### SMART disks (optional)

Upstream can enable the `smart` plugin with extra capabilities. This stack leaves that off by default (Scrutiny already covers SMART). See [upstream compose](https://github.com/nicolargo/glances/blob/develop/docker-compose/docker-compose.yml) if you want it.

## Caddy (optional hostname + basic auth)

```bash
cd ~/docker-apps/caddy/conf
cp sites-available/glances.caddy.example sites-available/glances.caddy
ln -sf ../sites-available/glances.caddy sites-enabled/glances.caddy
# edit sites-available/glances.caddy — add basic_auth (below)
cd ~/docker-apps/caddy
docker compose exec -w /etc/caddy caddy caddy validate
docker compose exec -w /etc/caddy caddy caddy reload
```

Point `glances.lan` at the host (Pi-hole Local DNS or `/etc/hosts`).

### Password hash for Caddy `basic_auth`

Caddy’s `basic_auth` expects a **bcrypt** hash next to the username (not a plaintext password). Generate the hash with Caddy itself (interactive prompt — avoids putting the password on the command line / in shell history):

```bash
docker run --rm -it caddy:2-alpine caddy hash-password
# type the password when prompted; it prints a $2a$… hash
```

Equivalent one-liner (password appears in `ps` / shell history — avoid on shared hosts):

```bash
docker run --rm caddy:2-alpine caddy hash-password --plaintext 'your-password'
```

Paste into the site block (username + hash). Example shape:

```caddy
http://glances.lan {
	basic_auth {
		viewer $2a$14$…………………………
	}
	reverse_proxy host.docker.internal:61208
}
```

Notes (aligned with deployer’s hash helper):

- Format inside `basic_auth { … }` is: **`username` space `bcrypt-hash`**.
- The hash is safe to keep in the config; it cannot be turned back into the password. The password itself is shown only when you generate the hash — store it in your password manager.
- If you use the local **deployer** app (`Projects/Docker/deployer`), its Proxy → edit-config page has **“Generate a password hash for basic_auth”** and prints the same kind of `user hash` line to paste.

### Optional: Glances-native password (in-app)

Instead of (or in addition to) Caddy basic auth, Glances can require its own password via config:

1. `cp glances.conf.example glances.conf`
2. Generate a Glances password hash:  
   `docker run --rm -it nicolargo/glances:latest-full glances --set-password`
3. Put the hash under `[outputs]` → `password = …` in `glances.conf`
4. Uncomment the conf volume in `docker-compose.yml` and set  
   `GLANCES_OPT=-C /glances/conf/glances.conf -w` in `.env`, then recreate.

## Day-to-day

```bash
docker compose pull && docker compose up -d
docker compose logs -f glances
```
