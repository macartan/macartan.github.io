"""Patch cv.typ + cv_embed.html from CSV/bib sources (no Quarto/Jupyter required)."""
from __future__ import annotations

import csv
import html
import re
import sys
from pathlib import Path

HERE = Path(__file__).resolve().parent
ROOT = HERE.parent
DATA = HERE / "data"
sys.path.insert(0, str(HERE))
from parse_bib import parse_bib  # noqa: E402

BIB = ROOT / "_bibliography" / "papers.bib"
TYP = HERE / "cv.typ"
EMBED = ROOT / "_includes" / "cv_embed.html"
OUT_HTML = HERE / "_output" / "cv.html"
PDF_BASE = "https://macartan.github.io/assets/pdf/"

ORG_LINKS = [
    ("European Political Science Society (EPSS)", "https://epssnet.org/"),
    ("Evidence on Governance and Politics (EGAP)", "https://egap.org/"),
    ("German Economics Association Research Group on Development Economics", "https://entwicklungsoekonomischer-ausschuss.de/ueber/subpage1/?lang=en"),
    ("World Food Programme", "https://www.wfp.org/publications/annual-report-strategic-advisory-panel-impact-evaluation-wfp"),
    ("IPA", "https://www.poverty-action.org/people/macartan-humphreys"),
    ("Center of Excellence for Development Impact and Learning (CEDIL)", "https://cedilprogramme.org/cedil-research-priorities/"),
    ("Contemporary African Political Economy Research Seminar (CAPERS)", "https://capersconference.wordpress.com/conference/previous-capers/"),
    ("APSA Committee on Human Subjects Research", "https://www.apsanet.org/TASK-FORCES"),
    ("Households in Conflict Network (HiCN)", "http://www.hicn.org/"),
]


def read_csv(name: str) -> list[dict]:
    with (DATA / name).open(encoding="utf-8-sig", newline="") as f:
        return list(csv.DictReader(f))


def md_link(text: str, url: str) -> str:
    return f"[{text}]({url})" if url else text


def linkify(text: str, mapping: list[tuple[str, str]]) -> str:
    out = text or ""
    for phrase, url in sorted(mapping, key=lambda x: -len(x[0])):
        if phrase and url and phrase in out:
            out = out.replace(phrase, md_link(phrase, url), 1)
    return out


def md_to_html(s: str) -> str:
    def repl_link(m: re.Match) -> str:
        return f'<a href="{html.escape(m.group(2), quote=True)}">{html.escape(m.group(1))}</a>'

    s = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", repl_link, s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"<strong>\1</strong>", s)
    # leftover bare text still needs escaping of parts without tags — keep simple
    return s


def md_to_typst(s: str) -> str:
    def repl_link(m: re.Match) -> str:
        text, url = m.group(1), m.group(2)
        text = text.replace("@", r"\@")
        return f'#link("{url}")[{text}]'

    s = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", repl_link, s)
    s = re.sub(r"\*\*([^*]+)\*\*", r"#strong[\1]", s)
    # Typst prefers -- for en dash in year ranges already using –
    s = s.replace("–", "--").replace("—", "---")
    return s


def year_key(y: str) -> int:
    digits = "".join(ch for ch in str(y) if ch.isdigit())
    return int(digits[:4]) if digits else 0


def format_pub_md(e: dict, kind: str, n: int) -> str:
    authors = e.get("authors", "")
    title = e.get("title", "")
    year = e.get("year", "")
    venue = e.get("venue", "")
    publisher = e.get("publisher", "")
    pages = e.get("pages", "")
    note = e.get("note", "")
    title_url = ""
    if e.get("html"):
        title_url = e["html"]
    elif e.get("doi"):
        title_url = f"https://doi.org/{e['doi']}"
    elif e.get("pdf"):
        title_url = PDF_BASE + e["pdf"]
    title_md = md_link(f"*{title}*", title_url) if title_url else f"*{title}*"
    parts = [f"**{n}**"]
    if authors:
        parts.append(authors)
    parts.append(title_md)
    if kind == "book":
        bits = [x for x in [publisher, note, year] if x]
    else:
        bits = [x for x in [venue, pages, note, year] if x]
    if bits:
        parts.append(". ".join(str(x) for x in bits))
    body = ". ".join(parts) + "."
    links = []
    if e.get("pdf"):
        links.append(md_link("pdf", PDF_BASE + e["pdf"]))
    if e.get("html"):
        links.append(md_link("html", e["html"]))
    if e.get("doi"):
        links.append(md_link("doi", f"https://doi.org/{e['doi']}"))
    if links:
        body += " " + " · ".join(links)
    return body


