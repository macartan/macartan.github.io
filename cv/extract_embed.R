# Extract CV body from cv/_output/cv.html into _includes/cv_embed.html.

here <- function() {
  args <- commandArgs(trailingOnly = FALSE)
  file_arg <- grep("^--file=", args, value = TRUE)
  if (length(file_arg)) {
    return(dirname(normalizePath(sub("^--file=", "", file_arg[1]))))
  }
  if (file.exists("extract_embed.R")) return(normalizePath("."))
  if (file.exists("cv/extract_embed.R")) return(normalizePath("cv"))
  normalizePath(".")
}

HERE <- here()
HTML <- file.path(HERE, "_output", "cv.html")
OUT <- file.path(dirname(HERE), "_includes", "cv_embed.html")

HEADER <- paste(
  "{% comment %}",
  "  Auto-extracted body from cv/_output/cv.html (Quarto chrome stripped).",
  "  About page title is \"about\" (description \"bio | cv\"); no extra CV heading here.",
  "  Re-extract after re-rendering the CV; drop .cv-contact and date if present.",
  "{% endcomment %}",
  "<div class=\"cv-embed\">",
  "",
  sep = "\n"
)

FOOTER <- "\n</div>\n"

main <- function() {
  if (!file.exists(HTML)) stop("Missing rendered HTML: ", HTML)
  text <- paste(readLines(HTML, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  m <- regexpr('<details class="cv-fold-h2">', text, fixed = TRUE)
  if (m[1] < 0) stop("No cv-fold-h2 found in rendered HTML")
  start <- as.integer(m[1])
  rest <- substring(text, start)
  end_m <- regexpr(
    '(<div class="quarto-alternate-formats"|<script id="quarto-html-after-body"|</main>)',
    rest,
    perl = TRUE
  )
  end <- if (end_m[1] > 0) start + as.integer(end_m[1]) - 1L else nchar(text)
  body <- trimws(substring(text, start, end))
  body <- sub(
    '<div class="cv-contact">[\\s\\S]*?</div>\\s*',
    "",
    body,
    perl = TRUE
  )
  lines <- enc2utf8(strsplit(paste0(HEADER, body, FOOTER), "\n", fixed = TRUE)[[1]])
  con <- file(OUT, open = "wb", encoding = "native.enc")
  on.exit(close(con), add = TRUE)
  writeLines(lines, con, useBytes = TRUE)
  message(sprintf("Wrote %s (%d bytes)", OUT, file.info(OUT)$size))
}

main()
