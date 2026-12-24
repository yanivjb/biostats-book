# Runs before the print book renders (see project: pre-render in _quarto-print.yml).
#  1. print/ids.tsv: which web page every section and figure lives on, so links to
#     chapters outside the print book go to the website.
#  2. One plain "key code" web page per chapter: everything in the chapter's *_script
#     section, plus any chunk marked `#| key: true`. A chapter with neither uses the code
#     it shows openly (not folded). Also makes the QR code for it.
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

# ---- key code pages ----
esc <- function(x) gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE), fixed = TRUE)
# mode "marked": *_script sections and chunks marked key; mode "open": every chunk shown unfolded
key_chunks <- function(f, mode = "marked") {
  x <- read(f); out <- list(); head <- ""; i <- 1
  script <- grepl("_script\\.qmd$", f)
  while (i <= length(x)) {
    if (grepl("^#{1,4} ", x[i])) head <- trimws(sub("\\{[#.].*\\}\\s*$", "", sub("^#+ ", "", x[i])))
    if (grepl("^```\\{r", x[i]) && !grepl("(echo|include)\\s*=\\s*F", x[i])) {
      j <- i + which(grepl("^```\\s*$", x[(i + 1):length(x)]))[1]
      body <- x[(i + 1):(j - 1)]
      shown <- !any(grepl("^#\\|\\s*(echo|include):\\s*false", body, ignore.case = TRUE))
      open <- mode == "open" && shown && !any(grepl("code-fold", body)) && !any(grepl("datatable", body)) && !any(grepl("^#\\|\\s*(practice|webex)", body))
      planned <- mode == "open" && identical(.plan_for(f, body[!grepl("^#\\|", body)])$print, "excerpt")
      if (planned || any(grepl("^#\\|\\s*key:\\s*true", body)) || (script && shown) || open)
        out[[length(out) + 1]] <- list(head = head, code = trimws(paste(body[!grepl("^#\\|", body)], collapse = "\n"), whitespace = "\n"))
      i <- j
    }
    i <- i + 1
  }
  out
}
# the chunk that loads the chapter's data (folded or hidden in the chapter), without plotting code
data_chunk <- function(files) {
  for (f in files) {
    x <- paste(read(f), collapse = "\n")
    for (b in regmatches(x, gregexpr("(?s)```\\{r[^\n]*\n.*?\n```", x, perl = TRUE))[[1]]) {
      code <- strsplit(b, "\n")[[1]]; code <- code[!grepl("^(```|#\\|)", code)]
      e <- tryCatch(parse(text = code, keep.source = TRUE), error = function(e) NULL)
      txt <- vapply(e, function(z) paste(deparse(z), collapse = " "), "")
      load <- which(grepl("read_csv\\(", txt))
      if (length(load) && !all(grepl("_boot.csv", txt[load]))) {
        src <- vapply(attr(e, "srcref"), function(r) paste(as.character(r), collapse = "\n"), "")
        link <- which(grepl("_link\\s*<-", txt)); use <- which(grepl("^(gc_rils|frogs|ril_data|saw_hz_pop|rils)\\s*<-", txt))
        return(paste(c("library(tidyverse)", "library(infer)", "", src[sort(unique(c(link, load, use)))]), collapse = "\n"))
      }
    }
  }
}
# Code page: the data, then the code printed in the chapter, then its *_script section
code_page <- function(name, title, files) {
  script <- grepl("_script\\.qmd$", files)
  ch <- c(unlist(lapply(files[!script], key_chunks, mode = "open"), recursive = FALSE), unlist(lapply(files[script], key_chunks), recursive = FALSE))
  load <- data_chunk(files)
  if (!length(ch) && is.null(load)) return(invisible(FALSE))
  if (any(grepl("kable\\(", vapply(ch, `[[`, "", "code")))) load <- sub("library(infer)", "library(infer)\nlibrary(knitr)", load, fixed = TRUE)
  for (i in seq_along(ch)) ch[[i]]$head <- sub("^(\\S+ )?[0-9]+\\.[0-9]* ", "", ch[[i]]$head)      # "9.1 Bootstrap" or "• 9. Bootstrap" -> "Bootstrap"
  ch <- c(list(list(head = "Load packages and data", code = load)), ch)
  x <- paste(unlist(lapply(files[!script], read)), collapse = "\n")          # links in the text, once each
  for (d in .figs$drop) x <- gsub(paste0("(?s)```\\{r[^`]*?label:\\s*", d, "\\b.*?\n```"), "", x, perl = TRUE)      # not from dropped figures
  for (h in .figs$`drop-pictures-from`) x <- gsub(paste0("(?s)```\\{r[^`]*?", h, ".*?\n```"), "", x, perl = TRUE)
  x <- gsub("#\\| *fig-cap: *[\"']?", "", x)
  m <- unique(regmatches(x, gregexpr("(?<!!)\\[[^]\\[]+\\]\\(https?://[^)\\s]+\\)", x, perl = TRUE))[[1]])
  url <- sub(".*\\]\\((.*)\\)$", "\\1", m); txt <- gsub("[`*_]", "", sub("^\\[(.*)\\]\\(.*", "\\1", m))
  bare <- grepl("^(here|link|link here|data)$", txt)                                   # "available here": add the words before it
  txt[bare] <- vapply(m[bare], function(z) { i <- regexpr(z, x, fixed = TRUE); w <- strsplit(gsub("[`*_\n(]|\\s+", " ", substr(x, max(1, i - 90), i - 1)), " +")[[1]]
    trimws(paste("...", paste(utils::tail(w, 6), collapse = " "), sub("^\\[(.*)\\]\\(.*", "\\1", z))) }, "")
  keep <- !duplicated(url) & !grepl("drive\\.google|chatgpt|gemini\\.google|/reference/|stat\\.ethz|infer\\.(netlify|tidymodels)", url)
  links <- if (any(keep)) c("<h2>Links in this chapter</h2>", "<ul>", sprintf("<li><a href=\"%s\">%s</a></li>", esc(url[keep]), esc(txt[keep])), "</ul>")
  body <- vapply(ch, function(k) sprintf("<h2>%s</h2>\n<pre><code>%s</code></pre>", esc(gsub("`", "", k$head)), esc(k$code)), "")
  html <- c("<!doctype html><html lang=\"en\"><head><meta charset=\"utf-8\"><meta name=\"viewport\" content=\"width=device-width,initial-scale=1\">",
    sprintf("<title>Code and data: %s</title>", esc(title)),
    "<style>body{font:17px/1.5 system-ui,sans-serif;max-width:46rem;margin:2rem auto;padding:0 1rem;color:#222}h1{font-size:1.5rem}h2{font-size:1.05rem;margin:1.6rem 0 .4rem}pre{background:#f5f6f4;border-left:3px solid #3A5F0B;padding:.8rem 1rem;overflow-x:auto;font-size:.85rem;line-height:1.45}a{color:#3A5F0B}</style></head><body>",
    sprintf("<h1>Code and data for %s</h1>", esc(title)), body, links, "</body></html>")
  dir.create("print/site/code", recursive = TRUE, showWarnings = FALSE)
  writeLines(html, sprintf("print/site/code/%s.html", name)); invisible(TRUE)
}
# a chapter's files in print order, then any script section
order_files <- function(p) {
  all <- c(sprintf("book_sections/%s.qmd", p[1]), list.files(file.path("book_sections", p[3]), "\\.qmd$", full.names = TRUE))
  printed <- trimws(sub("^\\s*-\\s*", "", grep("book_sections/.*\\.qmd", readLines("_quarto-print.yml"), value = TRUE)))
  unique(c(intersect(printed, all), all))[!grepl("_summary\\.qmd$", unique(c(intersect(printed, all), all)))]   # summaries hold practice answers
}
for (ch in readLines("print/chapters.txt")) {
  p <- strsplit(ch, "\t")[[1]]                       # name, title, folder
  files <- order_files(p)
  if (isTRUE(code_page(p[1], p[2], files)))
    invisible(qr_file(paste0("code-", p[1]), paste0(site, "code/", p[1], ".html"), paste("Code and data for", p[2])))
}
# Videos embedded as raw HTML get a QR code too (print-book.lua puts it in the margin)
for (ch in readLines("print/chapters.txt")) {
  p <- strsplit(ch, "\t")[[1]]
  for (f in c(sprintf("book_sections/%s.qmd", p[1]), list.files(file.path("book_sections", p[3]), "\\.qmd$", full.names = TRUE)))
    for (v in unlist(regmatches(read(f), gregexpr("(?<=youtube\\.com/embed/)[A-Za-z0-9_-]+", read(f), perl = TRUE))))
      if (!v %in% .figs$`skip-video`) invisible(qr_file(paste0("video-", tolower(v)), paste0("https://www.youtube.com/watch?v=", v), "Watch the video"))
}
# Web apps, games and clickable pictures inside a chapter (`web-only:` in figures.yml): print-book.lua swaps each one for its QR code or picture
source("print/web-pictures.R")
writeLines(vapply(.figs$`web-only`, function(w) {
  label <- if (is.null(w$label)) "Try the web app" else w$label; or <- function(v) if (is.null(v)) "" else v
  invisible(qr_file(w$name, if (grepl("^https?:", w$to)) w$to else paste0(site, w$to), label))
  paste(w$find, paste0("print/qr/", w$name, ".png"), label, or(w$picture), or(w$width), or(w$caption), sep = "\t")
}, ""), "print/web-only.tsv")
# Check the plan: every entry should still match a chunk (code changes over time)
for (e in .plan) if (!is.null(e$find)) {
  f <- grep(paste0("(^|/)", e$`in`, "\\.qmd$"), qmds, value = TRUE)
  if (!length(f) || !grepl(.squash(e$find), .squash(unlist(lapply(f, read))), fixed = TRUE)) message("CODE CHECK: nothing matches \"", e$find, "\" in ", e$`in`)
}
html <- Filter(function(e) !is.null(e$`html-table`), .plan)
writeLines(vapply(html, function(e) paste(e$`html-table`, e$caption, sep = "\t"), ""), "print/html-captions.tsv")
