# devbox

General-purpose Debian 13 (trixie) development container for agentic coding,
based on Microsoft's `devcontainers/javascript-node:24-trixie`. Includes Node 24,
Python (`uv`/`ruff`), Rust, `gh`, Docker-in-docker, Playwright and Debian
Chromium, plus common CLI tools (`ripgrep`, `fd`, `fzf`, `jq`, `yq`, `nvim`,
`tmux`, language servers).

Not routed through Traefik — it is not a web service.

## Usage

```shell
docker compose build devbox
docker compose up devbox -d
docker compose exec devbox bash
```

The container idles with `sleep infinity`; the override enables
docker-in-docker by starting `dockerd` via `start-dind` before idling.

## One-off commands

Source the helper in Bash or Zsh, then run commands from any project directory:

```shell
source devbox/env.sh
cd /path/to/project
devbox nvim some/file.txt
devbox bash -c 'node --version && uv --version'
devbox  # interactive Bash
```

Alternatively, run the executable without sourcing it:

```shell
./devbox/devbox.sh nvim some/file.txt
./devbox/devbox.sh bash -c 'node --version && uv --version'
```

Both forms mount the current directory at `/workspace`. Set `DEVBOX_WORKSPACE`
to an absolute path to mount a different directory. They create a temporary
container and replace the service command; other Compose settings, including
privileged mode if enabled in an override, still apply.

## Smoke test

```shell
docker compose run --rm devbox smoke
```

Set `SMOKE_DIND=1` (and keep the override's `privileged: true`) to also test
docker-in-docker:

```shell
docker compose run --rm -e SMOKE_DIND=1 devbox smoke
```
