# The animations of "which value makes the sum of squared residuals smallest?" as a still: two proposed values, one per row.
# d: x, y. fit(v): the predicted y for proposed value v. values: a poor one and the best one. grid: values for the curve.
ss_figure <- function(d, fit, values, grid, what, digits, xlab, curve_y = "SS residual") {
  library(patchwork)
  ss <- function(v) sum((d$y - fit(v))^2)
  curve <- data.frame(v = grid, ss = vapply(grid, ss, 1)); top <- sqrt(max(curve$ss))
  shade <- function(s) scales::viridis_pal(option = "plasma", end = 0.86)(101)[1 + round(100 * (s - min(curve$ss)) / diff(range(curve$ss)))]
  low <- min(0, vapply(values, function(v) min(fit(v)), 1))
  row <- function(v, first) {
    s <- ss(v); hue <- shade(s); last <- !first
    a <- ggplot(transform(d, fitted = fit(v)), aes(x, y)) +
      geom_segment(aes(xend = x, yend = fitted), colour = hue, linewidth = 0.25) + geom_point(size = 0.55) +
      geom_line(aes(y = fitted), colour = hue, linewidth = 0.8) + coord_cartesian(ylim = c(low, 1.02)) +
      labs(title = paste0("Proposed ", what, ": ", sub("^-", "\u2212", formatC(v, format = "f", digits = digits))), x = if (last) xlab, y = "Proportion hybrid") + theme_book()
    b <- ggplot() + annotate("rect", xmin = 0, ymin = 0, xmax = sqrt(s), ymax = sqrt(s), fill = hue, alpha = 0.85) +
      annotate("text", x = sqrt(s) / 2, y = sqrt(s) / 2, label = formatC(s, format = "f", digits = 2), family = BOOK_FONT, size = 3, colour = if (first) "black" else "white", fontface = "bold") +
      coord_equal(xlim = c(0, top), ylim = c(0, top)) + scale_x_continuous(breaks = 0:3) + scale_y_continuous(breaks = 0:3) +
      labs(title = "SS residual", x = if (last) expression(sqrt("SS residual")), y = expression(sqrt("SS residual"))) + theme_book()
    c <- ggplot(curve, aes(v, ss)) + geom_vline(xintercept = values[2], colour = "#C03A3A", linetype = "42", linewidth = 0.4) + geom_line(linewidth = 0.5) +
      annotate("point", x = v, y = s, colour = hue, size = 2.6) +
      labs(title = if (first) "Far from the minimum" else "The minimum", x = if (last) paste("Proposed", what), y = curve_y) + theme_book()
    list(a, b, c)
  }
  wrap_plots(c(row(values[1], TRUE), row(values[2], FALSE)), ncol = 3, widths = c(1.25, 1, 1))
}
