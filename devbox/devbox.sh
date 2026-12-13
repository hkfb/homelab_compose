#!/usr/bin/env bash
# Run a one-off command in the devbox, or open Bash when no command is given.
set -euo pipefail

# shellcheck source=devbox/env.sh
source "$(dirname "${BASH_SOURCE[0]}")/env.sh"
devbox "$@"
