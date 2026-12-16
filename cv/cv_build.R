# CV assembly: CSV/bib + rules -> markdown/HTML trees for Quarto.
# Sourced by cv.qmd (R engine).

if (!exists("%||%", mode = "function")) {
  `%||%` <- function(a, b) {
    if (is.null(a) || length(a) == 0) return(b)
    x <- as.character(a)[1]
    if (is.na(x) || !nzchar(x)) b else a
  }
}

PDF_BASE <- "https://macartan.github.io/assets/pdf/"
CHAPTER_OFF <- c("nellis2019learning", "humphreys2007political")
SVC_ORDER <- c("Journals", "Professional associations", "Committees")
TODAY <- format(Sys.Date(), "%d %B %Y")

TCD_POLSCI_URL <- "https://www.tcd.ie/political-science/"
TCD_ECON_URL <- "https://people.tcd.ie/Profile?Username=MAHUMPHR"
ENDA_URL <- "https://endatiersmonde.org/"

ORG_LINKS <- list(
  c("Institutions and Political Inequality", "https://www.wzb.eu/en/research/political-economy-of-development/institutions-and-political-inequality"),
  c("IPI unit", "https://www.wzb.eu/en/research/political-economy-of-development/institutions-and-political-inequality"),
  c("WZB Berlin Social Science Center", "http://www.wzb.eu"),
  c("Trinity College Dublin", TCD_POLSCI_URL),
  c("Columbia University", "https://polisci.columbia.edu/"),
  c("Humboldt University", "https://www.sowi.hu-berlin.de/de/lehrbereiche"),
  c("Harvard Academy for International and Area Studies", "https://academy.wcfia.harvard.edu/"),
  c("ENDA Tiers Monde", ENDA_URL),
  c("ENDA Morocco", ENDA_URL),
  c("ENDA Dakar", ENDA_URL),
  c("European Political Science Society (EPSS)", "https://epssnet.org/"),
  c("Evidence on Governance and Politics (EGAP)", "https://egap.org/"),
  c("German Economics Association Research Group on Development Economics", "https://entwicklungsoekonomischer-ausschuss.de/ueber/subpage1/?lang=en"),
  c("World Food Programme", "https://www.wfp.org/publications/annual-report-strategic-advisory-panel-impact-evaluation-wfp"),
  c("IPA", "https://www.poverty-action.org/people/macartan-humphreys"),
  c("Center of Excellence for Development Impact and Learning (CEDIL)", "https://cedilprogramme.org/cedil-research-priorities/"),
  c("Contemporary African Political Economy Research Seminar (CAPERS)", "https://capersconference.wordpress.com/conference/previous-capers/"),
  c("APSA Committee on Human Subjects Research", "https://www.apsanet.org/TASK-FORCES"),
  c("Households in Conflict Network (HiCN)", "http://www.hicn.org/"),
  c("DeclareDesign", "https://declaredesign.org/")
)

ORG_LINKS_EDU <- Filter(function(x) x[1] != "Trinity College Dublin", ORG_LINKS)

read_csv_cv <- function(name) {
  path <- file.path(DATA, name)
  df <- utils::read.csv(
    path,
    stringsAsFactors = FALSE,
    check.names = FALSE,
    na.strings = c("", "NA"),
    fileEncoding = "UTF-8-BOM"
  )
  # Normalize NAs to ""
  df[] <- lapply(df, function(col) {
    col[is.na(col)] <- ""
    as.character(col)
  })
  df
}

year_key <- function(y) {
  digits <- gsub("[^0-9]", "", as.character(y %||% ""))
  if (!nzchar(digits)) return(0L)
  as.integer(substr(digits, 1, 4))
}

html_escape <- function(s) {
  s <- as.character(s %||% "")
  s <- gsub("&", "&amp;", s, fixed = TRUE)
  s <- gsub("<", "&lt;", s, fixed = TRUE)
  s <- gsub(">", "&gt;", s, fixed = TRUE)
  s <- gsub("\"", "&quot;", s, fixed = TRUE)
  s
}

md_link <- function(text, url) {
  if (!nzchar(url %||% "")) return(text)
  sprintf("[%s](%s)", text, url)
}

linkify <- function(text, mapping) {
  if (!nzchar(text %||% "")) return(text %||% "")
  lens <- vapply(mapping, function(x) nchar(x[1]), integer(1))
  mapping <- mapping[order(-lens)]
  out <- text
  for (pair in mapping) {
    phrase <- pair[1]
    url <- pair[2]
    if (!nzchar(phrase) || !nzchar(url)) next
    if (!grepl(phrase, out, fixed = TRUE)) next
    out <- sub(phrase, md_link(phrase, url), out, fixed = TRUE)
  }
  out
}

