# Legend beside the plot, so it doesn't cover the points
.original()
last_plot() + labs(y = "Admixture proportion", colour = "Site") + theme_book() +
  theme(axis.text.x = element_blank(), axis.title.x = element_blank(), axis.ticks.x = element_blank(), legend.position = "right")
