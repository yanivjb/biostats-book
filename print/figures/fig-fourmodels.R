# Smaller points, lines and labels, so four panels fit; the lines keep their dark edges
.original()
p <- last_plot()
look <- list(list(size = 0.9, stroke = 0.25), list(linewidth = 1.1), list(linewidth = 0.55), list(linewidth = 0.55), list(size = 2.4, stroke = 0.6), list(size = 2.75, family = BOOK_FONT))
for (i in seq_along(look)) p$layers[[i]]$aes_params[names(look[[i]])] <- look[[i]]
p + scale_fill_manual(values = c(pink = "#EBA9C4", white = "white")) +
  scale_color_manual(values = c(pink = "#EBA9C4", white = "white", both = "grey20")) +
  theme_book() + theme(legend.position = "none", panel.spacing.x = unit(0.7, "lines"))