tcd_url_for_title <- function(title) {
  if (grepl("\\beconomics\\b", title %||% "", ignore.case = TRUE, perl = TRUE)) {
    return(TCD_ECON_URL)
  }
  TCD_POLSCI_URL
}

pub_primary_url <- function(e) {
  if (nzchar(e$html %||% "")) return(e$html)
  if (nzchar(e$doi %||% "")) return(paste0("https://doi.org/", e$doi))
  if (nzchar(e$pdf %||% "")) return(paste0(PDF_BASE, e$pdf))
  ""
}

links_md <- function(e) {
  bits <- character(0)
  if (nzchar(e$pdf %||% "")) bits <- c(bits, md_link("pdf", paste0(PDF_BASE, e$pdf)))
  if (nzchar(e$html %||% "")) bits <- c(bits, md_link("html", e$html))
  if (nzchar(e$doi %||% "")) bits <- c(bits, md_link("doi", paste0("https://doi.org/", e$doi)))
  if (length(bits)) paste(bits, collapse = " \u00b7 ") else ""
}

format_pub <- function(e, kind, n) {
  authors <- e$authors %||% ""
  title <- e$title %||% ""
  year <- e$year %||% ""
  venue <- e$venue %||% ""
  publisher <- e$publisher %||% ""
  pages <- e$pages %||% ""
  note <- e$note %||% ""
  title_url <- pub_primary_url(e)
  title_md <- if (nzchar(title_url)) md_link(sprintf("*%s*", title), title_url) else sprintf("*%s*", title)
  parts <- sprintf("**%d.**", n)
  if (nzchar(authors)) parts <- c(parts, authors)
  parts <- c(parts, title_md)
  if (identical(kind, "chapter")) {
    ed <- e$editor %||% ""
    bits <- character(0)
    if (nzchar(venue)) bits <- c(bits, paste("In", venue))
    if (nzchar(ed)) bits <- c(bits, paste("edited by", ed))
    if (nzchar(publisher)) bits <- c(bits, publisher)
    if (nzchar(pages)) bits <- c(bits, paste("pp.", pages))
    if (nzchar(note)) bits <- c(bits, note)
    if (nzchar(as.character(year))) bits <- c(bits, as.character(year))
    if (length(bits)) parts <- c(parts, paste(bits, collapse = ". "))
  } else if (identical(kind, "book")) {
    bits <- c(publisher, note, as.character(year))
    bits <- bits[nzchar(bits)]
    bits <- sub("\\.+$", "", bits)
    if (length(bits)) parts <- c(parts, paste(bits, collapse = ". "))
  } else {
    bits <- c(venue, pages, note, as.character(year))
    bits <- bits[nzchar(bits)]
    bits <- sub("\\.+$", "", bits)
    if (length(bits)) parts <- c(parts, paste(bits, collapse = ". "))
  }
  body <- paste0(parts[1], " ", paste(parts[-1], collapse = ". "), ".")
  extra <- links_md(e)
  if (nzchar(extra)) body <- paste(body, extra)
  body
}

item_block <- function(lines) paste(lines, collapse = "\n\n")

numbered_pubs <- function(entries, kind) {
  if (!length(entries)) return("")
  yk <- vapply(entries, function(e) year_key(e$year), integer(1))
  titles <- vapply(entries, function(e) e$title %||% "", character(1))
  # Match Python sorted(..., reverse=True) on (year_key, title).
  ord <- order(yk, titles, decreasing = TRUE)
  ordered <- entries[ord]
  n <- length(ordered)
  item_block(vapply(seq_along(ordered), function(i) {
    format_pub(ordered[[i]], kind, n - i + 1L)
  }, character(1)))
}

fold_html <- function(summary, body, level = "h3", open_ = FALSE) {
  op <- if (isTRUE(open_)) " open" else ""
  cls <- if (identical(level, "h2")) "cv-fold-h2" else "cv-fold-h3"
  sprintf(
    '<details class="%s"%s><summary>%s</summary>\n\n%s\n\n</details>\n',
    cls, op, html_escape(summary), body
  )
}

fold_typst <- function(summary, body, level = "h3", open_ = FALSE) {
  prefix <- if (identical(level, "h2")) "##" else "###"
  sprintf("%s %s\n\n%s\n", prefix, summary, trimws(body))
}

