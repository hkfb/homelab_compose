# devbox

General-purpose Debian 13 (trixie) development container for agentic coding,
based on Microsoft's `devcontainers/javascript-node:24-trixie`. Includes Node 24,
Python (`uv`/`ruff`), Rust, `gh`, Docker-in-docker, Podman, Playwright and Debian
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

## Rootless Podman

Podman runs as the `node` user without a daemon and has its own images and
containers, separate from Docker. With the example override's privileged mode
enabled, try:

```shell
docker compose exec devbox podman info
docker compose exec devbox podman run --rm docker.io/library/alpine:3.21 id
```

Nested Podman also depends on host user-namespace and subordinate-ID support;
privileged mode alone may not be sufficient, particularly with a rootless or
user-namespace-remapped outer Docker daemon. The outer privileged container
still has substantial host access even though Podman runs as a non-root user.

The image configures VFS storage for `node` for nested compatibility. VFS is
slower and uses more disk space than overlay storage. Images are stored in
`/home/node/.local/share/containers/storage` and are ephemeral unless that
directory is mounted on suitably owned persistent storage. If changing storage
drivers, use a fresh store or migrate data deliberately rather than resetting
an existing store. The `podman` command does not replace `docker`.

## Smoke test

```shell
docker compose run --rm devbox smoke
```

Set `SMOKE_DIND=1` (and keep the override's `privileged: true`) to also test
docker-in-docker:

```shell
docker compose run --rm -e SMOKE_DIND=1 devbox smoke
```

To test a rootless Podman build and container run, with registry access and a
privileged outer container:

```shell
docker compose run --rm -e SMOKE_PODMAN=1 devbox smoke
```
