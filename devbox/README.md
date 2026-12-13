# devbox

General-purpose Debian 13 (trixie) development container for agentic coding,
based on Microsoft's `devcontainers/javascript-node:24-trixie`. Includes Node 24,
Python (`uv`/`ruff`), Rust, `gh`, Docker-in-docker, Playwright and Debian
Chromium, plus common CLI tools (`ripgrep`, `fd`, `fzf`, `jq`, `yq`, `nvim`,
`tmux`, language servers).

The agent layer (`opencode`) is built separately on top of
`homelab_compose:devbox` in the `agent-devbox` project.

Not routed through Traefik — it is not a web service.

## Usage

```shell
docker compose build devbox
docker compose up devbox -d
docker compose exec devbox bash
```

The container idles with `sleep infinity`; the override enables
docker-in-docker by starting `dockerd` via `start-dind` before idling.

## Smoke test

```shell
docker compose run --rm devbox smoke
```

Set `SMOKE_DIND=1` (and keep the override's `privileged: true`) to also test
docker-in-docker:

```shell
docker compose run --rm -e SMOKE_DIND=1 devbox smoke
```