years_is_current <- function(years) {
  y <- trimws(years %||% "")
  if (!nzchar(y)) return(NA)
  if (grepl("\\b(present|now|current)\\s*$", y, ignore.case = TRUE, perl = TRUE)) {
    return(TRUE)
  }
  yn <- gsub("\u2014", "\u2013", y, fixed = TRUE)
  yn <- gsub("-", "\u2013", yn, fixed = TRUE)
  if (grepl("\u2013$", yn)) return(TRUE)
  FALSE
}

years_sort_key <- function(years) {
  y <- trimws(years %||% "")
  # Undated roles count as open-ended (after dated open ranges, before closed).
  if (!nzchar(y)) return(c(0, 0, 0))
  yn <- gsub("\u2014", "\u2013", y, fixed = TRUE)
  yn <- gsub("-", "\u2013", yn, fixed = TRUE)
  found <- as.integer(regmatches(yn, gregexpr("(?:19|20)\\d{2}", yn, perl = TRUE))[[1]])
  if (length(found) == 1 && is.na(found)) found <- integer(0)
  open_ended <- grepl("\u2013$", yn) ||
    grepl("\\b(present|now|current)\\s*$", y, ignore.case = TRUE, perl = TRUE)
  if (open_ended) {
    start <- if (length(found)) found[1] else 0L
    return(c(0, -start, 0))
  }
  if (!length(found)) return(c(2, 0, 0))
  c(1, -found[length(found)], -found[1])
}

count_reviewer_journals <- function(lines) {
  n <- 0L
  for (line in lines) {
    body <- if (grepl(":", line, fixed = TRUE)) sub("^[^:]*:\\s*", "", line) else line
    parts <- strsplit(body, ",", fixed = TRUE)[[1]]
    n <- n + sum(nzchar(trimws(parts)))
  }
  n
}

count_presentation_years <- function(years) {
  parts <- trimws(unlist(strsplit(years %||% "", ",", fixed = TRUE)))
  parts <- parts[nzchar(parts)]
  n <- 0L
  for (part in parts) {
    ys <- regmatches(part, gregexpr("\\b(?:19|20)\\d{2}\\b", part, perl = TRUE))[[1]]
    n <- n + if (length(ys) && !all(is.na(ys))) length(ys) else 1L
  }
  n
}

# --- load data --------------------------------------------------------------

entries <- parse_bib(BIB)
by_key <- setNames(entries, vapply(entries, `[[`, "", "key"))

other_rows <- read_csv_cv("other.csv")
other_keys <- other_rows$bibkey

books <- Filter(function(e) identical(e$type, "book"), entries)
articles <- Filter(
  function(e) identical(e$type, "article") && !(e$key %in% other_keys),
  entries
)
chapters <- Filter(
  function(e) identical(e$type, "incollection") && !(e$key %in% CHAPTER_OFF),
  entries
)

other <- lapply(seq_len(nrow(other_rows)), function(i) {
  row <- other_rows[i, ]
  e <- by_key[[row$bibkey]]
  if (is.null(e)) {
    list(
      key = row$bibkey,
      year = row$year %||% "",
      title = row$title %||% "",
      authors = "Macartan Humphreys",
      venue = row$outlet %||% "",
      pdf = "", html = "", doi = "", note = "",
      editor = "", publisher = "", pages = ""
    )
  } else {
    e
  }
})

positions <- read_csv_cv("positions.csv")
education <- read_csv_cv("education.csv")
awards <- read_csv_cv("awards.csv")
software <- read_csv_cv("software.csv")
presentations <- read_csv_cv("presentations.csv")
teaching <- read_csv_cv("teaching.csv")
service <- read_csv_cv("service.csv")
phd <- read_csv_cv("phd.csv")
extra <- read_csv_cv("extra.csv")
award_links_df <- read_csv_cv("award_links.csv")
award_links <- setNames(award_links_df$url, award_links_df$match)
award_links <- award_links[nzchar(names(award_links))]

