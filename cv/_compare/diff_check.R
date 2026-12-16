# Compare key CV signals: before (hand/Python-era embed) vs after (R render).
setwd("C:/WZB Dropbox/Macartan Humphreys/5_github/www/cv/_compare")

strip_tags <- function(x) {
  x <- gsub("<[^>]+>", " ", x, perl = TRUE)
  x <- gsub("&amp;", "&", x, fixed = TRUE)
  x <- gsub("&nbsp;", " ", x, fixed = TRUE)
  x <- gsub("\\s+", " ", x, perl = TRUE)
  trimws(x)
}

summaries <- function(html) {
  m <- gregexpr("<summary>\\s*([^<]+?)\\s*</summary>", html, perl = TRUE)
  caps <- regmatches(html, m)[[1]]
  trimws(gsub("<summary>|</summary>", "", caps, perl = TRUE))
}

extract_section_text <- function(html, title_prefix) {
  # Find fold whose summary starts with title_prefix; take until next same-level or end rough
  pat <- sprintf(
    '<details class="cv-fold-h3">\\s*<summary>\\s*%s[\\s\\S]*?</summary>([\\s\\S]*?)(?=<details class="cv-fold-h3">|</details>\\s*<details class="cv-fold-h2">|$)',
    gsub("([()])", "\\\\\\1", title_prefix)
  )
  # simpler: just check presence of key lines
  invisible(NULL)
}

before <- paste(readLines("cv_embed_before.html", warn = FALSE, encoding = "UTF-8"), collapse = "\n")
after <- paste(
  readLines("../../_includes/cv_embed.html", warn = FALSE, encoding = "UTF-8"),
  collapse = "\n"
)

cat("=== Summary labels ===\n")
sb <- summaries(before)
sa <- summaries(after)
cat("BEFORE only:\n")
print(setdiff(sb, sa))
cat("AFTER only:\n")
print(setdiff(sa, sb))
cat("Shared count labels of interest:\n")
interest <- function(xs) {
  xs[grepl("Journals|Reviewer|Board|Committees|Professional associations|articles|Other publications|presentations|PhDs", xs)]
}
cat("-- before --\n"); print(interest(sb))
cat("-- after --\n"); print(interest(sa))

# Resting Papers line
rp <- function(html) {
  m <- regmatches(html, regexpr("<p><strong>11\\.</strong>[^<]*(?:<[^>]+>[^<]*)*Resting Papers.*?</p>", html, perl = TRUE))
  if (!length(m) || !nzchar(m[1])) {
    # fallback loose
    lines <- strsplit(html, "\n", fixed = TRUE)[[1]]
    hit <- grep("Resting Papers", lines, fixed = TRUE, value = TRUE)
    return(if (length(hit)) hit[1] else NA_character_)
  }
  m[1]
}
cat("\n=== Resting Papers ===\n")
cat("BEFORE:\n", strip_tags(rp(before)), "\n")
cat("AFTER:\n", strip_tags(rp(after)), "\n")

# Board block first items
board_items <- function(html) {
  m <- regexpr(
    '<summary>\\s*Board memberships \\([0-9]+\\)\\s*</summary>([\\s\\S]*?)</details>',
    html,
    perl = TRUE
  )
  if (m[1] < 0) return(character(0))
  block <- regmatches(html, m)
  ps <- regmatches(block, gregexpr("<p>([\\s\\S]*?)</p>", block, perl = TRUE))[[1]]
  vapply(ps, strip_tags, character(1))
}
cat("\n=== Board memberships order ===\n")
cat("-- before --\n"); print(board_items(before))
cat("-- after --\n"); print(board_items(after))

# File sizes
cat("\n=== Sizes ===\n")
cat("before embed:", nchar(before), "after embed:", nchar(after), "\n")

# Count fold differences that are not whitespace
normalize <- function(x) {
  x <- gsub("\\r\\n", "\n", x)
  x <- gsub(">\\s+<", "><", x, perl = TRUE)
  x <- gsub("\\s+", " ", x, perl = TRUE)
  trimws(x)
}
identical_norm <- identical(normalize(before), normalize(after))
cat("Normalized identical:", identical_norm, "\n")

# Line-level rough diff of summaries already done; compare presentation counts in body
pres <- function(html) {
  m <- regmatches(html, regexpr("Public presentations \\(([0-9]+)\\)", html, perl = TRUE))
  m
}
cat("Presentations label before/after:", pres(before), "/", pres(after), "\n")
