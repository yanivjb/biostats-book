# How plots look in print. The look comes from _plot_style.R, as on the web, at a smaller size and in the print font.
# .book_plot() only adjusts what paper needs: finer points and lines, softer colours, variable names in words,
# no title where the caption already says it. The chapters are untouched.
# A plot that needs its own version gets a file, print/figures/<chunk label>.R, which starts
# with .original() to run the chapter's code (data and all) and then draws the plot again.
.figs <- yaml::read_yaml(file.path(PRINT_ROOT, "print/figures.yml"))
TEXT_WIDTH <- 5.35                                       # inches; see print/typst/typst-show.typ
SMALL_WIDTH <- 2.5                                       # small figure, caption beside it
BOOK_FONT <- "Source Sans 3"
local({
  f <- function(x) file.path(PRINT_ROOT, "print/fonts", paste0("SourceSans3-", x, ".otf"))
  if (!BOOK_FONT %in% systemfonts::registry_fonts()$family && !BOOK_FONT %in% systemfonts::system_fonts()$family)
    systemfonts::register_font(BOOK_FONT, plain = f("Regular"), bold = f("Semibold"), italic = f("It"), bolditalic = f("SemiboldIt"))
})
.swap <- c(red = "#C03A3A", firebrick = "#A8323E", darkgrey = "#BDBDBD", darkgray = "#BDBDBD", purple = "#7A3E9D",
           cornflowerblue = "#8FB3DE", blue = "#2F62B5", pink = "#EBA9C4", green = "#3A8F0B")
.book_colour <- function(x) { i <- match(as.character(x), names(.swap)); x[!is.na(i)] <- .swap[i[!is.na(i)]]; x }

# The theme itself is the one the website uses: _plot_style.R, at print size and in the print font.
options(book.text = 8.6, book.font = BOOK_FONT)
source(file.path(PRINT_ROOT, "_plot_style.R"))

.wrap <- function(x, n) if (is.character(x)) paste(strwrap(x, n), collapse = "\n") else x
.nice <- function(x) {
  if (is.expression(x) || is.call(x)) return(parse(text = gsub('\\], " ', '] ~ "', gsub(' " \\* ', '" ~ ', paste(deparse(if (is.expression(x)) x[[1]] else x), collapse = " ")))))   # keeps "under H0" and "log10 petal area" apart
  if (is.character(x) && length(x) == 1 && x %in% names(.figs$labels)) .figs$labels[[x]] else if (is.character(x)) gsub("mm^2", "mm\u00b2", x, fixed = TRUE) else x }
