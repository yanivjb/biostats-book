# Print-edition helpers. Loaded only for --profile print (see _environment-print).
# Everything here changes how things are *shown* in the PDF; the chapters are untouched.
if (!isTRUE(l10n_info()$`UTF-8`)) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))      # so dashes and ± survive
PRINT_ROOT <- normalizePath(getwd())
PRINT_SITE <- "https://yanivjb.github.io/biostats-book/"

source(file.path(PRINT_ROOT, "print/_figures.R")); source(file.path(PRINT_ROOT, "print/_stamp_qr.R"))
# Interactive (webR) chunks listed in code-and-tables.yml run as ordinary R chunks in print, so their results can be printed.
local({
  p <- knitr::all_patterns
  p$md$chunk.begin <- "^[\t >]*```+\\s*\\{((webr-r|[a-zA-Z0-9_]+)( *[ ,].*)?)\\}\\s*$"
  utils::assignInNamespace("all_patterns", p, "knitr")
  options(knitr.duplicate.label = "allow")
  if (requireNamespace("tufte", quietly = TRUE)) utils::assignInNamespace("quote_footer", function(text) text, "tufte")   # print-book.lua sets the name under a quote
})
.print_pending <- character()

# a chapter's pages, in the web book's order
chapter_files <- function(id) {
  main <- sprintf("book_sections/%s.qmd", id); web <- yaml::read_yaml(file.path(PRINT_ROOT, "_quarto-web.yml"))$book$chapters
  c(main, unlist(Filter(function(x) is.list(x) && identical(x$part, main), web)[[1]]$chapters))
}
rel_from_here <- function(path) as.character(fs::path_rel(path, getwd()))

# Every QR code has a short name (print/qr/names.tsv) and the address q/<name>/ on the website, which forwards to the page.
# A name never changes once it is printed. A new code gets the chapter's letters and the next number.
.qr_letters <- c(intro2r_index = "get", getting_started = "get", intro_to_ggplot = "ggp", reproducible_science = "rep", data_in_R = "dat", univariate_summaries = "sum", associations_II = "asc", associations_I = "asc", associations = "asc", sampling = "sam", uncertainty = "unc", nhst = "nhs", shuffling = "shu", study_design = "des", linear_models = "lin", normal = "nor", t = "t", two_ts = "2t", f = "f", anova = "aov",
                 regression = "reg", multiple_regression = "mul", interactions = "int")
