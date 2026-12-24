# The highlighted plant is drawn last, so no other point covers it
.original()
d <- transform(gc_rils, i = seq_len(nrow(gc_rils)))
ggplot(d, aes(petal_area_mm, prop_hybrid)) + geom_smooth(method = "lm", se = FALSE, linewidth = 0.8) + geom_point(size = 1.1) +
  geom_point(data = d[3, ], colour = "turquoise3", size = 2.8) + labs(x = "Petal area (mm\u00b2)", y = "Proportion hybrid") + theme_book()
