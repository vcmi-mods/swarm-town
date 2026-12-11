#!/usr/bin/env python3
"""Merge generated English strings without deleting existing keys or other languages."""
import sys
from pathlib import Path
from mod_metadata_common import child_ci, load_jsonc, write_json


def merge(source, root):
    files = sorted(p for p in source.rglob("*") if p.is_file() and p.name.lower() == "english.json")
    if not files:
        raise RuntimeError(f"No English export in {source}")
    for src in files:
        dest = root
        for part in src.relative_to(source).parts:
            dest = child_ci(dest, part) or dest / part
        data = load_jsonc(dest) if dest.exists() else {}
        new = load_jsonc(src)
        if not isinstance(data, dict) or not isinstance(new, dict):
            raise TypeError(f"Expected translation object: {src}")
        data.update(new)
        dest.parent.mkdir(parents=True, exist_ok=True)
        write_json(dest, data)
        print(f"Merged {len(new)} generated strings into {dest}")


if __name__ == "__main__":
    for directory in sys.argv[1:]:
        merge(Path(directory), Path.cwd())
