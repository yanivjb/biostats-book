# Still versions of the clickable plots in chapters 15 and 19, drawn in the book's style (see `web-only:` in figures.yml).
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