qr_name <- function(slug) {
  f <- file.path(PRINT_ROOT, "print/qr/names.tsv"); n <- utils::read.delim(f, header = FALSE, colClasses = "character", quote = "")
  if (slug %in% n$V1) return(n$V2[match(slug, n$V1)])
  here <- c(tryCatch(knitr::current_input(dir = TRUE), error = function(e) NULL), slug); at <- names(.qr_letters)[vapply(names(.qr_letters), function(k) any(grepl(paste0("(/|-)", k, "(/|\\.|$)"), here, ignore.case = TRUE)), TRUE)]
  p <- if (length(at)) .qr_letters[[at[1]]] else "x"; k <- 1; while (paste0(p, k) %in% n$V2) k <- k + 1
  id <- paste0(p, k)
  if (grepl("^practice-", slug)) { id <- paste0(p, "q"); k <- 2; while (id %in% n$V2) { id <- paste0(p, "q", k); k <- k + 1 } }
  cat(slug, "\t", id, "\n", sep = "", file = f, append = TRUE); message("QR CHECK: new code ", id, " for ", slug, " (print/qr/names.tsv)"); id
}
qr_address <- function(slug) paste0(PRINT_SITE, "q/", qr_name(slug))
.qr_word <- c(code = "Digital resources", animation = "Watch", video = "Watch", listen = "Listen", app = "Try it", plot = "Try it", demo = "Try it", run = "Run it", try = "Run it", practice = "Practice", pipeline = "R code", lineup = "Answer", form = "Answer", link = "Look")
qr_file <- function(slug, target, label) {
  target <- sub("^https://www\\.youtube\\.com/embed/([A-Za-z0-9_-]+).*", "https://www.youtube.com/watch?v=\\1", target)      # an embed address doesn't always play when opened by itself
  dir.create(file.path(PRINT_ROOT, "print/qr"), showWarnings = FALSE, recursive = TRUE)
  f <- file.path(PRINT_ROOT, "print/qr", paste0(slug, ".svg"))
  if (!file.exists(f)) { word <- .qr_word[sub("-.*", "", slug)]; stamp_qr(qr_address(slug), if (is.na(word)) "Look" else word, qr_name(slug), f) }
  links <- file.path(PRINT_ROOT, "print/qr/links.tsv")
  row <- paste(slug, target, label, sep = "\t")
  if (!file.exists(links) || !row %in% readLines(links, warn = FALSE)) cat(row, "\n", sep = "", file = links, append = TRUE)
  f
}
qr_note <- function(slug, target, label) {
  f <- rel_from_here(qr_file(slug, target, label))
  paste0("\n\n::: {.qr-note}\n![](", f, "){width=0.95in}\n\n", label, "\n:::\n\n")
}
# A section that gathers a chapter's R code (`pipelines:` in figures.yml): the words that come before the code
.pipeline <- function(file) { if (is.null(file)) return(); p <- Filter(function(p) p$`in` == sub("\\..*$", "", basename(file)), .figs$pipelines); if (length(p)) p[[1]] }
.pipeline_words <- function(x, p) {
  fence <- grepl("^\\s*(```|~~~)", x); x <- x[!(cumsum(fence) %% 2 == 1 | fence)]
  rule <- which(grepl("^---\\s*$", x)); set <- rule[grepl("^[A-Za-z_-]+:", x[rule + 1])][1]; if (!is.na(set)) x[set:rule[rule > set][1]] <- ""      # settings for the web page
  if (!is.null(p$from)) { k <- which(startsWith(x, p$from))[1]; if (is.na(k)) message("PRINT CHECK: `pipelines:` in figures.yml, text not found in ", p$`in`, ": ", p$from) else x <- x[seq_len(k - 1)] }
  open <- grepl("^\\s*:{3,}\\s*[^: ]", x); d <- cumsum(open - grepl("^\\s*:{3,}\\s*$", x)); gone <- rep(FALSE, length(x))
  for (i in which(open)) { j <- which(seq_along(x) > i & d < d[i])[1]; if (!is.na(j) && any(grepl("\\.motivation|Alternative formats|^:+ *aside", x[i:j]))) gone[i:j] <- TRUE }      # its goals, videos and recordings
  head <- grepl("^#{1,6} ", x) & d == 0                                                                                              # headings with nothing left under them
  x[!gone & !head & !grepl("^\\s*(-{3,}|\\*{3,})\\s*$", x)]
}
.slug <- function(x) gsub("(^-|-$)", "", gsub("[^a-z0-9]+", "-", tolower(x)))

