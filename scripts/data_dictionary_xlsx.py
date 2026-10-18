#!/usr/bin/env python3
"""Generate the Excel data dictionary from the Markdown data model.

Usage:
  python3 scripts/data_dictionary_xlsx.py [--input docs/07-data-model.md]
      [--output exports/en/data-dictionary.xlsx] [--lang en|es] [--check]

The input must contain a section headed "## Data dictionary" (English) or
"## Diccionario de datos" (Spanish) whose tables follow the format fixed in
SKILLS.md (sql-conventions): one "### table_name" heading, one purpose
paragraph, then a 7-column table. Any deviation is reported as file:line and
nothing is written. --check reopens the workbook and compares every cell with
the Markdown source. Exit status: 0 ok, 1 validation or comparison failure,
2 usage error. Requires openpyxl. xd
"""

import argparse
import os
import re
import sys
from dataclasses import dataclass, field
from datetime import datetime

try:
    from openpyxl import Workbook, load_workbook
    from openpyxl.styles import Alignment, Font, PatternFill
    from openpyxl.utils import get_column_letter
    from openpyxl.worksheet.hyperlink import Hyperlink
except ImportError:  # pragma: no cover xd
    print("error: openpyxl is required (python3 -m pip install openpyxl)", file=sys.stderr)
    sys.exit(2)

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))

# Language-specific vocabulary; headers must match the Markdown exactly. xd
LANG = {
    "en": {
        "input": "docs/07-data-model.md",
        "heading": "Data dictionary",
        "headers": ["Column", "Type", "Null", "Default", "Key", "Constraints", "Description"],
        "null": {"yes", "no"},
        "index_sheet": "Index",
        "index_headers": ["Table", "Purpose", "Columns", "Primary key", "Foreign keys", "Sheet"],
        "sheet_headers": ["#", "Key", "Field", "Data type", "Size", "Nulls", "Default", "Constraints", "Description"],
    },
    "es": {
        "input": "espanol/docs/07-data-model.md",
        "heading": "Diccionario de datos",
        "headers": ["Columna", "Tipo", "Nulo", "Predeterminado", "Clave", "Restricciones", "Descripción"],
        "null": {"sí", "no"},
        "index_sheet": "Índice",
        "index_headers": ["Tabla", "Propósito", "Columnas", "Llave primaria", "Llaves foráneas", "Hoja"],
        "sheet_headers": ["#", "Clave", "Campo", "Tipo de dato", "Tamaño", "Nulos", "Predeterminado", "Restricciones", "Descripción"],
    },
}
NAME_RE = re.compile(r"^[a-z][a-z0-9_]*$")
FK_RE = re.compile(r"^FK → ([a-z][a-z0-9_]*)\.([a-z][a-z0-9_]*)$")
SEPARATOR_RE = re.compile(r"^:?-{3,}:?$")
TYPE_RE = re.compile(r"^([A-Za-z][A-Za-z0-9_ ]*?)\s*\((.+)\)$")
BAD_SHEET_CHARS = set('[]:*?/\\')


@dataclass
class Column:
    name: str
    type: str
    null: str
    default: str
    key: str
    constraints: str
    description: str
    line: int


@dataclass
class Table:
    name: str
    line: int
    purpose: str = ""
    columns: list = field(default_factory=list)


class ParseError(Exception):
    pass


def split_cells(line):
    stripped = line.strip()
    if not (stripped.startswith("|") and stripped.endswith("|")):
        return None
    return [c.strip() for c in stripped[1:-1].split("|")]


