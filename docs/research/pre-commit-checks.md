# Pre-commit checks for homelab-compose

Research note from 2026-12-14. It covers which checks can validate this repo before a commit, and how to run each one locally (git hook or the pre-commit framework) and in GitHub Actions. Every claim cites a primary source. Where the docs were unclear, the behaviour was checked locally: Docker Compose v5.8.1, `caddy:2-alpine` (v2.11.6), `nginx:stable-alpine` (1.30.6), and yamllint 1.38.0 in a throwaway venv. All runs used a scratch export of the tracked files, so no real `.env` was read.

---

## Summary: recommended minimal setup (ranked by value / effort)

| # | Check | Value | Effort | Runs on Pi (arm64) |
|---|-------|-------|--------|--------------------|
| 1 | **Gitignored or live file staged** (`git check-ignore --no-index` on staged paths) | Stops `.env`, `conf/Caddyfile`, `path-enabled/*.caddy` from being force-added | Tiny (pure git) | Yes |
| 2 | **Private-data grep** for `/home/<name>`, `/Users/<name>`, and RFC1918 IPs outside a placeholder allowlist | Enforces the AGENTS.md placeholder rules | Tiny (bash + grep) | Yes |
| 3 | **`docker compose config --quiet`** on each stack, with `env.example` copied to `.env` in a temp export | Catches schema errors, typos, and missing required vars in templates | Low (Docker already on the host) | Yes |
| 4 | **`caddy validate` + `caddy fmt --diff`** in the official image, with all `.example` snippets enabled | Catches broken Caddy snippets. **It already finds one issue** (see below) | Low | Yes (image is multi-arch) |
| 5 | **`nginx -t`** in the official image, with all `.example` snippets enabled | **It already finds a real bug** (see below) | Low | Yes |
| 6 | **gitleaks** (`gitleaks-docker` hook) | Finds generic secrets such as tokens and keys | Low to medium (needs an allowlist for `change-me` placeholders) | Yes (arm64 image) |
| 7 | **yamllint** with a compose-friendly config | Style and syntax. Mostly overlaps with #3 | Low | Yes (Python) |
| 8 | pre-commit-hooks basics (`check-merge-conflict`, `end-of-file-fixer`, `detect-private-key`, `check-added-large-files`) | Hygiene | Tiny | Yes |
| - | shellcheck / markdownlint / link check | Low for this repo: no tracked `.sh` files yet, and link checks need the network | Optional, CI only | — |

