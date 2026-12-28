# Still versions of the apps in chapters 8 and 9 and the clickable plots in chapters 15 and 19, drawn in the book's style (see `web-only:` in figures.yml).
# Each file is made once; delete it from print/pictures/ to draw it again.
.web_picture <- function(name, width, height, draw) {
  f <- file.path("print/pictures", paste0(name, ".svg"))
  if (file.exists(f)) return(invisible())
  dir.create("print/pictures", showWarnings = FALSE); suppressPackageStartupMessages(library(ggplot2))
  svglite::svglite(f, width = width, height = height); on.exit(grDevices::dev.off()); print(draw()); invisible()
}
# ch 15: nine QQ plots, one of them real (panel 4, as on the web)
.web_picture("lineup", 3.9, 3.5, function() {
  link <- "https://whitlockschluter3e.zoology.ubc.ca/Data/chapter11/chap11q01RangeShiftsWithClimateChange.csv"
  shift <- readr::read_csv(link, show_col_types = FALSE)$elevationalRangeShift; set.seed(1)
  d <- rbind(data.frame(trial = rep(c(1:3, 5:9), each = 31), y = rnorm(31 * 8, mean(shift), sd(shift))), data.frame(trial = 4, y = shift))
  ggplot(d, aes(sample = y)) + geom_qq(size = 0.7, alpha = 0.8) + geom_qq_line(linewidth = 0.4) + facet_wrap(~trial) +
    labs(x = "Theoretical quantile", y = "Data") + theme_book() + theme(axis.ticks = element_blank(), axis.text = element_blank())
})
# ch 19: measurement error of 0, 1 and 2 standard deviations; the same true line and residuals as the live plots
.noisy <- function(axis) function() {
  set.seed(2339); n <- 200; x <- rnorm(n); y <- 0.75 * x + 0.75 * rnorm(n); e <- list(0, rnorm(n), rnorm(n))      # a sample whose slopes are close to their long-run averages
  d <- do.call(rbind, lapply(0:2, function(k) data.frame(k = k, x = x, y = y, x2 = x + (if (k == 0) 0 else k * e[[2]]) * (axis == "x"), y2 = y + (if (k == 0) 0 else k * e[[k + 1]]) * (axis == "y"))))
  fit <- do.call(rbind, lapply(split(d, d$k), function(z) { m <- coef(lm(y2 ~ x2, z)); data.frame(k = z$k[1], a = m[[1]], b = m[[2]], r = cor(z$x2, z$y2)) }))
  fit$text <- sprintf("slope %.2f, r %.2f", fit$b, fit$r); name <- function(k) c("No measurement error", paste0("Error in ", axis, ": 1 SD"), paste0("Error in ", axis, ": 2 SD"))[as.integer(k) + 1]
  ggplot(d) + geom_point(aes(x, y), colour = "grey75", size = 0.5) + geom_point(aes(x2, y2), size = 0.5, alpha = 0.7) +
    geom_abline(slope = 0.75, colour = "grey45", linetype = "42", linewidth = 0.5) + geom_abline(aes(slope = b, intercept = a), fit, colour = "#C03A3A", linewidth = 0.7) +
    geom_text(aes(-5.6, 5.6, label = text), fit, hjust = 0, size = 2.75, family = BOOK_FONT) +
    facet_wrap(~k, labeller = as_labeller(name)) + coord_cartesian(xlim = c(-6, 6), ylim = c(-6, 6)) + labs(x = "x", y = "y") + theme_book()
}
.web_picture("noisy-x", 5.35, 2.1, .noisy("x"))
.web_picture("noisy-y", 5.35, 2.1, .noisy("y"))
# ch 8: what the app in "Minimizing Sampling Error" shows for each of its nine settings (assets/sampling/minimizing_sampling_error.html)
.web_picture("sample-size", 5.35, 3.2, function() {
  hillside <- utils::read.csv("datasets/sr_census.csv"); set.seed(215)      # so the first plot has the 500 samples of 8.2
  kinds <- list('bold("Both")' = c("X", "P"), 'bolditalic("xantiana")' = "X", 'bolditalic("parviflora")' = "P"); sizes <- c(10, 30, 90)
  setting <- function(kind, n) {
    area <- hillside$petal_area[hillside$subspecies %in% kinds[[kind]]]; estimate <- replicate(500, mean(sample(area, n)))
    data.frame(kind = sprintf("atop(%s, \"SD %.2f\")", kind, stats::sd(area)), n = n, estimate = estimate, parameter = mean(area), se = sprintf("SE %.3f", stats::sd(estimate)))
  }
  d <- do.call(rbind, lapply(names(kinds), function(kind) do.call(rbind, lapply(sizes, function(n) setting(kind, n))))); d$kind <- factor(d$kind, unique(d$kind))
  ggplot(d, aes(estimate)) + geom_histogram(binwidth = 0.05, colour = "white", linewidth = 0.15) +
    geom_vline(aes(xintercept = parameter), unique(d[c("kind", "n", "parameter")]), colour = "#C03A3A", linetype = "42", linewidth = 0.5) +
    geom_text(aes(ifelse(parameter > 1, 0.1, 2.5), Inf, label = se, hjust = ifelse(parameter > 1, 0, 1)), unique(d[c("kind", "n", "parameter", "se")]), vjust = 1.8, size = 2.75, family = BOOK_FONT) +
    facet_grid(kind ~ n, scales = "free_y", labeller = labeller(kind = label_parsed, n = function(n) paste("Samples of", n))) +
    scale_x_continuous(limits = c(0, 2.6), breaks = seq(0, 2.5, 0.5), expand = c(0, 0), oob = scales::oob_keep) + scale_y_continuous(breaks = scales::breaks_extended(3), expand = expansion(mult = c(0, 0.08))) +
    labs(x = "Mean petal area in a sample (cm\u00b2)", y = "Samples") + theme_book() + theme(strip.text.y = element_text(angle = 0, margin = margin(l = 6, r = 6)))
})
# ch 9: the same for the app in "Confidence Intervals" (assets/sampling/confidence_intervals.html)
.web_picture("confidence-intervals", 5.35, 4.3, function() {
  hillside <- utils::read.csv("datasets/sr_census.csv"); set.seed(53)      # close to what we expect in the long run
  kinds <- list('bold("Both")' = c("X", "P"), 'bolditalic("xantiana")' = "X", 'bolditalic("parviflora")' = "P"); sizes <- c(10, 30, 90)
  setting <- function(kind, n) {
    area <- hillside$petal_area[hillside$subspecies %in% kinds[[kind]]]; ends <- replicate(100, { one <- sample(area, n); stats::quantile(colMeans(matrix(sample(one, 1000 * n, replace = TRUE), n)), c(0.025, 0.975)) })
    d <- data.frame(kind = sprintf("atop(%s, \"SD %.2f\")", kind, stats::sd(area)), n = n, sample = 1:100, low = ends[1, ], high = ends[2, ], parameter = mean(area)); d$caught <- d$low <= d$parameter & d$parameter <= d$high
    d$said <- sprintf("%d caught it, width %.2f", sum(d$caught), mean(d$high - d$low)); d
  }
  d <- do.call(rbind, lapply(names(kinds), function(kind) do.call(rbind, lapply(sizes, function(n) setting(kind, n))))); d$kind <- factor(d$kind, unique(d$kind)); one <- d[d$sample == 1, ]
  ggplot(d, aes(y = sample)) + geom_segment(aes(x = low, xend = high, yend = sample, colour = caught, linewidth = caught)) +
    geom_segment(aes(x = parameter, xend = parameter, y = 0, yend = 102), one, colour = "#C03A3A", linetype = "42", linewidth = 0.5) +
    geom_text(aes(1.3, 111, label = said), one, size = 2.75, family = BOOK_FONT) +
    facet_grid(kind ~ n, labeller = labeller(kind = label_parsed, n = function(n) paste("Samples of", n))) +
    scale_colour_manual(values = c("TRUE" = "#2F62B5", "FALSE" = "black"), guide = "none") + scale_linewidth_manual(values = c("TRUE" = 0.2, "FALSE" = 0.5), guide = "none") +
    scale_x_continuous(limits = c(0, 2.6), breaks = seq(0, 2.5, 0.5), expand = c(0, 0)) + scale_y_continuous(breaks = NULL, limits = c(0, 121), expand = c(0, 0)) +
    labs(x = "Mean petal area (cm\u00b2)", y = "100 samples") + theme_book() + theme(strip.text.y = element_text(angle = 0, margin = margin(l = 6, r = 6)))
})
