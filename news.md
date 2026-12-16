# Site and CV notes — 14 Dec 2026

Recent work retires the top-level projects nav, rebuilds the CV under `cv/` as Quarto (HTML folds + Typst PDF), and fixes HTML/PDF drift so publication numbers and the about-page embed stay aligned. Details below.

## Site reorg

- Projects nav retired; material moved into research, teaching, and [live projects](/writing/live_projects/).
- Bibliography layout fields tightened (selected and related bib metadata for writing pages).
- About page **title** is **about** (nav/page name); visible blurb (`description`) is **bio | cv**. CV slice via `_includes/cv_embed.html`.

## Quarto CV (`cv/`)

- Single source: `cv.qmd` (R engine) renders HTML (collapsible folds) and Typst PDF.
- Rules live in `cv_build.R` + `parse_bib.R`; data in `cv/data/*.csv` plus `papers.bib`.
- Other publications driven by `other.csv`. Boards nest under Committees (open-ended / reverse date).
- Journal header counts outlets (not discipline rows). PSRM included in reviewer list.
- Fold structure: top-level sections; subsections open on demand. Professional positions is one fold with plain **Current** / **Previous** labels—not nested folds.

## Rebuild

```text
cd cv
quarto render cv.qmd
Rscript extract_embed.R
# copy _output/cv.pdf -> assets/pdf/CV.pdf
```

Put R on PATH (or use full path to `Rscript`). Dropbox sometimes locks `cv_files` during Quarto cleanup; if render errors on remove, HTML/PDF are usually still written—copy into `_output/` and run `extract_embed.R`.

## Also noted

- Statement post present: [_posts/2024-03-26-germany-israel-gaza.md](_posts/2024-03-26-germany-israel-gaza.md) (26 Mar 2024).
- Git pack is large (~1.1 GB), which slows GitHub Desktop; avoid stash for routine work.

Working changelog for this repo (not a public `_news` item).
