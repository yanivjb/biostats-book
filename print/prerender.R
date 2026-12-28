# Runs before the print book renders (see project: pre-render in _quarto-print.yml).
#  1. print/ids.tsv: which web page every section and figure lives on, so links to
#     chapters outside the print book go to the website.
#  2. The QR code at the front of each chapter. (The page it opens is made after the build, by chapter_pages.R.)
site <- "https://yanivjb.github.io/biostats-book/"
source("print/_print.R")   # for qr_file() and the code plan
qmds <- c("index.qmd", list.files("book_sections", "\\.qmd$", recursive = TRUE, full.names = TRUE))
read <- function(f) readLines(f, warn = FALSE, encoding = "UTF-8")

ids <- do.call(rbind, lapply(qmds, function(f) {
  x <- read(f)
  id <- c(unlist(regmatches(x, gregexpr("(?<=[{ ]#)[A-Za-z][A-Za-z0-9_-]+(?=[ }])", x, perl = TRUE))),
          sub("^#\\|\\s*label:\\s*[\"']?((fig|tbl)-[^\"' ]+).*", "\\1", grep("^#\\|\\s*label:\\s*[\"']?(fig|tbl)-", x, value = TRUE)))
  if (length(id)) data.frame(id = id, page = sub("\\.qmd$", ".html", f))
}))
ids <- ids[!duplicated(ids$id), ]
write.table(ids, "print/ids.tsv", sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)

source("print/chapter_pages.R")   # the page each chapter's front QR code opens
for (ch in chapters) invisible(qr_file(code_qr(ch$name), paste0(site, "code/", ch$name, ".html"), paste("Digital resources for", ch$title)))
# Videos embedded as raw HTML get a QR code too (print-book.lua puts it beside the text)
for (ch in chapters) for (f in ch$files) {
  frames <- grep("<iframe", read(f), value = TRUE)
  for (v in unlist(regmatches(frames, gregexpr("(?<=youtube\\.com/embed/)[A-Za-z0-9_-]+", frames, perl = TRUE))))
    if (!v %in% .figs$`skip-video`) invisible(qr_file(paste0("video-", tolower(v)), paste0("https://www.youtube.com/watch?v=", v), "Watch the video"))
}
# Web apps, games and clickable pictures inside a chapter (`web-only:` in figures.yml): print-book.lua swaps each one for its QR code or picture
source("print/web-pictures.R")
writeLines(vapply(.figs$`web-only`, function(w) {
  label <- if (is.null(w$label)) "Try the web app" else w$label; or <- function(v) if (is.null(v)) "" else v
  invisible(qr_file(w$name, if (grepl("^https?:", w$to)) w$to else paste0(site, w$to), label))
  paste(w$find, paste0("print/qr/", w$name, ".svg"), label, or(w$picture), paste0(or(w$width), if (isTRUE(w$float)) ", float: true"), or(w$caption), sep = "\t")
}, ""), "print/web-only.tsv")
# Check the plan: every entry should still match a chunk (code changes over time)
for (e in .plan) if (!is.null(e$find)) {
  f <- grep(paste0("(^|/)", e$`in`, "\\.qmd$"), qmds, value = TRUE)
  if (!length(f) || !grepl(.squash(e$find), .squash(unlist(lapply(f, read))), fixed = TRUE)) message("CODE CHECK: nothing matches \"", e$find, "\" in ", e$`in`)
}
html <- Filter(function(e) !is.null(e$`html-table`), .plan)
writeLines(vapply(html, function(e) paste(e$`html-table`, e$caption, sep = "\t"), ""), "print/html-captions.tsv")