def parse(path, lang):
    """Parse the dictionary section into Table objects; raise ParseError with all problems. xd"""
    voc = LANG[lang]
    with open(path, encoding="utf-8") as fh:
        lines = fh.read().splitlines()
    errors, tables = [], []
    absolute = os.path.abspath(path)
    rel = os.path.relpath(absolute, ROOT) if absolute.startswith(ROOT + os.sep) else path

    def err(number, message):
        errors.append(f"{rel}:{number}: {message}")

    start = next((i for i, l in enumerate(lines) if l.strip() == f"## {voc['heading']}"), None)
    if start is None:
        raise ParseError([f"{rel}: heading '## {voc['heading']}' not found"])
    end = next((i for i in range(start + 1, len(lines)) if lines[i].startswith("## ")), len(lines))

    state, table = "between", None
    for number in range(start + 1, end):
        line = lines[number]
        human = number + 1
        stripped = line.strip()
        if stripped.startswith("### "):
            if table is not None and state not in ("rows", "done"):
                err(table.line, f"table {table.name} has no dictionary table")
            name = stripped[4:].strip()
            if not NAME_RE.match(name):
                err(human, f"invalid table name '{name}' (expected ^[a-z][a-z0-9_]*$)")
            if any(t.name == name for t in tables):
                err(human, f"duplicate table {name}")
            if len(name) > 31:
                err(human, f"table name {name} exceeds 31 characters (Excel sheet limit)")
            table = Table(name=name, line=human)
            tables.append(table)
            state = "purpose"
            continue
        if stripped.startswith("#"):
            err(human, "unexpected heading inside the dictionary section")
            continue
        if table is None:
            if stripped:
                err(human, "content before the first table heading")
            continue
        if state == "purpose":
            if not stripped:
                if table.purpose:
                    state = "header"  # a blank line closes the purpose paragraph xd
                continue
            if stripped.startswith("|"):
                if not table.purpose:
                    err(human, f"table {table.name} is missing its purpose paragraph")
                state = "header"  # fall through to the header check below xd
            else:
                table.purpose = (table.purpose + " " + stripped).strip()
                continue
        if state == "header":
            if not stripped:
                continue
            cells = split_cells(line)
            if cells is None:
                err(human, f"table {table.name}: expected the dictionary table header, found text")
                continue
            if cells != voc["headers"]:
                err(human, f"table {table.name}: header must be exactly {' | '.join(voc['headers'])}")
            state = "separator"
            continue
        if state == "separator":
            cells = split_cells(line)
            if cells is None or len(cells) != 7 or not all(SEPARATOR_RE.match(c) for c in cells):
                err(human, f"table {table.name}: expected a 7-cell separator row")
            state = "rows"
            continue
        if state == "rows":
            if not stripped:
                if not table.columns:
                    err(human, f"table {table.name} has no data rows")
                state = "done"
                continue
            cells = split_cells(line)
            if cells is None:
                err(human, f"table {table.name}: unexpected text inside the table")
                continue
            if len(cells) != 7:
                err(human, f"table {table.name}: row has {len(cells)} cells, expected 7")
                continue
            col = Column(*cells, line=human)
            if not NAME_RE.match(col.name):
                err(human, f"invalid column name '{col.name}'")
            if any(c.name == col.name for c in table.columns):
                err(human, f"duplicate column {col.name} in {table.name}")
            if not col.type:
                err(human, f"{table.name}.{col.name}: empty Type")
            if col.null not in voc["null"]:
                err(human, f"{table.name}.{col.name}: Null must be one of {sorted(voc['null'])}")
            if col.key:
                parts = [p.strip() for p in col.key.split(",")]
                if not (parts == ["PK"] or (len(parts) == 1 and FK_RE.match(parts[0]))
                        or (len(parts) == 2 and parts[0] == "PK" and FK_RE.match(parts[1]))):
                    err(human, f"{table.name}.{col.name}: Key must be PK, 'FK → table.column', or 'PK, FK → table.column'")
            if not col.description:
                err(human, f"{table.name}.{col.name}: empty Description")
            table.columns.append(col)
            continue
        if state == "done" and stripped:
            err(human, f"unexpected content after table {table.name}; put notes in the purpose paragraph")
    if table is not None and state not in ("rows", "done"):
        err(table.line, f"table {table.name} has no dictionary table")
    if table is not None and state == "rows" and not table.columns:
        err(table.line, f"table {table.name} has no data rows")
    if not tables:
        err(start + 1, "no tables found in the dictionary section")

    # Cross-table checks: purpose present, PK present, FK targets resolve. xd
    by_name = {t.name: t for t in tables}
    for t in tables:
        if not t.purpose:
            err(t.line, f"table {t.name} is missing its purpose paragraph")
        if t.columns and not any("PK" in [p.strip() for p in c.key.split(",")] for c in t.columns):
            err(t.line, f"table {t.name} has no PK column")
        for c in t.columns:
            for part in [p.strip() for p in c.key.split(",") if p.strip()]:
                m = FK_RE.match(part)
                if not m:
                    continue
                target_table, target_col = m.groups()
                if target_table not in by_name:
                    err(c.line, f"{t.name}.{c.name}: FK target table {target_table} is not defined in this document")
                elif not any(tc.name == target_col for tc in by_name[target_table].columns):
                    err(c.line, f"{t.name}.{c.name}: FK target column {target_table}.{target_col} does not exist")
    if errors:
        raise ParseError(errors)
    return tables


