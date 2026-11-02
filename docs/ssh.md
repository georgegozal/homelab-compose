# SSH hardening on the homelab host

Secure **SSH** on the machine that runs Docker before (or while) you expose services. These changes apply to **`/etc/ssh/sshd_config`** on the host — not inside containers.

## SSH keys (do this first)

On your **client** (laptop/PC):

```bash
ssh-keygen -t ed25519 -C "your-user@homelab"
ssh-copy-id your-user@<LAN-IP>
```

Confirm key login works:

```bash
ssh your-user@<LAN-IP>
```

Keep one **working** session open while testing changes below so you do not lock yourself out.

## Recommended `sshd` settings

Edit config:

```bash
sudo nano /etc/ssh/sshd_config
```

Typical homelab hardening (enable only what you understand):

```text
PermitRootLogin no
PasswordAuthentication no
PubkeyAuthentication yes
# Optional: limit who may log in
AllowUsers your-user
# Optional: change port (remember firewall + client ~/.ssh/config)
# Port 2222
```

Validate and reload:

```bash
sudo sshd -t
sudo systemctl reload ssh
```

Open a **new** terminal and test login before closing the old session.

## Raspberry Pi / Debian notes

- **`your-user`** must exist and be in group `sudo` if you need admin commands.
- If you disable passwords before copying a key, use local console or re-enable `PasswordAuthentication yes` once from physical access.

## Fail2ban

After keys are in place, optional **Fail2ban** reduces brute-force noise on password-less setups (still useful if you temporarily enable passwords or expose SSH):

See [fail2ban.md](./fail2ban.md).

## Related

- [firewall.md](./firewall.md) — restrict who can reach SSH at all  
- [bootstrap.md](./bootstrap.md) — where SSH fits in a new install

## Troubleshooting

| Symptom | Check |
|---------|--------|
| Permission denied (publickey) | Wrong key on client; `~/.ssh/authorized_keys` on server; file modes `700` `~/.ssh`, `600 authorized_keys` |
| Connection refused | SSH not running: `sudo systemctl status ssh`; firewall blocking port |
| Locked out | Local keyboard/monitor, or provider console (VPS); fix `sshd_config` or restore from backup |
