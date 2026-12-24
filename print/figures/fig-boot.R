# The two panels at the same height, without the marginal histograms; 2,000 of the 10,000 bootstrap samples are drawn
.original()
b <- boot_regression |> ungroup() |> pivot_wider(id_cols = replicate, names_from = term, values_from = estimate); est <- coef(hybrid_lm); set.seed(1); b2 <- slice_sample(b, n = 2000)
one <- ggplot(gc_rils, aes(petal_area_mm, prop_hybrid)) + geom_abline(aes(slope = petal_area_mm, intercept = intercept), slice_head(b2, n = 1000), alpha = 0.03, linewidth = 0.3) +
  geom_point(size = 0.8, alpha = 0.6) + geom_abline(slope = est[[2]], intercept = est[[1]], colour = "#C03A3A", linewidth = 0.8) + labs(x = "Petal area (mm\u00b2)", y = "Proportion hybrid", title = "A. Bootstrapped regression lines")
two <- ggplot(b2, aes(intercept, petal_area_mm)) + geom_point(size = 0.5, alpha = 0.25) + geom_point(data = data.frame(intercept = est[[1]], petal_area_mm = est[[2]]), colour = "#C03A3A", size = 2) +
  labs(x = "Intercept", y = "Slope", title = "B. Bootstrapped slopes and intercepts")
patchwork::wrap_plots(one, two, nrow = 1) & theme_book() & theme(plot.title = element_text(size = 8.6))
