# The Dobzhansky-Muller model, redrawn so it prints clearly (the web version is a picture on Wikipedia)
box <- data.frame(x = c(2, 1.25, 2.75, 2), y = c(3, 2, 2, 1), g = c("AABB", "aaBB", "AAbb", "AaBb"), end = c("no", "no", "no", "yes"))
note <- data.frame(x = c(2.24, 1.01, 2.99, 2.24), y = c(3, 2, 2, 1), side = c(0, 1, 0, 0), what = c("Ancestral population", "Population 1:\nA evolves into a", "Population 2:\nB evolves into b", "Hybrid: a and b\nmeet for the first time"))
arrow <- data.frame(x = c(1.87, 2.13, 1.37, 2.63), y = c(2.75, 2.75, 1.75, 1.75), xend = c(1.38, 2.62, 1.85, 2.15), yend = c(2.27, 2.27, 1.27, 1.27))
ggplot(box) + geom_segment(aes(x, y, xend = xend, yend = yend), arrow, arrow = arrow(length = unit(0.07, "in"), type = "closed"), linewidth = 0.4, colour = "grey35") +
  geom_label(aes(x, y, label = g, fill = end), size = 3.6, family = BOOK_FONT, fontface = "bold", label.size = 0.3, label.padding = unit(0.3, "lines")) +
  geom_text(aes(x, y, label = what, hjust = side), note, size = 2.8, family = BOOK_FONT, colour = "grey25", lineheight = 0.95) + scale_fill_manual(values = c(no = "#e4ecd8", yes = "#f6dfe3"), guide = "none") +
  coord_cartesian(xlim = c(0.2, 3.8), ylim = c(0.75, 3.2), clip = "off") + theme_void()
