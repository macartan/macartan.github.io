# Minimal BibTeX parser for the CV (ported from parse_bib.py).

`%||%` <- function(a, b) {
  if (is.null(a) || length(a) == 0) return(b)
  x <- as.character(a)[1]
  if (is.na(x) || !nzchar(x)) b else a
}

.replace_mapped <- function(s, pattern, map) {
  repeat {
    m <- regexpr(pattern, s, perl = TRUE)
    if (m[1] < 0) break
    full <- regmatches(s, m)
    letter <- sub(pattern, "\\1", full, perl = TRUE)
    rep <- if (!is.null(map[[letter]])) map[[letter]] else letter
    s <- paste0(
      substring(s, 1L, m[1] - 1L),
      rep,
      substring(s, m[1] + attr(m, "match.length"))
    )
  }
  s
}

unlatex <- function(s) {
  if (is.null(s) || is.na(s) || !nzchar(s)) return("")
  s <- trimws(as.character(s))
  accent <- c(
    a = "\u00e4", e = "\u00eb", i = "\u00ef", o = "\u00f6", u = "\u00fc",
    A = "\u00c4", E = "\u00cb", I = "\u00cf", O = "\u00d6", U = "\u00dc"
  )
  acute <- c(
    a = "\u00e1", e = "\u00e9", i = "\u00ed", o = "\u00f3", u = "\u00fa",
    A = "\u00c1", E = "\u00c9", I = "\u00cd", O = "\u00d3", U = "\u00da"
  )
  grave <- c(
    a = "\u00e0", e = "\u00e8", i = "\u00ec", o = "\u00f2", u = "\u00f9",
    A = "\u00c0", E = "\u00c8", I = "\u00cc", O = "\u00d2", U = "\u00d9"
  )
  tilde <- c(
    n = "\u00f1", N = "\u00d1", a = "\u00e3", o = "\u00f5", A = "\u00c3", O = "\u00d5"
  )
  s <- .replace_mapped(s, '\\{\\\\"([a-zA-Z])\\}', accent)
  s <- .replace_mapped(s, '\\\\"\\{([a-zA-Z])\\}', accent)
  s <- .replace_mapped(s, '\\\\"([a-zA-Z])', accent)
  s <- .replace_mapped(s, "\\{\\\\'([a-zA-Z])\\}", acute)
  s <- .replace_mapped(s, "\\\\'\\{([a-zA-Z])\\}", acute)
  s <- .replace_mapped(s, "\\\\'([a-zA-Z])", acute)
  s <- .replace_mapped(s, "\\{\\\\`([a-zA-Z])\\}", grave)
  s <- .replace_mapped(s, "\\\\`([a-zA-Z])", grave)
  s <- .replace_mapped(s, "\\{\\\\~([a-zA-Z])\\}", tilde)
  s <- .replace_mapped(s, "\\\\~([a-zA-Z])", tilde)
  s <- gsub("\\\\c\\{c\\}", "\u00e7", s, perl = TRUE)
  s <- gsub("\\\\c\\{C\\}", "\u00c7", s, perl = TRUE)
  # Acute/grave on dotless-i before brace stripping (Pr{\'\i}ncipe)
  s <- gsub("\\{\\\\'\\\\i\\}", "\u00ed", s)
  s <- gsub("\\\\'\\{\\\\i\\}", "\u00ed", s)
  s <- gsub("\\\\'\\\\i", "\u00ed", s, fixed = TRUE)
  s <- gsub("\\{\\\\`\\\\i\\}", "\u00ec", s)
  s <- gsub("\\\\`\\\\i", "\u00ec", s, fixed = TRUE)
  s <- gsub("\\{\\\\i\\}", "\u0131", s)
  s <- gsub("\\\\i", "\u0131", s, fixed = TRUE)
  s <- gsub("\\\\'\u0131", "\u00ed", s, fixed = TRUE)
  s <- gsub("\\\\'i", "\u00ed", s, fixed = TRUE)
  s <- gsub("\\\\`\u0131", "\u00ec", s, fixed = TRUE)
  s <- gsub("\\\\&", "&", s, fixed = TRUE)
  s <- gsub("\\\\%", "%", s, fixed = TRUE)
  s <- gsub("---", "\u2014", s, fixed = TRUE)
  s <- gsub("--", "\u2013", s, fixed = TRUE)
  s <- gsub("\\\\textit\\{([^}]*)\\}", "\\1", s, perl = TRUE)
  s <- gsub("\\\\emph\\{([^}]*)\\}", "\\1", s, perl = TRUE)
  s <- gsub("[{}]", "", s)
  s <- gsub("\\", "", s, fixed = TRUE)
  s <- gsub("\\s+", " ", s, perl = TRUE)
  trimws(s)
}

