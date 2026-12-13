# Source this file in Bash or Zsh to make the devbox function available.
if [ -n "${ZSH_VERSION:-}" ]; then
  # shellcheck disable=SC2296
  _devbox_source=${(%):-%x}
else
  _devbox_source=${BASH_SOURCE[0]}
fi
_DEVBOX_ROOT="$(cd -- "$(dirname -- "$_devbox_source")/.." && pwd)" || return 1
unset _devbox_source

devbox() {
  local workspace="${DEVBOX_WORKSPACE:-$PWD}"
  if [ "$#" -eq 0 ]; then
    set -- bash
  fi
  (
    cd "$_DEVBOX_ROOT" || exit 1
    docker compose run --rm --no-deps -v "$workspace:/workspace" devbox "$@"
  )
}
