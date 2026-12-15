"""Extract the CV body from cv/_output/cv.html into _includes/cv_embed.html."""
from __future__ import annotations

import re
from pathlib import Path

HERE = Path(__file__).resolve().parent
HTML = HERE / "_output" / "cv.html"
OUT = HERE.parent / "_includes" / "cv_embed.html"

HEADER = """{% comment %}
  Auto-extracted body from cv/_output/cv.html (Quarto chrome stripped).
  About page title is "about" (description "bio | cv"); no extra CV heading here.
  Re-extract after re-rendering the CV; drop .cv-contact and date if present.
{% endcomment %}
<div class="cv-embed">
"""

FOOTER = "\n</div>\n"


def main() -> None:
    text = HTML.read_text(encoding="utf-8")
    # Body content lives after the title block; start at first top-level fold.
    m = re.search(r'<details class="cv-fold-h2">', text)
    if not m:
        raise SystemExit("No cv-fold-h2 found in rendered HTML")
    start = m.start()
    # End before quarto scripts / alternate formats.
    end_m = re.search(
        r'(<div class="quarto-alternate-formats"|<script id="quarto-html-after-body"|</main>)',
        text[start:],
    )
    end = start + end_m.start() if end_m else len(text)
    body = text[start:end].strip()
    # Drop contact block if it slipped in above folds (should not).
    body = re.sub(
        r'<div class="cv-contact">[\s\S]*?</div>\s*',
        "",
        body,
        count=1,
    )
    OUT.write_text(HEADER + body + FOOTER, encoding="utf-8")
    print(f"Wrote {OUT} ({OUT.stat().st_size} bytes)")


if __name__ == "__main__":
    main()
