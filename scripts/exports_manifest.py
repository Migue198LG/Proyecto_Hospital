#!/usr/bin/env python3
"""Rewrite exports/<lang>/MANIFEST.txt with the SHA-256 of every file in that folder.

Usage: python3 scripts/exports_manifest.py [--lang en|es|all] [--check]

The exports tree holds only generated non-visual deliverables (the data
dictionary workbooks). Diagrams are commissioned through Claude Design and are
never rendered by the repository; this script draws nothing and fails if a
diagram image (.png, .svg, .jpg, .jpeg, .gif, .webp, .pdf) appears under
exports/<lang>/diagrams/, so a retired rendering workflow cannot come back
unnoticed. --check compares the manifest with the files instead of writing it.
Exit status: 0 ok, 1 stray diagram image or --check mismatch. xd
"""

import argparse
import hashlib
import os
import subprocess
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
IMAGE_EXT = (".png", ".svg", ".jpg", ".jpeg", ".gif", ".webp", ".pdf")


def entries(lang_dir):
    result = []
    for dirpath, _, filenames in os.walk(lang_dir):
        for name in sorted(filenames):
            if name == "MANIFEST.txt" or name.startswith("."):
                continue
            path = os.path.join(dirpath, name)
            digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
            result.append((os.path.relpath(path, lang_dir).replace(os.sep, "/"), digest))
    return sorted(result)


def header(lang):
    try:
        revision = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
        dirty = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, capture_output=True, text=True).stdout.strip() != ""
    except OSError:
        revision, dirty = "unknown", True
    return f"# SHA-256 of every file in {lang}/; source revision {revision}{' with uncommitted changes' if dirty else ''}. xd\n"


def main():
    parser = argparse.ArgumentParser(description="Write or check the exports manifests (no diagrams are rendered).")
    parser.add_argument("--lang", choices=["en", "es", "all"], default="all")
    parser.add_argument("--check", action="store_true")
    args = parser.parse_args()
    status = 0
    for lang in (["en", "es"] if args.lang == "all" else [args.lang]):
        lang_dir = os.path.join(ROOT, "exports", lang)
        if not os.path.isdir(lang_dir):
            continue
        stray = [p for p, _ in entries(lang_dir) if p.startswith("diagrams/") and p.lower().endswith(IMAGE_EXT)]
        for path in stray:
            print(f"ERROR exports/{lang}/{path}: diagram images are not generated in the repository; commission them through Claude Design")
            status = 1
        rows = entries(lang_dir)
        body = "".join(f"{digest}  {name}\n" for name, digest in rows)
        manifest = os.path.join(lang_dir, "MANIFEST.txt")
        if args.check:
            current = open(manifest, encoding="utf-8").read() if os.path.isfile(manifest) else ""
            if current.split("\n", 1)[-1] != body:
                print(f"MISMATCH exports/{lang}/MANIFEST.txt does not match the files; run exports_manifest.py")
                status = 1
            else:
                print(f"check ok: exports/{lang}/MANIFEST.txt lists {len(rows)} files")
            continue
        with open(manifest, "w", encoding="utf-8") as fh:
            fh.write(header(lang) + body)
        print(f"wrote exports/{lang}/MANIFEST.txt: {len(rows)} files")
    return status


if __name__ == "__main__":
    sys.exit(main())