**Recommended wiring:** use the **pre-commit framework** with two local bash scripts (`check-private.sh` and `check-templates.sh`) plus the gitleaks, yamllint and pre-commit-hooks repos. In CI, the same config runs with `pre-commit run --all-files`, plus a full-history gitleaks scan. Everything works on a Raspberry Pi. pre-commit is Python, and every container image used here publishes `linux/arm64`. The heavier template checks (#3–#5) take a few seconds of `docker run`, so they only trigger when compose, Caddy, nginx or `env.example` files change (see the `files:` regexes below).

**Issues the proposed checks already find in the current `main`:**

1. **`nginx -t` fails** once `path-available/miniflux.conf.example` or `pihole.conf.example` is enabled. Both use `include /etc/nginx/proxy_params;`, but the official `nginx` image ships no `proxy_params` file (the directory has `fastcgi_params`, `scgi_params`, `uwsgi_params`, `mime.types`, …), and the repo doesn't provide one. A user who follows the README hits the same error in production.
   `nginx: [emerg] open() "/etc/nginx/proxy_params" failed (2: No such file or directory) in /etc/nginx/path-enabled/miniflux.conf:16`
2. **`caddy fmt --diff` fails on `caddy/conf/Caddyfile.example`**: the file has no trailing newline. The diff shows only a `+` empty line at EOF, and the exit code is 1.
3. **`scrutiny/docker-compose.yml` cannot be validated on a fresh clone.** Its top-level `include: - docker-compose.devices.yml` points at a gitignored file, so `docker compose config` fails with `open …/scrutiny/docker-compose.devices.yml: no such file or directory` until the `.example` is copied. A check has to copy the template first, and the README should say the copy is mandatory.

---

## 1. `docker compose config`

**What it catches:** compose-spec schema violations (unknown keys, wrong types), interpolation errors, `${VAR:?msg}` required variables with no value, missing `env_file` and `include` targets, and bad volume or port syntax after interpolation.

**Reference:** `docker compose config` "renders the actual data model to be applied on the Docker Engine". `-q, --quiet` means "Only validate the configuration, don't print anything". Other flags include `--no-interpolate` and `--no-env-resolution` ("Don't resolve service env files"). [docs.docker.com: compose config](https://docs.docker.com/reference/cli/docker/compose/config/)

### How `.env` is found

- Without `--env-file`, Compose reads `.env` from the **project directory**. That is `--project-directory` if given, otherwise the directory of the first `-f` file, otherwise `PWD`. [Variable interpolation](https://docs.docker.com/compose/how-tos/environment-variables/variable-interpolation/)
- `--env-file` "overrides the default file path". It can be repeated, and later files override earlier ones. [same page](https://docs.docker.com/compose/how-tos/environment-variables/variable-interpolation/)
- `${VAR:?error}` gives the value if it is set and non-empty, "otherwise exit with error". An unset plain `${VAR}` is replaced with an empty string. [same page](https://docs.docker.com/compose/how-tos/environment-variables/variable-interpolation/) In local testing, Compose v5.8.1 also prints a `level=warning msg="The \"X\" variable is not set. Defaulting to a blank string."` line.

**Gotcha: running locally picks up your real `.env`.** `docker compose -f caddy/docker-compose.yml config` on the Pi reads `caddy/.env` (several stacks have one locally). That validates your live config, not the template. To validate templates, run on a **temporary export of the index** (see `check-templates.sh` below), not on the working tree.

### Results on the tracked files (scratch export, no `.env` present)

Command per stack: `docker compose -f <app>/docker-compose.yml config --quiet`

| Result | Stacks |
|--------|--------|
| Pass with no `.env` (all vars have `:-default`) | caddy, glances, it-tools, mealie, nginx, portainer, uptime-kuma |
| Fail: required var missing (`required variable X is missing a value: Set X in .env`) | grafana, homepage, jellyfin, miniflux, nextcloud, pi-hole, syncthing, vaultwarden, wireguard |
| Fail: invalid spec after empty interpolation (`invalid spec: :/var/lib/postgresql/data: empty section between colons`) | immich (`${UPLOAD_LOCATION}` / `${DB_DATA_LOCATION}` have no `:?` guard) |
| Fail: `env_file: - .env` not found (`env file …/convertx/.env not found: stat …: no such file or directory`) | convertx, immich, pi-hole, syncthing, vaultwarden |
| Fail: `include` target missing | scrutiny |

### Option A: `--env-file <app>/env.example`

```bash
docker compose -f vaultwarden/docker-compose.yml --env-file vaultwarden/env.example config --quiet
```

This fixes interpolation, so grafana, homepage, jellyfin, nextcloud, wireguard, miniflux and samba pass. **It does not satisfy `env_file: - .env`.** `env_file` is a separate mechanism that loads variables into the container, and it still requires `.env` to exist (convertx, immich, pi-hole, syncthing and vaultwarden still fail). Adding `--no-env-resolution` made those pass in testing (exit 0), because Compose then skips reading service env files. The trade-off is that the `env_file` contents are never checked.

### Option B (recommended): copy templates into a temp export

```bash
tmp=$(mktemp -d); git checkout-index --all --prefix="$tmp/"   # staged content only
cd "$tmp"
for f in */env.example; do cp "$f" "$(dirname "$f")/.env"; done
for f in */docker-compose.devices.yml.example; do cp "$f" "${f%.example}"; done
for f in */docker-compose.yml; do docker compose -f "$f" config --quiet || echo "FAIL $f"; done
```

Result: **all 20 stacks exit 0.** A deliberately broken file (`restartt: no`) fails with `validating bad.yml: services.a.restartt false schema`, exit 1. This mirrors exactly what a user does (`cp env.example .env`), so it also proves each `env.example` is complete.

`git checkout-index --prefix=<dir>/ -a` "will 'export' the index into the specified directory". [git-checkout-index](https://git-scm.com/docs/git-checkout-index) This validates what is staged, not unstaged edits.

### `env_file` with `required: false`

Since Compose 2.24.0, `env_file` accepts a long form with `required: false`: "When `required` is set to `false` and the `.env` file is missing, Compose silently ignores the entry." [Set environment variables](https://docs.docker.com/compose/how-tos/environment-variables/set-environment-variables/) This would let Option A work without `--no-env-resolution`. It is a template change, though, and it hides a missing `.env` at deploy time too. Not recommended solely for CI.

### Multiple files, the devices override and `include`

- Jellyfin's devices file is a **merge override** (not included by default): `docker compose -f jellyfin/docker-compose.yml -f jellyfin/docker-compose.devices.yml config --quiet` gives exit 0. Files merge "in the order they're specified", and paths are "relative to the base Compose file". [Merge](https://docs.docker.com/compose/how-tos/multiple-compose-files/merge/)
- Scrutiny uses top-level `include:`. Included files resolve relative paths and `.env` from their own directory. [include](https://docs.docker.com/reference/compose-file/include/) The docs don't say whether a missing include is fatal. Testing shows it is: `open …/docker-compose.devices.yml: no such file or directory`. Passing `-f scrutiny/docker-compose.devices.yml.example` as a second file doesn't help, because the `include` is resolved first. Copying the `.example` is required.

---

## 2. YAML linting (yamllint)

**What it catches:** duplicate keys, bad indentation, truthy ambiguity, and syntax errors in compose, Homepage and Prometheus YAML. `docker compose config` already catches most semantic errors in compose files, so yamllint mainly adds value for the non-compose YAML (`homepage/config/*.yaml`, `grafana/prometheus/prometheus.yml`) and for consistency.

**Reference:** yamllint looks for `.yamllint`, `.yamllint.yaml` or `.yamllint.yml` in the current or a parent directory. `extends: default` inherits the defaults. The default `yaml-files` patterns are `*.yaml`, `*.yml` and `.yamllint`, so **`*.yml.example` is not linted unless added**. [yamllint configuration](https://yamllint.readthedocs.io/en/stable/configuration.html) Rule defaults: `line-length: max: 80`, `document-start: present: true`, `truthy: allowed-values ['true','false'], check-keys: true`, `comments: min-spaces-from-content: 2`. [yamllint rules](https://yamllint.readthedocs.io/en/stable/rules.html)

**Measured:** default config on the 26 tracked YAML files gives **23 `document-start` warnings and 44 `line-length` errors** (comment lines with URLs, up to 163 characters). The proposed config below gives **0 problems, exit 0**:

```yaml
# .yamllint.yml (proposal)
extends: default
yaml-files:
  - '*.yaml'
  - '*.yml'
  - '*.yml.example'
  - '*.yaml.example'
  - '.yamllint'
rules:
  document-start: disable      # compose files never start with ---
  line-length: disable         # long URL comments are normal here
  truthy:
    check-keys: false          # avoid noise on keys like `on:` in GH workflows
  comments:
    min-spaces-from-content: 1
```

Run: `yamllint -c .yamllint.yml -f parsable $(git ls-files '*.yml' '*.yaml' '*.yml.example' '*.yaml.example')`. The available `-f` formats are `parsable,standard,colored,github,auto` (from `yamllint --help`, v1.38.0).

**Gotcha:** in directory mode (`yamllint .`), yamllint lints gitignored live files too, such as a local `homepage/config/services.yaml`. Pass explicit tracked files (pre-commit does this), or use `ignore-from-file: .gitignore`. [configuration](https://yamllint.readthedocs.io/en/stable/configuration.html)

`check-yaml` from pre-commit-hooks ("Attempts to load all yaml files to verify syntax") is a cheaper syntax-only alternative. [pre-commit-hooks README](https://github.com/pre-commit/pre-commit-hooks)

---

## 3. Caddyfile validation (`.example` templates)

**Reference:**
- `caddy validate` "loads and provisions all of its modules as if to start the config, but the config is not actually started", and "is a stronger error check than merely serializing a config as JSON". `caddy adapt --validate` also loads and provisions, but "a config which is successfully adapted may still fail validation". [Caddy CLI](https://caddyserver.com/docs/command-line)
- `caddy fmt --diff` prints `-` and `+` lines, and the command "will exit with code `1` if there are any differences". `--overwrite` writes the result in place. [Caddy CLI](https://caddyserver.com/docs/command-line)
- `import` globs are relative to the importing file, a trailing `*` ignores dotfiles (so `.gitkeep` is skipped), and "an empty glob pattern is not an error". [import directive](https://caddyserver.com/docs/caddyfile/directives/import)
- The official image reads `/etc/caddy/Caddyfile`, the working directory is `/etc/caddy`, and it is published for `arm64v8` among others. [Docker Hub: caddy](https://hub.docker.com/_/caddy)

**Snippet files are not standalone.** `path-available/*.caddy.example` contain bare matchers and `handle` blocks meant to sit inside `:80 { … }`. Adapting one directly fails:
`request matchers may not be defined globally, they must be in a site block; found @piholeRoot, at /etc/caddy/path-available/pihole.caddy.example:7`
So validate them **through the main Caddyfile**, by copying every snippet into `path-enabled/` and `sites-enabled/` in a temp export:

```bash
c="$tmp/caddy/conf"   # $tmp = git checkout-index export
cp $c/Caddyfile.example $c/Caddyfile
for f in $c/path-available/*.caddy.example;  do cp "$f" "$c/path-enabled/$(basename "${f%.example}")"; done
for f in $c/sites-available/*.caddy.example; do cp "$f" "$c/sites-enabled/$(basename "${f%.example}")"; done
docker run --rm --network none -v "$c:/etc/caddy:ro" caddy:2-alpine \
  caddy validate --config /etc/caddy/Caddyfile --adapter caddyfile
```

Results:
- With empty `path-enabled/`: `Valid configuration`, exit 0. The empty glob is fine.
- With all 3 path snippets and 5 site snippets enabled: `Valid configuration`, exit 0. The placeholder bcrypt hash in `glances.caddy.example` does not fail validation.
- With an injected typo (`reverse_proxyy`) in a snippet: exit 1, `unrecognized directive: reverse_proxyy … at /etc/caddy/path-enabled/bad.caddy:3 import chain ['/etc/caddy/Caddyfile:13 (import)']`. The error names the snippet file and line.

Format check (works on any path, extension doesn't matter):

```bash
for f in Caddyfile.example path-available/*.example sites-available/*.example; do
  docker run --rm --network none -v "$PWD/caddy/conf:/etc/caddy:ro" caddy:2-alpine caddy fmt --diff "/etc/caddy/$f"
done
```

All 8 snippets pass. `Caddyfile.example` fails, with a missing final newline (see the summary).

**Gotchas:**
- `--network none` works. `validate` does not bind ports or fetch certificates for `:80` / `http://` sites. All site addresses here are HTTP-only. Untested: a template with a real HTTPS domain might try ACME or need network during provisioning.
- `host.docker.internal` in `reverse_proxy` is not resolved at validate time (it passed without `--add-host`).
- `caddy fmt` uses tabs, which matches the current templates.

---

## 4. nginx config test (`nginx -t`)

**Reference:** `-t`: "test the configuration file: nginx checks the configuration for correct syntax, and then tries to open files referred in the configuration". `-T` also dumps the config. [nginx command-line switches](https://nginx.org/en/docs/switches.html) The official image supports `arm64v8` and has a verbose entrypoint, which `NGINX_ENTRYPOINT_QUIET_LOGS` silences. [Docker Hub: nginx](https://hub.docker.com/_/nginx)

Command, mirroring the mounts in `nginx/docker-compose.yml`:

```bash
n="$tmp/nginx/conf"
cp $n/nginx.conf.example $n/nginx.conf
for f in $n/conf.d/*.conf.example;        do cp "$f" "${f%.example}"; done
for f in $n/path-available/*.conf.example; do cp "$f" "$n/path-enabled/$(basename "${f%.example}")"; done
docker run --rm --network none --add-host host.docker.internal:127.0.0.1 --entrypoint nginx \
  -v "$n/nginx.conf:/etc/nginx/nginx.conf:ro" \
  -v "$n/conf.d:/etc/nginx/conf.d:ro" \
  -v "$n/path-enabled:/etc/nginx/path-enabled:ro" \
  -v "$n/sites-enabled:/etc/nginx/sites-enabled:ro" \
  nginx:stable-alpine -t -q
```

Results:
- Base config (`nginx.conf` + `homelab.conf`, no path snippets): `syntax is ok … test is successful`.
- With path snippets: **fails on `/etc/nginx/proxy_params`** (the bug described in the summary).
- After stubbing `proxy_params` and dropping `--add-host`: `host not found in upstream "host.docker.internal" in /etc/nginx/path-enabled/miniflux.conf:17`. nginx resolves a literal `proxy_pass` hostname when it loads the config. The [proxy_pass docs](https://nginx.org/en/docs/http/ngx_http_proxy_module.html) say a resolver is consulted at runtime only when the value contains variables, and the empirical result confirms load-time resolution. **`--add-host host.docker.internal:127.0.0.1` is required.** Any IP works, because `-t` doesn't connect.
- With the stub and `--add-host`: test is successful.
- `--entrypoint nginx` skips `/docker-entrypoint.sh` and its noisy output. Without it, the output also includes ~8 entrypoint log lines, and the test still runs.

**Fix for the bug (suggestion, not applied):** ship a tracked `nginx/conf/proxy_params` (or `proxy_params.example`) with the usual `proxy_set_header Host/X-Real-IP/X-Forwarded-For/X-Forwarded-Proto` lines and mount it at `/etc/nginx/proxy_params:ro`. Or inline those headers in the snippets.

---

## 5. Secret and private-data scanning

### 5a. Gitignored or live file staged (highest value, pure git)

`.gitignore` already lists every live file (`.env`, `**/.env`, `caddy/conf/Caddyfile`, `path-enabled/*`, `glances/glances.conf`, …). It only protects against `git add .`, not against `git add -f`. A plain `git check-ignore` **skips paths already in the index**. `--no-index` is documented exactly for "a path previously added with `git add -f`". Exit 0 means at least one path is ignored. [git-check-ignore](https://git-scm.com/docs/git-check-ignore)

```bash
git diff --cached --name-only --diff-filter=ACMR | git check-ignore --no-index --stdin
```

Verified in a scratch repo with this repo's `.gitignore`. After `git add -f caddy/.env caddy/conf/Caddyfile`, the plain `check-ignore` printed nothing (exit 1), while `--no-index -v` printed `.gitignore:2:**/.env caddy/.env` and `.gitignore:38:caddy/conf/Caddyfile` (exit 0). Use it without `-v` in the hook, because `-v` also prints matches of negated (`!`) patterns.

### 5b. Real home paths and non-placeholder LAN IPs (custom grep)

Current state of the tracked files:
- Home paths: only `/home/USER/...` (samba) and `/home/pi/...` (syncthing README, describing upstream guides). Both are illustrative, so allowlist them.
- RFC1918 IPs in use: `192.168.0.10`, `192.168.0.20`, `192.168.0.0/16|24`, `192.168.1.0/24`, `10.0.0.0/8`, `10.0.0.1`, `10.0.1.1`, `10.13.13.0` (WireGuard default), `172.16.0.0/12`. All are placeholders or CIDRs, so they go in the allowlist.
- The GitHub owner name appears in `git clone` URLs (README, docs/bootstrap.md, samba/README.md). That is legitimate, so **match paths (`/home/<name>`, `/Users/<name>`), not the bare username**.

`check-private.sh` (below) applies both rules to the **staged blob** (`git show ":$f"`) and exits 0 on the current tree. With an injected `env.example` containing a real-looking home path and a `192.168.1.x` host address, plus a force-added `.env`, it reports all three and exits 1.

### 5c. gitleaks

**Reference** ([gitleaks README](https://github.com/gitleaks/gitleaks)):
- Commands: `gitleaks git` (scans `git log -p`), `gitleaks dir`, `gitleaks stdin`. `detect` and `protect` are deprecated since v8.19.0.
- `git` flags: `--staged` ("scan staged commits (good for pre-commit)"), `--pre-commit` ("scan using git diff"), `--log-opts`. [cmd/git.go](https://github.com/gitleaks/gitleaks/blob/master/cmd/git.go)
- Docker images: `zricethezav/gitleaks` and `ghcr.io/gitleaks/gitleaks`. Both publish `linux/amd64` and `linux/arm64` (checked with `docker buildx imagetools inspect`).
- `--redact` masks secrets in output. `gitleaks:allow` inline comments are supported. `.gitleaks.toml` supports `[extend] useDefault = true`, custom `[[rules]]` (`id`, `regex`, `path`) and `[[allowlists]]` (`paths`, `regexes`, `stopwords`).
- Project status: the README says gitleaks is "feature complete" and future releases are security patches only. Fine for this use.
- The upstream hooks are in [.pre-commit-hooks.yaml](https://github.com/gitleaks/gitleaks/blob/master/.pre-commit-hooks.yaml). `gitleaks` (`language: golang`, entry `gitleaks git --pre-commit --redact --staged --verbose`), `gitleaks-docker` (`language: docker_image`, `zricethezav/gitleaks`), and `gitleaks-system` (needs the binary on PATH). Bypass with `SKIP=gitleaks git commit …`.
- **On a Pi, use `gitleaks-docker`.** The `golang` hook runs `go install`, and pre-commit "will bootstrap `go` if it is not present" ([pre-commit golang](https://pre-commit.com/#golang)). That is a large download and a slow compile on a Pi.
- GitHub Action: `gitleaks/gitleaks-action@v3` with `fetch-depth: 0`. `GITLEAKS_LICENSE` is "required for organizations, not required for user accounts". [gitleaks-action README](https://github.com/gitleaks/gitleaks-action)

**Expected false positives (not run, see Open questions):** `env.example` files contain `JWT_SECRET=change-me-to-a-long-random-secret`, `ADMIN_TOKEN=change-me`, `*_PASSWORD=change-me…`, and `glances.caddy.example` has `$2a$14$XXXX…`. Proposed allowlist:

```toml
# .gitleaks.toml (proposal)
[extend]
useDefault = true

[[allowlists]]
description = "Template placeholders"
regexes = ['''change-me[a-z0-9-]*''', '''\$2a\$14\$X{20,}''', '''your-[a-z-]+''']
paths = ['''(^|/)env\.example$''']   # optional: drop if you want generic rules on env.example too
```

detect-secrets and trufflehog would also work but add little on top of gitleaks plus the custom grep for a repo of this size. Not evaluated further.

### 5d. `detect-private-key` and `check-added-large-files`

Both are cheap one-liners from [pre-commit-hooks](https://github.com/pre-commit/pre-commit-hooks): "Checks for the existence of private keys" and "Prevent giant files from being committed". The latter is relevant because `caddy/docs/homelab.jpg` is tracked.

### 5e. Template naming rule

The AGENTS.md rule "never `example-*.caddy`; use `<target>.example`" can be enforced with pre-commit's `fail` language, "A lightweight language to forbid files by filename" ([pre-commit fail](https://pre-commit.com/#fail)):

```yaml
- id: no-example-prefix
  name: templates must be <target>.example, not example-*
  language: fail
  entry: rename to <target>.example (e.g. pihole.caddy.example)
  files: '(^|/)example-[^/]*$'
- id: available-must-be-example
  name: only *.example under path-available/ and sites-available/
  language: fail
  entry: live snippets are gitignored; commit only <name>.caddy.example / <name>.conf.example
  files: '^(caddy|nginx)/conf/(path|sites)-available/(?!\.gitkeep$).*(?<!\.example)$'
```

---

## 6. Shell, Markdown and HTML linters (brief)

- **shellcheck:** no `.sh` files are tracked today. If the hook scripts below are committed, lint them with `koalaman/shellcheck:stable` (multi-arch including arm64, checked with `imagetools inspect`) via `docker run --rm -v "$PWD:/mnt" koalaman/shellcheck:stable scripts/hooks/*.sh`. [shellcheck README](https://github.com/koalaman/shellcheck)
- **markdownlint:** 30 tracked `.md` files. A linter adds style churn (tables, inline HTML, bold headings) for little safety gain. Skip unless you want enforced style.
- **Link checking** (e.g. lychee): needs network and fails flakily on rate limits. If wanted, put it in a scheduled GH Actions job, not in pre-commit.
- **HTML** (`site/index.html.example`): no cheap, meaningful check. Skip.
- **`end-of-file-fixer` / `trailing-whitespace`** ([pre-commit-hooks](https://github.com/pre-commit/pre-commit-hooks)): `end-of-file-fixer` auto-fixes the `Caddyfile.example` newline issue. For `trailing-whitespace`, pass `--markdown-linebreak-ext=md`, because some READMEs use two-space hard line breaks (e.g. `samba/README.md:61`).

---

## 7. Wiring options

| Option | Pros | Cons | Pi (arm64) |
|--------|------|------|------------|
| **Plain `.git/hooks/pre-commit`** | Zero dependencies | Not versioned. Every clone must install it by hand. Can share via a tracked `.githooks/` dir plus a one-time `git config core.hooksPath .githooks` ([githooks](https://git-scm.com/docs/githooks)) | Yes |
| **pre-commit framework** | Versioned config, per-hook `files:` filters, runs only on staged files, reuses upstream hooks (gitleaks, yamllint), and `pre-commit run --all-files` gives identical CI | Needs Python + `pip install pre-commit` (or the zipapp `.pyz`) ([pre-commit install](https://pre-commit.com/#install)). First run downloads hook environments | Yes (pure Python; docker hooks use multi-arch images) |
| **GitHub Actions only** | Nothing to install locally | Feedback only after push. Commits go straight to `main`, so it catches problems after the fact | n/a (runs on GitHub; `ubuntu-24.04-arm` exists) |

**Recommendation:** pre-commit framework locally, plus the same config in GH Actions as a safety net.

pre-commit details that matter here ([pre-commit.com](https://pre-commit.com/)):
- `language: system` was renamed to **`unsupported`**, and `script` to **`unsupported_script`**, in 4.4.0. "the alias will be removed in a future version". Set `minimum_pre_commit_version: '4.4.0'` if you use the new names.
- `repo: local` hooks must define `id`, `name`, `language`, `entry`, and `files`/`types`.
- `docker_image` hooks run as `docker run --rm -u <uid>:<gid> -v $PWD:/src:rw,Z --workdir /src --entrypoint <exe> <image> …`. The user flag is omitted for rootless Docker. Running as your uid avoids git "dubious ownership" errors inside the gitleaks container. [pre_commit/languages/docker.py](https://github.com/pre-commit/pre-commit/blob/main/pre_commit/languages/docker.py)
- pre-commit matches files by `identify` type tags, and `*.yml.example` is not tagged `yaml`. Hooks that must see `.example` files need an explicit `files:` regex and `types: [file]` (or `types_or`). Untested: whether the yamllint hook's default `types` need overriding exactly as shown.
- A git `pre-commit` hook "can be bypassed with the `--no-verify` option", and a non-zero exit aborts the commit. [githooks](https://git-scm.com/docs/githooks)

### Proposed `scripts/hooks/check-private.sh`

Tested on a scratch clone: the current tree gives exit 0, and the injected bad cases give exit 1.

```bash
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
```

### Proposed `scripts/hooks/check-templates.sh`

Tested on a scratch clone. Current `main` gives exit 1, with exactly the two real issues: the `Caddyfile.example` fmt failure and nginx `proxy_params`.

```bash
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
for f in */docker-compose.devices.yml.example; do [ -e "$f" ] && cp "$f" "${f%.example}"; done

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
  -v "$tmp/$n/conf.d:/etc/nginx/conf.d:ro" \
  -v "$tmp/$n/path-enabled:/etc/nginx/path-enabled:ro" \
  -v "$tmp/$n/sites-enabled:/etc/nginx/sites-enabled:ro" \
  "$NGINX_IMG" -t -q || { echo "FAIL nginx -t"; fail=1; }

exit $fail
```

Notes:
- The script relies on the tracked `.gitkeep` files, which make `path-enabled/` and `sites-enabled/` exist in the export.
- The 8 `caddy fmt` runs could be collapsed into one `docker run … sh -c 'for f in …; do caddy fmt --diff …; done'` to save ~2 s on a Pi.
- If `nginx/conf/proxy_params` gets added as a fix, also add `-v "$tmp/$n/proxy_params:/etc/nginx/proxy_params:ro"` to match compose.
- Pin `CADDY_IMG` and `NGINX_IMG` to the same tags as your `.env` (`CADDY_IMAGE` / `NGINX_IMAGE`) if you pin there.

### Proposed `.pre-commit-config.yaml`

```yaml
minimum_pre_commit_version: '4.4.0'
repos:
  - repo: https://github.com/pre-commit/pre-commit-hooks
    rev: v6.0.0              # verify latest tag before adopting
    hooks:
      - id: check-merge-conflict
      - id: check-added-large-files
      - id: detect-private-key
      - id: end-of-file-fixer
      - id: trailing-whitespace
        args: [--markdown-linebreak-ext=md]

  - repo: https://github.com/adrienverge/yamllint
    rev: v1.38.0             # verify tag
    hooks:
      - id: yamllint
        args: [-c, .yamllint.yml]
        types: [file]
        files: '\.ya?ml(\.example)?$'

  - repo: https://github.com/gitleaks/gitleaks
    rev: v8.30.0             # placeholder; pin a real release tag
    hooks:
      - id: gitleaks-docker  # arm64 image; avoids bootstrapping Go on the Pi

  - repo: local
    hooks:
      - id: check-private
        name: no live files / real home paths / real LAN IPs
        language: unsupported_script     # 'script' on pre-commit < 4.4
        entry: scripts/hooks/check-private.sh
        types: [text]
      - id: check-templates
        name: compose config + caddy validate/fmt + nginx -t
        language: unsupported_script
        entry: scripts/hooks/check-templates.sh
        pass_filenames: false
        require_serial: true
        files: '(docker-compose[^/]*\.ya?ml(\.example)?|env\.example|\.caddy\.example|Caddyfile\.example|\.conf\.example)$'
      - id: no-example-prefix
        name: templates are <target>.example, not example-*
        language: fail
        entry: rename to <target>.example (e.g. pihole.caddy.example)
        files: '(^|/)example-[^/]*$'
```

Install and run (Pi or desktop):

```bash
python3 -m venv ~/.venvs/pre-commit && ~/.venvs/pre-commit/bin/pip install pre-commit   # or the .pyz zipapp
~/.venvs/pre-commit/bin/pre-commit install          # writes .git/hooks/pre-commit
~/.venvs/pre-commit/bin/pre-commit run --all-files  # one-off full run
```

`check-private` with `types: [text]` will skip a staged binary `.env`-like file. That edge case is unlikely, but if it matters, use `types: [file]` (the script already skips binaries for the content checks, while still running the `check-ignore` step).

### Plain hook alternative (no framework)

```bash
# .githooks/pre-commit  (tracked; enable once per clone with: git config core.hooksPath .githooks)
#!/usr/bin/env bash
set -e
scripts/hooks/check-private.sh
if git diff --cached --name-only | grep -qE '(docker-compose|env\.example|\.caddy\.example|Caddyfile\.example|\.conf\.example)'; then
  scripts/hooks/check-templates.sh
fi
command -v docker >/dev/null && docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/src" -w /src \
  zricethezav/gitleaks:latest git --pre-commit --staged --redact --no-banner /src
```

### Optional GitHub Actions workflow

```yaml
# .github/workflows/checks.yml (proposal)
name: checks
on:
  push:
    branches: [main]
  pull_request:
jobs:
  pre-commit:
    runs-on: ubuntu-24.04          # or ubuntu-24.04-arm to mirror the Pi
    steps:
      - uses: actions/checkout@v6
        with:
          fetch-depth: 0           # full history for gitleaks
      - uses: actions/setup-python@v5
        with:
          python-version: '3.12'
      - run: pip install pre-commit
      - run: pre-commit run --all-files --show-diff-on-failure
        env:
          SKIP: gitleaks-docker    # staged-only hook; full-history scan below
      - name: gitleaks (full history)
        run: >
          docker run --rm -u "$(id -u):$(id -g)" -v "$PWD:/repo"
          zricethezav/gitleaks:latest git /repo --redact --verbose
```

Notes:
- In CI, `check-private.sh` gets every file as arguments. `git show ":$f"` reads the index, which equals the checkout. `check-templates.sh` exports the index, which also equals the checkout.
- Standard GitHub-hosted runners, including `ubuntu-24.04-arm` / `ubuntu-22.04-arm`, are "free and unlimited on public repositories". [GitHub-hosted runners reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) Preinstalled tools (Docker, Compose) are listed in [actions/runner-images](https://github.com/actions/runner-images).
- Alternative to the docker step: `gitleaks/gitleaks-action@v3`. No license is needed for a personal-account repo. [gitleaks-action](https://github.com/gitleaks/gitleaks-action)
- Because commits go straight to `main`, CI only reports after the fact. The local hook is the actual gate.

---

## Open questions / not verified

1. **gitleaks was not run.** The image wasn't pulled to avoid changing the local image store. So the false-positive set on `env.example` (`change-me…`, `JWT_SECRET=…`) and the bcrypt placeholder, and the exact allowlist needed, are unverified. Run `docker run --rm -v "$PWD:/repo" zricethezav/gitleaks:latest dir /repo --redact -v` once and tune `.gitleaks.toml`. Also unverified: whether `git --pre-commit --staged` inside the container needs `safe.directory` when not run via pre-commit (which passes `-u uid:gid`).
2. **Latest tags** for pre-commit-hooks, yamllint, gitleaks and `actions/setup-python` were not checked. The `rev:` values above are placeholders, so run `pre-commit autoupdate` after adopting.
3. **Compose `include` of a missing file.** The docs don't say whether it can be made optional (no `required:` field is documented for `include`). Testing shows it is fatal. A fresh clone of `scrutiny/` cannot run `docker compose config` without copying the devices template.
4. **`caddy validate` with real HTTPS site addresses** under `--network none` was not tested. All current templates are HTTP-only.
5. **yamllint hook `types` override.** It is not verified whether the upstream hook manifest's `types` combine with `files:` exactly as shown for `*.yml.example`. Check with `pre-commit run yamllint --all-files -v`.
6. **Hook runtime on a Pi 4** was not measured. On x86 the full template check takes a few seconds (about 12 `docker run` invocations). The `files:` filter keeps it off doc-only commits.
7. **nginx `sites-available/*.conf.example`** don't exist today. If they are added, extend the script to copy them into `sites-enabled/`.

---

## Sources

- Docker: [compose config CLI](https://docs.docker.com/reference/cli/docker/compose/config/) · [Variable interpolation](https://docs.docker.com/compose/how-tos/environment-variables/variable-interpolation/) · [Set environment variables (env_file required)](https://docs.docker.com/compose/how-tos/environment-variables/set-environment-variables/) · [Compose file include](https://docs.docker.com/reference/compose-file/include/) · [Merge multiple compose files](https://docs.docker.com/compose/how-tos/multiple-compose-files/merge/)
- Caddy: [Command line](https://caddyserver.com/docs/command-line) · [import directive](https://caddyserver.com/docs/caddyfile/directives/import) · [Docker Hub caddy](https://hub.docker.com/_/caddy)
- nginx: [Command-line switches](https://nginx.org/en/docs/switches.html) · [ngx_http_proxy_module](https://nginx.org/en/docs/http/ngx_http_proxy_module.html) · [ngx_http_upstream_module](https://nginx.org/en/docs/http/ngx_http_upstream_module.html) · [Docker Hub nginx](https://hub.docker.com/_/nginx)
- yamllint: [Configuration](https://yamllint.readthedocs.io/en/stable/configuration.html) · [Rules](https://yamllint.readthedocs.io/en/stable/rules.html)
- pre-commit: [pre-commit.com](https://pre-commit.com/) · [languages/docker.py](https://github.com/pre-commit/pre-commit/blob/main/pre_commit/languages/docker.py) · [pre-commit-hooks](https://github.com/pre-commit/pre-commit-hooks)
- gitleaks: [README](https://github.com/gitleaks/gitleaks) · [cmd/git.go](https://github.com/gitleaks/gitleaks/blob/master/cmd/git.go) · [.pre-commit-hooks.yaml](https://github.com/gitleaks/gitleaks/blob/master/.pre-commit-hooks.yaml) · [gitleaks-action](https://github.com/gitleaks/gitleaks-action)
- Git: [githooks](https://git-scm.com/docs/githooks) · [git-check-ignore](https://git-scm.com/docs/git-check-ignore) · [git-checkout-index](https://git-scm.com/docs/git-checkout-index)
- GitHub Actions: [GitHub-hosted runners reference](https://docs.github.com/en/actions/reference/runners/github-hosted-runners) · [About GitHub-hosted runners](https://docs.github.com/en/actions/how-tos/using-github-hosted-runners/using-github-hosted-runners/about-github-hosted-runners) · [actions/runner-images](https://github.com/actions/runner-images)
- shellcheck: [README](https://github.com/koalaman/shellcheck)
- Image platforms: checked locally with `docker buildx imagetools inspect` (no pull) for `caddy:2-alpine`, `nginx:stable-alpine`, `zricethezav/gitleaks:latest`, `ghcr.io/gitleaks/gitleaks:latest` and `koalaman/shellcheck:stable`. All include linux/arm64.
