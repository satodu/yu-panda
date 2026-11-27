#!/usr/bin/env bash
# Open the Yu Panda style picker. Works from any folder.
set -euo pipefail
here="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")" && pwd)"
exec qs -n -p "$here/app/shell.qml"