def split_type(type_text):
    """'decimal(12,2)' -> ('decimal', '12,2'); 'int' -> ('int', ''). xd"""
    m = TYPE_RE.match(type_text)
    return (m.group(1).strip(), m.group(2).strip()) if m else (type_text, "")


def join_type(base, size):
    return f"{base}({size})" if size else base


def fk_count(table):
    return sum(1 for c in table.columns if "FK" in c.key)


def pk_names(table):
    return ", ".join(c.name for c in table.columns if "PK" in [p.strip() for p in c.key.split(",")])


def build(tables, lang, output):
    voc = LANG[lang]
    wb = Workbook()
    header_font = Font(bold=True)
    header_fill = PatternFill("solid", fgColor="D9E1F2")
    wrap = Alignment(wrap_text=True, vertical="top")
    top = Alignment(vertical="top")

    # Index sheet with one row per table and a link to its sheet. xd
    ws = wb.active
    ws.title = voc["index_sheet"]
    ws.append(voc["index_headers"])
    for cell in ws[1]:
        cell.font, cell.fill = header_font, header_fill
    for t in tables:
        ws.append([t.name, t.purpose, len(t.columns), pk_names(t), fk_count(t), t.name])
        link = ws.cell(row=ws.max_row, column=6)
        link.hyperlink = Hyperlink(ref=link.coordinate, location=f"'{t.name}'!A1", display=t.name)
        link.style = "Hyperlink"
    ws.freeze_panes = "A2"
    ws.auto_filter.ref = f"A1:F{max(ws.max_row, 1)}"
    autosize(ws)

    for t in tables:
        sh = wb.create_sheet(title=t.name)
        sh.append([f"{t.name} — {t.purpose}"])
        sh.merge_cells(start_row=1, start_column=1, end_row=1, end_column=len(voc["sheet_headers"]))
        sh["A1"].font = Font(bold=True)
        sh["A1"].alignment = wrap
        sh.row_dimensions[1].height = 45
        sh.append(voc["sheet_headers"])
        for cell in sh[2]:
            cell.font, cell.fill = header_font, header_fill
        for i, c in enumerate(t.columns, 1):
            base, size = split_type(c.type)
            sh.append([i, c.key, c.name, base, size, c.null, c.default, c.constraints, c.description])
            row = sh.max_row
            sh.cell(row=row, column=5).number_format = "@"  # size stays text, never a number xd
            for col in range(1, 10):
                sh.cell(row=row, column=col).alignment = wrap if col in (8, 9) else top
        sh.freeze_panes = "A3"
        sh.auto_filter.ref = f"A2:I{sh.max_row}"
        autosize(sh, skip_rows={1})

    wb.properties.creator = "Proyecto Hospital"
    wb.properties.created = datetime(2026, 1, 1)
    wb.properties.modified = datetime(2026, 1, 1)
    os.makedirs(os.path.dirname(os.path.abspath(output)), exist_ok=True)
    tmp = output + ".tmp"
    wb.save(tmp)
    os.replace(tmp, output)


