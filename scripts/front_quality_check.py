#!/usr/bin/env python3
"""Mechanical check of the front-end quality rules (teammates/tasks/front-quality.md).

Checks what a script can see: HTML pages are shells (rule 1), no innerHTML family (rule 3),
no any / ts-ignore / non-null assertions / double casts (rule 5), fetch only in api.ts (rule 6),
no custom CSS files or hex colors in TypeScript (rule 7), no getHours / toLocale* outside
ui/format.ts (rule 8), files under 150 lines, owner comment first and no console.log (rule 10), no on* handlers (rule 4),
main.ts as the page script (rule 2), no inline styles (rule 7), no new dependencies
beyond the allowed list (rule 12). It does not judge state handling, accessibility, or design.

Usage: python3 scripts/front_quality_check.py [--root app/web] (exit 1 when a rule fails) xd
"""
import argparse
import json
import os
import re
import sys

# Runtime deps before the final front, plus the self-hosted Rubik font of the approved Clinica blanca design (no code). xd
ALLOWED_DEPS = {"@node-rs/argon2", "@types/pdfkit", "dotenv", "express", "mssql", "pdfkit", "@fontsource/rubik"}
MAX_LINES = 150
SKIP_DIRS = {"node_modules", "dist"}


def files_under(root, exts):
    for base, dirs, names in os.walk(root):
        dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
        for n in names:
            if os.path.splitext(n)[1] in exts:
                yield os.path.join(base, n)


def check_html(path, errors):
    text = open(path, encoding="utf-8").read()
    body = re.search(r"<body([^>]*)>(.*?)</body>", text, re.S | re.I)
    if not body:
        errors.append(f"{path}: rule 1: no <body>")
        return
    attrs, inner = body.group(1).strip(), body.group(2)
    if attrs:
        errors.append(f"{path}: rule 1: <body> has attributes")
    tags = re.findall(r"<([a-zA-Z][a-zA-Z0-9-]*)\b([^>]*)>", inner)
    allowed = [t for t in tags if t[0].lower() in ("div", "script")]
    if len(tags) != 2 or len(allowed) != 2 or 'id="app"' not in inner or 'type="module"' not in inner:
        errors.append(f"{path}: rule 1: body must hold only <div id=\"app\"></div> and one module script ({len(tags)} tags found)")
    if re.search(r"\sstyle=|\son[a-z]+=", text, re.I):
        errors.append(f"{path}: rule 1: style= or on*= attribute")
    if re.search(r"<script(?![^>]*\bsrc=)", text, re.I):
        errors.append(f"{path}: rule 1: inline <script>")
    if re.search(r"<link[^>]+stylesheet", text, re.I):
        errors.append(f"{path}: rule 7: stylesheet linked from HTML; import the theme from TypeScript")
    script = re.search(r'<script[^>]*\bsrc="([^"]+)"', inner)
    if script and not script.group(1).endswith("/main.ts"):
        errors.append(f"{path}: rule 2: the module script must be the page's main.ts ({script.group(1)})")


TS_RULES = [
    (r"\b(innerHTML|outerHTML|insertAdjacentHTML)\b|document\.write\(", "rule 3: innerHTML family"),
    (r":\s*any\b|<any>|\bas any\b|as unknown as|@ts-ignore|@ts-expect-error|@ts-nocheck", "rule 5: any, double cast or ts directive"),
    (r"[\w)\]]!(?=[.\[(;,)\s])(?!=)", "rule 5: non-null assertion"),
    (r"#[0-9A-Fa-f]{3,8}\b", "rule 7: hex color in TypeScript"),
    (r"console\.log", "rule 10: console.log"),
    (r"\.on[a-z]+\s*=(?!=)", "rule 4: on* property handler; use addEventListener"),
    (r"\.style\.|['\"]style['\"]\s*:", "rule 7: inline style; use Tailwind classes"),
]


def check_ts(path, root, errors):
    rel = os.path.relpath(path, root)
    lines = open(path, encoding="utf-8").read().split("\n")
    if len(lines) > MAX_LINES and not rel.endswith("mock.ts"):
        errors.append(f"{path}: rule 10: {len(lines)} lines (max about {MAX_LINES})")
    if not lines[0].startswith("// Owner:"):
        errors.append(f"{path}:1: rule 10: first line must be the owner comment (// Owner: ...)")
    in_format = rel.replace(os.sep, "/").endswith("ui/format.ts")
    for i, line in enumerate(lines, 1):
        code = line.split("//")[0] if not line.strip().startswith("//") else ""
        for pattern, label in TS_RULES:
            if re.search(pattern, code):
                errors.append(f"{path}:{i}: {label}")
        if re.search(r"\bfetch\(", code) and os.path.basename(path) != "api.ts":
            errors.append(f"{path}:{i}: rule 6: fetch outside api.ts")
        local_time = r"\.(getHours|getMinutes|getSeconds|getDate|getDay|getMonth|getFullYear|toLocale\w*)\(|Intl\.(DateTimeFormat|NumberFormat)"
        if re.search(local_time, code) and not in_format:
            errors.append(f"{path}:{i}: rule 8: date formatting outside ui/format.ts")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--root", default=os.path.join(os.path.dirname(os.path.dirname(os.path.abspath(__file__))), "app", "web"))
    ap.add_argument("--skip-mocks", action="store_true", help="ignore mock.ts files (simulated data kept for reference)")
    args = ap.parse_args()
    root = os.path.abspath(args.root)
    errors = []
    for p in files_under(root, {".html"}):
        check_html(p, errors)
    for p in files_under(os.path.join(root, "src"), {".ts"}):
        if args.skip_mocks and p.endswith("mock.ts"):
            continue
        check_ts(p, root, errors)
    css = [p for p in files_under(os.path.join(root, "src"), {".css"}) if not p.endswith(os.path.join("src", "style.css"))]
    for p in css:
        errors.append(f"{p}: rule 7: custom CSS file (only src/style.css with the Tailwind theme)")
    pkg = os.path.join(os.path.dirname(root), "package.json")
    if os.path.exists(pkg):
        deps = set(json.load(open(pkg)).get("dependencies", {}))
        for d in sorted(deps - ALLOWED_DEPS):
            errors.append(f"{pkg}: rule 12: new dependency {d}")
    for e in errors:
        print("ERROR", e)
    print(f"INFO  front quality: {len(errors)} errors")
    sys.exit(1 if errors else 0)


if __name__ == "__main__":
    main()