def md_emph_to_html(s: str) -> str:
    s = md_to_html(s)
    s = re.sub(r"\*([^*]+)\*", r"<em>\1</em>", s)
    return s


def md_emph_to_typst(s: str) -> str:
    # convert *title* after links already handled — do emph before links on raw
    return s


def pub_html(e: dict, kind: str, n: int) -> str:
    md = format_pub_md(e, kind, n)
    # handle italics
    def star(m):
        return f"<em>{html.escape(m.group(1))}</em>"
    # protect links first
    links = []
    def save_link(m):
        links.append(m.group(0))
        return f"\0L{len(links)-1}\0"
    tmp = re.sub(r"\[([^\]]+)\]\(([^)]+)\)", save_link, md)
    tmp = re.sub(r"\*\*([^*]+)\*\*", lambda m: f"<strong>{html.escape(m.group(1))}</strong>", tmp)
    tmp = re.sub(r"\*([^*]+)\*", star, tmp)
    # escape remaining plain text chunks carefully: already mixed
    out = []
    i = 0
    while i < len(tmp):
        if tmp[i] == "\0":
            j = tmp.find("\0", i + 1)
            token = tmp[i + 1 : j]
            if token.startswith("L"):
                out.append(md_to_html(links[int(token[1:])]))
            i = j + 1
        else:
            # copy until next null or tag
            j = i
            while j < len(tmp) and tmp[j] not in "<\0":
                j += 1
            if j > i and not tmp[i:].startswith("<"):
                # if we're inside a tag already started
                pass
            if tmp[i] == "<":
                k = tmp.find(">", i)
                out.append(tmp[i : k + 1])
                i = k + 1
            else:
                out.append(html.escape(tmp[i:j]))
                i = j
    return "<p>" + "".join(out) + "</p>"


def pub_typst(e: dict, kind: str, n: int) -> str:
    md = format_pub_md(e, kind, n)
    # **n** -> #strong[n];
    md = re.sub(r"\*\*([^*]+)\*\*", r"#strong[\1];", md)
    # links
    md = re.sub(
        r"\[([^\]]+)\]\(([^)]+)\)",
        lambda m: f'#link("{m.group(2)}")[{m.group(1).replace("@", r"\@")}]',
        md,
    )
    # italics *title*
    md = re.sub(r"\*([^*]+)\*", r"#emph[\1];", md)
    md = md.replace("–", "--").replace("—", "---")
    return md


def build_service_lines():
    service = read_csv("service.csv")
    svc_by_cat: dict[str, list[tuple[int, str]]] = {}
    svc_reviewer: list[str] = []
    for r in service:
        cat = r.get("category") or "Other"
        item = r.get("item") or ""
        years = r.get("years") or ""
        url = (r.get("url") or "").strip()
        try:
            rank = int((r.get("rank") or "9").strip() or "9")
        except ValueError:
            rank = 9
        if cat == "Journals" and rank >= 5:
            line = item
            if years:
                line = f"{line} ({years})"
            svc_reviewer.append(line)
            continue
        item_l = md_link(item, url) if url else linkify(item, ORG_LINKS)
        item_lc = (item or "").lower()
        if (
            cat == "Journals"
            and not item_lc.startswith("associate")
            and "guest editor" not in item_lc
        ):
            line = f"Editorial board: {item_l}"
        else:
            line = item_l
        if years:
            line = f"{line} ({years})"
        svc_by_cat.setdefault(cat, []).append((rank, line))
    return svc_by_cat, svc_reviewer


