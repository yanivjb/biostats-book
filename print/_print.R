# Print-edition helpers. Loaded only for --profile print (see _environment-print).
# Everything here changes how things are *shown* in the PDF; the chapters are untouched.
if (!isTRUE(l10n_info()$`UTF-8`)) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))      # so dashes and ± survive
PRINT_ROOT <- normalizePath(getwd())
PRINT_SITE <- "https://yanivjb.github.io/biostats-book/"

source(file.path(PRINT_ROOT, "print/_figures.R"))
# Interactive (webR) chunks listed in code-and-tables.yml run as ordinary R chunks in print, so their results can be printed.
local({
  p <- knitr::all_patterns
  p$md$chunk.begin <- "^[\t >]*```+\\s*\\{((webr-r|[a-zA-Z0-9_]+)( *[ ,].*)?)\\}\\s*$"
  utils::assignInNamespace("all_patterns", p, "knitr")
  options(knitr.duplicate.label = "allow")
  if (requireNamespace("tufte", quietly = TRUE)) utils::assignInNamespace("quote_footer", function(text) text, "tufte")   # print-book.lua sets the name under a quote
})
.print_pending <- character()

rel_from_here <- function(path) as.character(fs::path_rel(path, getwd()))

# A QR code for a short, permanent link (go/<slug>), which redirects to `target`.
qr_file <- function(slug, target, label) {
  dir.create(file.path(PRINT_ROOT, "print/qr"), showWarnings = FALSE, recursive = TRUE)
  f <- file.path(PRINT_ROOT, "print/qr", paste0(slug, ".png"))
  if (!file.exists(f)) {
    code <- qrcode::qr_code(paste0(PRINT_SITE, "go/", slug), ecl = "M")
    grDevices::png(f, width = 360, height = 360)
    op <- graphics::par(mar = c(0, 0, 0, 0)); plot(code); graphics::par(op); grDevices::dev.off()
  }
  links <- file.path(PRINT_ROOT, "print/qr/links.tsv")
  row <- paste(slug, target, label, sep = "\t")
  if (!file.exists(links) || !row %in% readLines(links, warn = FALSE)) cat(row, "\n", sep = "", file = links, append = TRUE)
  f
}
qr_note <- function(slug, target, label) {
  f <- rel_from_here(qr_file(slug, target, label))
  paste0("\n\n::: {.qr-note}\n![](", f, "){width=0.7in}\n\n", label, "\n:::\n\n")
}
.slug <- function(x) gsub("(^-|-$)", "", gsub("[^a-z0-9]+", "-", tolower(x)))

# Images: animated GIFs become one still frame plus a QR code to the animation.
include_graphics <- function(path, ...) {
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
  video <- grepl("youtu", url)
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
  lab <- knitr::opts_current$get("label"); page <- sub("\\..*$", ".html", sub(".*/book_sections/", "book_sections/", file.path(getwd(), knitr::current_input())))
  .print_pending <<- c(.print_pending, qr_note(paste0("plot-", .slug(sub("^fig-", "", lab))), paste0(PRINT_SITE, page, "#", lab), "Try the live plot"))
  p
}
layout <- function(p, ...) if (inherits(p, "ggplot")) p else graphics::layout(p, ...)
# What to print for each chunk (print/code-and-tables.yml)
.plan <- yaml::read_yaml(file.path(PRINT_ROOT, "print/code-and-tables.yml"))
.squash <- function(x) gsub("\\s", "", paste(sub("(^|\\s)#[^\"']*$", "", x), collapse = ""))
.plan_for <- function(file, code) {
  file <- sub("\\..*$", "", basename(file)); raw <- paste(code, collapse = "\n"); code <- .squash(code)
  hit <- function(find) if (nzchar(.squash(find))) grepl(.squash(find), code, fixed = TRUE) else grepl(find, raw, fixed = TRUE)     # a chunk of comments only
  for (e in .plan) if (identical(e$`in`, file) && !is.null(e$find) && hit(e$find)) {
    if (!is.null(e$`same-as`)) for (o in .plan) if (identical(o$`in`, file) && identical(o$find, e$`same-as`)) return(o)
    return(e)
  }
  NULL
}
.excerpt <- function(e, code) {
  code <- unlist(strsplit(as.character(code), "\n"))
  i <- grep(e$from, code, fixed = TRUE)[1]; j <- i - 1 + grep(e$to, code[i:length(code)], fixed = TRUE)[1]
  x <- code[i:j]; x <- substring(x, min(nchar(sub("\\S.*$", "", x[nzchar(trimws(x))]))) + 1)
  x[length(x)] <- sub("\\s*(\\+|\\|>)\\s*(#.*)?$", "", x[length(x)])          # so the excerpt can be run
  x
}
.cur <- NULL                                             # the plan for the chunk being run

