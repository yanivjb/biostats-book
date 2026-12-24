# One frame of the animation, drawn fresh so it matches the other figures
.print_pending <- c(.print_pending, qr_note("animation-boot-dist-cartoon",
  paste0(PRINT_SITE, "figs/stats_foundations/uncertainty/boot_dist_cartoon.gif"), "Watch the animation"))
library(patchwork)
for (s in 1:200) {                                       # a sample whose mean matches the one in the animation's frame, 0.143
  set.seed(s); one <- slice_sample(gc_rils, prop = 1, replace = TRUE); m <- mean(one$prop_hybrid); if (round(m, 3) == 0.143) break
}
so_far <- c(replicate(493, mean(sample(gc_rils$prop_hybrid, replace = TRUE))), m)
no_y <- theme(axis.text.y = element_blank(), axis.title.y = element_blank(), panel.grid.major.y = element_blank())
line <- function(x, col) geom_vline(xintercept = x, colour = col, linetype = "42", linewidth = 0.5)
left <- ggplot(one, aes(prop_hybrid, fill = id)) + geom_histogram(breaks = seq(0, 1, length.out = 10), colour = "white", linewidth = 0.2, show.legend = FALSE) +
  line(0.151, "#C03A3A") + line(m, "#2F62B5") +
  annotate("text", x = 0.62, y = 45, label = paste0("Estimated proportion\nhybrid = ", format(round(m, 3), nsmall = 3)), size = 2.75, family = BOOK_FONT, lineheight = 0.95) +
  labs(title = "Bootstrap sample 494", x = "Proportion hybrid (individual)") + theme_book() + no_y
right <- ggplot(data.frame(e = so_far), aes(e)) + geom_histogram(bins = 30, fill = "grey65", colour = "white", linewidth = 0.25) +
  line(0.151, "#C03A3A") + annotate("point", x = m, y = 0, colour = "#2F62B5", size = 2) +
  labs(title = "Cumulative bootstrap distribution", x = "Mean proportion hybrid (sample estimate)") + theme_book() + no_y
left + right
