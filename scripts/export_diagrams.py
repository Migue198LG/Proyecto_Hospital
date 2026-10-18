#!/usr/bin/env python3
"""Render every fenced diagram block that carries an export directive.

Usage:
  python3 scripts/export_diagrams.py [--lang en|es|all] [--inputs FILE ...]
      [--out-root DIR] [--check-tools]

Sources are fenced blocks in Markdown: ```dot blocks whose first line is
"// export: <slug> xd" render with Graphviz, and ```mermaid blocks whose first
line is "%% export: <slug> xd" render with the pinned mermaid-cli through npx.
Outputs go to <out-root>/<lang>/diagrams/<slug>.png only: the PNG files are
temporary academic references until the diagrams are redesigned in Claude
Design (2026-10-18 decision); SVG is produced only as an intermediate file in
a temporary directory and never kept, and any stale .svg left in the output
folder from earlier runs is removed. Slugs must be unique across all inputs
of one language and nothing is overwritten by a second block with the same
slug. After a fully successful run the script rewrites
<out-root>/<lang>/MANIFEST.txt with SHA-256 hashes of every file in that
language folder and the Git revision. Exit status: 0 ok, 1 any failure,
2 usage or missing tool. xd
"""

import argparse
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
import tempfile

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MMDC_VERSION = "11.17.0"
DEFAULT_INPUTS = {
    "en": ["docs/diagrams/context-dfd.md", "docs/07-data-model.md"],
    "es": ["espanol/docs/diagrams/context-dfd.md", "espanol/docs/07-data-model.md"],
}
SLUG_RE = re.compile(r"^[a-z0-9-]+$")
BLOCK_RE = re.compile(r"^```(dot|mermaid)[ \t]*\n(.*?)^```[ \t]*$", re.S | re.M)
DIRECTIVE = {"dot": re.compile(r"^// export: (\S+) xd\s*$"), "mermaid": re.compile(r"^%% export: (\S+) xd\s*$")}
PNG_DPI = "144"


def rel(path):
    absolute = os.path.abspath(path)
    return os.path.relpath(absolute, ROOT) if absolute.startswith(ROOT + os.sep) else path


def language_of(path):
    return "es" if "espanol" in os.path.normpath(os.path.abspath(path)).split(os.sep) else "en"


def collect(paths):
    """Return (blocks, errors); blocks are dicts with kind, slug, source, file, line. xd"""
    blocks, errors, seen = [], [], {}
    for path in paths:
        if not os.path.isfile(path):
            errors.append(f"{rel(path)}: file not found")
            continue
        text = open(path, encoding="utf-8").read()
        for match in BLOCK_RE.finditer(text):
            kind, body = match.group(1), match.group(2)
            line = text.count("\n", 0, match.start()) + 1
            first = body.split("\n", 1)[0]
            directive = DIRECTIVE[kind].match(first)
            if not directive:
                errors.append(f"{rel(path)}:{line}: {kind} block without a first-line export directive")
                continue
            slug = directive.group(1)
            if not SLUG_RE.match(slug):
                errors.append(f"{rel(path)}:{line}: invalid slug '{slug}' (use lowercase letters, digits, hyphens)")
                continue
            if slug in seen:
                errors.append(f"{rel(path)}:{line}: slug '{slug}' already used in {seen[slug]}")
                continue
            seen[slug] = f"{rel(path)}:{line}"
            blocks.append({"kind": kind, "slug": slug, "source": body, "file": rel(path), "line": line})
    return blocks, errors


def mmdc_command():
    """Command prefix for mermaid-cli: $MMDC if set, else the pinned version through npx. xd"""
    override = os.environ.get("MMDC")
    if override:
        return override.split()
    if shutil.which("npx") is None:
        return None
    return ["npx", "--yes", "-p", f"@mermaid-js/mermaid-cli@{MMDC_VERSION}", "mmdc"]


def run(cmd, cwd=None):
    result = subprocess.run(cmd, cwd=cwd, capture_output=True, text=True)
    if result.returncode != 0:
        raise RuntimeError((result.stderr or result.stdout).strip()[-800:])


def render(block, out_dir, work):
    """Render one block to work/<slug>.png and return its path; no SVG is kept. xd"""
    slug, kind = block["slug"], block["kind"]
    src = os.path.join(work, f"{slug}.{'dot' if kind == 'dot' else 'mmd'}")
    png = os.path.join(work, f"{slug}.png")
    with open(src, "w", encoding="utf-8") as fh:
        fh.write(block["source"])
    if kind == "dot":
        run(["dot", "-Tpng", f"-Gdpi={PNG_DPI}", src, "-o", png])
    else:
        base = mmdc_command()
        config = os.path.join(ROOT, "scripts", "mermaid-config.json")
        puppeteer = os.path.join(ROOT, "scripts", "puppeteer-config.json")
        extra = ["-c", config] if os.path.isfile(config) else []
        if os.path.isfile(puppeteer):
            extra += ["-p", puppeteer]
        run(base + ["-i", src, "-o", png, "-b", "white", "-s", "2"] + extra, cwd=ROOT)
    if not os.path.isfile(png) or os.path.getsize(png) == 0:
        raise RuntimeError(f"renderer produced no output: {os.path.basename(png)}")
    return png


