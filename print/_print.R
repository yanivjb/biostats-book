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
  path <- sub("\\.[^/]*$", "", sub("^.*book_sections/", "", if (grepl("/", file)) file else file.path(getwd(), file)))      # "mean", or "linear_models/mean" where two files share a name
  file <- basename(path); raw <- paste(code, collapse = "\n"); code <- .squash(code)
  if (!nzchar(trimws(raw))) { for (e in .plan) if (e$`in` %in% c(file, path) && isTRUE(e$empty)) return(e); return(NULL) }      # a web console with nothing in it
  hit <- function(find) if (nzchar(.squash(find))) grepl(.squash(find), code, fixed = TRUE) else grepl(find, raw, fixed = TRUE)     # a chunk of comments only
  for (e in .plan) if (e$`in` %in% c(file, path) && !is.null(e$find) && hit(e$find)) {
    if (!is.null(e$`same-as`)) for (o in .plan) if (o$`in` %in% c(file, path) && identical(o$find, e$`same-as`)) return(o)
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

# A number too small for the decimals shown is written 1.65 × 10^-4, never 0.000
.tiny <- function(v) { k <- floor(log10(abs(v))); paste0(formatC(v / 10^k, digits = 2, format = "f"), " \u00d7 10^\u2212", -k, "^") }
# Tables: clean headings, sensible decimals, and a caption
.show_table <- function(x, gap = NULL, caption = NULL, digits = NULL, names = NULL) {
  if (inherits(x, "tbl_df") || inherits(x, "grouped_df")) x <- dplyr::ungroup(x)
  if (is.atomic(x) && is.null(dim(x))) x <- data.frame(term = base::names(x), value = unname(x))                # a named vector, coef()
  d <- as.data.frame(x, check.names = FALSE, stringsAsFactors = FALSE); e <- .cur
  if (is.character(attr(d, "row.names")) && any(nzchar(rownames(d)))) d <- cbind(term = rownames(d), d, stringsAsFactors = FALSE)
  d[] <- lapply(d, function(v) { base::names(v) <- NULL; if (is.factor(v)) as.character(v) else v })
  if (!is.null(names) && length(names) == ncol(d)) base::names(d) <- names
  if (is.null(e$caption) && length(caption) && !all(is.na(caption)))                                            # the web's own caption
    e$caption <- gsub("\n", " ", sub("^Table \\d+\\) *", "", caption), fixed = FALSE)
  if (is.null(e$digits)) e$digits <- digits
  d[] <- lapply(d, function(v) if (is.character(v) && all(v %in% names(TRAITS))) unname(TRAITS[v]) else v)      # traits in words
  num <- vapply(d, is.numeric, TRUE); dg <- rep_len(if (is.null(e$digits)) 3 else e$digits, ncol(d))
  d[] <- Map(function(v, dg, name) if (is.numeric(v)) {
    out <- if (all(v == round(v), na.rm = TRUE)) format(v, trim = TRUE) else formatC(v, digits = dg, format = "f")
    out[!is.na(v) & v == 0 & grepl("^p[._ ]|^p$|adj|Pr\\(", name) & !grepl("signif", name)] <- "&lt; 0.0001"
    small <- !is.na(v) & v != 0 & abs(v) < 0.5 * 10^-dg; out[small] <- .tiny(v[small]); out[is.na(v)] <- ""
    sub("^-", "&minus;", out)
  } else ifelse(is.na(v), "NA", gsub("<(?=[A-Za-z/])", "&lt;", gsub(" \\+/- ", " \u00b1 ", as.character(v)), perl = TRUE)), d, dg, base::names(d))
  num <- num | vapply(d, function(v) all(grepl("^(&minus;|-)?[0-9.]+(e-?[0-9]+)?$", v[!is.na(v)])), TRUE)        # numbers the chapter had already formatted
  if (!is.null(e$columns)) {
    if ("#" %in% names(e$columns)) { d[["#"]] <- as.character(seq_len(nrow(d))); num["#"] <- TRUE }
    d <- d[names(e$columns)]; num <- num[names(e$columns)]; names(d) <- unlist(e$columns)
  }
  if (!is.null(gap)) { d <- rbind(d[1:gap, , drop = FALSE], d[1, , drop = FALSE], d[-(1:gap), , drop = FALSE]); d[gap + 1, ] <- "&#8942;" }     # rows left out
  md <- paste(knitr::kable(d, format = "pipe", align = ifelse(num, "r", "l"), row.names = FALSE), collapse = "\n")
  if (is.null(e$caption)) return(knitr::asis_output(paste0("\n\n", md, "\n\n")))
  knitr::asis_output(paste0("\n\n:::: {.print-table}\n\n", md, "\n\n::: {.table-caption}\n", e$caption, "\n:::\n\n::::\n\n"))
}
kable <- function(x, ..., caption = NULL, digits = NULL, col.names = NULL)
  if (identical(.cur$rows, "first and last")) datatable(x) else if (.single(x)) .one_row(if (is.null(col.names)) x else stats::setNames(as.data.frame(x), col.names)) else
    .show_table(x, caption = caption, digits = digits, names = col.names)
gt <- function(data, ..., caption = NULL) if (.single(data)) .one_row(data) else .show_table(data, caption = caption)
.single <- function(x) identical(nrow(x), 1L) && !identical(.cur$rows, "all")
opt_css <- opt_table_font <- tab_options <- function(data, ...) data
# Interactive tables: the first and last rows, so readers see what the data look like
datatable <- function(data, ...) {
  if (ncol(data) > 6 && is.null(.cur$columns)) return(invisible(NULL))
  data <- dplyr::ungroup(data)
  if (identical(.cur$rows, "all")) return(.show_table(data))
  .show_table(if (nrow(data) > 6) data[c(1:3, nrow(data) - 1:0), ] else data, gap = if (nrow(data) > 6) 3)
}
# Quiz functions: questions live in the activity book; a blank in the text stays a blank
mcq <- longmcq <- torf <- function(...) ""
fitb <- function(...) "\\_\\_\\_\\_\\_\\_"
# text behind a "show" button on the web is simply shown; the button's label becomes a small heading
hide <- function(label = "", ...) if (grepl("^Show ", label)) paste0("**", sub("^Show (the)", "The", label), "**") else ""
unhide <- function(...) ""

# One row of results prints as a line, "p_value = 0.231", not as a table (unless the plan says `rows: all`)
.one_row <- function(x) {
  x <- as.data.frame(x, check.names = FALSE); if (!is.null(.cur$columns)) x <- x[intersect(names(.cur$columns), names(x))]
  dg <- if (is.null(.cur$digits)) 3 else .cur$digits[1]
  val <- vapply(x, function(v) if (is.numeric(v)) { if (!is.na(v) && v != 0 && abs(v) < 0.5 * 10^-dg) formatC(v, digits = 2, format = "e") else format(round(v, dg), scientific = FALSE, trim = TRUE) } else as.character(v), "")
  val <- gsub(" ", "\u00a0", val, fixed = TRUE)
  if (is.null(.cur$columns)) out <- paste0("`", names(x), "\u00a0=\u00a0", val, "`", collapse = " &emsp; ")
  else out <- paste0(gsub(" ", "\u00a0", unlist(.cur$columns[names(x)])), "\u00a0=\u00a0", sub("^-", "&minus;", val), collapse = " &emsp; ")
  knitr::asis_output(paste0("\n\n::: {.result}\n", out, "\n:::\n\n"))
}
# Small result tables print nicely; anything larger is left out.
.print_table <- function(x, ...) {
  if (inherits(x, c("emmGrid", "htest"))) return(knitr::normal_print(x))
  if (isTRUE(.cur$output)) return(knitr::normal_print(x))                 # shown just as R prints it
  if (inherits(x, "tbl_df") || inherits(x, "grouped_df")) x <- dplyr::ungroup(x)
  if (nrow(x) > 8 || (ncol(x) > 6 && is.null(.cur$columns)) || any(vapply(x, is.list, TRUE))) return(invisible(NULL))
  if (nrow(x) == 1) return(.one_row(x))
  .show_table(x)
}
.register_tables <- function() for (cl in c("data.frame", "tbl_df"))
  registerS3method("knit_print", cl, .print_table, envir = asNamespace("knitr"))

# keep the helpers alive if a chapter clears its workspace with rm(list = ls())
.print_fns <- mget(c("include_graphics", "include_app", "include_url", "ggplotly", "layout", "datatable", "kable", "gt", "opt_css", "opt_table_font", "tab_options", "mcq", "longmcq",
                     "fitb", "torf", "hide", "unhide", "rel_from_here", "qr_file", "qr_note", "include_audio", "PRINT_ROOT", "PRINT_SITE"))
.restore_helpers <- function() for (n in names(.print_fns))
  if (!exists(n, envir = globalenv(), inherits = FALSE)) assign(n, .print_fns[[n]], envir = globalenv())

# A call too long for the line continues under its first argument
.break_call <- function(l, max) {
  indent <- sub("\\S.*$", "", l); l <- paste0(indent, gsub("(\\S) +", "\\1 ", trimws(l))); l <- gsub(" \\)", ")", l); out <- character()
  while (nchar(l) > max) {
    ch <- strsplit(l, "")[[1]]; inside <- cumsum(ch == "\"") %% 2 == 1; open <- which(ch == "(" & !inside)
    depth <- cumsum(ch == "(" & !inside) - cumsum(ch == ")" & !inside)
    at <- which(ch == " " & !inside & seq_along(ch) <= max & seq_along(ch) > nchar(indent) + 1); if (!length(open) || !length(at)) break
    comma <- at[ch[at - 1] == "," & at > 30]; plus <- at[ch[at - 1] == "+" & at > 30]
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
  options$code <- gsub("(DT|knitr|gt)::(datatable|kable|gt)\\(", "\\2(", options$code)
  options$code <- sub("^(\\s*)library\\(plotly\\)\\s*$", "\\1", options$code)                       # its ggplotly() would replace the one above
  if (any(grepl("html_tag_audio(", options$code, fixed = TRUE)) && !any(grepl("html_tag_audio <- function", options$code, fixed = TRUE)))
    options$code <- sub("html_tag_audio\\((\"[^\"]+\").*$", "include_audio(\\1)", options$code)
  # one fixed seed per chapter file, so numbers don't shift from one print build to the next
  if (!identical(.seeded, knitr::current_input())) { set.seed(1); .seeded <<- knitr::current_input(); ggplot2::theme_set(theme_book()); options(digits = 5) }
  ggplot2::theme_set(theme_book())                       # some pages load a different default
  # Code: print/code-and-tables.yml decides; otherwise print what the chapter shows openly on the web
  open <- isTRUE(options$echo) && isTRUE(options$include) && is.null(options$`code-fold`)
  .cur <<- e <- .plan_for(knitr::current_input(), options$code)
  if (isTRUE(options$webr) && is.null(e)) {              # an interactive chunk runs in print only if the plan lists it
    if (!grepl("_summary", knitr::current_input())) message("CODE CHECK: no decision yet for an interactive chunk in ", knitr::current_input())
    options$eval <- options$include <- FALSE; return(options)
  }
  if (open && is.null(e) && length(options$code) && !grepl("_summary", knitr::current_input())) message("CODE CHECK: no decision yet for a chunk in ", knitr::current_input(), ": ", trimws(options$code[1]))
  options$echo <- if (is.null(e)) open else identical(e$print, "code") && isTRUE(options$echo) && (is.null(options$`code-fold`) || isTRUE(e$folded))
  options$console <- isTRUE(e$output)
  if (options$console) options(digits = 7) else if (getOption("digits") == 7) options(digits = 5)      # R's own output, with R's own digits
  if (identical(e$print, "skip")) { options$code <- "invisible()"; options$echo <- FALSE; options$results <- "hide" }                             # not run: set-up for the web consoles, or an answer
  if (identical(e$print, "nothing")) { options$results <- "hide"; options$fig.show <- "hide" }
  if (isTRUE(e$eval)) options$eval <- TRUE                                             # code the web shows but doesn't run
  if (!is.null(e$run)) { options$code <- c(if (identical(e$print, "result")) grep("^\\s*library\\(", options$code, value = TRUE), strsplit(e$run, "\n")[[1]]); if (startsWith(e$run, ".")) options$own_design <- TRUE }
  if (isTRUE(e$`beside`)) { options$code <- .with_results(options$code); options$eval <- FALSE }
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
  if (grepl("margin", column) && !options$echo && !grepl("^fig-", options$label)) options$classes <- c(options$classes, "was-margin")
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
  # tables the web numbers by hand ("Table 1) ...") are numbered by chapter in print, and so are the mentions of them
  if (any(grepl("Table 1\\)", readLines(knitr::current_input(), warn = FALSE)))) for (ch in strsplit(readLines(file.path(PRINT_ROOT, "print/chapters.txt")), "\t"))
    if (basename(sub("\\..*$", "", knitr::current_input())) == ch[1]) x[!code] <- gsub("\\bTable (\\d)\\b(?!\\.\\d)", paste0("Table ", sub("\\..*", "", ch[2]), ".\\1"), x[!code], perl = TRUE)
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
