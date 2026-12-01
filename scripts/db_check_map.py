#!/usr/bin/env python3
"""Verify a built database against espanol/DB/mapa-nombres.csv and docs/07-data-model.md.

Usage:
  python3 scripts/db_check_map.py --print-query
  python3 scripts/db_check_map.py --dump FILE

--print-query prints a T-SQL query that lists every user table column as
table<TAB>column<TAB>type<TAB>is_nullable. --dump reads that listing and checks
that every (tabla_es, columna_es) of the CSV exists, that nothing extra exists,
and that each type and nullability equal the dictionary's (or the canvas adjustments in espanol/DB/ajustes-lienzo.csv, D-86) (English names are
mapped to Spanish through the CSV). Exit status: 0 ok, 1 any mismatch.

Run it against the Docker dev server:
  set -a; . ~/.hospital-dev/mssql.env; set +a; python3 scripts/db_check_map.py --print-query > /tmp/q.sql; docker exec -i hospital-sql /opt/mssql-tools18/bin/sqlcmd -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -d Hospital -h -1 -W -s $'\\t' < /tmp/q.sql > /tmp/dump.tsv; python3 scripts/db_check_map.py --dump /tmp/dump.tsv
(piping the query on stdin to sqlcmd works; -i /dev/stdin may not). xd
"""

import argparse
import csv
import os
import re
import sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
CSV_PATH = os.path.join(ROOT, "espanol", "DB", "mapa-nombres.csv")
DICTIONARY = os.path.join(ROOT, "docs", "07-data-model.md")
ADJUSTMENTS = os.path.join(ROOT, "espanol", "DB", "ajustes-lienzo.csv")

QUERY = """SET NOCOUNT ON;
SELECT t.name + CHAR(9) + c.name + CHAR(9)
     + CASE
         WHEN ty.name = 'timestamp' THEN 'rowversion'
         WHEN ty.name IN ('decimal', 'numeric') THEN 'decimal(' + CAST(c.precision AS varchar(5)) + ',' + CAST(c.scale AS varchar(5)) + ')'
         WHEN ty.name IN ('time', 'datetime2', 'datetimeoffset') THEN ty.name + '(' + CAST(c.scale AS varchar(5)) + ')'
         WHEN ty.name IN ('varchar', 'char', 'varbinary', 'binary') THEN ty.name + '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length AS varchar(10)) END + ')'
         WHEN ty.name IN ('nvarchar', 'nchar') THEN ty.name + '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length / 2 AS varchar(10)) END + ')'
         ELSE ty.name
       END
     + CHAR(9) + CASE WHEN c.is_nullable = 1 THEN 'yes' ELSE 'no' END
FROM sys.tables t
JOIN sys.columns c ON c.object_id = t.object_id
JOIN sys.types ty ON ty.user_type_id = c.user_type_id
WHERE t.is_ms_shipped = 0
ORDER BY t.name, c.column_id;
"""


def load_map():
    mapping = {}
    with open(CSV_PATH, encoding="utf-8", newline="") as handle:
        for row in csv.DictReader(handle):
            mapping[(row["tabla_en"], row["columna_en"])] = (row["tabla_es"], row["columna_es"])
    return mapping


def load_adjustments():
    """Return {(tabla_es, columna_es): (tipo, nulo)} of the deliberate canvas adjustments (D-86). xd"""
    result = {}
    if os.path.exists(ADJUSTMENTS):
        with open(ADJUSTMENTS, encoding="utf-8-sig", newline="") as handle:
            for row in csv.DictReader(handle):
                result[(row["tabla_es"], row["columna_es"])] = (row["tipo"], row["nulo"])
    return result


def load_dictionary():
    """Return {(table, column): (type, null)} from the Data dictionary section."""
    result = {}
    table = None
    in_section = False
    for line in open(DICTIONARY, encoding="utf-8"):
        line = line.rstrip("\n")
        if line.startswith("## "):
            in_section = line.strip() == "## Data dictionary"
            table = None
            continue
        if not in_section:
            continue
        heading = re.match(r"^### (\w+)\s*$", line)
        if heading:
            table = heading.group(1)
            continue
        if table and line.startswith("|"):
            cells = [c.strip() for c in line.strip().strip("|").split("|")]
            if len(cells) >= 3 and cells[0] not in ("Column", "") and not set(cells[0]) <= set("-: "):
                result[(table, cells[0])] = (cells[1], cells[2])
    return result


def read_dump(path):
    rows = {}
    for raw in open(path, encoding="utf-8-sig"):
        line = raw.rstrip("\r\n")
        parts = line.split("\t")
        if len(parts) != 4 or parts[3].strip() not in ("yes", "no"):
            continue  # blank lines, row counts and other noise. xd
        rows[(parts[0].strip(), parts[1].strip())] = (parts[2].strip(), parts[3].strip())
    return rows


def check(dump_path):
    mapping = load_map()
    dictionary = load_dictionary()
    adjustments = load_adjustments()
    actual = read_dump(dump_path)
    problems = []
    expected = set(mapping.values())
    for key in sorted(expected - set(actual)):
        problems.append("missing: %s.%s" % key)
    for key in sorted(set(actual) - expected):
        problems.append("extra: %s.%s" % key)
    for (table_en, column_en), spanish in sorted(mapping.items()):
        if spanish in adjustments:
            want = adjustments[spanish]
        elif (table_en, column_en) in dictionary:
            want = dictionary[(table_en, column_en)]
        else:
            problems.append("not in dictionary: %s.%s" % (table_en, column_en))
            continue
        if spanish not in actual:
            continue
        got = actual[spanish]
        if got != want:
            problems.append("mismatch %s.%s: dictionary %s null=%s, database %s null=%s" % (spanish + want + got))
    for key in sorted(set(adjustments) - expected):
        problems.append("adjustment for unknown column: %s.%s" % key)
    tables = len({t for t, _ in expected})
    if problems:
        print("\n".join(problems))
        print("%d problems" % len(problems))
        return 1
    print("%d tables, %d columns: OK (%d canvas adjustments)" % (tables, len(expected), len(adjustments)))
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--print-query", action="store_true")
    parser.add_argument("--dump", metavar="FILE")
    args = parser.parse_args()
    if args.print_query:
        sys.stdout.write(QUERY)
        return 0
    if args.dump:
        return check(args.dump)
    parser.print_help()
    return 1


if __name__ == "__main__":
    sys.exit(main())