# Tables: clean headings, sensible decimals, and a caption
.show_table <- function(x, gap = NULL) {
  d <- as.data.frame(dplyr::ungroup(x), check.names = FALSE); e <- .cur
  d[] <- lapply(d, function(v) if (is.character(v) && all(v %in% names(TRAITS))) unname(TRAITS[v]) else v)      # traits in words
  num <- vapply(d, is.numeric, TRUE); dg <- if (is.null(e$digits)) 3 else e$digits
  d[] <- lapply(d, function(v) if (is.numeric(v)) {
    out <- if (all(v == round(v), na.rm = TRUE)) format(v, trim = TRUE) else formatC(v, digits = dg, format = "f")
    sub("^-", "&minus;", out)
  } else ifelse(is.na(v), "NA", gsub(" \\+/- ", " \u00b1 ", as.character(v))))
  if (!is.null(e$columns)) {
    if ("#" %in% names(e$columns)) { d[["#"]] <- as.character(seq_len(nrow(d))); num["#"] <- TRUE }
    d <- d[names(e$columns)]; num <- num[names(e$columns)]; names(d) <- unlist(e$columns)
  }
  if (!is.null(gap)) { d <- rbind(d[1:gap, ], d[1, ], d[-(1:gap), ]); d[gap + 1, ] <- "&#8942;" }     # rows left out
  md <- paste(knitr::kable(d, format = "pipe", align = ifelse(num, "r", "l"), row.names = FALSE), collapse = "\n")
  if (is.null(e$caption)) return(knitr::asis_output(paste0("\n\n", md, "\n\n")))
  knitr::asis_output(paste0("\n\n:::: {.print-table}\n\n", md, "\n\n::: {.table-caption}\n", e$caption, "\n:::\n\n::::\n\n"))
}
kable <- function(x, ...) if (identical(.cur$rows, "first and last")) datatable(x) else .show_table(x)
# Interactive tables: the first and last rows, so readers see what the data look like
datatable <- function(data, ...) {
  if (ncol(data) > 6 && is.null(.cur$columns)) return(invisible(NULL))
  data <- dplyr::ungroup(data)
  if (identical(.cur$rows, "all")) return(.show_table(data))
  .show_table(if (nrow(data) > 6) data[c(1:3, nrow(data) - 1:0), ] else data, gap = if (nrow(data) > 6) 3)
}
# Quiz functions: questions live in the activity book
mcq <- longmcq <- fitb <- torf <- function(...) ""
# text behind a "show" button on the web is simply shown; the button's label becomes a small heading
hide <- function(label = "", ...) if (grepl("^Show ", label)) paste0("**", sub("^Show (the)", "The", label), "**") else ""
unhide <- function(...) ""

# Small result tables print nicely; anything larger is left out.
.print_table <- function(x, ...) {
  x <- dplyr::ungroup(x)
  if (nrow(x) > 8 || ncol(x) > 6 || any(vapply(x, is.list, TRUE))) return(invisible(NULL))
  if (nrow(x) == 1 && ncol(x) <= 4) {                   # one result: "p_value = 0.231", not a table
    val <- vapply(x, function(v) if (is.numeric(v)) format(round(v, 3), scientific = FALSE, trim = TRUE) else as.character(v), "")
    if (is.null(.cur$columns)) out <- paste0("`", names(x), " = ", val, "`", collapse = " &emsp; ")
    else out <- paste0(unlist(.cur$columns[names(x)]), "\u00a0=\u00a0", sub("^-", "&minus;", val), collapse = " &emsp; ")
    return(knitr::asis_output(paste0("\n\n::: {.result}\n", out, "\n:::\n\n")))
  }
  .show_table(x)
}
.register_tables <- function() for (cl in c("data.frame", "tbl_df"))
  registerS3method("knit_print", cl, .print_table, envir = asNamespace("knitr"))

