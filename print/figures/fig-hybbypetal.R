gc_rils |> filter(!is.na(petal_color)) |>
  ggplot(aes(petal_color, prop_hybrid, fill = petal_color)) +
  geom_jitter(shape = 21, colour = "grey45", stroke = 0.3, size = 1.5, height = 0, width = 0.2) +
  stat_summary(fun.data = "mean_cl_boot", colour = "#2F9E0B", linewidth = 0.9, size = 0.4) +
  scale_fill_manual(values = c("#EBA9C4", "white")) +
  labs(x = "Petal color", y = "Proportion hybrid seed") + theme_book() + theme(legend.position = "none")
