library(patchwork)
.pair <- function(x, y, title, xlab, ylab) ggplot(gc_rils, aes(x = {{ x }}, y = {{ y }})) + geom_point(size = 0.8, alpha = 0.5) +
  geom_smooth(method = "lm", se = FALSE, linewidth = 0.7) + labs(title = title, x = xlab, y = ylab) + theme(axis.text = element_blank())
.pair(asd_mm, prop_hybrid, "A", "Anther stigma distance", "Proportion hybrid") +
  .pair(petal_area_mm, asd_mm, "B", "Petal area", "Anther stigma distance") +
  .pair(petal_area_mm, prop_hybrid, "C", "Petal area", "Proportion hybrid")
