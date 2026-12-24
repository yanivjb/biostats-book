# Redrawn from figs/stats_foundations/study_design/explanations.jpeg, so it prints sharply
box <- data.frame(x = c(1, 1, 3, 3, 5, 4.55, 5.45, 7, 7), y = c(2, 0, 2, 0, 2, 0, 0, 2, 0), l = c("A", "B", "B", "A", "C", "A", "B", "B", "A"))
arrow_at <- data.frame(x = c(1, 3, 4.8, 5.2), xend = c(1, 3, 4.6, 5.4))
head <- data.frame(x = c(1, 3, 5, 7), l = c("A causes B", "B causes A", "C causes A and B", "False positive"))
ggplot(box, aes(x, y)) + geom_segment(data = arrow_at, aes(x = x, xend = xend, y = 1.6, yend = 0.45), inherit.aes = FALSE, arrow = arrow(length = unit(5, "pt"), type = "closed"), linewidth = 0.6) +
  geom_tile(aes(fill = l), width = 0.78, height = 0.72) + geom_text(aes(label = l), family = BOOK_FONT, fontface = "bold", size = 3) +
  geom_text(data = head, aes(x, 2.95, label = l), family = BOOK_FONT, fontface = "bold", size = 3.05, inherit.aes = FALSE) +
  annotate("text", x = 7, y = 1, label = "No real association", family = BOOK_FONT, size = 2.75) +
  scale_fill_manual(values = c(A = "#A9D3C3", B = "#F2BFA5", C = "#BFC6E3")) + coord_cartesian(xlim = c(0.2, 7.8), ylim = c(-0.4, 3.2), expand = FALSE) +
  theme_void() + theme(legend.position = "none")