def write_manifest(lang_dir):
    entries = []
    for dirpath, _, filenames in os.walk(lang_dir):
        for name in sorted(filenames):
            if name == "MANIFEST.txt":
                continue
            path = os.path.join(dirpath, name)
            digest = hashlib.sha256(open(path, "rb").read()).hexdigest()
            entries.append((os.path.relpath(path, lang_dir).replace(os.sep, "/"), digest))
    entries.sort()
    try:
        revision = subprocess.run(["git", "rev-parse", "--short", "HEAD"], cwd=ROOT, capture_output=True, text=True).stdout.strip()
        dirty = subprocess.run(["git", "status", "--porcelain"], cwd=ROOT, capture_output=True, text=True).stdout.strip() != ""
    except OSError:
        revision, dirty = "unknown", True
    with open(os.path.join(lang_dir, "MANIFEST.txt"), "w", encoding="utf-8") as fh:
        fh.write(f"# SHA-256 of every file in {os.path.basename(lang_dir)}/; source revision {revision}"
                 f"{' with uncommitted changes' if dirty else ''}; mermaid-cli {MMDC_VERSION}. xd\n")
        for name, digest in entries:
            fh.write(f"{digest}  {name}\n")
    return len(entries)


def main():
    parser = argparse.ArgumentParser(description="Render diagram blocks to PNG (temporary references; no SVG is kept).")
    parser.add_argument("--lang", choices=["en", "es", "all"], default="all")
    parser.add_argument("--inputs", nargs="*", help="Markdown files instead of the defaults (language inferred from the path)")
    parser.add_argument("--out-root", default=os.path.join(ROOT, "exports"))
    parser.add_argument("--check-tools", action="store_true", help="only report which renderers are available")
    args = parser.parse_args()

    have_dot = shutil.which("dot") is not None
    mmdc = mmdc_command()
    if args.check_tools:
        print(f"dot: {'ok' if have_dot else 'missing'}; mermaid-cli: {' '.join(mmdc) if mmdc else 'missing (npx not found)'}")
        return 0 if have_dot else 2

    langs = ["en", "es"] if args.lang == "all" else [args.lang]
    plan = {}
    if args.inputs:
        for path in args.inputs:
            plan.setdefault(language_of(path), []).append(path)
        langs = [lang for lang in ["en", "es"] if lang in plan]
    else:
        for lang in langs:
            plan[lang] = [os.path.join(ROOT, p) for p in DEFAULT_INPUTS[lang] if os.path.isfile(os.path.join(ROOT, p))]

    failed = False
    for lang in langs:
        blocks, errors = collect(plan.get(lang, []))
        for message in errors:
            print(f"ERROR {message}")
        if errors:
            failed = True
            continue
        if not blocks:
            print(f"WARN  {lang}: no diagram blocks found in {', '.join(rel(p) for p in plan.get(lang, [])) or 'no inputs'}")
            continue
        if any(b["kind"] == "dot" for b in blocks) and not have_dot:
            print("ERROR Graphviz 'dot' is not installed"); return 2
        if any(b["kind"] == "mermaid" for b in blocks) and mmdc is None:
            print("ERROR mermaid-cli unavailable: install Node/npx or set MMDC"); return 2
        out_dir = os.path.join(args.out_root, lang, "diagrams")
        os.makedirs(out_dir, exist_ok=True)
        rendered = {}
        with tempfile.TemporaryDirectory() as work:
            for block in blocks:
                try:
                    rendered[block["slug"]] = render(block, out_dir, work)
                    print(f"ok    {lang} {block['slug']} ({block['kind']}, {block['file']}:{block['line']})")
                except RuntimeError as exc:
                    print(f"ERROR {lang} {block['slug']} ({block['file']}:{block['line']}): {exc}")
                    failed = True
            if failed:
                continue
            # Move everything only after every block rendered, so a failure leaves the previous exports intact. xd
            for slug, png in rendered.items():
                shutil.move(png, os.path.join(out_dir, f"{slug}.png"))
        # SVG drafts are no longer deliverables: remove any left by earlier runs so they never return. xd
        for name in sorted(os.listdir(out_dir)):
            if name.lower().endswith(".svg"):
                os.remove(os.path.join(out_dir, name))
                print(f"info  {lang}: removed stale draft {name}")
        stale = sorted(f for f in os.listdir(out_dir) if os.path.splitext(f)[0] not in rendered)
        for name in stale:
            print(f"WARN  {lang}: {name} has no source block in this run (left in place)")
        count = write_manifest(os.path.join(args.out_root, lang))
        print(f"done  {lang}: {len(rendered)} diagrams -> {rel(out_dir)}; manifest lists {count} files")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
