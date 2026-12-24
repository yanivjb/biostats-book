ggplot(tidy_anscombe, aes(x = x, y = y)) +
  geom_smooth(method = "lm", se = FALSE, color = "#2F62B5", fullrange = TRUE, linetype = "42", linewidth = 0.7) +
  geom_point(alpha = 0.6) +
  geom_point(data = tidy_anscombe |> group_by(dataset) |> summarise(x = mean(x), y = mean(y)), color = "#C03A3A", shape = 17, size = 3) +
  facet_wrap(~dataset, nrow = 1, labeller = as_labeller(\(d) paste("Dataset", d)))
