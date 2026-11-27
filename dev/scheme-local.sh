#!/usr/bin/env bash
# Local-only colour-scheme loop: copy a scheme into a ryostore checkout, upsert
# its registry row, install. Publishes nothing and applies no theme.
# Usage: dev/scheme-local.sh <id|all> [remove]
set -euo pipefail

usage="usage: dev/scheme-local.sh <id|all> [remove]"
target="${1:?$usage}"
action="${2:-}"
[ $# -le 2 ] && { [ -z "$action" ] || [ "$action" = remove ]; } || { echo "$usage" >&2; exit 2; }

here="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

# The id is the folder name in lower case, spaces turned into dashes.
declare -A names=()
ids=()
for dir in "$here/colorschemes"/*/; do
  [ -d "$dir" ] || continue
  name="$(basename "$dir")"
  [ -f "$dir$name.json" ] || continue
  slug="${name,,}"
  slug="${slug// /-}"
  names[$slug]="$name"
  ids+=("$slug")
done

if [ "$target" != all ]; then
  [[ "$target" =~ ^[a-z0-9-]+$ ]] && [ -n "${names[$target]:-}" ] ||
    { echo "no scheme '$target' in colorschemes/ (have: ${ids[*]:-none})" >&2; exit 1; }
  ids=("$target")
fi
[ ${#ids[@]} -gt 0 ] || { echo "no schemes in colorschemes/" >&2; exit 1; }

if [ "$action" = remove ]; then
  failed=0
  for id in "${ids[@]}"; do
    if ryostore remove colorschemes "$id"; then
      echo "removed $id"
    else
      echo "could not remove $id" >&2
      failed=1
    fi
  done
  echo "To stop using the local store: rm ~/.config/ryoku/ryostore-base"
  exit "$failed"
fi

store="${RYOSTORE_CHECKOUT:-$here/../ryostore}"
[ -f "$store/colorschemes/registry.json" ] ||
  { echo "no ryostore checkout at $store (set RYOSTORE_CHECKOUT)" >&2; exit 1; }
store="$(cd "$store" && pwd)"

# Colour schemes are not packed products and their rows carry no version: the
# row embeds the dark/light blocks, so it is rewritten in place on every run.
# Every scheme is parsed before anything is written to the checkout.
args=()
for id in "${ids[@]}"; do args+=("$id" "${names[$id]}"); done
python3 - "$here/colorschemes" "$store/colorschemes" "${args[@]}" <<'PY'
import json, pathlib, shutil, sys
src, dst = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
registry = dst / "registry.json"
data = json.loads(registry.read_text(encoding="utf-8"))
loaded = []
for id_, name in zip(sys.argv[3::2], sys.argv[4::2]):
    scheme = json.loads((src / name / f"{name}.json").read_text(encoding="utf-8"))
    modes = [m for m in ("dark", "light") if m in scheme]
    if not modes:
        sys.exit(f"{name}: no dark or light block")
    for m in modes:
        for role in ("mSurface", "mOnSurface", "mPrimary"):
            if role not in scheme[m]:
                sys.exit(f"{name}: {m} block has no {role}")
    clash = [t for t in data["themes"] if t["path"] == f"colorschemes/{name}" and t["id"] != id_]
    if clash:
        sys.exit(f"{name}: folder already belongs to registry id '{clash[0]['id']}'")
    loaded.append((id_, name, scheme, modes))
for id_, name, scheme, modes in loaded:
    shutil.copytree(src / name, dst / name, dirs_exist_ok=True)
    first = scheme[modes[0]]
    row = {"id": id_, "name": name, "provider": "yu-panda", "path": f"colorschemes/{name}",
           "accent": first["mPrimary"], "surface": first["mSurface"]}
    row.update({m: scheme[m] for m in modes})
    at = next((i for i, t in enumerate(data["themes"]) if t["id"] == id_), None)
    if at is None:
        data["themes"].append(row)
    else:
        data["themes"][at] = row
    print(f"{'added' if at is None else 'updated'} registry row {id_}")
registry.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
PY

base="$HOME/.config/ryoku/ryostore-base"
want="file://$store"
if [ "$(cat "$base" 2>/dev/null || true)" != "$want" ]; then
  mkdir -p "$(dirname "$base")"
  echo "$want" > "$base"
  echo "pointed $base at $want"
fi

for id in "${ids[@]}"; do
  ryostore install colorschemes "$id"
  echo "installed $id"
done
echo "Nothing was applied. Pick a scheme with Super+W, or: ryoku-shell theme <id>"
echo "Back to wallpaper colours: ryoku-shell theme Wallpaper"