# Images: animated GIFs become one still frame plus a QR code to the animation.
include_graphics <- function(path, ...) {
  if (!is.null(.pipeline(knitr::current_input()))) return(invisible())
  if (length(path) == 1 && grepl("\\.mp4$", path, ignore.case = TRUE)) {              # a video file: a QR code, no picture
    at <- fs::path_rel(normalizePath(path), PRINT_ROOT)
    note <- qr_note(paste0("video-", substr(.slug(tools::file_path_sans_ext(basename(path))), 1, 24)), paste0(PRINT_SITE, utils::URLencode(at)), "Watch the video")
    .print_pending <<- c(.print_pending, sub("{.qr-note}", sprintf("{.qr-note .qr-next for=\"%s\"}", knitr::opts_current$get("label")), note, fixed = TRUE))      # its number goes under the code
    return(invisible(NULL))
  }
  if (length(path) == 1 && grepl("^https?://.*\\.gif$", path, ignore.case = TRUE)) {   # an animation on another site: a still if it can be fetched, and a QR code to the site
    url <- path; path <- .fetch_picture(url); id <- .slug(tools::file_path_sans_ext(basename(url)))
    .print_pending <<- c(.print_pending, qr_note(paste0("animation-", id), url, "Watch the animation"))
    if (grepl("missing-", path)) return(invisible(NULL))
    g <- magick::image_read(path); k <- .figs$`gif-frame`[[tools::file_path_sans_ext(basename(url))]]; if (is.null(k)) k <- ceiling(0.9 * length(g))
    still <- file.path(PRINT_ROOT, "print/pictures", paste0("still-", id, ".png")); magick::image_write(magick::image_flatten(g[k]), still, format = "png"); path <- rel_from_here(still)
  }
  if (length(path) == 1 && grepl("\\.gif$", path, ignore.case = TRUE)) {
    src <- normalizePath(path); id <- tools::file_path_sans_ext(basename(src))
    still <- file.path(PRINT_ROOT, "print/stills", paste0(id, ".png"))
    if (!file.exists(still)) {
      dir.create(dirname(still), showWarnings = FALSE, recursive = TRUE)
      g <- magick::image_read(src)
      k <- .figs$`gif-frame`[[id]]; if (is.null(k)) k <- ceiling(0.9 * length(g))
      magick::image_write(magick::image_flatten(g[k]), still, format = "png")
    }
    .print_pending <<- c(.print_pending, qr_note(paste0("animation-", .slug(id)),
      paste0(PRINT_SITE, fs::path_rel(src, PRINT_ROOT)), "Watch the animation"))
    path <- rel_from_here(still)
  }
  if (length(path) == 1 && grepl("^https?://", path)) path <- .fetch_picture(path)
  cut <- .figs$`crop-top`[[knitr::opts_current$get("label")]]                # a title drawn into the picture: the caption says it
  if (length(path) == 1 && !is.null(cut)) {
    f <- file.path(PRINT_ROOT, "print/pictures", paste0("cropped-", sub("\\..*$", ".png", basename(path))))
    dir.create(dirname(f), showWarnings = FALSE, recursive = TRUE)
    g <- magick::image_read(path); i <- magick::image_info(g)
    magick::image_write(magick::image_crop(g, sprintf("%dx%d+0+%d", i$width, i$height - cut, cut), repage = TRUE), f, format = "png")
    path <- rel_from_here(f)
  }
  knitr::include_graphics(path, ...)
}
# A picture that lives on another site: keep a copy, because the PDF needs a file
.fetch_picture <- function(url) {
  dir.create(file.path(PRINT_ROOT, "print/pictures"), showWarnings = FALSE, recursive = TRUE)
  f <- file.path(PRINT_ROOT, "print/pictures", gsub("[^A-Za-z0-9._-]+", "-", utils::URLdecode(sub("\\?.*$", "", basename(url)))))
  if (!file.exists(f)) {
    ok <- tryCatch(suppressWarnings(utils::download.file(url, f, mode = "wb", quiet = TRUE)) == 0, error = function(e) FALSE)
    if (!ok || !file.exists(f) || file.size(f) == 0) {
      unlink(f); cat("PICTURE CHECK: could not download ", url, "\n", sep = "", file = stderr())
      f <- file.path(PRINT_ROOT, "print/pictures", paste0("missing-", tools::file_path_sans_ext(basename(f)), ".svg"))
      writeLines(sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 540 230"><rect x="1" y="1" width="538" height="228" fill="#f7f7f5" stroke="#9a9a9a" stroke-dasharray="6 5"/><text x="270" y="108" font-family="Source Sans 3" font-size="16" fill="#555" text-anchor="middle">This picture is on another website and was not downloaded:</text><text x="270" y="134" font-family="Source Sans 3" font-size="14" fill="#555" text-anchor="middle">%s</text></svg>', sub("^https?://([^/]+)/.*$", "\\1", url)), f)
    }
  }
  rel_from_here(f)
}
# Web apps and videos: a QR code beside the text, no screenshot.
include_app <- function(url, ...) {
  .print_pending <<- c(.print_pending, qr_note(paste0("app-", .slug(sub("^https?://([^/]+).*/([^/]+)$", "\\1-\\2", url))), url, "Try the web app"))
  invisible(NULL)
}
include_url <- function(url, ...) {
  video <- grepl("youtu|vimeo", url)
  if (sub("\\?.*", "", basename(url)) %in% .figs$`skip-video`) return(invisible(NULL))
  .print_pending <<- c(.print_pending, qr_note(paste0(if (video) "video-" else "link-", .slug(basename(url))), url, if (video) "Watch the video" else "See online"))
  invisible(NULL)
}
# A sound clip: a QR code beside the text
include_audio <- function(path, label = "Listen to the clip") {
  .print_pending <<- c(.print_pending, qr_note(paste0("listen-", .slug(tools::file_path_sans_ext(basename(path)))),
    paste0(PRINT_SITE, sub("^(\\.\\./)+", "", path)), label))
  invisible(NULL)
}
# Interactive plots (plotly) print as the plain plot, with a QR code to the live one
ggplotly <- function(p = ggplot2::last_plot(), ...) {
  if (!is.null(.cur$qr)) return(p)                                       # the plan gives its QR code
  lab <- knitr::opts_current$get("label"); page <- sub("\\..*$", ".html", sub(".*/book_sections/", "book_sections/", file.path(getwd(), knitr::current_input())))
  .print_pending <<- c(.print_pending, qr_note(paste0("plot-", .slug(sub("^fig-", "", lab))), paste0(PRINT_SITE, page, "#", lab), "Try the live plot"))
  p
}
layout <- function(p, ...) if (inherits(p, "ggplot")) p else graphics::layout(p, ...)
# What to print for each chunk (print/code-and-tables.yml)
.plan <- yaml::read_yaml(file.path(PRINT_ROOT, "print/code-and-tables.yml"))
.squash <- function(x) gsub("\\s", "", paste(sub("(^|\\s)#[^\"']*$", "", x), collapse = ""))
.webr_now <- FALSE
.plan_for <- function(file, code) {
  path <- sub("\\.[^/]*$", "", sub("^.*book_sections/", "", if (grepl("/", file)) file else file.path(getwd(), file)))      # "mean", or "linear_models/mean" where two files share a name
  file <- basename(path); raw <- paste(code, collapse = "\n"); code <- .squash(code)
  if (!nzchar(trimws(raw))) { for (e in .plan) if (e$`in` %in% c(file, path) && isTRUE(e$empty)) return(e); return(NULL) }      # a web console with nothing in it
  hit <- function(find) if (nzchar(.squash(find))) grepl(.squash(find), code, fixed = TRUE) else grepl(find, raw, fixed = TRUE)     # a chunk of comments only
  for (e in .plan) if (e$`in` %in% c(file, path) && !is.null(e$find) && hit(e$find) && (!isTRUE(e$webr) || .webr_now)) {
    if (!is.null(e$`same-as`)) for (o in .plan) if (o$`in` %in% c(file, path) && identical(o$find, e$`same-as`)) return(o)
    return(e)
  }
  for (e in .plan) if (e$`in` %in% c(file, path) && isTRUE(e$rest)) return(e)      # every other chunk the page shows
  NULL
}
.excerpt <- function(e, code) {
  code <- unlist(strsplit(as.character(code), "\n"))
  i <- grep(e$from, code, fixed = TRUE)[1]; j <- i - 1 + grep(e$to, code[i:length(code)], fixed = TRUE)[1]
  x <- code[i:j]; x <- substring(x, min(nchar(sub("\\S.*$", "", x[nzchar(trimws(x))]))) + 1)
  x[length(x)] <- sub("\\s*(\\+|\\|>)\\s*(#.*)?$", "", x[length(x)])          # so the excerpt can be run
  x
}
source(file.path(PRINT_ROOT, "print/_tables.R"))
# Quiz functions: questions live in the activity book; a blank in the text stays a blank
mcq <- longmcq <- torf <- function(...) ""
fitb <- function(...) "\\_\\_\\_\\_\\_\\_"
# text behind a "show" button on the web is simply shown; the button's label becomes a small heading
hide <- function(label = "", ...) if (grepl("^Show ", label)) paste0("**", sub("^Show (the)", "The", label), "**") else ""
unhide <- function(...) ""

# keep the helpers alive if a chapter clears its workspace with rm(list = ls())
.print_fns <- mget(c("include_graphics", "include_app", "include_url", "ggplotly", "layout", "datatable", "kable", "gt", "opt_css", "opt_table_font", "tab_options", "kbl", "kable_styling", "kable_classic", "kable_paper", "mcq", "longmcq",
                     "fitb", "torf", "hide", "unhide", "rel_from_here", "qr_file", "qr_name", "qr_address", "stamp_qr", "qr_note", "include_audio", "PRINT_ROOT", "PRINT_SITE"))
.restore_helpers <- function() for (n in names(.print_fns))
  if (!exists(n, envir = globalenv(), inherits = FALSE)) assign(n, .print_fns[[n]], envir = globalenv())

# A call too long for the line continues under its first argument
.break_call <- function(l, max) {
  indent <- sub("\\S.*$", "", l); l <- paste0(indent, gsub("(\\S) +", "\\1 ", trimws(l))); l <- gsub(" \\)", ")", l); out <- character()
  while (nchar(l) > max) {
    ch <- strsplit(l, "")[[1]]; inside <- cumsum(ch == "\"") %% 2 == 1; open <- which(ch == "(" & !inside)
    depth <- cumsum(ch == "(" & !inside) - cumsum(ch == ")" & !inside)
    at <- which(ch == " " & !inside & seq_along(ch) <= max & seq_along(ch) > nchar(indent) + 1); if (!length(open) || !length(at)) break
    comma <- at[ch[at - 1] == "," & at > 30]; plus <- at[ch[at - 1] %in% c("+", "&", "/", "*") & at > 30]
    k <- if (length(comma) && nchar(l) - max(comma) < max - 6) max(comma) else if (length(plus)) max(plus) else if (length(comma)) max(comma) else break
    o <- open[open < k & vapply(open, function(p) !any(depth[p:k] < depth[p]), TRUE)]; if (!length(o)) break
    out <- c(out, substr(l, 1, k - 1)); l <- paste0(strrep(" ", max(o)), substring(l, k + 1)); indent <- strrep(" ", max(o))
  }
  c(out, l)
}
# Long code lines: move an end-of-line comment that would run off the page to its own line
.fit_code <- function(code, max = 76) {
  code <- unlist(strsplit(as.character(code), "\n"))
  code <- gsub("(\\S)\\s*\\|>", "\\1 |>", code)                          # one space before a pipe, wherever it was lined up
  code <- gsub("(\\S)\\s*\\+\\s*$", "\\1 +", gsub("<-\\s+", "<- ", code))
  rx <- "^(.*?\\S)\\s+(#\\s[^\"]*)$"
  trailing <- grepl(rx, code, perl = TRUE) & !startsWith(trimws(code), "#")
  move <- any(nchar(code[trailing]) > max)               # one comment has to move: move them all
  unlist(lapply(seq_along(code), function(i) {
    l <- sub("\\s+$", "", code[i]); indent <- strrep(" ", nchar(sub("\\S.*$", "", l)))
    if (move && trailing[i]) {
      m <- regmatches(l, regexec(rx, l, perl = TRUE))[[1]]; c(paste0(indent, m[3]), m[2])
    } else if (nchar(l) > max && !startsWith(trimws(l), "#")) .break_call(l, max)
    else if (nchar(l) > max && startsWith(trimws(l), "#")) paste0(indent, "# ", strwrap(sub("^\\s*#+\\s*", "", l), max - nchar(indent) - 2))
    else l
  }))
}

# Lines of arithmetic, each with its result at the end of the line
.with_results <- function(code) {
  code <- sub("\\s+$", "", unlist(strsplit(code, "\n"))); code <- code[nzchar(code)]; code <- sub("^\\s+", "", code); sum <- !startsWith(code, "#")
  code[sum] <- gsub("\\s+", " ", code[sum]); wide <- max(nchar(code[sum]))
  code[sum] <- vapply(code[sum], function(l) paste0(formatC(l, width = -wide), "   #> ", format(signif(eval(parse(text = l), globalenv()), 3))), "")
  code
}
# What R itself prints (lm(), sigma() ...) is left out unless the plan says `output: true`
.keep_output <- function() {
  old <- knitr::knit_hooks$get("output")
  if (isTRUE(attr(old, "book"))) return(invisible())
  new <- function(x, options) if (!isTRUE(options$console)) old(x, options) else {
    x <- unlist(strsplit(sub("^\\s*\n", "", x), "\n")); x <- sub("\\s+$", "", x)
    while (length(x) && !nzchar(x[length(x)])) x <- x[-length(x)]
    paste0("\n\n::: {.console}\n```\n", paste(x[!(x == "" & c("", head(x, -1)) == "")], collapse = "\n"), "\n```\n:::\n\n")
  }
  attr(new, "book") <- TRUE; knitr::knit_hooks$set(output = new)
}
# One hook, run for every chunk ("label" is the option Quarto itself doesn't hook)
.seeded <- ""
.per_chunk <- function(options) {
  .restore_helpers(); .register_tables(); .use_book_plots(); .keep_output()
  if (options$engine %in% c("webr", "webr-r")) { options$engine <- "R"; options$webr <- TRUE }
  if (!is.null(.pipeline(knitr::current_input()))) { options$include <- FALSE; if (isTRUE(options$webr)) options$eval <- FALSE; return(options) }      # its code is online
  options$code <- gsub("(DT|knitr|gt)::(datatable|kable|gt)\\(", "\\2(", options$code)
  options$code <- sub("^(\\s*)library\\(plotly\\)\\s*$", "\\1", options$code)                       # its ggplotly() would replace the one above
  if (any(grepl("html_tag_audio(", options$code, fixed = TRUE)) && !any(grepl("html_tag_audio <- function", options$code, fixed = TRUE)))
    options$code <- sub("html_tag_audio\\((\"[^\"]+\").*$", "include_audio(\\1)", options$code)
  # one fixed seed per chapter file, so numbers don't shift from one print build to the next
  if (!identical(.seeded, knitr::current_input())) { set.seed(1); .seeded <<- knitr::current_input(); ggplot2::theme_set(theme_book()); options(digits = 5) }
  ggplot2::theme_set(theme_book())                       # some pages load a different default
  # Code: print/code-and-tables.yml decides; otherwise print what the chapter shows openly on the web
  open <- isTRUE(options$echo) && isTRUE(options$include) && is.null(options$`code-fold`)
  .webr_now <<- isTRUE(options$webr)
  .cur <<- e <- .plan_for(knitr::current_input(), options$code)
  if (.webr_now && identical(options$context, "setup") && (isTRUE(e$webr) || identical(e$print, "code"))) .cur <<- e <- list(print = "skip")      # hidden on the web too
  if (isTRUE(e$rest) && (!open || isTRUE(options$webr))) .cur <<- e <- NULL
  options$message <- options$warning <- isTRUE(e$messages)                             # "Attaching package ..." and the like
  if (isTRUE(options$webr) && is.null(e)) {              # an interactive chunk runs in print only if the plan lists it
    if (!grepl("_summary|summarizing_", knitr::current_input())) message("CODE CHECK: no decision yet for an interactive chunk in ", knitr::current_input())
    options$eval <- options$include <- FALSE; return(options)
  }
  if (open && is.null(e) && length(options$code) && !grepl("_summary|summarizing_", knitr::current_input())) message("CODE CHECK: no decision yet for a chunk in ", knitr::current_input(), ": ", trimws(options$code[1]))
  options$echo <- if (is.null(e)) open else identical(e$print, "code") && isTRUE(options$echo) && (is.null(options$`code-fold`) || isTRUE(e$folded))
  options$console <- isTRUE(e$output)
  options(width = if (is.null(e$width)) 80 else e$width)
  if (options$console) options(digits = 7) else if (getOption("digits") == 7) options(digits = 5)      # R's own output, with R's own digits
  if (identical(e$print, "skip")) { options$code <- "invisible()"; options$echo <- FALSE; options$results <- "hide" }                             # not run: set-up for the web consoles, or an answer
  if (identical(e$print, "nothing")) { options$results <- "hide"; options$fig.show <- "hide" }
  if (isFALSE(e$eval)) { options$shown <- options$code; options$code <- "invisible()"; options$echo <- FALSE; options$eval <- TRUE }                 # printed, not run
  if (isTRUE(e$eval)) options$eval <- TRUE                                             # code the web shows but doesn't run
  if (!is.null(e$run)) { options$code <- c(if (identical(e$print, "result")) grep("^\\s*library\\(", options$code, value = TRUE), strsplit(e$run, "\n")[[1]]); if (startsWith(e$run, ".")) options$own_design <- TRUE }
  if (isTRUE(e$`beside`)) { options$code <- .with_results(options$code); options$eval <- FALSE }
  if (!is.null(e$size)) { v <- as.numeric(strsplit(e$size, "x")[[1]]); options$fig.width <- v[1]; options$fig.height <- v[2]; options$dev <- "svglite"; options$out.width <- "100%" }
  if (grepl("^tbl-", options$label) && !is.null(e$caption)) {                         # a numbered table with a caption written for print: only that one is used
    .cur$label <<- options$label; options$label <- paste0("print-", options$label); options$tbl.cap <- options$`tbl-cap` <- NULL
  }
  if (!grepl("^tbl-", options$label)) options$tbl.cap <- options$`tbl-cap` <- NULL       # a caption for the website: print has its own, in code-and-tables.yml
  if (!is.null(e$qr)) .print_pending <<- c(.print_pending, qr_note(e$qr$name, paste0(PRINT_SITE, e$qr$to), e$qr$label))
  options$excerpt <- if (identical(e$print, "excerpt")) .fit_code(.excerpt(e, options$code))
  if (options$echo) options$code <- .fit_code(options$code)
  hosts <- .figs$`drop-pictures-from`
  if (options$label %in% .figs$drop || (length(hosts) && any(grepl(paste(gsub(".", "\\.", hosts, fixed = TRUE), collapse = "|"), options$code)))) {                   # dropped figure
    options$code <- grep("^\\s*(library|source)\\(", options$code, value = TRUE)          # later chunks may need what it loads
    options$include <- FALSE; options$eval <- length(options$code) > 0; options$fig.cap <- NULL
  }
  # One text column in print: nothing goes in the margin. Plots that sit in the margin on
  # the web print small, with the caption beside them; wide ones fill the column.
  column <- paste(c("", options$column, options$fig.column), collapse = " ")
  options$column <- options$fig.column <- options$`fig-column` <- options$`cap-location` <- options$`fig-cap-location` <- options$`tbl-cap-location` <- NULL
  if (grepl("margin", column) && !options$echo && !grepl("^fig-", options$label)) options$classes <- c(options$classes, "was-margin")
  if (grepl("margin", column) && !grepl("^fig-", options$label) && !is.null(options$fig.cap) && any(grepl("include_graphics", options$code))) options$out.width <- "45%"
  small <- grepl("margin", column) && grepl("^fig-", options$label)
  if (grepl("^fig-", options$label) && grepl("ggplot(", paste(options$code, collapse = " "), fixed = TRUE) && isTRUE(as.numeric(sub("%", "", options$out.width)) < 75)) small <- TRUE      # narrow on the web, small in print
  if (!is.null(.figs$size[[options$label]]) && as.numeric(sub(" *x.*", "", .figs$size[[options$label]])) > 3) small <- FALSE      # given the full width
  if (!is.null(.figs$size[[options$label]]) && as.numeric(sub(" *x.*", "", .figs$size[[options$label]])) <= SMALL_WIDTH) small <- TRUE
  if (options$label %in% .figs$inline) options$classes <- c(options$classes, "in-place")
  if (small) options$classes <- c(options$classes, "small-fig", paste0("label-", options$label))
  if (grepl("^fig-", options$label)) {
    img <- any(grepl("include_graphics", options$code)); wide <- .figs$`image-width`[[options$label]]
    d <- .figure_size(options, small); options$fig.width <- d[1]; options$fig.height <- d[2]
    options$out.width <- if (img && !is.null(wide)) wide else "100%"
    if (!small && !img && d[1] < TEXT_WIDTH - 0.05) options$out.width <- paste0(round(100 * d[1] / TEXT_WIDTH), "%")
    options$dev <- "svglite"
    options <- .own_figure(options)
  }
  options
}
knitr::opts_hooks$set(label = .per_chunk)
# A divider (---) with text straight after it reads as a settings block once the chapters are joined
# (or opens a table that runs until the next divider): outside code, write it as *** with space around it
knitr::knit_hooks$set(document = function(x) {
  x <- unlist(strsplit(paste(x, collapse = "\n"), "\n", fixed = TRUE)); fence <- grepl("^\\s*(```|~~~)", x); code <- cumsum(fence) %% 2 == 1 | fence
  rule <- grepl("^\\s*-{3,}\\s*$", x) & !code
  top <- which(nzchar(trimws(x)))[1]
  if (length(top) && !is.na(top) && rule[top]) rule[top:(top + which(rule[-seq_len(top)])[1])] <- FALSE          # the file's own settings
  for (i in which(rule)) if (i < length(x) && grepl("^[A-Za-z_-]+:", x[i + 1])) {                                   # settings for the web version, below the title
    j <- which(rule & seq_along(x) > i)[1]; if (!is.na(j)) { x[i:j] <- ""; rule[i:j] <- FALSE }
  }
  rule <- rule & c(TRUE, grepl("^\\s*(:::.*|<.*>)?\\s*$", utils::head(x, -1)))                                    # text over dashes is a heading
  x[!code] <- sub("^(:::+) *\\{\\.callout-(note|tip)[^}]*\\}", "\\1 note", sub("^(:::+) *\\{\\.callout-(warning|important|caution)[^}]*\\}", "\\1 warning", x[!code]))
  # tabs, and the plots of chapter 2, print one after another under small headings; a "Solution" tab stays on the web, where the QR code leads
  .open <- function(x) grepl("^\\s*:{3,}\\s*[^: ]", x) & !code; .close <- function(x) grepl("^\\s*:{3,}\\s*$", x) & !code; .end <- function(i) { d <- cumsum(.open(x) - .close(x)); j <- which(seq_along(x) > i & d < d[i]); if (length(j)) j[1] else length(x) }
  gone <- rep(FALSE, length(x))
  for (i in which(.open(x) & grepl("panel-tabset|plot-(steps|pair|list)", x))) {
    j <- .end(i); d <- cumsum(.open(x) - .close(x)); tab <- which(seq_along(x) > i & seq_along(x) < j & !code & d == d[i] & grepl("^#{1,6} ", x))
    for (k in tab) if (grepl("^#+ Solution", x[k])) gone[k:(min(c(tab[tab > k], j)) - 1)] <- TRUE
    x[tab] <- paste0("**", trimws(gsub("^#+ |\\{[^}]*\\}\\s*$", "", x[tab])), "**"); x[c(i, j)] <- ""
  }
  for (b in .figs$`leave-out`) if (b$`in` == sub("\\..*$", "", basename(knitr::current_input()))) {                 # a folded box print does without
    k <- which(grepl(b$box, x, fixed = TRUE) & !code)[1]; i <- if (!is.na(k)) max(c(0, which(.open(x) & seq_along(x) < k)))
    if (is.na(k) || !i) message("PRINT CHECK: `leave-out:` in figures.yml, box not found: ", b$box) else gone[i:.end(i)] <- TRUE
  }
  if (!is.null(p <- .pipeline(knitr::current_input()))) {                                                      # its code is online: the heading, the words and a QR code
    top <- which(grepl("^#{1,2} ", x) & !code)[1]; keep <- .pipeline_words(x[-seq_len(top)], p); last <- max(which(nzchar(trimws(keep)) & !grepl("^\\s*:{3,}\\s*$", keep)))
    keep[last] <- paste0(keep[last], qr_note(p$name, paste0(PRINT_SITE, "code/"), "The R code for this section"))
    x <- unlist(strsplit(paste(c(x[seq_len(top)], keep), collapse = "\n"), "\n", fixed = TRUE)); gone <- rule <- code <- rep(FALSE, length(x))
  }
  x <- x[!gone]; rule <- rule[!gone]; code <- code[!gone]
  x[rule] <- "\n***\n"; x <- paste(x, collapse = "\n"); me <- sub("\\..*$", "", basename(knitr::current_input()))
  for (w in .figs$wording) if (w$`in` == me) {                                   # "see margin" and the like: where the thing is in print
    if (!grepl(w$from, x, fixed = TRUE)) message("PRINT CHECK: `wording:` in figures.yml, text not found in ", me, ": ", w$from)
    x <- sub(w$from, w$to, x, fixed = TRUE)
  }
  x
})
knitr::opts_chunk$set(print_extra = TRUE)
knitr::knit_hooks$set(print_extra = function(before, options) {
  if (before && length(options$shown)) return(paste0("\n\n``` {.r .cell-code}\n", paste(.fit_code(options$shown), collapse = "\n"), "\n```\n\n"))
  if (before) return(if (length(options$excerpt)) paste0("\n\n``` {.r .cell-code}\n", paste(options$excerpt, collapse = "\n"),
    "\n```\n\n::: {.excerpt-note}\nExcerpt. The full code is on this chapter\u2019s code page.\n:::\n\n"))
  if (!length(.print_pending)) return(NULL)
  out <- paste(.print_pending, collapse = "\n"); .print_pending <<- character(); out
})
