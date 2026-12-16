setwd("C:/WZB Dropbox/Macartan Humphreys/5_github/www/cv")
d <- read.csv("data/presentations.csv", stringsAsFactors = FALSE,
              fileEncoding = "UTF-8-BOM", na.strings = "")
d[is.na(d)] <- ""
n <- 0L
details <- list()
for (i in seq_len(nrow(d))) {
  years <- trimws(d$years[i])
  parts <- trimws(unlist(strsplit(years, ",", fixed = TRUE)))
  parts <- parts[nzchar(parts)]
  for (part in parts) {
    ys <- regmatches(part, gregexpr("\\b(?:19|20)\\d{2}\\b", part, perl = TRUE))[[1]]
    add <- if (length(ys) && !all(is.na(ys))) length(ys) else 1L
    n <- n + add
  }
  if (!nzchar(years)) {
    details[[length(details) + 1]] <- paste("NOYEARS", d$venue[i])
  }
}
cat("count", n, "rows", nrow(d), "\n")
# Python style: empty years still adds venue with count 0 from count_presentation_years?
# Looking at Python: n_presentations += count_presentation_years(years)
# if years empty, parts=[], n=0 — so empty years add 0
empty <- sum(!nzchar(trimws(d$years)))
cat("empty year rows", empty, "\n")
# Count with keynotes: "(keynote)" in same part as year shouldn't double
# Check for parts with no year but non-empty
odd <- character(0)
for (i in seq_len(nrow(d))) {
  years <- trimws(d$years[i])
  parts <- trimws(unlist(strsplit(years, ",", fixed = TRUE)))
  parts <- parts[nzchar(parts)]
  for (part in parts) {
    ys <- regmatches(part, gregexpr("\\b(?:19|20)\\d{2}\\b", part, perl = TRUE))[[1]]
    if (!length(ys) || all(is.na(ys))) odd <- c(odd, paste(d$venue[i], ":", part))
  }
}
cat("parts with no year (count as 1 each):\n")
print(odd)
