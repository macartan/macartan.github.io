"""Minimal BibTeX parser for cv.qmd."""
from __future__ import annotations

import json
import re
import sys
from pathlib import Path

ACCENT_MAP = {
    "a": "ä", "e": "ë", "i": "ï", "o": "ö", "u": "ü",
    "A": "Ä", "E": "Ë", "I": "Ï", "O": "Ö", "U": "Ü",
}
ACUTE = {"a": "á", "e": "é", "i": "í", "o": "ó", "u": "ú",
         "A": "Á", "E": "É", "I": "Í", "O": "Ó", "U": "Ú"}
GRAVE = {"a": "à", "e": "è", "i": "ì", "o": "ò", "u": "ù",
         "A": "À", "E": "È", "I": "Ì", "O": "Ò", "U": "Ù"}
TILDE = {"n": "ñ", "N": "Ñ", "a": "ã", "o": "õ", "A": "Ã", "O": "Õ"}


def unlatex(s: str) -> str:
    if not s:
        return ""
    s = s.strip()
    # {\"u} / \"{u} / \"u  (umlaut)
    s = re.sub(r'\{\\"([a-zA-Z])\}', lambda m: ACCENT_MAP.get(m.group(1), m.group(1)), s)
    s = re.sub(r'\\"\{([a-zA-Z])\}', lambda m: ACCENT_MAP.get(m.group(1), m.group(1)), s)
    s = re.sub(r'\\"([a-zA-Z])', lambda m: ACCENT_MAP.get(m.group(1), m.group(1)), s)
    # {\'e} acute
    s = re.sub(r"\{\\'([a-zA-Z])\}", lambda m: ACUTE.get(m.group(1), m.group(1)), s)
    s = re.sub(r"\\'\{([a-zA-Z])\}", lambda m: ACUTE.get(m.group(1), m.group(1)), s)
    s = re.sub(r"\\'([a-zA-Z])", lambda m: ACUTE.get(m.group(1), m.group(1)), s)
    # grave / tilde / cedilla
    s = re.sub(r"\{\\`([a-zA-Z])\}", lambda m: GRAVE.get(m.group(1), m.group(1)), s)
    s = re.sub(r"\\`([a-zA-Z])", lambda m: GRAVE.get(m.group(1), m.group(1)), s)
    s = re.sub(r"\{\\~([a-zA-Z])\}", lambda m: TILDE.get(m.group(1), m.group(1)), s)
    s = re.sub(r"\\~([a-zA-Z])", lambda m: TILDE.get(m.group(1), m.group(1)), s)
    s = re.sub(r"\\c\{c\}", "ç", s)
    s = re.sub(r"\\c\{C\}", "Ç", s)
    # Dotless i before brace stripping (São Tomé and Príncipe)
    s = s.replace("{\\i}", "ı").replace("\\i", "ı")
    s = s.replace("\\'ı", "í").replace("\\'i", "í")
    s = s.replace("\\`ı", "ì")
    s = s.replace("\\&", "&").replace("\\%", "%")
    s = s.replace("---", "—").replace("--", "–")
    s = re.sub(r"\\textit\{([^}]*)\}", r"\1", s)
    s = re.sub(r"\\emph\{([^}]*)\}", r"\1", s)
    s = s.replace("{", "").replace("}", "")
    s = s.replace("\\", "")
    s = re.sub(r"\s+", " ", s).strip()
    return s


def format_authors(raw: str) -> str:
    raw = unlatex(raw)
    if not raw:
        return ""
    parts = re.split(r"\s+and\s+", raw)
    names = []
    for p in parts:
        p = p.strip()
        if not p:
            continue
        if "," in p:
            last, first = [x.strip() for x in p.split(",", 1)]
            names.append(f"{first} {last}".strip())
        else:
            names.append(p)
    if not names:
        return ""
    if len(names) == 1:
        return names[0]
    if len(names) == 2:
        return f"{names[0]} and {names[1]}"
    return ", ".join(names[:-1]) + ", and " + names[-1]


def extract_fields(body: str) -> dict[str, str]:
    fields: dict[str, str] = {}
    i = 0
    n = len(body)
    while i < n:
        while i < n and body[i] in " \t\n\r,":
            i += 1
        m = re.match(r"([A-Za-z_][A-Za-z0-9_]*)\s*=\s*", body[i:])
        if not m:
            break
        key = m.group(1).lower()
        i += m.end()
        if i >= n:
            break
        if body[i] == "{":
            depth = 0
            j = i
            while j < n:
                if body[j] == "{":
                    depth += 1
                elif body[j] == "}":
                    depth -= 1
                    if depth == 0:
                        break
                j += 1
            val = body[i + 1 : j]
            i = j + 1
        elif body[i] == '"':
            j = i + 1
            while j < n and body[j] != '"':
                j += 1
            val = body[i + 1 : j]
            i = j + 1
        else:
            j = i
            while j < n and body[j] not in ",\n":
                j += 1
            val = body[i:j].strip().rstrip("}")
            i = j
        fields[key] = val.strip()
    return fields


def parse_bib(path: Path) -> list[dict]:
    text = path.read_text(encoding="utf-8", errors="replace")
    text = text.replace("\r\n", "\n")
    entries = []
    for m in re.finditer(
        r"@(\w+)\s*\{\s*([^,]+)\s*,(.*?)(?=\n@|\Z)",
        text,
        flags=re.S,
    ):
        etype = m.group(1).lower()
        key = m.group(2).strip()
        fields = extract_fields(m.group(3))
        title = unlatex(fields.get("title", ""))
        if title == "RESTING PAPERS":
            title = "Resting Papers"
        entries.append(
            {
                "key": key,
                "type": etype,
                "year": unlatex(fields.get("year", "")),
                "title": title,
                "authors": format_authors(fields.get("author", "")),
                "venue": unlatex(
                    fields.get("journal")
                    or fields.get("booktitle")
                    or fields.get("howpublished")
                    or fields.get("publisher")
                    or ""
                ),
                "editor": format_authors(fields.get("editor", "")),
                "publisher": unlatex(fields.get("publisher", "")),
                "pages": unlatex(fields.get("pages", "")),
                "volume": unlatex(fields.get("volume", "")),
                "number": unlatex(fields.get("number", "")),
                "pdf": unlatex(fields.get("pdf", "")),
                "html": unlatex(fields.get("html", "")),
                "doi": unlatex(fields.get("doi", "")).replace("https://doi.org/", ""),
                "note": unlatex(fields.get("note", "")),
                "keywords": unlatex(fields.get("keywords", "")),
            }
        )
    return entries


def main() -> None:
    path = Path(sys.argv[1])
    json.dump(parse_bib(path), sys.stdout, ensure_ascii=False)


if __name__ == "__main__":
    main()