# Positions
columbia_linked <- FALSE
pos_current <- character(0)
pos_previous <- character(0)
in_current <- FALSE
for (i in seq_len(nrow(positions))) {
  r <- positions[i, ]
  years <- trimws(r$years %||% "")
  title <- r$title %||% r$role %||% ""
  org <- r$organization %||% ""
  loc <- r$location %||% ""
  note <- r$note %||% ""
  flag <- years_is_current(years)
  if (!is.na(flag)) in_current <- flag
  org_mapping <- ORG_LINKS
  if (columbia_linked) {
    org_mapping <- Filter(function(x) x[1] != "Columbia University", org_mapping)
  }
  if (grepl("Trinity College Dublin", org, fixed = TRUE)) {
    org_mapping <- Filter(function(x) x[1] != "Trinity College Dublin", org_mapping)
  }
  title_l <- linkify(title, org_mapping)
  if (grepl("Trinity College Dublin", org, fixed = TRUE)) {
    org_l <- md_link(org, tcd_url_for_title(title))
  } else {
    org_l <- linkify(org, org_mapping)
  }
  if (grepl("Columbia University", org, fixed = TRUE) ||
      grepl("Columbia University", title, fixed = TRUE)) {
    columbia_linked <- TRUE
  }
  if (nzchar(years)) {
    line <- trimws(sprintf("**%s** %s, %s", years, title_l, org_l))
  } else {
    line <- trimws(sprintf("%s, %s", title_l, org_l))
  }
  if (nzchar(loc)) line <- paste0(line, " (", loc, ")")
  if (nzchar(note)) line <- paste0(line, ". ", linkify(note, org_mapping))
  if (in_current) pos_current <- c(pos_current, line) else pos_previous <- c(pos_previous, line)
}

edu_lines <- character(0)
for (i in seq_len(nrow(education))) {
  r <- education[i, ]
  year <- r$year %||% ""
  degree <- r$degree %||% ""
  inst <- r$institution %||% ""
  note <- r$note %||% ""
  inst_l <- linkify(inst, ORG_LINKS_EDU)
  line <- sprintf("**%s** %s, %s", year, degree, inst_l)
  if (nzchar(note)) {
    sep <- if (grepl("^[\\[(]", trimws(note), perl = TRUE)) " " else ". "
    line <- paste0(line, sep, note)
  }
  edu_lines <- c(edu_lines, line)
}

aw_prize <- awards[tolower(trimws(awards$type)) == "prize", , drop = FALSE]
aw_grant <- awards[tolower(trimws(awards$type)) == "grant", , drop = FALSE]

award_line <- function(r) {
  year <- r[["year"]] %||% ""
  title <- r[["title"]] %||% r[["award"]] %||% ""
  note <- r[["note"]] %||% r[["detail"]] %||% ""
  # award_links longest first
  al_names <- names(award_links)[order(-nchar(names(award_links)))]
  for (phrase in al_names) {
    url <- award_links[[phrase]]
    if (nzchar(phrase) && nzchar(url) && grepl(phrase, title, fixed = TRUE)) {
      title <- sub(phrase, md_link(phrase, url), title, fixed = TRUE)
      break
    }
  }
  al_pairs <- lapply(names(award_links), function(nm) c(nm, award_links[[nm]]))
  note <- linkify(note, c(ORG_LINKS, al_pairs))
  title <- linkify(title, ORG_LINKS)
  line <- sprintf("**%s** %s", year, title)
  if (nzchar(note)) line <- paste0(line, ". ", note)
  line
}

soft_line <- function(r) {
  pkg <- r[["package"]] %||% r[["name"]] %||% ""
  year <- r[["year"]] %||% ""
  desc <- r[["description"]] %||% ""
  authors <- r[["authors"]] %||% r[["collaborators"]] %||% ""
  url <- trimws(r[["url"]] %||% "")
  pkg_md <- if (nzchar(url)) md_link(sprintf("*%s*", pkg), url) else sprintf("*%s*", pkg)
  line <- sprintf("**%s** %s. %s", year, pkg_md, desc)
  if (nzchar(authors)) line <- paste0(line, " With ", authors, ".")
  line
}

soft_status <- if ("status" %in% names(software)) {
  tolower(trimws(software$status))
} else {
  rep("current", nrow(software))
}
soft_status[!nzchar(soft_status)] <- "current"
soft_current <- vapply(
  which(soft_status != "previous"),
  function(i) soft_line(software[i, ]),
  character(1)
)
soft_previous <- vapply(
  which(soft_status == "previous"),
  function(i) soft_line(software[i, ]),
  character(1)
)

pres_bits <- character(0)
n_presentations <- 0L
for (i in seq_len(nrow(presentations))) {
  venue <- trimws(presentations$venue[i] %||% "")
  years <- trimws(presentations$years[i] %||% "")
  label <- if (nzchar(years)) sprintf("%s (%s)", venue, years) else venue
  pres_bits <- c(pres_bits, label)
  n_presentations <- n_presentations + count_presentation_years(years)
}
pres_body <- paste0(
  "Presentations at conferences and seminars including ",
  paste(pres_bits, collapse = "; "),
  "."
)

