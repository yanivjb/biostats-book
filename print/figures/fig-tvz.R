# The web shows an animation; in print, three of its t distributions on one plot, with a QR code to the animation
v <- seq(-5, 5, 0.02); df <- c(1, 3, 30)
t <- do.call(rbind, lapply(df, function(k) data.frame(value = v, density = dt(v, k), df = factor(k, df))))
print(ggplot2::ggplot(t, ggplot2::aes(value, density)) + ggplot2::geom_line(ggplot2::aes(linetype = df), linewidth = 0.55) +
  ggplot2::geom_line(data = data.frame(value = v, density = dnorm(v)), colour = "#C03A3A", linewidth = 0.8) +
  ggplot2::annotate("text", x = 1.05, y = 0.33, label = "Z", colour = "#C03A3A", size = 3.4, family = BOOK_FONT) +
  ggplot2::scale_linetype_manual(values = c("13", "42", "solid"), name = "t, degrees\nof freedom") + ggplot2::labs(x = "Value", y = "Probability density") + theme_book())
.print_pending <- c(.print_pending, qr_note("animation-tvz", paste0(PRINT_SITE, "figs/linear_models/t/tvz.gif"), "Watch the animation"))
