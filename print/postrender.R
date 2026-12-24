# Runs after the print book renders: a small forwarding page for every QR code (q/<name>/, names in print/qr/names.tsv).
x <- strsplit(readLines("print/qr/links.tsv"), "\t"); names <- read.delim("print/qr/names.tsv", header = FALSE, colClasses = "character", quote = "")
if (anyDuplicated(names$V2)) stop("Two QR codes share a short name in print/qr/names.tsv: ", names$V2[duplicated(names$V2)][1])
x <- x[!duplicated(vapply(x, `[`, "", 1), fromLast = TRUE)]             # latest target wins
for (l in x) if (l[1] %in% names$V1) {
  d <- file.path("q", names$V2[match(l[1], names$V1)]); dir.create(d, recursive = TRUE, showWarnings = FALSE)
  writeLines(sprintf('<!doctype html><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>%s</title><meta http-equiv="refresh" content="0; url=%s"><p>%s: <a href="%s">%s</a></p>', l[3], l[2], l[3], l[2], l[2]), file.path(d, "index.html"))
}
