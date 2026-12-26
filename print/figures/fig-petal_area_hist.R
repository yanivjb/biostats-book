# The chapter's histogram, with room on the right for the last number on the x axis
.book_plot(ggplot(gc_rils, aes(x = petal_area_mm)) + geom_histogram(bins = 12, color = "white")) +
  theme(plot.margin = margin(2, 9, 2, 2))
