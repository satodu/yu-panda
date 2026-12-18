#!/usr/bin/env bash
# Local-only Ryoku 2 loop: the repo's package/ folder is the item. Publishes
# nothing (no push, no RyoStore submission). Installs only on this machine.
#
# Usage: dev/package-local.sh [check|sync|install|remove]
#   check    (default) sync-shared --check, git add package, ryostore test --check
#   sync     write the shared copies (dev/sync-shared.sh)
#   install  sync, git add package, ryostore test (installs, selects nothing)
#   remove   ryostore test package --remove
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."
mode="${1:-check}"

case "$mode" in
  sync)
    dev/sync-shared.sh
    ;;
  check)
    dev/sync-shared.sh --check
    git add -A package
    ryostore test package --check
    ;;
  install)
    dev/sync-shared.sh
    git add -A package
    ryostore test package
    ;;
  remove)
    ryostore test package --remove
    ;;
  *)
    echo "usage: dev/package-local.sh [check|sync|install|remove]" >&2
    exit 2
    ;;
esac
