# Makes the data pages (datasets/) from scripts/datasets.yml:  Rscript scripts/build_datasets.R
#   datasets/<name>.html   the page, and a copy of the file to download
#   datasets/index.html    the list
#   datasets/data-links.js puts "Download, Copy link, Look at the data" under code that loads one of these files (see assets/data-links.html)
library(jsonlite)
if (!l10n_info()$`UTF-8`) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))
all <- yaml::read_yaml("scripts/datasets.yml"); dir.create("datasets", showWarnings = FALSE)
esc <- function(x) gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE), fixed = TRUE)
page_title <- function(p) {                                                  # "15.1 t: Example Data", from the page itself
  x <- readLines(sprintf("book_sections/%s.qmd", p), warn = FALSE); y <- c(sub("^title: *[\"']?(.*?)[\"']?$", "\\1", grep("^title:", x, value = TRUE), perl = TRUE), grep("^#{1,2} ", x, value = TRUE))[1]
  trimws(gsub("[*`]|\\{[^}]*\\}|^#+ |^• ", "", y))
}
template <- readLines("scripts/dataset-page.html", encoding = "UTF-8"); book <- readLines("_quarto-web.yml", warn = FALSE); used <- list.files("book_sections", "\\.qmd$", recursive = TRUE)
in_book <- used[vapply(used, function(f) any(grepl(paste0("book_sections/", f), book, fixed = TRUE)), TRUE)]
text <- vapply(in_book, function(f) paste(readLines(file.path("book_sections", f), warn = FALSE), collapse = "\n"), "")
links <- list(); rows <- character()
for (d in all) {
  raw <- tempfile(); utils::download.file(d$url, raw, quiet = TRUE, mode = "wb")
  file <- if (is.null(d$file)) utils::URLdecode(basename(d$url)) else d$file
  x <- if (grepl("\\.txt$", file)) readr::read_tsv(raw, show_col_types = FALSE, name_repair = "minimal") else readr::read_csv(raw, show_col_types = FALSE, name_repair = "minimal")
  as_typed <- if (grepl("\\.txt$", file)) readr::read_tsv(raw, col_types = "c", name_repair = "minimal", na = "") else readr::read_csv(raw, col_types = readr::cols(.default = "c"), name_repair = "minimal", na = "")
  if (!identical(d$download, "link")) file.copy(raw, file.path("datasets", file), overwrite = TRUE)
  kind <- vapply(x, function(v) if (is.logical(v) && all(is.na(v))) "empty" else if (inherits(v, c("Date", "POSIXt"))) "date" else if (is.numeric(v)) "number" else "text", "")
  names(x)[names(x) == ""] <- names(as_typed)[names(as_typed) == ""] <- "(no name)"
  # a number column with a letter typed in it reads as text: point at the odd one out
  odd <- vapply(seq_along(x), function(j) { v <- as_typed[[j]]; v <- v[!is.na(v) & !v %in% c("NA", "na")]; bad <- is.na(suppressWarnings(as.numeric(v))); if (kind[j] == "text" && length(v) > 20 && any(bad) && mean(bad) < 0.05) paste(unique(v[bad]), collapse = ", ") else "" }, "")
  about <- lapply(seq_along(x), function(j) list(name = names(x)[j], kind = kind[[j]], odd = odd[j], note = { n <- d$columns[[names(x)[j]]]; if (is.null(n)) "" else n }))
  cells <- lapply(as_typed, function(v) { v[is.na(v)] <- ""; v })
  where <- in_book[vapply(text, function(t) any(vapply(c(d$url, d$also), function(u) grepl(u, t, fixed = TRUE), TRUE)), TRUE)]
  own <- sub("\\.qmd$", "", where); chapters <- unique(own)
  download <- if (identical(d$download, "link")) d$url else file
  fill <- c(title = esc(d$title), file = esc(file), url = d$url, rows = format(nrow(x), big.mark = ","), cols = ncol(x), download = download,
    about = if (is.null(d$about)) "" else sprintf("<p class=\"about\">%s <a href=\"../book_sections/%s.html\">%s</a></p>", esc(d$about), d$from, esc(paste("From", page_title(d$from)))),
    source = if (is.null(d$source)) "" else sprintf("<p class=\"src\">%s</p>", esc(d$source)),
    read = if (grepl("\\.txt$", file)) "read_tsv" else "read_csv", pages = length(chapters),
    data = gsub("</", "<\\/", toJSON(list(name = d$name, columns = about, cells = unname(cells)), auto_unbox = TRUE, na = "string"), fixed = TRUE))
  html <- paste(template, collapse = "\n"); for (k in names(fill)) html <- gsub(paste0("{{", k, "}}"), fill[[k]], html, fixed = TRUE)
  writeLines(html, sprintf("datasets/%s.html", d$name))
  blank <- names(x)[vapply(about, function(a) a$note == "", TRUE)]
  cat(sprintf("%-24s %6d rows %3d columns, on %2d pages%s\n", d$name, nrow(x), ncol(x), length(chapters), if (length(blank)) paste0("; no description: ", paste(blank, collapse = ", ")) else ""))
  for (u in c(d$url, d$also)) links[[length(links) + 1]] <- list(url = u, copy = d$url, name = d$name, file = file, download = download)
  rows <- c(rows, sprintf("<li><a href=\"%s.html\">%s</a> <span>%s rows, %d columns</span><br>%s</li>", d$name, esc(d$title), format(nrow(x), big.mark = ","), ncol(x), esc(file)))
}
js <- paste(readLines("scripts/data-links.js", encoding = "UTF-8"), collapse = "\n")
writeLines(sub("{{files}}", toJSON(links, auto_unbox = TRUE), js, fixed = TRUE), "datasets/data-links.js")
index <- paste(readLines("scripts/dataset-list.html", encoding = "UTF-8"), collapse = "\n"); writeLines(sub("{{list}}", paste(rows, collapse = "\n"), index, fixed = TRUE), "datasets/index.html")
invisible(file.copy("scripts/datasets.css", "datasets/datasets.css", overwrite = TRUE)); invisible(file.copy("scripts/dataset-page.js", "datasets/dataset-page.js", overwrite = TRUE))
