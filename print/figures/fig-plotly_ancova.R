# At print size the outlined lines and the two X marks need their own sizes
.original()
d <- augmented_data
ggplot(d, aes(petal_area_mm, prop_hybrid, group = petal_color)) + geom_point(aes(fill = petal_color), shape = 21, size = 1.5, stroke = 0.35, colour = "grey30") +
  geom_line(aes(y = .fitted), colour = "grey30", linewidth = 1.5) + geom_line(aes(y = .fitted, colour = petal_color), linewidth = 0.8) +
  geom_point(data = gc_rils[1, ], shape = 4, size = 2.4, stroke = 1, colour = "black") + geom_point(data = gc_rils[3, ], shape = 4, size = 2.4, stroke = 1, colour = "#C03A3A") +
  scale_colour_manual(values = c("#EBA9C4", "white")) + scale_fill_manual(values = c("#EBA9C4", "white")) +
  annotate("label", x = c(114, 104), y = c(0.5, 0.2), label = c("Pink petals", "White petals"), fill = c("#EBA9C4", "white"), size = 2.75, family = BOOK_FONT) +
  coord_cartesian(xlim = c(25, 122)) + labs(x = "Petal area (mm\u00b2)", y = "Proportion hybrid seed") + theme_book() + theme(legend.position = "none")
