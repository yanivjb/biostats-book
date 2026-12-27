# The last frame of the animation, redrawn from its own data and code, with the QR code to the moving version
.print_pending <- c(.print_pending, qr_note("animation-petal-area-sampling-dist-cartoon", paste0(PRINT_SITE, "figs/stats_foundations/sampling/petal_area_sampling_dist_cartoon.gif"), "Watch the animation"))
library(patchwork)
set.seed(12)
pop <- readr::read_csv("https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_hz_phenotypes.csv", show_col_types = FALSE)
pop <- na.omit(round(pop$avg_petal_area[pop$site == "SAW"], digits = 2))
draws <- replicate(500, sample(pop, 10)); means <- colMeans(draws); last <- data.frame(petal_area = draws[, 500])
truth <- geom_vline(xintercept = mean(pop), colour = "#C03A3A", linetype = "42", linewidth = 0.5)
A <- ggplot(last, aes(petal_area)) + geom_histogram(binwidth = 0.3, boundary = 0, fill = "grey62", colour = "white", linewidth = 0.25) + truth +
  geom_vline(xintercept = means[500], colour = "#2F62B5", linetype = "42", linewidth = 0.5) + coord_cartesian(xlim = c(0, 2.2)) +
  labs(title = "Sample 500: ten plants", x = "Petal area", y = "Plants") + theme_book()
B <- ggplot(data.frame(m = means), aes(m)) + geom_histogram(binwidth = 0.07, fill = "grey62", colour = "white", linewidth = 0.25) + truth +
  annotate("point", x = means[500], y = 0, colour = "#2F62B5", size = 1.9) + coord_cartesian(xlim = c(0, 2.2)) +
  labs(title = "Sampling distribution: 500 means", x = "Mean petal area in a sample of ten", y = "Samples") + theme_book()
A | B
