# Three residuals vs leverage plots, in the book's style
.original()
three <- Map(function(d, title) .leverage_plot(lm(y ~ x, data = d), title), list(outlier_point, highleverage_point, influential_point), c("A. Outlier", "B. High leverage", "C. Influential"))
patchwork::wrap_plots(three, nrow = 1, guides = "collect", axis_titles = "collect_y") & theme(legend.position = "bottom")
