#!/usr/bin/env bash
# smoke - sanity checks for the devbox image.
#
# Run inside the container:
#   docker run --rm homelab_compose:devbox smoke
# With the docker-in-docker test (requires --privileged):
#   docker run --rm --privileged -e SMOKE_DIND=1 homelab_compose:devbox smoke
# With the rootless Podman test (requires --privileged and registry access):
#   docker run --rm --privileged -e SMOKE_PODMAN=1 homelab_compose:devbox smoke
set -euo pipefail

pass=0
fail=0
failed=()

run_check() {
  local desc="$1"
  shift
  local out
  if out=$("$@" 2>&1); then
    printf 'ok    %s\n' "$desc"
    pass=$((pass + 1))
  else
    printf 'FAIL  %s\n' "$desc"
    printf '      %s\n' "${out//$'\n'/$'\n      '}"
    fail=$((fail + 1))
    failed+=("$desc")
  fi
}

echo "== toolchain versions =="
run_check "zsh" zsh --version
run_check "git" git --version
run_check "git-lfs" git lfs version
run_check "gh" gh --version
run_check "node" node --version
run_check "npm" npm --version
run_check "pnpm" pnpm --version
run_check "yarn" yarn --version
run_check "ncu" ncu --version
run_check "rg" rg --version
run_check "fd" fd --version
run_check "fzf" fzf --version
run_check "jq" jq --version
run_check "yq" bash -c "echo 'a: b' | yq .a"
run_check "nvim" nvim --version
run_check "tmux" tmux -V
run_check "shellcheck" shellcheck --version
run_check "sqlite3" sqlite3 --version
run_check "tsc" tsc --version
run_check "typescript-language-server" typescript-language-server --version
run_check "pyright" pyright --version
run_check "bash-language-server" bash-language-server --version
run_check "yaml-language-server (exists)" command -v yaml-language-server
run_check "prettier" prettier --version
run_check "uv" uv --version
run_check "ruff" ruff --version
run_check "rustc" rustc --version
run_check "cargo" cargo --version
run_check "rust-analyzer" rust-analyzer --version
run_check "playwright" playwright --version
run_check "chromium" chromium --version
run_check "chromedriver" chromedriver --version
run_check "podman" podman --version
run_check "docker" docker --version
run_check "docker compose" docker compose version
run_check "docker buildx" docker buildx version

echo
echo "== headless chromium via playwright =="
NODE_PATH="$(npm root -g)" node <<'EOF'
const { chromium } = require('playwright');
(async () => {
  const browser = await chromium.launch({
    args: ['--no-sandbox', '--disable-dev-shm-usage'],
  });
  const page = await browser.newPage();
  await page.setContent('<title>smoke-ok</title><h1>hello</h1>');
  const title = await page.title();
  await browser.close();
  if (title !== 'smoke-ok') {
    console.error(`unexpected title: ${title}`);
    process.exit(1);
  }
  console.log('ok    playwright chromium launch + navigation');
})().catch((err) => {
  console.error(err);
  process.exit(1);
});
EOF

echo
echo "== agent layer =="
if command -v opencode >/dev/null 2>&1; then
  run_check "opencode" opencode --version
else
  echo "skipped (opencode is only in the agent layer image)"
fi

echo
echo "== docker-in-docker =="
if [[ "${SMOKE_DIND:-0}" == "1" ]]; then
  ctx="$(mktemp -d)"
  trap 'rm -rf "${ctx}"' EXIT
  printf 'ok\n' >"${ctx}/marker"
  printf 'FROM scratch\nCOPY marker /marker\n' >"${ctx}/Dockerfile"
  run_check "start-dind + docker build (FROM scratch)" \
    start-dind docker build -t devbox-smoke "${ctx}"
  sudo -n pkill dockerd 2>/dev/null || true
else
  echo "skipped (set SMOKE_DIND=1 and run with --privileged to enable)"
fi

echo
echo "== rootless podman =="
if [[ "${SMOKE_PODMAN:-0}" == "1" ]]; then
  smoke_podman() (
    local ctx tag rootless output
    ctx="$(mktemp -d)" || exit 1
    tag="localhost/devbox-smoke-${BASHPID}-${RANDOM}"
    trap 'podman rmi "$tag" >/dev/null 2>&1 || true; rm -rf "$ctx"' EXIT
    rootless="$(podman info --format '{{.Host.Security.Rootless}}')" || exit 1
    [[ "$rootless" == "true" ]] || exit 1
    printf '%s\n' \
      'FROM docker.io/library/alpine:3.21' \
      'RUN touch /owned && chown 12345:12345 /owned' \
      'USER 12345:12345' \
      'CMD ["id", "-u"]' >"${ctx}/Dockerfile" || exit 1
    podman build -t "$tag" "$ctx" || exit 1
    output="$(podman run --rm "$tag")" || exit 1
    [[ "$output" == "12345" ]]
  )
  run_check "rootless podman build + run" smoke_podman
else
  echo "skipped (set SMOKE_PODMAN=1 and run with --privileged to enable)"
fi

echo
echo "passed: ${pass}  failed: ${fail}"
if ((fail > 0)); then
  printf 'failed checks: %s\n' "${failed[*]}"
  exit 1
fi
