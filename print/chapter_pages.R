# One online page for each chapter (code/<name>.html), which the QR code at the front of the chapter opens:
#   a picture or video, the data and the chapter's R code, animations and videos, things to try, resources, practice questions.
# Each QR code inside the chapter opens its own part of this page. Nothing on it is written here: it all comes from the chapter
# (and print/chapter-pages.yml, which picks the picture). prerender.R loads this file; postrender.R makes the pages.
if (!exists("site")) site <- "https://yanivjb.github.io/biostats-book/"
if (!exists("read")) read <- function(f) readLines(f, warn = FALSE, encoding = "UTF-8")

# ---- key code pages ----
esc <- function(x) gsub(">", "&gt;", gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE), fixed = TRUE)
# mode "marked": *_script sections and chunks marked key; mode "open": every chunk shown unfolded; mode "all": every chunk shown, live R boxes too
key_chunks <- function(f, mode = "marked") {
  x <- read(f); out <- list(); head <- ""; before <- character(); i <- 1
  script <- grepl("_script\\.qmd$", f)
  while (i <= length(x)) {
    if (grepl("^\\s*:{3,}\\s*[^: ]", x[i])) before <- c(before, head) else if (grepl("^\\s*:{3,}\\s*$", x[i]) && length(before)) { head <- utils::tail(before, 1); before <- utils::head(before, -1) }      # a box's title is for the code inside it
    if (grepl("^#{1,4} ", x[i])) head <- trimws(sub("\\{[#.].*\\}\\s*$", "", sub("^#+ ", "", x[i])))
    if (grepl(if (mode == "all") "^```\\{(r|webr-r)\\W" else "^```\\{r", x[i]) && !grepl("(echo|include)\\s*=\\s*F", x[i])) {
      j <- i + which(grepl("^```\\s*$", x[(i + 1):length(x)]))[1]
      body <- x[(i + 1):(j - 1)]
      shown <- !any(grepl("^#\\|\\s*(echo|include):\\s*false", body, ignore.case = TRUE))
      open <- mode == "open" && shown && !any(grepl("code-fold", body)) && !any(grepl("datatable", body)) && !any(grepl("^#\\|\\s*(practice|webex)", body))
      planned <- mode == "open" && identical(.plan_for(f, body[!grepl("^#\\|", body)])$print, "excerpt")
      if (planned || any(grepl("^#\\|\\s*key:\\s*true", body)) || (script && shown) || open || (mode == "all" && shown && !any(grepl("^#\\|\\s*context:\\s*setup", body))))
        out[[length(out) + 1]] <- list(file = f, at = i, head = head, code = trimws(paste(body[!grepl("^#\\|", body)], collapse = "\n"), whitespace = "\n"))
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
        made <- grepl(paste0("^\\s*", n, "\\s*<-"), first)                                                                                        # the page makes it itself
        if (!n %in% have && !made && grepl("^(tibble|data\\.frame)\\(", deparse(rhs)[1]) && any(grepl("set.seed", code))) {              # simulated data: with its seed, and what was drawn before it
          a <- vapply(e, function(z) grepl("^set\\.seed|^[A-Za-z_.0-9]+ <- .*(tibble|data\\.frame)\\(", paste(deparse(z), collapse = " ")), TRUE)
          out <- c(out, vapply(src[which(a & seq_along(e) <= k)], function(r) paste(as.character(r), collapse = "\n"), "")); have <- c(have, n)
        }
        else if (n %in% have && n %in% all.vars(rhs)) { if (length(cols) == 1 && grepl(paste0("\\b", trimws(cols), "\\b"), used) && !grepl(paste0("\\b", trimws(cols), "\\s*=[^=]"), used)) out <- c(out, text) }
        else if (!n %in% have && !n %in% all.vars(rhs) && !made && !grepl("read(_csv|\\.csv|_delim)", text) &&
                 any(all.vars(rhs) %in% c(have, ls("package:datasets")))) { out <- c(out, text); have <- c(have, n) }
      }
    }
  }
  out
}
.link <- function(n) grepl("_(link|file)$|^(link|path)$", n)
# the chunks that load the data used on the page (folded or hidden in the chapter), without plotting code
page_data <- function(f) {
  found <- list(); x <- read(f)
    for (at in grep("^```\\{r", x)) {
      code <- x[at:(at + which(grepl("^```\\s*$", x[-(1:at)]))[1])]; hidden <- any(grepl("^#\\|\\s*(echo|include):\\s*false", code)); code <- code[!grepl("^(```|#\\|)", code)]
      e <- tryCatch(parse(text = code, keep.source = TRUE), error = function(e) NULL)
      txt <- vapply(e, function(z) paste(deparse(z), collapse = " "), "")
      load <- which(grepl("read(_csv|\\.delim|\\.csv)\\(", txt))
      if (!length(load) || all(grepl("_boot.csv", txt[load]))) next
      src <- vapply(attr(e, "srcref"), function(r) paste(as.character(r), collapse = "\n"), "")
      name <- ifelse(grepl("^[A-Za-z][A-Za-z0-9_.]* <- ", txt), sub(" <- .*$", "", txt), "")
      keep <- integer(); known <- character()                                      # the link, the load, and what is made from it
      for (k in seq_along(txt)) if (nzchar(name[k]) && !grepl("lm\\(|ggplot\\(|summari[sz]e|slice_sample\\(", txt[k]) &&
        (k %in% load || grepl("_(link|file)$|^(link|path)$", name[k]) || any(vapply(known, function(n) grepl(paste0("\\b", n, "\\b"), txt[k]), TRUE)))) { keep <- c(keep, k); known <- c(known, name[k]) }
      found[[length(found) + 1]] <- list(at = at, names = known, src = src[keep], hidden = hidden, whole = src[sort(unique(c(which(grepl("_link\\s*<-", txt)), load, which(grepl("^(gc_rils|frogs|ril_data|saw_hz_pop|rils)\\s*<-", txt)))))])
    }
  found
}
packages_for <- function(used, out = "")
  c("library(tidyverse)", if (grepl("(?<![\\w.:])(specify|hypothesi[sz]e|generate|calculate|get_confidence_interval|get_ci|get_p_?value|visuali[sz]e|shade_[a-z_]+|rep_(slice_)?sample[a-z_]*|observe|t_test|t_stat|chisq_test)\\(", used, perl = TRUE)) "library(infer)", if (any(grepl("clean_names\\(", out))) "library(janitor)", if (grepl("(?<![\\w.:])(tidy|augment|glance)\\(", used, perl = TRUE)) "library(broom)")