def parse_presentation_links(links: str) -> dict[str, str]:
    """Parse optional links column: '2024=https://...;2025=https://...'."""
    out: dict[str, str] = {}
    for chunk in (links or "").split(";"):
        chunk = chunk.strip()
        if not chunk or "=" not in chunk:
            continue
        year, url = chunk.split("=", 1)
        year, url = year.strip(), url.strip()
        if year and url:
            out[year] = url
    return out


def build_presentations():
    # Single CSV: venue inventory + optional year→URL links column.
    presentations = read_csv("presentations.csv")

    def link_years(years: str, url_by_year: dict[str, str], fmt: str) -> str:
        parts = []
        for part in years.split(","):
            raw = part.strip()
            if not raw:
                continue
            out = raw
            for y in re.findall(r"\b(?:19|20)\d{2}\b", raw):
                url = url_by_year.get(y)
                if not url:
                    continue
                if fmt == "md":
                    out = out.replace(y, md_link(y, url), 1)
                elif fmt == "html":
                    out = out.replace(
                        y, f'<a href="{html.escape(url, quote=True)}">{y}</a>', 1
                    )
                else:
                    out = out.replace(y, f'#link("{url}")[{y}]', 1)
            parts.append(out)
        return ", ".join(parts)

    bits_html, bits_typ, bits_md = [], [], []
    n = 0
    for r in presentations:
        venue = r.get("venue") or ""
        years = r.get("years") or ""
        url_by_year = parse_presentation_links(r.get("links") or "")
        if years:
            bits_html.append(f"{html.escape(venue)} ({link_years(years, url_by_year, 'html')})")
            bits_typ.append(f"{venue} ({link_years(years, url_by_year, 'typ')})")
            bits_md.append(f"{venue} ({link_years(years, url_by_year, 'md')})")
        else:
            bits_html.append(html.escape(venue))
            bits_typ.append(venue)
            bits_md.append(venue)
    for r in presentations:
        years = r.get("years") or ""
        parts = [p.strip() for p in years.split(",") if p.strip()]
        for part in parts:
            ys = re.findall(r"\b(?:19|20)\d{2}\b", part)
            n += len(ys) if ys else 1
    prefix = "Presentations at conferences and seminars including "
    return (
        n,
        prefix + "; ".join(bits_html) + ".",
        prefix + "; ".join(bits_typ) + ".",
    )


def build_phd():
    bits_html, bits_typ = [], []
    for r in read_csv("phd.csv"):
        name = (r.get("name") or "").strip()
        if not name:
            continue
        placement = (r.get("placement") or "").strip()
        url = (r.get("url") or "").strip()
        if url:
            h = f'<a href="{html.escape(url, quote=True)}">{html.escape(name)}</a>'
            t = f'#link("{url}")[{name}]'
        else:
            h = html.escape(name)
            t = name
        if placement:
            h = f"{h} ({html.escape(placement)})"
            t = f"{t} ({placement})"
        bits_html.append(h)
        bits_typ.append(t)
    return (
        len(bits_html),
        "PhDs advised: " + "; ".join(bits_html) + ".",
        "PhDs advised: " + "; ".join(bits_typ) + ".",
    )


def build_teaching():
    lines_html, lines_typ = [], []
    for r in read_csv("teaching.csv"):
        theme = (r.get("theme") or "").strip()
        text = (r.get("text") or "").strip()
        if theme and text:
            md = f"**{theme}.** {text}"
        else:
            md = text
        # html
        h = md_to_html(md)
        # typst — convert links and bold; leave other punctuation
        t = md_to_typst(md)
        # fix ; after links like pandoc sometimes adds — keep clean
        lines_html.append(f"<p>{h}</p>")
        lines_typ.append(t)
    intro_h = '<p>Materials and syllabi: <a href="https://macartan.github.io/teaching/">macartan.github.io/teaching</a>.</p>'
    intro_t = 'Materials and syllabi: #link("https://macartan.github.io/teaching/")[macartan.github.io/teaching];.'
    return intro_h + "\n" + "\n".join(lines_html), intro_t + "\n\n" + "\n\n".join(lines_typ)