format_authors <- function(raw) {
  raw <- unlatex(raw)
  if (!nzchar(raw)) return("")
  parts <- strsplit(raw, "\\s+and\\s+", perl = TRUE)[[1]]
  names <- character(0)
  for (p in parts) {
    p <- trimws(p)
    if (!nzchar(p)) next
    if (grepl(",", p, fixed = TRUE)) {
      bits <- strsplit(p, ",", fixed = TRUE)[[1]]
      names <- c(names, trimws(paste(trimws(bits[2]), trimws(bits[1]))))
    } else {
      names <- c(names, p)
    }
  }
  if (!length(names)) return("")
  if (length(names) == 1) return(names)
  if (length(names) == 2) return(paste(names[1], "and", names[2]))
  paste0(paste(names[-length(names)], collapse = ", "), ", and ", names[length(names)])
}

extract_fields <- function(body) {
  fields <- list()
  chars <- strsplit(body, "", fixed = TRUE)[[1]]
  n <- length(chars)
  i <- 1L
  while (i <= n) {
    while (i <= n && chars[[i]] %in% c(" ", "\t", "\n", "\r", ",")) i <- i + 1L
    if (i > n) break
    rest <- paste(chars[i:n], collapse = "")
    m <- regexpr("^[A-Za-z_][A-Za-z0-9_]*\\s*=\\s*", rest, perl = TRUE)
    if (m[1] < 0) break
    key_raw <- regmatches(rest, m)
    key <- tolower(trimws(sub("\\s*=\\s*$", "", key_raw, perl = TRUE)))
    i <- i + as.integer(attr(m, "match.length"))
    if (i > n) break
    ch <- chars[[i]]
    if (identical(ch, "{")) {
      depth <- 0L
      j <- i
      while (j <= n) {
        if (identical(chars[[j]], "{")) depth <- depth + 1L
        else if (identical(chars[[j]], "}")) {
          depth <- depth - 1L
          if (depth == 0L) break
        }
        j <- j + 1L
      }
      val <- if (j > i + 1L) paste(chars[(i + 1L):(j - 1L)], collapse = "") else ""
      i <- j + 1L
    } else if (identical(ch, "\"")) {
      j <- i + 1L
      while (j <= n && !identical(chars[[j]], "\"")) j <- j + 1L
      val <- if (j > i + 1L) paste(chars[(i + 1L):(j - 1L)], collapse = "") else ""
      i <- j + 1L
    } else {
      j <- i
      while (j <= n && !(chars[[j]] %in% c(",", "\n"))) j <- j + 1L
      chunk <- if (j > i) paste(chars[i:(j - 1L)], collapse = "") else ""
      val <- trimws(sub("\\}+$", "", chunk))
      i <- j
    }
    fields[[key]] <- trimws(val)
  }
  fields
}

parse_bib <- function(path) {
  text <- paste(readLines(path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  # (?s) so body can span lines; split at next @entry or end
  matches <- gregexpr(
    "(?s)@(\\w+)\\s*\\{\\s*([^,]+)\\s*,(.*?)(?=\\n@|\\z)",
    text,
    perl = TRUE
  )[[1]]
  if (matches[1] < 0) return(list())
  starts <- as.integer(matches)
  lens <- as.integer(attr(matches, "match.length"))
  # capture starts/lengths from gregexpr with perl — need regmatches for groups
  # Re-scan with regexec per chunk for reliability
  entries <- list()
  for (k in seq_along(starts)) {
    chunk <- substring(text, starts[k], starts[k] + lens[k] - 1L)
    hm <- regexec(
      "(?s)^@(\\w+)\\s*\\{\\s*([^,]+)\\s*,(.*)$",
      chunk,
      perl = TRUE
    )
    parts <- regmatches(chunk, hm)[[1]]
    if (length(parts) < 4) next
    etype <- tolower(parts[2])
    key <- trimws(parts[3])
    fields <- extract_fields(parts[4])
    title <- unlatex(fields$title %||% "")
    if (identical(title, "RESTING PAPERS")) title <- "Resting Papers"
    venue <- unlatex(
      fields$journal %||% fields$booktitle %||% fields$howpublished %||%
        fields$publisher %||% ""
    )
    doi <- sub("^https://doi.org/", "", unlatex(fields$doi %||% ""), fixed = TRUE)
    entries[[length(entries) + 1L]] <- list(
      key = key,
      type = etype,
      year = unlatex(fields$year %||% ""),
      title = title,
      authors = format_authors(fields$author %||% ""),
      venue = venue,
      editor = format_authors(fields$editor %||% ""),
      publisher = unlatex(fields$publisher %||% ""),
      pages = unlatex(fields$pages %||% ""),
      volume = unlatex(fields$volume %||% ""),
      number = unlatex(fields$number %||% ""),
      pdf = unlatex(fields$pdf %||% ""),
      html = unlatex(fields$html %||% ""),
      doi = doi,
      note = unlatex(fields$note %||% ""),
      keywords = unlatex(fields$keywords %||% "")
    )
  }
  entries
}
