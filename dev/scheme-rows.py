#!/usr/bin/env python3
"""Copy colour schemes into a ryostore checkout and upsert their registry rows.

Usage: dev/scheme-rows.py <colorschemes-source> <checkout>/colorschemes <id> <Name> [<id> <Name> ...]
"""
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
