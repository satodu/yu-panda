#!/usr/bin/env python3
"""Keep a product's row in a ryostore registry in step with store/<category>/<id>.json.

Usage: dev/store-entry.py <ryostore-checkout> <category> <id> [--bump]

The repo's file holds the words and the licence; the checkout keeps the version
and the manifest hash. A missing row starts at 0.0.1; --bump raises the patch
version of an existing one, so the store offers the change as an update.
"""
import datetime
import json
import pathlib
import sys

store, category, product = pathlib.Path(sys.argv[1]), sys.argv[2], sys.argv[3]
bump = "--bump" in sys.argv[4:]
here = pathlib.Path(__file__).resolve().parent.parent
meta = json.loads((here / "store" / category / f"{product}.json").read_text(encoding="utf-8"))
registry = store / category / "registry.json"
data = json.loads(registry.read_text(encoding="utf-8"))
rows = data[category]
row = next((r for r in rows if r["id"] == product), None)
if row is None:
    row = {"id": product, "version": "0.0.1", "path": f"{category}/{product}",
           "preview": "assets/preview.webp", "screenshots": [],
           "manifest": "manifest.json", "manifestSha256": ""}
    rows.append(row)
elif bump:
    major, minor, patch = (int(n) for n in row["version"].split("."))
    row["version"] = f"{major}.{minor}.{patch + 1}"
row.update(meta)
row["lastUpdated"] = datetime.date.today().isoformat()
row["official"] = False
registry.write_text(json.dumps(data, indent=2, ensure_ascii=False) + "\n", encoding="utf-8")
print(f"registry: {category}/{product} {row['version']}")