# keep the helpers alive if a chapter clears its workspace with rm(list = ls())
.print_fns <- mget(c("include_graphics", "include_app", "include_url", "ggplotly", "layout", "datatable", "kable", "mcq", "longmcq",
                     "fitb", "torf", "hide", "unhide", "rel_from_here", "qr_file", "qr_note", "include_audio", "PRINT_ROOT", "PRINT_SITE"))
.restore_helpers <- function() for (n in names(.print_fns))
  if (!exists(n, envir = globalenv(), inherits = FALSE)) assign(n, .print_fns[[n]], envir = globalenv())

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
    } else if (nchar(l) > max && startsWith(trimws(l), "#")) paste0(indent, "# ", strwrap(sub("^\\s*#+\\s*", "", l), max - nchar(indent) - 2))
    else l
  }))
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
  options$code <- gsub("DT::datatable(", "datatable(", options$code, fixed = TRUE)
  options$code <- sub("^(\\s*)library\\(plotly\\)\\s*$", "\\1", options$code)                       # its ggplotly() would replace the one above
  if (any(grepl("html_tag_audio(", options$code, fixed = TRUE)) && !any(grepl("html_tag_audio <- function", options$code, fixed = TRUE)))
    options$code <- sub("html_tag_audio\\((\"[^\"]+\").*$", "include_audio(\\1)", options$code)
  # one fixed seed per chapter file, so numbers don't shift from one print build to the next
  if (!identical(.seeded, knitr::current_input())) { set.seed(1); .seeded <<- knitr::current_input(); ggplot2::theme_set(theme_book()); options(digits = 5) }
  # Code: print/code-and-tables.yml decides; otherwise print what the chapter shows openly on the web
  open <- isTRUE(options$echo) && isTRUE(options$include) && is.null(options$`code-fold`)
  .cur <<- e <- .plan_for(knitr::current_input(), options$code)
  if (isTRUE(options$webr) && is.null(e)) {              # an interactive chunk runs in print only if the plan lists it
    if (!grepl("_summary", knitr::current_input())) message("CODE CHECK: no decision yet for an interactive chunk in ", knitr::current_input())
    options$eval <- options$include <- FALSE; return(options)
  }
  if (open && is.null(e) && length(options$code) && !grepl("_summary", knitr::current_input())) message("CODE CHECK: no decision yet for a chunk in ", knitr::current_input(), ": ", trimws(options$code[1]))
  options$echo <- if (is.null(e)) open else identical(e$print, "code") && isTRUE(options$echo)
  options$console <- isTRUE(e$output)
  if (options$console) options(digits = 7) else if (getOption("digits") == 7) options(digits = 5)      # R's own output, with R's own digits
  if (identical(e$print, "skip")) { options$code <- "invisible()"; options$echo <- FALSE; options$results <- "hide" }                             # not run: set-up for the web consoles, or an answer
  if (identical(e$print, "nothing")) { options$results <- "hide"; options$fig.show <- "hide" }
  if (!is.null(e$run)) options$code <- strsplit(e$run, "\n")[[1]]
  if (!is.null(e$size)) { v <- as.numeric(strsplit(e$size, "x")[[1]]); options$fig.width <- v[1]; options$fig.height <- v[2]; options$dev <- "svglite"; options$out.width <- "100%" }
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
  options$column <- options$fig.column <- options$`cap-location` <- options$`fig-cap-location` <- options$`tbl-cap-location` <- NULL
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
    options$dev <- "svglite"
    options <- .own_figure(options)
  }
  options
}
knitr::opts_hooks$set(label = .per_chunk)
# A divider (---) with text straight after it reads as a settings block once the chapters are joined
knitr::knit_hooks$set(document = function(x) gsub("(^|\n)(-{3,}[ \t]*)\n(?=:::|[-*>#])", "\\1\\2\n\n", x, perl = TRUE))
knitr::opts_chunk$set(print_extra = TRUE)
knitr::knit_hooks$set(print_extra = function(before, options) {
  if (before) return(if (length(options$excerpt)) paste0("\n\n``` {.r .cell-code}\n", paste(options$excerpt, collapse = "\n"),
    "\n```\n\n::: {.excerpt-note}\nExcerpt. The full code is on this chapter\u2019s code page.\n:::\n\n"))
  if (!length(.print_pending)) return(NULL)
  out <- paste(.print_pending, collapse = "\n"); .print_pending <<- character(); out
})