def replace_between(text: str, start: str, end: str, new_mid: str) -> str:
    i = text.find(start)
    if i < 0:
        raise SystemExit(f"start not found: {start[:80]}")
    j = text.find(end, i + len(start))
    if j < 0:
        raise SystemExit(f"end not found after start: {end[:80]}")
    return text[: i + len(start)] + new_mid + text[j:]


def main() -> None:
    svc_by_cat, svc_reviewer = build_service_lines()
    n_pres, pres_html, pres_typ = build_presentations()
    n_phd, phd_html, phd_typ = build_phd()
    teach_html, teach_typ = build_teaching()

    # --- Journals / associations / committees / advisory ---
    def sorted_lines(cat: str) -> list[str]:
        rows = sorted(svc_by_cat.get(cat, []), key=lambda x: (x[0], x[1]))
        return [x[1] for x in rows]

    journals = sorted_lines("Journals")
    assocs = sorted_lines("Professional associations")
    committees = sorted_lines("Committees")
    advisory = sorted_lines("Advisory boards")
    n_journals = len(journals) + len(svc_reviewer)

    def block_html(title: str, lines: list[str], extra: str = "") -> str:
        body = "\n".join(f"<p>{md_to_html(x)}</p>" for x in lines)
        return f"<summary>{html.escape(title)}</summary>\n{body}{extra}"

    def block_typ(title: str, label: str, lines: list[str]) -> str:
        body = "\n\n".join(md_to_typst(x) for x in lines)
        return f"== {title}\n<{label}>\n{body}\n"

    rev_html = ""
    if svc_reviewer:
        rev_html = (
            f'<details class="cv-fold-h3"><summary>Reviewer ({len(svc_reviewer)})</summary>\n'
            + "\n".join(f"<p>{html.escape(x)}</p>" for x in svc_reviewer)
            + "\n</details>\n"
        )
    rev_typ = ""
    if svc_reviewer:
        rev_typ = (
            f"== Reviewer ({len(svc_reviewer)})\n"
            f"<reviewer-{len(svc_reviewer)}>\n"
            + "\n\n".join(svc_reviewer)
            + "\n"
        )

    # Patch typst
    typ = TYP.read_text(encoding="utf-8")
    typ = typ.replace("== Current (4)", "== Current")
    typ = typ.replace("<current-4>", "<current>")
    typ = typ.replace("== Previous (6)", "== Previous")
    typ = typ.replace("<previous-6>", "<previous>")
    # Education had no count in typ already as "= Education"

    # Capitalization fixes in pubs
    typ = typ.replace("Columbia university press", "Columbia University Press")
    typ = typ.replace("Journal of conflict resolution", "Journal of Conflict Resolution")
    typ = typ.replace("Science advances", "Science Advances")
    typ = typ.replace("Revue tiers monde", "Revue Tiers Monde")

    # Replace from Journals through Public presentations
    start = "== Journals"
    end = "= Other"
    i = typ.find(start)
    j = typ.find(end)
    if i < 0 or j < 0:
        raise SystemExit("could not find Journals/Other in typ")

    mid = []
    mid.append(block_typ(f"Journals ({n_journals})", f"journals-{n_journals}", journals))
    mid.append(rev_typ)
    mid.append(
        block_typ(
            f"Professional associations ({len(assocs)})",
            f"professional-associations-{len(assocs)}",
            assocs,
        )
    )
    mid.append(
        block_typ(
            f"Committees ({len(committees)})",
            f"committees-{len(committees)}",
            committees,
        )
    )
    mid.append(
        block_typ(
            f"Advisory boards ({len(advisory)})",
            f"advisory-boards-{len(advisory)}",
            advisory,
        )
    )
    mid.append("== Teaching\n<teaching>\n" + teach_typ + "\n")
    mid.append(f"== PhDs advised ({n_phd})\n<phds-advised-{n_phd}>\n{phd_typ}\n")
    mid.append(
        f"== Public presentations ({n_pres})\n"
        f"<public-presentations-{n_pres}>\n"
        f"{pres_typ}\n\n"
    )
    typ = typ[:i] + "\n".join(mid) + typ[j:]
    TYP.write_text(typ, encoding="utf-8")
    print(f"Wrote {TYP}")

    # Patch embed (Quarto summaries are often split across lines)
    emb = EMBED.read_text(encoding="utf-8")
    # Only strip counts on Professional positions Current/Previous (first two h3 folds)
    emb = re.sub(
        r'(Professional positions\s*</summary>\s*<details class="cv-fold-h3">\s*<summary>\s*)Current \(\d+\)',
        r"\1Current",
        emb,
        count=1,
    )
    emb = re.sub(
        r'(Professional positions[\s\S]*?<summary>\s*)Previous \(\d+\)',
        r"\1Previous",
        emb,
        count=1,
    )
    emb = re.sub(r"(<summary>\s*)Education \(\d+\)(\s*</summary>)", r"\1Education\2", emb)
    emb = emb.replace("Columbia university press", "Columbia University Press")
    emb = emb.replace("Journal of conflict resolution", "Journal of Conflict Resolution")
    emb = emb.replace("Science advances", "Science Advances")
    emb = emb.replace("Revue tiers monde", "Revue Tiers Monde")

    def fold3(title: str, inner: str) -> str:
        return (
            f'<details class="cv-fold-h3">\n<summary>\n{title}\n</summary>\n'
            f"{inner}\n</details>"
        )

    m = re.search(
        r'<details class="cv-fold-h3">\s*<summary>\s*Journals \(\d+\)\s*</summary>',
        emb,
    )
    if not m:
        raise SystemExit("Journals block not found in embed")
    start_i = m.start()
    m2 = re.search(
        r'<details class="cv-fold-h3">\s*<summary>\s*Public presentations \(\d+\)\s*</summary>.*?</details>',
        emb[start_i:],
        flags=re.S,
    )
    if not m2:
        raise SystemExit("Public presentations block not found")
    end_i = start_i + m2.end()

    rev_inner = ""
    if svc_reviewer:
        rev_inner = fold3(
            f"Reviewer ({len(svc_reviewer)})",
            "\n".join(f"<p>{html.escape(x)}</p>" for x in svc_reviewer),
        ) + "\n"

    parts = [
        fold3(
            f"Journals ({n_journals})",
            "\n".join(f"<p>{md_to_html(x)}</p>" for x in journals) + "\n" + rev_inner,
        ),
        fold3(
            f"Professional associations ({len(assocs)})",
            "\n".join(f"<p>{md_to_html(x)}</p>" for x in assocs),
        ),
        fold3(
            f"Committees ({len(committees)})",
            "\n".join(f"<p>{md_to_html(x)}</p>" for x in committees),
        ),
        fold3(
            f"Advisory boards ({len(advisory)})",
            "\n".join(f"<p>{md_to_html(x)}</p>" for x in advisory),
        ),
        fold3("Teaching", teach_html),
        fold3(f"PhDs advised ({n_phd})", f"<p>{phd_html}</p>"),
        fold3(f"Public presentations ({n_pres})", f"<p>{pres_html}</p>"),
    ]
    emb = emb[:start_i] + "\n".join(parts) + emb[end_i:]
    EMBED.write_text(emb, encoding="utf-8", newline="\n")
    print(f"Wrote {EMBED}")

    # Sync capitalization + counts in _output/cv.html if present
    if OUT_HTML.exists():
        h = OUT_HTML.read_text(encoding="utf-8")
        h = h.replace("Columbia university press", "Columbia University Press")
        h = h.replace("Journal of conflict resolution", "Journal of Conflict Resolution")
        h = h.replace("Science advances", "Science Advances")
        # crude: copy embed body isn't full html; leave note
        OUT_HTML.write_text(h, encoding="utf-8")
        print(f"Patched capitalization in {OUT_HTML}")

    print(f"Presentations count: {n_pres}")
    print(f"Associations: {len(assocs)}; Journals editorial+reviewer: {n_journals}")
    print(f"PhDs linked: {sum(1 for r in read_csv('phd.csv') if (r.get('url') or '').strip())}/{n_phd}")


if __name__ == "__main__":
    main()
