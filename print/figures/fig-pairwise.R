# Smaller titles and points, so all six panels fit
.original()
dots <- function() list(geom_point(size = 0.6, alpha = 0.4), geom_smooth(method = "lm", formula = y ~ x, linewidth = 0.6))
violins <- function() list(geom_violin(alpha = 0.5, linewidth = 0.3), geom_sina(size = 0.5, alpha = 0.3), stat_summary(fun.data = mean_se, colour = "#C03A3A", geom = "errorbar", width = 0.25, linewidth = 0.7), scale_fill_manual(values = c("pink", "white")))
draw <- function(p, geoms) { p$layers <- list(); p$scales <- p$scales$clone(); p$scales$scales <- list(); p + geoms }
panels <- list(draw(a, violins()), draw(b, dots()), draw(c, dots()), draw(d, violins()), draw(e, dots()), draw(f, violins()))
patchwork::wrap_plots(panels, nrow = 2) & theme_book() &
  theme(legend.position = "none", plot.title.position = "panel", plot.title = element_text(size = 7.8, face = "bold"), plot.subtitle = element_text(size = 7.2, face = "plain"),
        axis.title = element_text(size = 7.4), axis.text = element_text(size = 7))