.book_layer <- function(layer) {
  l <- ggplot2::ggproto(NULL, layer); g <- class(l$geom)[1]; a <- l$aes_params
  for (k in intersect(c("colour", "color", "fill"), names(a))) a[[k]] <- .book_colour(a[[k]])
  letter <- isTRUE(a$size >= 6) && is.data.frame(l$data) && !is.null(l$mapping$label) && all(nchar(as.character(l$data[[rlang::as_label(l$mapping$label)]])) <= 2)      # "a", "b" over the groups
  if (g %in% c("GeomText", "GeomLabel")) { a$size <- if (isTRUE(letter)) 3.8 else 2.75; a$family <- BOOK_FONT; a$lineheight <- 0.95; if (g == "GeomLabel") l$geom_params$label.size <- 0 }
  else if (g == "GeomPointrange") { a$size <- 0.28; a$linewidth <- 0.65 }
  else if (g %in% c("GeomPoint", "GeomSina")) {
    if (is.null(l$mapping$size)) a$size <- 0.75 * c(a$size, 1.5)[1]; if (isTRUE(a$shape %in% 21:25)) { a$size <- a$size * 1.1; a$stroke <- 0.35 }
    if (!is.null(a$alpha)) a$alpha <- max(a$alpha, 0.55)
  }
  else if (g %in% c("GeomBar", "GeomCol")) a$linewidth <- 0.25
  else if (g %in% c("GeomVline", "GeomHline", "GeomAbline")) { a$linewidth <- 0.5; if (!is.null(a$linetype) && a$linetype %in% list(2, "dashed")) a$linetype <- "42" }
  else if (g == "GeomViolin") a$linewidth <- 0.3
  else if (!is.null(a$linewidth)) a$linewidth <- min(a$linewidth, 0.8)
  l$aes_params <- a; l
}
# A plot's labels as a list. From version 4, ggplot2 only works out the axis and legend titles when it builds the plot.
.new_labels <- "get_labs" %in% getNamespaceExports("ggplot2")
.get_labels <- function(p) {
  if (!.new_labels) return(p$labels)
  seed <- get0(".Random.seed", globalenv()); on.exit(if (!is.null(seed)) assign(".Random.seed", seed, globalenv()))      # building draws random numbers for jittered points
  suppressMessages(suppressWarnings(utils::getFromNamespace("get_labs", "ggplot2")(p)))
}
.book_plot <- function(p, single = TRUE, letters = NULL) {
  if (inherits(p, "patchwork")) {
    ann <- p$patches$annotation
    if (length(ann$tag_levels) && is.null(letters)) { letters <- new.env(); letters$n <- 0; letters$set <- if (identical(ann$tag_levels[[1]], "a")) base::letters else LETTERS }
    p$patches$plots <- lapply(p$patches$plots, function(q) if (inherits(q, "ggplot")) .book_plot(q, FALSE, letters) else q)     # panels in reading order
    ann$tag_levels <- ann$title <- ann$subtitle <- NULL; p$patches$annotation <- ann                  # the caption says it
    single <- FALSE
  }
  add <- list(); m <- p$mapping
  lab <- .get_labels(p)
  if (single) lab$title <- lab$subtitle <- NULL                                                       # the caption says it
  lab <- lapply(lab, .nice)
  if (!single) {                                                                                      # a panel's letter goes in front of its title
    if (!is.null(letters)) { letters$n <- letters$n + 1; lab$title <- paste0(letters$set[letters$n], ". ", if (is.character(lab$title)) lab$title) }
    lab$title <- .wrap(lab$title, 36)
  }
  if (identical(c(lab$y), "y") && any(vapply(p$layers, function(l) inherits(l$stat, "StatBin"), TRUE))) lab$y <- "Count"      # a histogram with an annotation
  if (any(vapply(p$layers, function(l) inherits(l$stat, "StatQq"), TRUE))) {
    if (is.null(lab$x) || isTRUE(lab$x == "x")) lab$x <- "Theoretical quantile"
    if (is.null(lab$y) || isTRUE(lab$y == "y")) lab$y <- "Observed quantile"
  }
  p$labels <- if (.new_labels) do.call(ggplot2::labs, lab) else lab
  if (!is.null(m$x) && !is.null(m$colour) && identical(rlang::as_label(m$x), rlang::as_label(m$colour))) add$legend.position <- "none"   # the axis says it
  p$layers <- lapply(p$layers, .book_layer)
  sc <- p$scales$clone()
  for (s in sc$scales) if ("size" %in% s$aesthetics && is.function(s$palette)) local({ pal <- s$palette; s$palette <- function(...) 0.6 * pal(...) })
  for (s in sc$scales) if (any(c("colour", "fill") %in% s$aesthetics) && is.function(s$palette)) local({
    pal <- s$palette; s$palette <- function(...) .book_colour(pal(...))
  })
  p$scales <- sc
  for (k in c("fill", "colour", "alpha")) if (!is.null(m[[k]])) {          # TRUE/FALSE legends read Yes/No; one-entry legends go
    v <- p$data[[rlang::as_label(m[[k]])]]
    if (is.logical(v)) for (z in sc$scales) if (k %in% z$aesthetics && inherits(z$labels, "waiver")) z$labels <- function(x) ifelse(as.logical(x), "Yes", "No")
    if (is.logical(v) && length(unique(v)) == 1) add$legend.position <- "none"
  }
  picks <- function(map) any(vapply(map[intersect(names(map), c("colour", "fill", "size"))], function(q) grepl("==|%in%", rlang::as_label(q)), TRUE))
  if (picks(m) || any(vapply(p$layers, function(l) picks(l$mapping), TRUE))) add$legend.position <- "none"            # one point picked out: the caption says which
  if (isTRUE(attr(p$theme, "complete"))) { p$theme$text$family <- BOOK_FONT; p$theme$text$size <- getOption("book.text") }      # theme_void() and the like
  if (length(add)) p <- p + do.call(ggplot2::theme, add)
  p
}
.print_ggplot <- function(x, options, ...) { print(if (isTRUE(options$own_design)) x else .book_plot(x)); invisible() }
.use_book_plots <- function() {
  registerS3method("knit_print", "ggplot", .print_ggplot, envir = asNamespace("knitr"))
}
# Size: full text width, or small with the caption beside it. Heights shrink as much as the text does.
# `size:` in figures.yml gives exact inches.
.figure_size <- function(options, small) {
  sz <- .figs$size[[options$label]]
  if (!is.null(sz)) return(as.numeric(strsplit(as.character(sz), "x")[[1]])[1:2])
  c(if (small) SMALL_WIDTH else TEXT_WIDTH, min(options$fig.height * getOption("book.text") / 12.5, 5))
}
# A plot's own print version
.own_figure <- function(options) {
  f <- file.path(PRINT_ROOT, "print/figures", paste0(options$label, ".R"))
  if (!file.exists(f)) return(options)
  code <- options$code
  .original <<- function() { grDevices::pdf(NULL); on.exit(grDevices::dev.off())
    for (e in parse(text = code)) suppressMessages(suppressWarnings(eval(e, globalenv()))); invisible() }
  if (isTRUE(options$echo)) { options$shown <- options$code; options$echo <- FALSE }          # readers see the chapter's code, not the print version's
  options$code <- readLines(f); options$own_design <- TRUE; options
}

