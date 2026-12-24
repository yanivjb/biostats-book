# Runs after the print book renders: a small redirect page for every QR code (go/<slug>/).
x <- strsplit(readLines("print/qr/links.tsv"), "\t")
x <- x[!duplicated(vapply(x, `[`, "", 1), fromLast = TRUE)]             # latest target wins
for (l in x) {
  d <- file.path("print/site/go", l[1]); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines(sprintf('<!doctype html><meta charset="utf-8"><title>%s</title><meta http-equiv="refresh" content="0; url=%s"><p>%s: <a href="%s">%s</a></p>', l[3], l[2], l[3], l[2], l[2]), file.path(d, "index.html"))
}
