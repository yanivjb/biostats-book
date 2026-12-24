# The two plants in the text are easy to miss in print, so they are drawn larger
.original()
d <- transform(gc_rils[!is.na(gc_rils$prop_hybrid), "prop_hybrid"], i = seq_along(prop_hybrid)); m <- mean(d$prop_hybrid); two <- d[c(14, 96), ]
ggplot(d, aes(i, prop_hybrid)) + geom_hline(yintercept = m, colour = "#C03A3A", linetype = "42", linewidth = 0.5) + geom_point(size = 1, alpha = 0.6) +
  annotate("segment", x = 14, xend = 14, y = m, yend = two$prop_hybrid[1], colour = "#3A8F0B", linetype = "42", linewidth = 0.5) +
  geom_point(data = two, colour = "#3A8F0B", size = 2) + geom_text(data = two, aes(label = i), nudge_x = 2.6, size = 2.75, family = BOOK_FONT, colour = "#3A8F0B", fontface = "bold") +
  labs(x = "i", y = "Proportion hybrid") + theme_book()
