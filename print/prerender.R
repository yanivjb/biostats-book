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
# data the chapter makes in a hidden or folded chunk (a renamed built-in data set, a new column) that the code on the page needs
made_data <- function(files, used, have) {
  out <- character()
  for (f in files) {
    x <- paste(read(f), collapse = "\n")
    for (b in regmatches(x, gregexpr("(?s)```\\{r[^\n]*\n.*?\n```", x, perl = TRUE))[[1]]) {
      code <- strsplit(b, "\n")[[1]]; if (!any(grepl("^#\\|\\s*(echo|include):\\s*false|code-fold", code))) next
      e <- tryCatch(parse(text = code[!grepl("^(```|#\\|)", code)], keep.source = TRUE), error = function(e) NULL); src <- attr(e, "srcref")
      for (k in seq_along(e)) if (is.call(e[[k]]) && identical(e[[k]][[1]], as.name("<-")) && is.name(e[[k]][[2]]) && !grepl("lm\\(|ggplot\\(|summari[sz]e\\(|slice_sample\\(", paste(deparse(e[[k]]), collapse = " "))) {
        n <- as.character(e[[k]][[2]]); rhs <- e[[k]][[3]]; text <- paste(as.character(src[[k]]), collapse = "\n")
        first <- regmatches(used, regexpr(paste0("(?m)^.*(?<![\\w.])", n, "(?![\\w.]).*$"), used, perl = TRUE)); if (!length(first) || text %in% out || n == "data") next
        cols <- unlist(regmatches(text, gregexpr("(?<=mutate\\()\\s*[A-Za-z][\\w.]*(?=\\s*=[^=])", text, perl = TRUE)))                          # the new column
        if (!n %in% have && grepl("^(tibble|data\\.frame)\\(", deparse(rhs)[1]) && any(grepl("set.seed", code))) {                       # simulated data: with its seed, and what was drawn before it
          a <- vapply(e, function(z) grepl("^set\\.seed|^[A-Za-z_.0-9]+ <- .*(tibble|data\\.frame)\\(", paste(deparse(z), collapse = " ")), TRUE)
          out <- c(out, vapply(src[which(a & seq_along(e) <= k)], function(r) paste(as.character(r), collapse = "\n"), "")); have <- c(have, n)
        }
        else if (n %in% have && n %in% all.vars(rhs)) { if (length(cols) == 1 && grepl(paste0("\\b", trimws(cols), "\\b"), used) && !grepl(paste0("\\b", trimws(cols), "\\s*=[^=]"), used)) out <- c(out, text) }
        else if (!n %in% have && !n %in% all.vars(rhs) && !grepl(paste0("^\\s*", n, "\\s*<-"), first) && !grepl("read(_csv|\\.csv|_delim)", text) &&
                 any(all.vars(rhs) %in% c(have, ls("package:datasets")))) { out <- c(out, text); have <- c(have, n) }
      }
    }
  }
  out
}
# the chunks that load the data used on the page (folded or hidden in the chapter), without plotting code
data_chunk <- function(files, used) {
  found <- list()
  for (f in files) {
    x <- paste(read(f), collapse = "\n")
    for (b in regmatches(x, gregexpr("(?s)```\\{r[^\n]*\n.*?\n```", x, perl = TRUE))[[1]]) {
      code <- strsplit(b, "\n")[[1]]; hidden <- any(grepl("^#\\|\\s*(echo|include):\\s*false", code)); code <- code[!grepl("^(```|#\\|)", code)]
      e <- tryCatch(parse(text = code, keep.source = TRUE), error = function(e) NULL)
      txt <- vapply(e, function(z) paste(deparse(z), collapse = " "), "")
      load <- which(grepl("read(_csv|\\.delim|\\.csv)\\(", txt))
      if (!length(load) || all(grepl("_boot.csv", txt[load]))) next
      src <- vapply(attr(e, "srcref"), function(r) paste(as.character(r), collapse = "\n"), "")
      name <- ifelse(grepl("^[A-Za-z][A-Za-z0-9_.]* <- ", txt), sub(" <- .*$", "", txt), "")
      keep <- integer(); known <- character()                                      # the link, the load, and what is made from it
      for (k in seq_along(txt)) if (nzchar(name[k]) && !grepl("lm\\(|ggplot\\(|summari[sz]e|slice_sample\\(", txt[k]) &&
        (k %in% load || grepl("_(link|file)$|^(link|path)$", name[k]) || any(vapply(known, function(n) grepl(paste0("\\b", n, "\\b"), txt[k]), TRUE)))) { keep <- c(keep, k); known <- c(known, name[k]) }
      found[[length(found) + 1]] <- list(names = known, src = src[keep], hidden = hidden, whole = src[sort(unique(c(which(grepl("_link\\s*<-", txt)), load, which(grepl("^(gc_rils|frogs|ril_data|saw_hz_pop|rils)\\s*<-", txt)))))])
    }
  }
  if (!length(found)) return(NULL)
  need <- function(n) grepl(paste0("\\b", gsub(".", "\\.", n, fixed = TRUE), "\\b"), used)
  out <- character(); have <- character()
  for (h in found[order(vapply(found, `[[`, TRUE, "hidden"))]) {
    new <- setdiff(h$names[!grepl("_(link|file)$|^(link|path)$", h$names)], have)
    if (length(new) && any(vapply(new, need, TRUE))) { out <- c(out, setdiff(h$src, out)); have <- c(have, h$names) }
  }
  if (!length(out)) out <- found[[1]]$whole
  out <- c(out, made_data(files, used, have))
  pk <- c("library(tidyverse)", if (grepl("(?<![\\w.:])(specify|hypothesi[sz]e|generate|calculate|get_confidence_interval|get_ci|get_p_?value|visuali[sz]e|shade_[a-z_]+|rep_(slice_)?sample[a-z_]*|observe|t_test|t_stat|chisq_test)\\(", used, perl = TRUE)) "library(infer)", if (any(grepl("clean_names\\(", out))) "library(janitor)", if (grepl("(?<![\\w.:])(tidy|augment|glance)\\(", used, perl = TRUE)) "library(broom)")
  paste(c(pk, "", out), collapse = "\n")
}
# its QR code is named after the id of the chapter's heading, which is how print-book.lua finds it
code_qr <- function(name) paste0("code-", tolower(sub(".*\\{[^}]*#([^ }]+).*", "\\1", grep("^# ", read(sprintf("book_sections/%s.qmd", name)), value = TRUE)[1])))
# Code page: the data, then the code printed in the chapter, then its *_script section
code_page <- function(name, title, files) {
  script <- grepl("_script\\.qmd$", files)
  ch <- c(unlist(lapply(files[!script], key_chunks, mode = "open"), recursive = FALSE), unlist(lapply(files[script], key_chunks), recursive = FALSE))
  for (i in seq_along(ch)) ch[[i]]$code <- gsub("\\s*\\|>\\s*tidy\\(\\)[^\n]*format_scientific[^\n]*", "", ch[[i]]$code)      # formatting for the web table
  load <- data_chunk(files, paste(vapply(ch, `[[`, "", "code"), collapse = "\n"))
  if (!length(ch) && is.null(load)) return(invisible(FALSE))
  if (any(grepl("kable\\(", vapply(ch, `[[`, "", "code")))) load <- sub("library(tidyverse)", "library(tidyverse)\nlibrary(knitr)", load, fixed = TRUE)
  for (i in seq_along(ch)) ch[[i]]$head <- sub("^(\\S+ )?[0-9]+\\.[0-9]* ", "", gsub("\\*\\*|\\s*\\{[-.#][^}]*\\}", "", gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", ch[[i]]$head)))      # "9.1 Bootstrap" or "• 9. Bootstrap" -> "Bootstrap"
  for (i in seq_along(ch)) ch[[i]]$head <- gsub("\\$", "", gsub("\\\\text\\{([^}]*)\\}", "\\1", ch[[i]]$head))      # "$SS_\\text{term}$" -> "SS_term"
  if (!is.null(load)) ch <- c(list(list(head = "Load packages and data", code = load)), ch)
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
  heads <- vapply(ch, function(k) gsub("`", "", k$head), ""); part <- cumsum(c(TRUE, heads[-1] != heads[-length(heads)]))          # one heading for chunks that follow each other
  block <- function(code) sprintf("<div class=\"code\"><button type=\"button\" aria-label=\"Copy the code\"></button><pre><code>%s</code></pre></div>", esc(gsub("^\n+|\n+$", "", code)))
  body <- vapply(split(ch, part), function(g) paste0(sprintf("<h2>%s</h2>\n", esc(gsub("`", "", g[[1]]$head))), paste(vapply(g, function(k) block(k$code), ""), collapse = "\n")), "")
  address <- qr_address(code_qr(name)); dir.create("code", showWarnings = FALSE)
  html <- gsub("{title}", esc(title), gsub("{name}", name, gsub("{address}", sub("^https://", "", address), readLines("print/code-page.html", encoding = "UTF-8"), fixed = TRUE), fixed = TRUE), fixed = TRUE)
  at <- grep("{body}", html, fixed = TRUE); writeLines(c(html[seq_len(at - 1)], body, links, html[-seq_len(at)]), sprintf("code/%s.html", name))
  rule <- function(h) paste0("\n# ", h, " ", strrep("-", max(4, 70 - nchar(h))), "\n")                                             # the same code as one R script
  writeLines(c(sprintf("# Applied Biostatistics, Chapter %s: code and data\n# %s", title, address),
    vapply(split(ch, part), function(g) paste0(rule(gsub("`", "", g[[1]]$head)), "\n", paste(vapply(g, function(k) gsub("^\n+|\n+$", "", k$code), ""), collapse = "\n\n")), "")), sprintf("code/%s.R", name))
  invisible(TRUE)
}
# a chapter's files in print order, then any script section
order_files <- function(p) {
  all <- chapter_files(p[1]); printed <- readLines("_quarto-print.yml"); printed <- trimws(sub("^\\s*-\\s*", "", grep("^\\s*- .*book_sections/.*\\.qmd", printed, value = TRUE)))
  all <- unique(c(intersect(printed, all), all)); all[!grepl("(_summary|summarizing_summaries|summarizing_associations_I+)\\.qmd$", all)]      # summaries hold practice answers
}
for (ch in readLines("print/chapters.txt")) {
  p <- strsplit(ch, "\t")[[1]]                       # name, title, folder
  files <- order_files(p)
  if (isTRUE(code_page(p[1], p[2], files)))
    invisible(qr_file(code_qr(p[1]), paste0(site, "code/", p[1], ".html"), paste("Code and data for", p[2])))
}
# Videos embedded as raw HTML get a QR code too (print-book.lua puts it beside the text)
for (ch in readLines("print/chapters.txt")) for (f in order_files(strsplit(ch, "\t")[[1]])) {
  frames <- grep("<iframe", read(f), value = TRUE)
  for (v in unlist(regmatches(frames, gregexpr("(?<=youtube\\.com/embed/)[A-Za-z0-9_-]+", frames, perl = TRUE))))
    if (!v %in% .figs$`skip-video`) invisible(qr_file(paste0("video-", tolower(v)), paste0("https://www.youtube.com/watch?v=", v), "Watch the video"))
}
# Web apps, games and clickable pictures inside a chapter (`web-only:` in figures.yml): print-book.lua swaps each one for its QR code or picture
source("print/web-pictures.R")
writeLines(vapply(.figs$`web-only`, function(w) {
  label <- if (is.null(w$label)) "Try the web app" else w$label; or <- function(v) if (is.null(v)) "" else v
  invisible(qr_file(w$name, if (grepl("^https?:", w$to)) w$to else paste0(site, w$to), label))
  paste(w$find, paste0("print/qr/", w$name, ".svg"), label, or(w$picture), or(w$width), or(w$caption), sep = "\t")
}, ""), "print/web-only.tsv")
# Check the plan: every entry should still match a chunk (code changes over time)
for (e in .plan) if (!is.null(e$find)) {
  f <- grep(paste0("(^|/)", e$`in`, "\\.qmd$"), qmds, value = TRUE)
  if (!length(f) || !grepl(.squash(e$find), .squash(unlist(lapply(f, read))), fixed = TRUE)) message("CODE CHECK: nothing matches \"", e$find, "\" in ", e$`in`)
}
html <- Filter(function(e) !is.null(e$`html-table`), .plan)
writeLines(vapply(html, function(e) paste(e$`html-table`, e$caption, sep = "\t"), ""), "print/html-captions.tsv")
