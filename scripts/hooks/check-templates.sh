#!/usr/bin/env bash
# Validate staged templates: compose, Caddy, nginx. Runs on amd64 and arm64 (Pi).
set -euo pipefail
CADDY_IMG=${CADDY_IMG:-caddy:2-alpine}
NGINX_IMG=${NGINX_IMG:-nginx:stable-alpine}
root=$(git rev-parse --show-toplevel)
cd "$root"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
# Export the *index* (staged content) only: no .env, no gitignored live files.
git checkout-index --all --prefix="$tmp/"
cd "$tmp"
fail=0

# Materialise templates the way a user would (cp X.example X).
for f in */env.example; do cp "$f" "$(dirname "$f")/.env"; done
for f in */docker-compose.override.yml.example; do [ -e "$f" ] && cp "$f" "${f%.example}"; done

echo "== docker compose config"
for f in */docker-compose.yml; do
  if ! out=$(docker compose -f "$f" config --quiet 2>&1); then echo "FAIL $f"; echo "$out"; fail=1; fi
done

echo "== caddy validate + fmt"
c=caddy/conf
cp $c/Caddyfile.example $c/Caddyfile
for f in $c/path-available/*.caddy.example;  do cp "$f" "$c/path-enabled/$(basename "${f%.example}")"; done
for f in $c/sites-available/*.caddy.example; do cp "$f" "$c/sites-enabled/$(basename "${f%.example}")"; done
docker run --rm --network none -v "$tmp/$c:/etc/caddy:ro" "$CADDY_IMG" \
  caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile >/dev/null 2>"$tmp/caddy.log" \
  || { echo "FAIL caddy validate"; grep -E '"level":"error"|Error' "$tmp/caddy.log"; fail=1; }
for f in $(cd $c && ls Caddyfile.example path-available/*.example sites-available/*.example); do
  docker run --rm --network none -v "$tmp/$c:/etc/caddy:ro" "$CADDY_IMG" caddy fmt --diff "/etc/caddy/$f" >/dev/null 2>&1 \
    || { echo "FAIL caddy fmt: $c/$f (run: caddy fmt --overwrite)"; fail=1; }
done

echo "== nginx -t"
n=nginx/conf
cp $n/nginx.conf.example $n/nginx.conf
for f in $n/conf.d/*.conf.example;        do cp "$f" "${f%.example}"; done
for f in $n/path-available/*.conf.example; do cp "$f" "$n/path-enabled/$(basename "${f%.example}")"; done
docker run --rm --network none --add-host host.docker.internal:127.0.0.1 --entrypoint nginx \
  -v "$tmp/$n/nginx.conf:/etc/nginx/nginx.conf:ro" \
  -v "$tmp/$n/proxy_params:/etc/nginx/proxy_params:ro" \
  -v "$tmp/$n/conf.d:/etc/nginx/conf.d:ro" \
  -v "$tmp/$n/path-enabled:/etc/nginx/path-enabled:ro" \
  -v "$tmp/$n/sites-enabled:/etc/nginx/sites-enabled:ro" \
  "$NGINX_IMG" -t -q || { echo "FAIL nginx -t"; fail=1; }

exit $fail
