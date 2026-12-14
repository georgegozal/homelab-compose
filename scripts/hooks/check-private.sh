#!/usr/bin/env bash
# Block staged gitignored files, real home paths, and non-placeholder RFC1918 IPs.
set -uo pipefail
fail=0
# Files from args (pre-commit passes them) or, standalone, everything staged.
if [ $# -gt 0 ]; then staged=$(printf '%s\n' "$@")
else staged=$(git diff --cached --name-only --diff-filter=ACMR); fi
[ -z "$staged" ] && exit 0

# 1) Force-added files that .gitignore says must stay local (.env, Caddyfile, path-enabled/*, ...)
bad=$(printf '%s\n' "$staged" | git check-ignore --no-index --stdin || true)
[ -n "$bad" ] && { echo "Staged files match .gitignore (live config/secrets?):"; echo "$bad"; fail=1; }

# 2) Content checks on the staged blob (not the working tree)
allow_home='/home/(USER|pi|your-user)\b'
allow_ip=':(192\.168\.0\.(0|10|20)|192\.168\.1\.0|10\.0\.0\.[01]|10\.0\.1\.1|10\.13\.13\.[0-9]+|172\.16\.0\.0)$'
while IFS= read -r f; do
  [ -n "$f" ] || continue
  git show ":$f" | grep -Iq . || continue          # skip binary/empty
  body=$(git show ":$f")
  hits=$(printf '%s\n' "$body" | grep -nE '/(home|Users)/[A-Za-z0-9._-]+' | grep -vE "$allow_home" || true)
  [ -n "$hits" ] && { echo "$f: real home path?"; echo "$hits"; fail=1; }
  ips=$(printf '%s\n' "$body" | grep -noE '\b(10\.[0-9]{1,3}|172\.(1[6-9]|2[0-9]|3[01])|192\.168)\.[0-9]{1,3}\.[0-9]{1,3}\b' \
        | grep -vE "$allow_ip" || true)
  [ -n "$ips" ] && { echo "$f: non-placeholder LAN IP (use 192.168.0.10 or <LAN-IP>)"; echo "$ips"; fail=1; }
done <<< "$staged"
exit $fail
