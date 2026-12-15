# Site and CV notes

Internal notes for this repo (not a public news page).

## Site

- Projects nav retired; material lives under research, teaching, and [live projects](/writing/live_projects/).
- About page title is **about**; blurb is **bio | cv**. The CV slice on about comes from `_includes/cv_embed.html`.

## CV (`cv/`)

- Source of truth: `cv/cv.qmd` (Quarto HTML with folds + Typst PDF).
- Inputs: `cv/data/*.csv` and `_bibliography/papers.bib`. Other publications from `other.csv`.
- After render, run `extract_embed.py` so `_includes/cv_embed.html` matches the HTML output.
- Presentation years in `presentations.csv` can carry markdown links to slides.

## Rebuild

```bash
cd cv && quarto render cv.qmd
python extract_embed.py
```

Copy `cv/_output/cv.pdf` to `assets/pdf/CV.pdf` when the public PDF should update.