teach_lines <- character(0)
for (i in seq_len(nrow(teaching))) {
  theme <- trimws(teaching$theme[i] %||% "")
  text <- trimws(teaching$text[i] %||% teaching$item[i] %||% "")
  if (nzchar(theme) && nzchar(text)) {
    teach_lines <- c(teach_lines, sprintf("**%s.** %s", theme, text))
  } else if (nzchar(text)) {
    teach_lines <- c(teach_lines, text)
  }
}

# Service: list of list(sort_key=numeric vector or list, line=character)
svc_by_cat <- list()
svc_reviewer <- character(0)
for (i in seq_len(nrow(service))) {
  r <- service[i, ]
  cat <- r$category %||% "Other"
  item <- r$item %||% ""
  years <- r$years %||% ""
  url <- trimws(r$url %||% "")
  rank <- suppressWarnings(as.integer(trimws(r$rank %||% "9")))
  if (is.na(rank)) rank <- 9L
  if (identical(cat, "Journals") && rank >= 5L) {
    line <- item
    if (nzchar(years)) line <- sprintf("%s (%s)", line, years)
    svc_reviewer <- c(svc_reviewer, line)
    next
  }
  item_l <- if (nzchar(url)) md_link(item, url) else linkify(item, ORG_LINKS)
  item_lc <- tolower(item %||% "")
  if (identical(cat, "Journals") &&
      !startsWith(item_lc, "associate") &&
      !grepl("guest editor", item_lc, fixed = TRUE)) {
    line <- paste("Editorial board:", item_l)
  } else {
    line <- item_l
  }
  if (nzchar(years)) line <- sprintf("%s (%s)", line, years)
  if (cat %in% c("Board memberships", "Committees")) {
    yk <- years_sort_key(years)
    sort_key <- list(yk[1], yk[2], yk[3], rank, line)
  } else {
    sort_key <- list(rank, line)
  }
  svc_by_cat[[cat]] <- c(svc_by_cat[[cat]], list(list(sort_key = sort_key, line = line)))
}

sort_svc_rows <- function(rows) {
  if (!length(rows)) return(rows)
  keys <- lapply(rows, `[[`, "sort_key")
  # Convert each key to a comparable string via paste
  ord <- do.call(order, c(
    lapply(seq_along(keys[[1]]), function(j) {
      vapply(keys, function(k) {
        x <- k[[j]]
        if (is.numeric(x)) sprintf("%020.0f", x + 1e9) else as.character(x)
      }, character(1))
    }),
    list(method = "radix")
  ))
  rows[ord]
}

phd_bits <- character(0)
for (i in seq_len(nrow(phd))) {
  name <- trimws(phd$name[i] %||% "")
  if (!nzchar(name)) next
  placement <- trimws(phd$placement[i] %||% "")
  url <- trimws(phd$url[i] %||% "")
  name_md <- if (nzchar(url)) md_link(name, url) else name
  phd_bits <- c(
    phd_bits,
    if (nzchar(placement)) sprintf("%s (%s)", name_md, placement) else name_md
  )
}
phd_para <- paste0("PhDs advised: ", paste(phd_bits, collapse = "; "), ".")

extra_map <- setNames(extra$text, extra$type)

teach_intro <- "Materials and syllabi: [macartan.github.io/teaching](https://macartan.github.io/teaching/).\n\n"

