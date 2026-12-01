#!/usr/bin/env python3
"""Concatenate espanol/DB/001_*.sql ... 0NN_*.sql into espanol/DB/hospital_completo.sql.

Usage: python3 scripts/db_build_script.py [--check]

Takes every file matching 0[0-9][0-9]_*.sql in espanol/DB/ in sorted order,
excluding 000_* (the opt-in reset, never part of the single script), and writes
one UTF-8 file with BOM and CRLF line endings so SSMS on Windows reads the
accents correctly. Each source ends with a GO line (added when missing).
--check compares the existing output with what would be generated and exits 1
when they differ. Exit status: 0 ok, 1 --check mismatch or no sources. xd
"""

import argparse
import glob
import os
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
DB_DIR = os.path.join(ROOT, "espanol", "DB")
OUTPUT = os.path.join(DB_DIR, "hospital_completo.sql")


def sources():
    paths = sorted(glob.glob(os.path.join(DB_DIR, "0[0-9][0-9]_*.sql")))
    # 000 is the opt-in reset and stays out of the single script. xd
    return [p for p in paths if not os.path.basename(p).startswith("000_")]


def validate(paths):
    """Return an error message when 001 is missing or the numbered sequence has a gap. xd"""
    numbers = sorted(int(os.path.basename(p)[:3]) for p in paths)
    if 1 not in numbers:
        return "espanol/DB/001_tablas.sql (the schema that creates the database) is missing."
    missing = [n for n in range(1, numbers[-1] + 1) if n not in numbers]
    if missing:
        return "Gap in the numbered files: missing " + ", ".join("%03d" % n for n in missing) + "."
    return None


def read_text(path):
    with open(path, "r", encoding="utf-8-sig", newline="") as handle:
        return handle.read().replace("\r\n", "\n").replace("\r", "\n")


def ends_with_go(text):
    lines = text.rstrip("\n").split("\n")
    return bool(lines) and lines[-1].strip().upper() == "GO"


def build():
    paths = sources()
    names = [os.path.basename(p) for p in paths]
    parts = [
        "-- ARCHIVO GENERADO: no lo edite a mano. xd",
        "-- Regenérelo con: python3 scripts/db_build_script.py xd",
        "-- Archivos de origen, en orden: xd",
    ]
    parts += ["--   " + name + " xd" for name in names]
    parts += [
        "-- Uso: abra este archivo en SSMS y ejecútelo completo (F5), o con sqlcmd: xd",
        "--   sqlcmd -S <servidor> -U <usuario> -P <contraseña> -C -I -i hospital_completo.sql xd",
        "-- Crea la base Hospital desde cero; para repetir la carga use antes 000_reiniciar_base.sql. xd",
        "-- Opciones de sesión que exigen los índices filtrados y que guardan los módulos al crearse. xd",
        "SET ANSI_NULLS ON;",
        "SET QUOTED_IDENTIFIER ON;",
        "SET NOEXEC OFF;",
        "GO",
        "",
    ]
    for path, name in zip(paths, names):
        text = read_text(path).rstrip("\n")
        parts.append("-- ===== Origen: " + name + " ===== xd")
        parts.append(text)
        if not ends_with_go(text):
            parts.append("GO")
        parts.append("")
    return "\n".join(parts).replace("\n", "\r\n"), len(paths)


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--check", action="store_true", help="fail when the output is out of date")
    args = parser.parse_args()
    problem = validate(sources())
    if problem:
        print("ERROR: " + problem)
        return 1
    content, count = build()
    if count == 0:
        print("No source files 001_*.sql ... 0NN_*.sql found.")
        return 1
    data = b"\xef\xbb\xbf" + content.encode("utf-8")
    if args.check:
        current = open(OUTPUT, "rb").read() if os.path.exists(OUTPUT) else None
        if current != data:
            print("espanol/DB/hospital_completo.sql is out of date; run python3 scripts/db_build_script.py")
            return 1
        print("hospital_completo.sql is up to date (%d files)." % count)
        return 0
    with open(OUTPUT, "wb") as handle:
        handle.write(data)
    print("Wrote %s from %d files." % (os.path.relpath(OUTPUT, ROOT), count))
    return 0


if __name__ == "__main__":
    sys.exit(main())
