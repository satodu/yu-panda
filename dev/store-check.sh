#!/usr/bin/env bash
# Run the store's own checks on all yu-panda products, in a throwaway copy of the
# ryostore checkout: nothing is published, installed or changed in it.
# Usage: dev/store-check.sh
set -euo pipefail
here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
store="$(cd "${RYOSTORE_CHECKOUT:-$here/../ryostore}" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
export PYTHONDONTWRITEBYTECODE=1
status=0

git clone -q --depth 1 "file://$store" "$work/store"
copy="$work/store"

"$here/dev/store-pack.sh" "$copy"

git -C "$copy" add -A
git -C "$copy" -c user.name=check -c user.email=check@localhost commit -qm check

echo "== catalogue"
(cd "$copy" && tests/validate-catalogue.sh) >"$work/catalogue.log" 2>&1 || status=1
grep FAIL "$work/catalogue.log" | sort -u || true
tail -2 "$work/catalogue.log"
echo "== security screen"
(cd "$copy" && python3 tools/security-screen.py --root . --revision HEAD --format text) >"$work/screen.log" 2>&1 || status=1
tail -1 "$work/screen.log"
grep -B3 -E '(barstyles|launchers|docks|notifications)/yu-' "$work/screen.log" || echo "no finding names a yu-panda file"

echo "== before publishing"
python3 - "$here" <<'PY' || status=1
import hashlib, json, pathlib, sys
here = pathlib.Path(sys.argv[1])
left = [item for item, digest in json.loads((here / "store/placeholders.json").read_text()).items()
        if hashlib.sha256((here / item / "assets/preview.webp").read_bytes()).hexdigest() == digest]
for item in left:
    print(f"TODO  {item}: the preview is still an off-screen render; run dev/store-shot.sh")
sys.exit(1 if left else 0)
PY
exit $status