data_chunk <- function(files, used) {
  found <- unlist(lapply(files, page_data), recursive = FALSE)
  if (!length(found)) return(NULL)
  need <- function(n) grepl(paste0("\\b", gsub(".", "\\.", n, fixed = TRUE), "\\b"), used)
  out <- character(); have <- character()
  for (h in found[order(vapply(found, `[[`, TRUE, "hidden"))]) {
    new <- setdiff(h$names[!.link(h$names)], have)
    if (length(new) && any(vapply(new, need, TRUE))) { out <- c(out, setdiff(h$src[!h$names %in% have | .link(h$names)], out)); have <- c(have, h$names) }
  }
  if (!length(out)) out <- found[[1]]$whole
  out <- c(out, made_data(files, used, have))
  pk <- packages_for(used, out)
  paste(c(pk, "", out), collapse = "\n")
}
# its QR code is named after the id of the chapter's heading, which is how print-book.lua finds it
code_qr <- function(name) paste0("code-", tolower(sub(".*\\{[^}]*#([^ }]+).*", "\\1", grep("^# ", read(sprintf("book_sections/%s.qmd", name)), value = TRUE)[1])))
# the sentence of the chapter that a link is in, as plain text
.address <- "\\(https?://(?:[^()\\s]|\\([^()\\s]*\\))+\\)"                                                 # an address can have brackets of its own: Reinforcement_(speciation)
flat <- function(s) {
  s <- gsub(paste0("!?\\[([^]]*)\\](?:", .address, "|\\([^)]*\\))"), "\\1", s, perl = TRUE)
  s <- gsub("\\[@([A-Za-z])([A-Za-z]*)([0-9]{4})[a-z]?\\]", "(\\U\\1\\E\\2 \\3)", s, perl = TRUE); s <- gsub("(?<!\\\\)@([A-Za-z])([A-Za-z]*)([0-9]{4})[a-z]?", "\\U\\1\\E\\2 (\\3)", s, perl = TRUE)
  s <- gsub("<[^>]+>|[*`$]|\\{[^}]*\\}|\\\\*@[A-Za-z0-9_:-]+|(?<![\\w(])_(?=\\w)|(?<=\\w)_(?![\\w(])", "", gsub("\\\\([\"'$])", "\\1", s), perl = TRUE)
  gsub("\\s+", " ", gsub(" ?\\([ ,;\\\\]*\\)(?!\\w)(?<![\\w]\\(\\))", "", gsub("[][]", " ", s), perl = TRUE))
}
sentence <- function(z, x) {
  i <- regexpr(z, x, fixed = TRUE); edge <- "(\\n\\s*(\\n|#[^\\n]*|```[^\\n]*|:::[^\\n]*|([-*>]|[0-9]+\\.) )|\\|(?!>))"
  a <- sub(paste0("(?s)^.*", edge), "", substr(x, max(1, i - 900), i - 1), perl = TRUE); b <- sub(paste0("(?s)", edge, ".*$"), "", substr(x, i + nchar(z), i + nchar(z) + 900), perl = TRUE)
  stop <- "(?<!\\bSt)(?<!\\bDr)(?<!\\bMr)(?<!\\be\\.g)(?<!\\bi\\.e)(?<!\\bvs)(?<!\\b[A-Z])[.?!][\")]* +(?=[A-Z\"(])"
  a <- flat(a); cut <- gregexpr(stop, a, perl = TRUE)[[1]]; if (cut[1] > 0) { n <- length(cut); a <- substring(a, cut[n] + attr(cut, "match.length")[n]) }
  b <- flat(b); cut <- regexpr(stop, b, perl = TRUE); if (cut > 0) b <- substr(b, 1, cut + attr(cut, "match.length") - 2)
  w <- flat(sub("^\\[(.*)\\]\\(.*", "\\1", z)); s <- paste0(a, w, b); if (grepl("\\\\[a-z]", s)) return("")                      # an equation
  if (nchar(s) > 280) s <- paste0(if (nchar(a) > 130) paste0("\u2026", sub("^\\S* ", "", substring(a, nchar(a) - 130))) else a, w, if (nchar(b) > 130) paste0(sub(" \\S*$", "", substr(b, 1, 130)), "\u2026") else b)
  s <- gsub(" +([,.;:)])", "\\1", trimws(sub("[\"']$", "", trimws(gsub("^([-*>#:| ]+)|:$", "", trimws(s)))))); if (nchar(s) < nchar(w) + 12) "" else s
}
# Code that would stop the chapter's R script (an error made on purpose, a pattern to fill in) gets a # in front: print/scripts.yml
.scripts <- yaml::read_yaml("print/scripts.yml")
switch_off <- function(ch, s) {
  for (i in seq_along(ch)) {
    src <- attr(tryCatch(parse(text = ch[[i]]$code, keep.source = TRUE), error = function(e) NULL), "srcref")
    hit <- Filter(function(r) grepl(.squash(s$find), .squash(as.character(r)), fixed = TRUE), src); if (!length(hit)) next
    x <- strsplit(ch[[i]]$code, "\n")[[1]]; at <- hit[[1]][1]:hit[[1]][3]; x[at] <- paste("#", x[at])
    if (!is.null(s$note)) x <- append(x, paste("#", s$note), at[1] - 1)
    ch[[i]]$code <- paste(c(s$first, x, if (!is.null(s$last)) c("", s$last)), collapse = "\n"); return(ch)
  }
  message("PAGE CHECK: nothing in code/", s$script, ".R matches \"", s$find, "\" (print/scripts.yml)"); ch
}
# Most pages of a chapter use the same data, which is loaded once, at the top of the script. The pages listed under own-data in
# print/scripts.yml make a table their own way (other plants, other columns), so their version goes in front of their code.
own_data <- function(ch, load) {
  sets <- function(code) { src <- vapply(attr(parse(text = code, keep.source = TRUE), "srcref"), function(r) paste(as.character(r), collapse = "\n"), ""); setNames(src, sub("\\s*<-(.|\n)*", "", src)) }
  now <- sets(load); from <- vapply(ch, `[[`, "", "file")
  for (f in intersect(from, sprintf("book_sections/%s.qmd", unlist(.scripts$`own-data`)))) {
    k <- match(f, from); d <- unlist(lapply(Filter(function(h) h$at < ch[[k]]$at, page_data(f)), function(h) setNames(h$src, h$names)))
    d <- d[!duplicated(names(d), fromLast = TRUE)]; d <- d[!d %in% now[!duplicated(names(now), fromLast = TRUE)]]
    ch[[k]]$code <- paste(c(d, "", ch[[k]]$code), collapse = "\n"); now <- c(now, d)
  }
  ch
}
# The chapter's code: the data, then the code printed in the chapter, then its *_script section. Also written as one R script, code/<name>.R
chapter_code <- function(name, title, files) {
  script <- grepl("_script\\.qmd$", files)
  ch <- c(unlist(lapply(files[!script], key_chunks, mode = "open"), recursive = FALSE), unlist(lapply(files[script], key_chunks), recursive = FALSE))
  for (i in seq_along(ch)) ch[[i]]$code <- gsub("\\s*\\|>\\s*tidy\\(\\)[^\n]*format_scientific[^\n]*", "", ch[[i]]$code)      # formatting for the web table
  load <- data_chunk(files, paste(vapply(ch, `[[`, "", "code"), collapse = "\n"))
  if (!length(ch) && is.null(load)) return(NULL)
  if (!is.null(load)) load <- gsub("\"../../", paste0("\"", site), load, fixed = TRUE)      # a file in the book's own folder: its address on the website
  if (!is.null(load)) ch <- own_data(ch, load)
  for (s in .scripts$`not-run`) if (s$script == name) ch <- switch_off(ch, s)
  if (any(grepl("kable\\(", vapply(ch, `[[`, "", "code")))) load <- sub("library(tidyverse)", "library(tidyverse)\nlibrary(knitr)", load, fixed = TRUE)
  for (i in seq_along(ch)) ch[[i]]$head <- sub("^(\\S+ )?[0-9]+\\.[0-9]* ", "", gsub("\\*\\*|\\s*\\{[-.#][^}]*\\}", "", gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", ch[[i]]$head)))      # "9.1 Bootstrap" or "• 9. Bootstrap" -> "Bootstrap"
  for (i in seq_along(ch)) ch[[i]]$head <- gsub("\\$", "", gsub("\\\\text\\{([^}]*)\\}", "\\1", ch[[i]]$head))      # "$SS_\\text{term}$" -> "SS_term"
  if (!is.null(load)) ch <- c(list(list(head = "Load packages and data", code = load)), ch)
  x <- paste(unlist(lapply(files[!script], read)), collapse = "\n")          # links in the text, once each
  for (d in .figs$drop) x <- gsub(paste0("(?s)```\\{r[^`]*?label:\\s*", d, "\\b.*?\n```"), "", x, perl = TRUE)      # not from dropped figures
  for (h in .figs$`drop-pictures-from`) x <- gsub(paste0("(?s)```\\{r[^`]*?", h, ".*?\n```"), "", x, perl = TRUE)
  x <- gsub("#\\| *fig-cap: *[\"']?([^\n]*)", "\n\n\\1\n\n", x)
  m <- unique(regmatches(x, gregexpr(paste0("(?<!!)\\[[^]\\[]+\\]", .address), x, perl = TRUE))[[1]])
  url <- sub(".*\\]\\((.*)\\)$", "\\1", m); txt <- if (length(m)) trimws(flat(sub("^\\[(.*?)\\]\\(https?:.*", "\\1", m, perl = TRUE))) else character()
  bare <- grepl("^(here|link|link here|data)$", txt)                                   # "available here": add the words before it
  txt[bare] <- vapply(m[bare], function(z) { i <- regexpr(z, x, fixed = TRUE); w <- strsplit(gsub("[`*_\n(]|\\s+", " ", substr(x, max(1, i - 90), i - 1)), " +")[[1]]
    trimws(paste("...", paste(utils::tail(w, 6), collapse = " "), sub("^\\[(.*)\\]\\(.*", "\\1", z))) }, "")
  said <- vapply(m, sentence, "", x = x); same <- bare & nzchar(said); txt[same] <- said[same]; said[same] <- ""
  keep <- !duplicated(url) & !grepl("drive\\.google|chatgpt|gemini\\.google|/reference/|stat\\.ethz|infer\\.(netlify|tidymodels)", url)
  said[keep][duplicated(said[keep])] <- ""                                              # links that share a sentence: once is enough
  links <- if (any(keep)) c("<ul>", sprintf("<li><a href=\"%s\">%s</a>%s</li>", esc(url[keep]), esc(txt[keep]), ifelse(nzchar(said[keep]), sprintf("<br><span class=\"said\">%s</span>", esc(said[keep])), "")), "</ul>")
  heads <- vapply(ch, function(k) gsub("`", "", k$head), ""); part <- cumsum(c(TRUE, heads[-1] != heads[-length(heads)]))          # one heading for chunks that follow each other
  block <- function(code) sprintf("<div class=\"code\"><button type=\"button\" aria-label=\"Copy the code\"></button><pre><code>%s</code></pre></div>", esc(gsub("^\n+|\n+$", "", code)))
  shown_apart <- vapply(split(ch, part), function(g) !is.null(.pipeline(g[[1]]$file)) && nzchar(g[[1]]$file), TRUE)      # the pipeline has a place of its own on the page
  body <- vapply(split(ch, part), function(g) paste0(sprintf("<h3>%s</h3>\n", esc(gsub("`", "", g[[1]]$head))), paste(vapply(g, function(k) block(k$code), ""), collapse = "\n")), "")
  address <- qr_address(code_qr(name)); dir.create("code", showWarnings = FALSE)
  rule <- function(h) paste0("\n# ", h, " ", strrep("-", max(4, 70 - nchar(h))), "\n")                                             # the same code as one R script
  writeLines(c(sprintf("# Applied Biostatistics, Chapter %s: code and data\n# %s", title, address),
    vapply(split(ch, part), function(g) paste0(rule(gsub("`", "", g[[1]]$head)), "\n", paste(vapply(g, function(k) gsub("^\n+|\n+$", "", k$code), ""), collapse = "\n\n")), "")), sprintf("code/%s.R", name))
  if (!is.null(load)) { body <- body[-1]; shown_apart <- shown_apart[-1] }
  list(load = if (!is.null(load)) block(load), code = body[!shown_apart], links = links)
}
# The section that gathers the chapter's R code (`pipelines:` in figures.yml): its words, and all of its code in one piece that runs by itself
pipeline <- function(files) {
  f <- Filter(function(f) !is.null(.pipeline(f)), files); if (!length(f)) return(NULL)
  p <- .pipeline(f); x <- read(f); top <- grep("^#{1,2} ", x)[1]; k <- key_chunks(f, "all"); heads <- vapply(k, function(z) if (z$at < c(grep("^#{2,4} ", x)[grep("^#{2,4} ", x) > top], length(x))[1]) "Load packages and data" else gsub("[`*]", "", z$head), "")
  title <- trimws(sub("\\{.*", "", sub("^#+ +([0-9.]+ )?", "", x[top]))); part <- cumsum(c(TRUE, heads[-1] != heads[-length(heads)])); one <- length(unique(part)) == 1
  code <- paste(vapply(split(k, part), function(g) paste(c(if (!one) paste("#", heads[match(g[[1]]$at, vapply(k, `[[`, 0, "at"))]), vapply(g, function(z) z$code, "")), collapse = "\n\n"), ""), collapse = "\n\n\n")
  need <- Filter(function(l) { at <- regexpr(l, code, fixed = TRUE); l %in% packages_for(if (at > 0) substr(code, 1, at - 1) else code) }, packages_for(code))      # not loaded before they are used
  if (grepl("(?m)^library\\((tidyverse|dplyr)\\)", code, perl = TRUE)) need <- setdiff(need, "library(tidyverse)")
  start <- "# Load packages and data\n\n"; code <- if (startsWith(code, start)) paste0(start, paste(c(need, substring(code, nchar(start) + 1)), collapse = "\n")) else paste(c(need, if (length(need)) "", code), collapse = "\n")
  code <- strsplit(code, "\n")[[1]]; code <- code[!(grepl("^library\\(", code) & duplicated(sub("\\).*", "", code)))]      # each package once
  list(name = p$name, file = f, title = title, words = from_here(sub("^#{1,6} +(.*?)\\s*(\\{[^}]*\\})?\\s*$", "**\\1**", .pipeline_words(x[-seq_len(top)], p), perl = TRUE), f), code = gsub("\n{4,}", "\n\n\n", paste(code, collapse = "\n")))
}
# a chapter's files in print order, then any script section
order_files <- function(p) {
  all <- chapter_files(p[1]); printed <- readLines("_quarto-print.yml"); printed <- trimws(sub("^\\s*-\\s*", "", grep("^\\s*- .*book_sections/.*\\.qmd", printed, value = TRUE)))
  all <- unique(c(intersect(printed, all), all)); all[!grepl("(_summary|summarizing_summaries|summarizing_associations_I+)\\.qmd$", all)]      # summaries hold practice answers
}
chapters <- lapply(strsplit(readLines("print/chapters.txt"), "\t"), function(p) {
  qmd <- chapter_files(p[1])
  list(name = p[1], title = p[2], files = order_files(p), all = c(qmd, if (p[1] == "getting_started") "book_sections/intro2r_index.qmd"),      # the Section I opening prints before chapter 1
       letters = stats::na.omit(.qr_letters[c(p[1], p[3])])[1])                                       # what its QR codes start with
})

# ---- what goes on the page ----
# the chunk (or raw HTML) of the chapter that shows a picture, video or plot: its caption and description
shown <- function(files, find) {
  field <- function(b, k) { v <- grep(paste0("^#\\| *", k, ":"), b, value = TRUE)[1]; if (is.na(v)) return(""); v <- trimws(sub("^#\\| *[a-z-]+: *", "", v))
    if (grepl("^['\"]", v)) tryCatch(yaml::yaml.load(v), error = function(e) gsub("^['\"]|['\"]$", "", v)) else v }
  first <- NULL                                                  # the first place with a caption, or else the first place
  for (f in files) {
    x <- read(f); at <- which(vapply(x, function(l) grepl(find, l, fixed = TRUE) && !grepl("^#\\| *fig-(cap|alt)", l), TRUE)); if (!length(at)) next
    shows <- grep("include_|<iframe|<video|<audio|label:", x[at]); if (length(shows)) at <- at[shows]      # not the code that drew it
    a <- at[1]; open <- max(c(0, grep("^```\\{", x[1:a]))); shut <- max(c(0, grep("^```\\s*$", x[1:a]))); h <- which(grepl("^#{1,5} ", x[1:a]) & cumsum(grepl("^ *```", x[1:a])) %% 2 == 0); h <- if (length(h)) x[max(h)] else x[grep("^# ", x)[1]]
    b <- if (open > shut) x[open:a] else character(); cap <- field(b, "fig-cap")
    if (!nzchar(cap) && length(z <- grep("<figcaption>", x[a:min(length(x), a + 12)]))) cap <- trimws(paste(x[(a + z[1]):(a + grep("</figcaption>", x[a:min(length(x), a + 20)])[1] - 2)], collapse = " "))
    it <- list(file = f, cap = gsub("\U0001F33F", "", cap), alt = field(b, "fig-alt"), head = gsub("\\s*\\{[^}]*\\}\\s*$|^#+ *([0-9]+[.][0-9]+ +)?|[*`]", "", h))
    if (nzchar(cap)) return(it); if (is.null(first)) first <- it
  }
  first
}
questions <- function(files) {                                   # where the chapter's practice questions are
  for (f in files) { h <- grep("^#{1,4} .*practice[-_ ]questions.*\\{#", read(f), ignore.case = TRUE, value = TRUE); if (length(h)) return(sprintf("../%s#%s", sub("\\.qmd$", ".html", f), sub(".*\\{#([^ }]+).*", "\\1", h[1]))) }
  NULL
}
# links in words copied from a chapter: to other places in the book, and from the folder of this page
from_here <- function(x, f) {
  for (id in unique(unlist(regmatches(x, gregexpr("(?<=\\]\\(#)[A-Za-z0-9_.-]+(?=\\))", x, perl = TRUE))))) { p <- ids$page[match(id, ids$id)]; if (!is.na(p)) x <- gsub(paste0("](#", id, ")"), sprintf("](../%s#%s)", p, id), x, fixed = TRUE) }
  x <- gsub("@(fig-[A-Za-z0-9_-]+)", sprintf("[the figure in the chapter](../%s#\\1)", sub("\\.qmd$", ".html", f)), x)
  gsub(if (dirname(f) == "book_sections") "](../" else "](../../", "](../", x, fixed = TRUE)
}
resources <- function(files) {                                   # the "Additional resources" section, as written
  for (f in rev(files)) {
    x <- read(f); at <- grep("^#+ .*additional resources", x, ignore.case = TRUE); if (!length(at)) next
    level <- nchar(sub("^(#+).*", "\\1", x[at[1]])); h <- grep(sprintf("^#{1,%d} ", level), x); end <- c(h[h > at[1]] - 1, length(x))[1]
    part <- x[seq(at[1] + 1, length.out = end - at[1])]
    chunk <- cumsum(grepl("^ *```", part)); part <- part[chunk %% 2 == 0 & !grepl("^ *```", part)]
    part <- gsub("^\\s*:{3,}.*$", "", part)                       # the coloured box around it
    part <- part[!grepl("^\\s*(-{3,}|\\.)\\s*$", part)]; h <- grep("^#+ ", part)                                       # rules, and headings with nothing left under them
    bare <- h[vapply(h, function(i) !any(nzchar(trimws(part[seq_len(length(part)) > i & seq_len(length(part)) < c(h[h > i], length(part) + 1)[1]]))), TRUE)]; if (length(bare)) part <- part[-bare]
    return(from_here(sub("^#+ ", "#### ", part), f))
  }
  character()
}
# Markdown to HTML, all at once (starting pandoc is the slow part); citations become (Author, year)
to_html <- function(pieces) {
  if (!length(pieces)) return(pieces)
  md <- tempfile(fileext = ".md"); out <- tempfile(fileext = ".html")
  writeLines(unlist(lapply(seq_along(pieces), function(i) c(sprintf("::::::: {#piece%d}", i), pieces[[i]], "", ":::::::", ""))), md, useBytes = TRUE)
  quarto <- c(file.path(Sys.getenv("QUARTO_BIN_PATH", "."), c("quarto", "quarto.exe")), Sys.which("quarto")); quarto <- quarto[nzchar(quarto) & file.exists(quarto) & !dir.exists(quarto)][1]
  tool <- if (is.na(quarto)) c(Sys.which("pandoc"), character()) else c(quarto, "pandoc")
  bib <- as.vector(rbind("--bibliography", grep("\\.bib$", yaml::read_yaml("_quarto-print.yml")$bibliography, value = TRUE)))
  ok <- system2(tool[1], c(tool[-1], shQuote(md), "-f", "markdown-implicit_figures", "-t", "html", "--mathml", "--citeproc", bib, "--csl", "assets/apa-single-spaced.csl", "-M", "suppress-bibliography=true", "--wrap=none", "-o", shQuote(out)))
  if (ok != 0) stop("chapter_pages.R: pandoc stopped")
  h <- paste(readLines(out, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  vapply(seq_along(pieces), function(i) { a <- regexpr(sprintf("<div id=\"piece%d\">", i), h, fixed = TRUE); b <- regexpr(sprintf("<div id=\"piece%d\">", i + 1), h, fixed = TRUE)
    t <- trimws(substr(h, a + attr(a, "match.length"), if (b > 0) b - 1 else nchar(h))); trimws(sub("</div>\\s*$", "", t)) }, "")
}
one_line <- function(h) sub("^<p>(.*)</p>$", "\\1", h)
youtube <- function(id, title) sprintf("<div class=\"video\"><iframe src=\"https://www.youtube-nocookie.com/embed/%s\" title=\"%s\" loading=\"lazy\" allow=\"encrypted-media; picture-in-picture; fullscreen\" allowfullscreen referrerpolicy=\"strict-origin-when-cross-origin\"></iframe></div>", id, title)
plain <- function(x) gsub("\"", "&quot;", esc(gsub("[*`]", "", gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", gsub("\\\"", "\"", x, fixed = TRUE)))))
size <- function(f) {                                            # width and height, so the page doesn't jump as pictures load (read from the start of the file: big animations are slow to open)
  b <- as.integer(readBin(f, "raw", 24)); n <- function(k, big = TRUE) sum(b[k] * 256^(if (big) rev(seq_along(k)) - 1 else seq_along(k) - 1))
  d <- if (identical(b[1:3], c(71L, 73L, 70L))) c(n(7:8, FALSE), n(9:10, FALSE)) else if (identical(b[2:4], c(80L, 78L, 71L))) c(n(17:20), n(21:24)) else { i <- magick::image_info(magick::image_read(f)); c(i$width[1], i$height[1]) }
  sprintf(" width=\"%d\" height=\"%d\"", as.integer(d[1]), as.integer(d[2]))
}
local_path <- function(u) utils::URLdecode(sub(site, "", u, fixed = TRUE))
here_link <- function(u) if (startsWith(u, site)) paste0("../", substring(u, nchar(site) + 1)) else u

# ---- the QR codes inside a chapter: which chapter, which section of the page, and what is there ----
.names <- function() utils::read.delim("print/qr/names.tsv", header = FALSE, colClasses = "character", quote = "", col.names = c("slug", "name"))
.links <- function() { l <- strsplit(read("print/qr/links.tsv"), "\t"); l <- l[lengths(l) >= 3]; l <- l[!duplicated(vapply(l, `[`, "", 1), fromLast = TRUE)]; stats::setNames(l, vapply(l, `[`, "", 1)) }
page_items <- function() {
  n <- .names(); l <- .links(); n <- n[n$slug %in% names(l) & !grepl("^(code|practice|pipeline)-", n$slug), ]
  run <- yaml::read_yaml("print/run-boxes.yml"); web <- .figs$`web-only`
  lapply(seq_len(nrow(n)), function(i) {
    slug <- n$slug[i]; target <- l[[slug]][2]; kind <- sub("-.*", "", slug); r <- Filter(function(b) b$qr == slug, run); w <- Filter(function(b) b$name == slug, web)
    find <- if (length(r)) r[[1]]$from else if (length(w)) w[[1]]$find else if (grepl("youtube|vimeo", target)) sub(".*[=/]", "", target)
            else if (grepl("#fig-", target)) sub(".*#", "", target) else if (startsWith(target, site) && !grepl("\\.html", target)) basename(local_path(target)) else if (slug == "plot-ggplotly") "ggplotly(big_plot)" else target
    letters <- sub("q?[0-9]*$", "", n$name[i]); maybe <- Filter(function(ch) identical(unname(ch$letters), letters), chapters)
    files <- if (length(r)) function(ch) intersect(ch$all, paste0("book_sections/", r[[1]]$`in`, ".qmd")) else function(ch) ch$all
    found <- lapply(maybe, function(ch) shown(files(ch), find)); at <- which(!vapply(found, is.null, TRUE))[1]
    if (is.na(at)) { message("QR CHECK: can't tell which chapter has ", n$name[i], " (", slug, "): it opens ", target); return(NULL) }
    if (length(w) && !nzchar(found[[at]]$cap) && !is.null(w[[1]]$caption)) found[[at]]$cap <- w[[1]]$caption
    if (length(r)) found[[at]]$head <- yaml::yaml.load(sub("^title: ", "", grep("^title: ", read(sprintf("print/run/%s.qmd", r[[1]]$page)), value = TRUE)[1]))      # the box's own title
    list(slug = slug, name = n$name[i], kind = kind, target = target, label = l[[slug]][3], chapter = maybe[[at]]$name, text = found[[at]], page = if (length(r)) r[[1]]$page)
  })
}
WATCH <- c("animation", "video", "listen")

chapter_pages <- function() {
  ids <<- utils::read.delim("print/ids.tsv", header = FALSE, quote = "", col.names = c("id", "page")); top <- yaml::read_yaml("print/chapter-pages.yml")
  sets <- yaml::read_yaml("scripts/datasets.yml"); items <- Filter(Negate(is.null), page_items()); titles <- stats::setNames(vapply(chapters, `[[`, "", "title"), vapply(chapters, `[[`, "", "name"))
  pages <- lapply(chapters, function(ch) {
    t <- top[[ch$name]]; s <- if (!is.null(t)) shown(ch$all, if (is.null(t$video)) t$picture else t$video)
    if (!is.null(t) && is.null(s) && is.null(t$caption)) message("PAGE CHECK: ", ch$name, " has no ", c(t$picture, t$video)[1], " (print/chapter-pages.yml)")
    x <- paste(unlist(lapply(ch$all, read)), collapse = "\n")
    c(ch, list(top = t, shown = s, cap = if (is.null(t)) "" else paste(c(if (!is.null(t$context)) paste0("**", t$context, "**"), if (!is.null(t$caption)) t$caption else if (!is.null(s)) from_here(s$cap, s$file)), collapse = " "), items = Filter(function(i) i$chapter == ch$name, items),
      sets = Filter(function(d) any(vapply(c(d$url, unlist(d$also)), grepl, TRUE, x = x, fixed = TRUE)), sets), resources = resources(ch$all), code = chapter_code(ch$name, ch$title, ch$files), pipe = pipeline(ch$files)))
  })
  # everything written in Markdown, turned into HTML together
  words <- to_html(c(lapply(pages, `[[`, "cap"), lapply(pages, `[[`, "resources"), lapply(items, function(i) from_here(i$text$cap, i$text$file)), lapply(items, function(i) gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", i$text$head)), lapply(pages, function(p) p$pipe$words)))
  n <- length(pages); k <- length(items); for (i in seq_len(n)) if (!is.null(pages[[i]]$pipe)) pages[[i]]$pipe$words <- words[2 * n + 2 * k + i]
  for (i in seq_len(n)) { pages[[i]]$cap <- one_line(words[i]); pages[[i]]$resources <- words[n + i] }
  caps <- stats::setNames(one_line(words[2 * n + seq_len(k)]), vapply(items, `[[`, "", "name")); heads <- stats::setNames(one_line(words[2 * n + k + seq_len(k)]), names(caps))

  figure <- function(id, media, cap, class = "") paste0("<figure", if (nzchar(id)) sprintf(" id=\"%s\"", id), if (nzchar(class)) sprintf(" class=\"%s\"", class), ">\n", media, if (nzchar(cap)) sprintf("\n<figcaption>%s</figcaption>", cap), "\n</figure>")
  watch <- function(i) {
    alt <- plain(i$text$alt); u <- i$target; f <- local_path(u)
    figure(i$name, if (grepl("youtube", u)) youtube(sub(".*[=/]", "", u), plain(i$text$head)) else if (grepl("vimeo", u)) sprintf("<div class=\"video\"><iframe src=\"%s\" title=\"%s\" loading=\"lazy\" allowfullscreen></iframe></div>", u, plain(i$text$head))
      else if (grepl("\\.mp4$", u)) sprintf("<video controls preload=\"metadata\" src=\"%s\"></video>", here_link(u)) else if (grepl("\\.mp3$", u)) sprintf("<audio controls preload=\"metadata\" src=\"%s\"></audio>", here_link(u))
      else if (grepl("\\.html#", u)) sprintf("<p><a class=\"button\" href=\"%s\">%s</a></p>", here_link(u), esc(i$label))      # it plays in the chapter
      else sprintf("<img src=\"%s\" alt=\"%s\" loading=\"lazy\"%s>", here_link(u), alt, if (file.exists(f)) size(f) else ""), caps[[i$name]])
  }
  try <- function(i) if (!is.null(i$page)) sprintf("<details class=\"rbox\" id=\"%s\"><summary>Run it: %s</summary>\n<iframe data-src=\"../run/%s.html\" title=\"%s\"></iframe></details>", i$name, heads[[i$name]], i$page, plain(i$text$head))
    else sprintf("<div class=\"open\" id=\"%s\"><h3>%s</h3>\n%s<p><a class=\"button\" href=\"%s\">%s</a></p></div>", i$name, heads[[i$name]], if (nzchar(caps[[i$name]])) sprintf("<p>%s</p>\n", caps[[i$name]]) else "", here_link(i$target), esc(if (i$label == "See online") "Open it" else i$label))

  template <- readLines("print/chapter-page.html", encoding = "UTF-8"); where <- character(); l <- .links()
  for (p in pages) {
    lead <- p$top$video; w <- Filter(function(i) i$kind %in% WATCH, p$items); same <- vapply(w, function(i) !is.null(lead) && endsWith(i$target, lead), TRUE)
    media <- if (is.null(p$top)) "" else if (!is.null(lead)) youtube(lead, plain(if (nzchar(p$cap)) gsub("<[^>]+>", "", p$cap) else "Video")) else {
      own <- if (grepl("^https?:", p$top$picture)) p$top$picture else paste0("../figs/", p$top$picture); o <- p$top$original; src <- if (is.null(o)) own else o; file <- if (startsWith(src, "../")) sub("^\\.\\./", "", src) else file.path("code", src)
      sprintf("<img src=\"%s\" alt=\"%s\"%s%s>", src, plain(p$shown$alt), if (file.exists(file)) size(file) else "", if (!is.null(o) && o != own) sprintf(" onerror=\"this.onerror=null;this.src='%s'\"", own) else "")
    }
    practice <- questions(p$all)
    data <- c(vapply(p$sets, function(d) sprintf("<div class=\"set\" data-file=\"%s\"><b>%s</b></div>", d$name, esc(d$title)), ""), p$code$load,
      sprintf("<p class=\"get\"><b>The chapter&rsquo;s R code:</b> <a href=\"%s.R\" download>Download %s.R</a></p>", p$name, p$name), if (length(p$code$code)) c("<details class=\"all-code\"><summary>Look at the code</summary>", p$code$code, "</details>"))
    part <- list(data = c("Data and code", data),
      pipeline = if (!is.null(p$pipe)) c(esc(p$pipe$title), p$pipe$words, sprintf("<p class=\"get\"><a href=\"../%s\">Read this section in the book</a>, with its results</p>", sub("\\.qmd$", ".html", p$pipe$file)), sprintf("<div class=\"code\"><button type=\"button\" aria-label=\"Copy the code\"></button><pre><code>%s</code></pre></div>", esc(p$pipe$code))),
      watch = c("Animations and videos", vapply(w[!same], watch, "")), try = c("Try it", vapply(Filter(function(i) !i$kind %in% WATCH, p$items), try, "")),
      resources = c("Resources", p$resources[nzchar(p$resources)], if (length(p$code$links)) c("<details><summary>Every link in the chapter</summary>", p$code$links, "</details>")),
      questions = c("Practice questions", if (!is.null(practice)) sprintf("<p><a class=\"button\" href=\"%s\">Answer them in the book</a></p>", practice)))
    part <- part[lengths(part) > 1]
    if ("watch" %in% names(part) && all(vapply(w[!same], `[[`, "", "kind") == "listen")) part$watch[1] <- "Listen"
    body <- c(if (nzchar(media)) figure(if (any(same)) w[same][[1]]$name else "", media, p$cap, "lead"), unlist(lapply(names(part), function(k) c(sprintf("<section id=\"%s\">\n<h2>%s</h2>", k, part[[k]][1]), part[[k]][-1], "</section>"))))
    jump <- paste(sprintf("<a href=\"#%s\">%s</a>", names(part), vapply(part, `[`, "", 1)), collapse = " ")
    html <- template; for (v in list(c("{title}", esc(p$title)), c("{name}", p$name), c("{address}", sub("^https://", "", qr_address(code_qr(p$name)))), c("{jump}", jump), c("{body}", paste(body, collapse = "\n")))) html <- vapply(strsplit(paste0(html, " "), v[1], fixed = TRUE), function(z) sub(" $", "", paste(z, collapse = v[2])), "")
    writeLines(html, sprintf("code/%s.html", p$name), useBytes = TRUE)
    for (i in p$items) where[i$slug] <- sprintf("%scode/%s.html#%s", site, p$name, i$name)
    if (!is.null(p$pipe)) where[p$pipe$name] <- sprintf("%scode/%s.html#pipeline", site, p$name)
  }
  where                                                          # QR code -> its place on the chapter's page
}