def autosize(ws, skip_rows=frozenset()):
    """Column widths from content, clamped to [8, 60]. xd"""
    widths = {}
    for row in ws.iter_rows():
        for cell in row:
            if cell.row in skip_rows or cell.value is None:
                continue
            widths[cell.column] = max(widths.get(cell.column, 0), len(str(cell.value)))
    for col, width in widths.items():
        ws.column_dimensions[get_column_letter(col)].width = max(8, min(60, width + 2))


def check(tables, lang, output):
    """Reopen the workbook and compare it cell by cell with the parsed Markdown. xd"""
    voc = LANG[lang]
    problems = []
    wb = load_workbook(output)
    expected_sheets = [voc["index_sheet"]] + [t.name for t in tables]
    if wb.sheetnames != expected_sheets:
        problems.append(f"sheet order differs: {wb.sheetnames} != {expected_sheets}")
    idx = wb[voc["index_sheet"]] if voc["index_sheet"] in wb.sheetnames else None
    if idx is not None:
        rows = list(idx.iter_rows(min_row=2, values_only=True))
        if [r[0] for r in rows] != [t.name for t in tables]:
            problems.append("index table names differ from the source")
        for r, t in zip(rows, tables):
            if r[1] != t.purpose or r[2] != len(t.columns):
                problems.append(f"index row for {t.name} differs from the source")
    total_columns = 0
    for t in tables:
        if t.name not in wb.sheetnames:
            continue
        sh = wb[t.name]
        headers = [c.value for c in sh[2]]
        if headers != voc["sheet_headers"]:
            problems.append(f"{t.name}: sheet headers differ")
        rows = [r for r in sh.iter_rows(min_row=3, values_only=True) if r[2] is not None]
        if len(rows) != len(t.columns):
            problems.append(f"{t.name}: {len(rows)} rows in workbook, {len(t.columns)} in source")
        for r, c in zip(rows, t.columns):
            got = (r[1] or "", r[2], join_type(r[3], r[4] or ""), r[5], r[6] or "", r[7] or "", r[8])
            want = (c.key, c.name, c.type, c.null, c.default, c.constraints, c.description)
            if got != want:
                problems.append(f"{t.name}.{c.name}: workbook {got} != source {want}")
            total_columns += 1
    if problems:
        for p in problems:
            print(f"MISMATCH {p}")
        return 1
    print(f"check ok: {len(tables)} tables, {total_columns} columns match {os.path.relpath(output, ROOT)}")
    return 0


def main():
    parser = argparse.ArgumentParser(description="Generate or check the Excel data dictionary.")
    parser.add_argument("--input", help="Markdown data model (default depends on --lang)")
    parser.add_argument("--output", help="workbook path (default exports/<lang>/data-dictionary.xlsx)")
    parser.add_argument("--lang", choices=sorted(LANG), help="en or es; inferred from an espanol/ input path")
    parser.add_argument("--check", action="store_true", help="only reopen the workbook and compare it with the source")
    args = parser.parse_args()

    lang = args.lang
    if lang is None:
        lang = "es" if args.input and "espanol" in os.path.normpath(args.input).split(os.sep) else "en"
    input_path = args.input or os.path.join(ROOT, LANG[lang]["input"])
    output = args.output or os.path.join(ROOT, "exports", lang, "data-dictionary.xlsx")
    if not os.path.isfile(input_path):
        print(f"error: input not found: {input_path}", file=sys.stderr)
        return 2
    try:
        tables = parse(input_path, lang)
    except ParseError as exc:
        for message in exc.args[0]:
            print(f"ERROR {message}")
        return 1
    if args.check:
        if not os.path.isfile(output):
            print(f"error: workbook not found: {output}", file=sys.stderr)
            return 1
        return check(tables, lang, output)
    build(tables, lang, output)
    print(f"wrote {os.path.relpath(output, ROOT)}: {len(tables)} tables, "
          f"{sum(len(t.columns) for t in tables)} columns")
    return 0


if __name__ == "__main__":
    sys.exit(main())
