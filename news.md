# Site and CV notes — 14 Dec 2026

Recent work retires the top-level projects nav, rebuilds the CV under `cv/` as Quarto (HTML folds + Typst PDF), and fixes HTML/PDF drift so publication numbers and the about-page embed stay aligned. Details below.

## Site reorg

- Projects nav retired; material moved into research, teaching, and [live projects](/writing/live_projects/).
- Bibliography layout fields tightened (selected and related bib metadata for writing pages).
- About page **title** is **about** (nav/page name); visible blurb (`description`) is **bio | cv**. CV slice via `_includes/cv_embed.html`.

## Quarto CV (`cv/`)

- Single source: `cv.qmd` renders HTML (collapsible folds) and Typst PDF.
- Data in `cv/data/*.csv` plus `papers.bib`; Other publications driven by `other.csv`.
- Moves into Other publications include AER P&P `fearon2009can` (Fearon, Humphreys, Weinstein 2009).
- Fold structure: top-level sections; subsections open on demand. Professional positions is one fold with plain **Current** / **Previous** labels—not nested folds.
- Presentation years in `presentations.csv` link out to slide decks where available (including Rice University 2024); research-integrity/standards talk left unlinked.

## HTML / PDF consistency

- Nested `content-visible` blocks collapsed Typst numbering (everything as 13) and left a stale PDF. Fix: dual format trees without nesting.
- Publication counters written as bold **N.** so HTML and PDF share the same sequence.
- After render, `extract_embed.py` refreshes `_includes/cv_embed.html` from the HTML output.

## Also noted

- Statement post present: [_posts/2024-03-26-germany-israel-gaza.md](_posts/2024-03-26-germany-israel-gaza.md) (26 Mar 2024).
- Git pack is large (~1.1 GB), which slows GitHub Desktop; avoid stash for routine work.

Working changelog for this repo (not a public `_news` item). Rebuild CV with Quarto under `cv/`; re-run `extract_embed.py` when the embed should match the latest HTML.