section_tree <- function(fold) {
  parts <- character(0)
  pos_body <- paste0(
    "**Current.**\n\n", item_block(pos_current), "\n\n",
    "**Previous.**\n\n", item_block(pos_previous)
  )
  parts <- c(parts, fold("Professional positions", pos_body, "h2"))
  parts <- c(parts, fold("Education", item_block(edu_lines), "h2"))

  aw_body <- paste(
    fold(
      sprintf("Prizes and fellowships (%d)", nrow(aw_prize)),
      item_block(vapply(seq_len(nrow(aw_prize)), function(i) award_line(aw_prize[i, ]), character(1)))
    ),
    fold(
      sprintf("Grants (%d)", nrow(aw_grant)),
      item_block(vapply(seq_len(nrow(aw_grant)), function(i) award_line(aw_grant[i, ]), character(1)))
    ),
    sep = "\n"
  )
  parts <- c(parts, fold("Awards and distinctions", aw_body, "h2"))

  write_body <- paste(
    fold(sprintf("Books (%d)", length(books)), numbered_pubs(books, "book")),
    fold(sprintf("Peer-reviewed articles (%d)", length(articles)), numbered_pubs(articles, "article")),
    fold(sprintf("Book chapters (%d)", length(chapters)), numbered_pubs(chapters, "chapter")),
    fold(sprintf("Other publications (%d)", length(other)), numbered_pubs(other, "other")),
    sep = "\n"
  )
  parts <- c(parts, fold("Writing and research", write_body, "h2"))

  soft_bits <- fold(sprintf("Current (%d)", length(soft_current)), item_block(soft_current))
  if (length(soft_previous)) {
    soft_bits <- paste(
      soft_bits,
      fold(sprintf("Previous (%d)", length(soft_previous)), item_block(soft_previous)),
      sep = "\n"
    )
  }
  parts <- c(parts, fold("Software", soft_bits, "h2"))

  act_bits <- character(0)
  n_reviewer_journals <- count_reviewer_journals(svc_reviewer)
  for (cat in SVC_ORDER) {
    rows <- svc_by_cat[[cat]]
    if (identical(cat, "Journals")) {
      rows <- sort_svc_rows(rows)
      lines <- vapply(rows, `[[`, "", "line")
      body_parts <- character(0)
      if (length(lines)) body_parts <- c(body_parts, item_block(lines))
      if (length(svc_reviewer)) {
        body_parts <- c(
          body_parts,
          fold(sprintf("Reviewer (%d)", n_reviewer_journals), item_block(svc_reviewer))
        )
      }
      if (!length(body_parts)) next
      n <- length(lines) + n_reviewer_journals
      act_bits <- c(act_bits, fold(sprintf("%s (%d)", cat, n), paste(body_parts, collapse = "\n\n")))
      next
    }
    if (identical(cat, "Committees")) {
      boards <- sort_svc_rows(svc_by_cat[["Board memberships"]])
      rows <- sort_svc_rows(rows)
      body_parts <- character(0)
      if (length(boards)) {
        body_parts <- c(
          body_parts,
          fold(
            sprintf("Board memberships (%d)", length(boards)),
            item_block(vapply(boards, `[[`, "", "line"))
          )
        )
      }
      if (length(rows)) {
        body_parts <- c(body_parts, item_block(vapply(rows, `[[`, "", "line")))
      }
      if (!length(body_parts)) next
      n <- length(boards) + length(rows)
      act_bits <- c(act_bits, fold(sprintf("Committees (%d)", n), paste(body_parts, collapse = "\n\n")))
      next
    }
    if (!length(rows)) next
    rows <- sort_svc_rows(rows)
    act_bits <- c(
      act_bits,
      fold(sprintf("%s (%d)", cat, length(rows)), item_block(vapply(rows, `[[`, "", "line")))
    )
  }
  skip_cats <- c(SVC_ORDER, "Board memberships")
  for (cat in names(svc_by_cat)) {
    if (cat %in% skip_cats) next
    rows <- sort_svc_rows(svc_by_cat[[cat]])
    act_bits <- c(
      act_bits,
      fold(sprintf("%s (%d)", cat, length(rows)), item_block(vapply(rows, `[[`, "", "line")))
    )
  }
  act_bits <- c(act_bits, fold("Teaching", paste0(teach_intro, item_block(teach_lines))))
  act_bits <- c(act_bits, fold(sprintf("PhDs advised (%d)", length(phd_bits)), phd_para))
  act_bits <- c(act_bits, fold(sprintf("Public presentations (%d)", n_presentations), pres_body))
  parts <- c(parts, fold("Professional activities", paste(act_bits, collapse = "\n"), "h2"))

  other_bits <- character(0)
  if (nzchar(extra_map[["languages"]] %||% "")) {
    other_bits <- c(other_bits, fold("Languages", extra_map[["languages"]]))
  }
  if (nzchar(extra_map[["fieldwork"]] %||% "")) {
    other_bits <- c(other_bits, fold("Field research", extra_map[["fieldwork"]]))
  }
  if (length(other_bits)) {
    parts <- c(parts, fold("Other", paste(other_bits, collapse = "\n"), "h2"))
  }
  paste(parts, collapse = "\n")
}

emit_both <- function(html_body, typst_body) {
  cat('::: {.content-visible when-format="html"}\n\n')
  cat(html_body)
  cat("\n\n:::\n\n")
  cat('::: {.content-visible when-format="typst"}\n\n')
  cat(typst_body)
  cat("\n\n:::\n\n")
}
