# Eight small panels: what is plotted goes over each column, the data set beside each row
.original()
rows <- list(list(iris$Petal.Length, "Iris petal length"), list(msleep$bodywt, "Mammal body weight")); k <- 0
panels <- unlist(lapply(rows, function(r) { d <- data.frame(v = r[[1]]); n <- if (k == 0) c("Histogram", "Density plot", "QQ plot", "CDF") else rep("", 4)
  p <- list(ggplot(d, aes(v)) + geom_histogram(bins = 20) + labs(x = r[[2]], y = "Count"),
            ggplot(d, aes(v)) + geom_density(fill = "grey", linewidth = 0.4) + labs(x = r[[2]], y = "Density"),
            ggplot(d, aes(sample = v)) + geom_qq(size = 0.5) + geom_qq_line(linewidth = 0.4) + labs(x = "Theoretical quantile", y = r[[2]]),
            ggplot(d, aes(v)) + stat_ecdf(linewidth = 0.4) + labs(x = r[[2]], y = "Cumulative proportion"))
  out <- Map(function(q, i) q + labs(title = paste0(LETTERS[k + i], ". ", n[i])), p, 1:4); k <<- k + 4; out }), recursive = FALSE)
patchwork::wrap_plots(panels, nrow = 2) & theme_book() & scale_x_continuous(breaks = scales::breaks_extended(3)) &
  theme(axis.title = element_text(size = 7.4), axis.text = element_text(size = 6.8), plot.title = element_text(size = 8.6))