# The diagnostic plots of a linear model, in place of autoplot() from ggfortify
.diagnostics <- function(model, nrow = 1, number = 0) {
  d <- data.frame(fit = stats::fitted(model), res = stats::resid(model), std = stats::rstandard(model), lev = stats::hatvalues(model)); d$scale <- sqrt(abs(d$std)); d$id <- seq_len(nrow(d))
  q <- stats::qqnorm(d$std, plot.it = FALSE); d$q <- q$x; far <- d[order(-abs(d$std))[seq_len(number)], ]; heavy <- d[order(-stats::cooks.distance(model))[seq_len(number)], ]
  tag <- function(top, x, y) ggplot2::geom_text(ggplot2::aes(.data[[x]], .data[[y]], label = id), top, inherit.aes = FALSE, size = 2.5, hjust = -0.35, family = BOOK_FONT)      # row numbers of the points to look at
  dot <- function(...) ggplot2::geom_point(size = 0.55, alpha = 0.5, ...); line <- ggplot2::geom_smooth(formula = y ~ x, method = "loess", se = FALSE, colour = "#2F62B5", linewidth = 0.6)
  zero <- ggplot2::geom_hline(yintercept = 0, linetype = "42", linewidth = 0.35, colour = "grey45"); aes <- ggplot2::aes; labs <- ggplot2::labs
  p <- list(ggplot2::ggplot(d, aes(fit, res)) + zero + dot() + line + labs(x = "Fitted value", y = "Residual", title = "Residuals vs Fitted") + tag(far, "fit", "res"),
    ggplot2::ggplot(d, aes(sample = std)) + ggplot2::geom_qq(size = 0.55, alpha = 0.5) + ggplot2::geom_qq_line(linewidth = 0.4) + labs(x = "Theoretical quantile", y = "Std. residual", title = "Normal Q-Q") + tag(far, "q", "std"),
    ggplot2::ggplot(d, aes(fit, scale)) + dot() + line + labs(x = "Fitted value", y = "\u221a|Std. residual|", title = "Scale-Location") + tag(far, "fit", "scale"),
    ggplot2::ggplot(d, aes(lev, std)) + zero + dot() + line + labs(x = "Leverage", y = "Std. residual", title = "Residuals vs Leverage") + tag(heavy, "lev", "std"))
  patchwork::wrap_plots(p, nrow = nrow) & theme_book() & ggplot2::scale_x_continuous(breaks = scales::breaks_extended(3), expand = ggplot2::expansion(mult = c(0.05, if (number > 0) 0.14 else 0.05))) &
    ggplot2::theme(plot.title = ggplot2::element_text(size = 8.6), axis.title = ggplot2::element_text(size = 7.6), axis.text = ggplot2::element_text(size = 7))
}
# Residuals vs leverage with Cook's distance contours, in place of plot(model, which = 5); points past |2| or with the most influence are numbered
.leverage_plot <- function(model, title = NULL, number = 1) {
  d <- data.frame(id = seq_len(stats::nobs(model)), lev = stats::hatvalues(model), std = stats::rstandard(model), cook = stats::cooks.distance(model))
  k <- length(stats::coef(model)); h <- seq(0.02, max(d$lev) * 1.08, length.out = 200); aes <- ggplot2::aes
  cook <- expand.grid(h = h, D = c(0.5, 1), side = c(-1, 1)); cook$r <- cook$side * sqrt(cook$D * k * (1 - cook$h) / cook$h)
  lim <- range(d$std, -2, 2) * 1.15; top <- d[order(-d$cook)[seq_len(number)], ]
  ggplot2::ggplot(d, aes(lev, std)) + ggplot2::geom_hline(yintercept = 0, linetype = "42", linewidth = 0.35, colour = "grey45") +
    ggplot2::geom_line(ggplot2::aes(h, r, group = interaction(D, side), linetype = factor(D)), cook, colour = "#C03A3A", linewidth = 0.4) +
    ggplot2::geom_point(size = 0.9, alpha = 0.6) + ggplot2::geom_text(aes(label = id), top, size = 2.6, family = BOOK_FONT, hjust = -0.45, vjust = 0.4) +
    ggplot2::scale_linetype_manual(values = c("0.5" = "42", "1" = "solid"), name = "Cook\u2019s distance") +
    ggplot2::coord_cartesian(ylim = lim, xlim = c(0, max(h))) + ggplot2::labs(x = "Leverage", y = "Standardized residual", title = title) + theme_book()
}
# Traits measured on Clarkia, in words, as one row of panels
TRAITS <- c(herkogamy = "Herkogamy", node = "Node", petal_area = "Petal area", prop_xan = "Prop. xantiana", protandry = "Protandry")
.trait_panels <- function(v) ggplot2::facet_wrap(v, nrow = 1, scales = "free_x", labeller = ggplot2::as_labeller(function(x) ifelse(x %in% names(TRAITS), TRAITS[x], x)))
SOIL <- c(plain = "#EBDDC8", dark = "#C9A97C", light = "#F1E7D6")      # field plots: paler than on the web, so they print cleanly
FLOWER <- c(pink = "#E27BA9", white = "white")
no_y <- function() ggplot2::theme(axis.text.y = ggplot2::element_blank(), axis.title.y = ggplot2::element_blank(), panel.grid.major.y = ggplot2::element_blank())
