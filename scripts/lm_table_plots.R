# Draws the small plots in the table of linear models (book_sections/linear_models/_lm_table.qmd), from the book's Clarkia data.
# To change one, edit it here and run, from the book's folder: Rscript scripts/lm_table_plots.R
library(dplyr)
library(readr)
library(tidyr)
library(ggplot2)
source("_plot_style.R")
use_book_font()

# ---- The data, as in the chapters ----
link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/"
ril_data <- read_csv(paste0(link, "clarkia_rils.csv"))
rils <- ril_data |>
  filter(!is.na(prop_hybrid), !is.na(petal_color), !is.na(petal_area_mm))
gc_rils <- rils |>
  filter(location == "GC", !is.na(mean_visits))
lb_sr <- ril_data |>
  filter(location %in% c("LB", "SR"), !is.na(prop_hybrid)) |>
  group_by(ril) |>
  filter(n() == 2) |>
  ungroup()
clarkia_hz <- read_csv(paste0(link, "zones_df_admix_weight_cutoff0.9_gps_dist2het_phenos_excl_GC.csv")) |>
  rename(admix_proportion = `cutoff0.9`) |>
  filter(!is.na(admix_proportion), subsp == "P") |>
  mutate(site = if_else(site == "SAW", "SR", site),
         site = reorder(site, admix_proportion, FUN = mean))

# ---- The look: no numbers on the axes, just what they show ----
theme_set(theme_book(12) + theme(
  axis.text.y = element_blank(), panel.grid.major.y = element_blank(), legend.position = "none",
  axis.text.x = element_text(colour = "grey15", size = 12), axis.ticks = element_blank(),
  axis.title.x = element_text(margin = margin(t = 2)), axis.title.y = element_text(margin = margin(r = 3), lineheight = .85)))
petals <- scale_fill_manual(values = c(pink = "pink", white = "white"))
dots <- function(...) geom_point(shape = 21, colour = "grey45", size = 1.6, stroke = .35, ...)
spread <- position_jitter(width = .22, height = 0, seed = 1)
means <- stat_summary(fun = mean, geom = "crossbar", width = .65, linewidth = .5, colour = "black")
petal_lines <- function(model, dat) {       # a line in each color, with a dark edge so that the white one shows
  dat$fit <- predict(model)
  list(geom_line(aes(y = fit, group = petal_color), dat, colour = "grey15", linewidth = 2),
       geom_line(aes(y = fit, group = petal_color, colour = petal_color), dat, linewidth = 1.1),
       scale_colour_manual(values = c(pink = "#ED7FB0", white = "white")))
}
save_plot <- function(name, plot) ggsave(paste0("figs/linear_models/lm_table/", name, ".png"), plot, device = ragg::agg_png, width = 1.75, height = 1.3, dpi = 300)

# ---- One plot for each row ----
save_plot("one_mean", ggplot(gc_rils, aes("all plants", prop_hybrid)) + dots(fill = "grey85", position = spread) + means + labs(x = NULL, y = "Prop hybrids"))
save_plot("pairs", ggplot(lb_sr, aes(location, prop_hybrid)) + geom_line(aes(group = ril), colour = "grey65", linewidth = .3) +
  stat_summary(aes(group = 1), fun = mean, geom = "line", linewidth = 1.1) + scale_x_discrete(expand = expansion(add = .25)) + labs(x = NULL, y = "Prop hybrids"))
save_plot("two_means", ggplot(gc_rils, aes(petal_color, prop_hybrid, fill = petal_color)) + dots(position = spread) + means + petals + labs(x = NULL, y = "Prop hybrids"))
save_plot("many_means", ggplot(clarkia_hz, aes(site, admix_proportion)) + dots(fill = "grey85", position = spread) + means + labs(x = NULL, y = "Admixture\nproportion"))
area <- ggplot(gc_rils, aes(petal_area_mm, prop_hybrid)) + labs(x = "Petal area", y = "Prop hybrids") + theme(axis.text.x = element_blank())
save_plot("slope", area + dots(fill = "grey85") + geom_smooth(method = "lm", formula = y ~ x, se = FALSE, colour = "black", linewidth = 1.1))
save_plot("slope_and_color", area + dots(aes(fill = petal_color)) + petals + petal_lines(lm(prop_hybrid ~ petal_area_mm + petal_color, gc_rils), gc_rils))
save_plot("interaction", area %+% rils + dots(aes(fill = petal_color)) + petals + petal_lines(lm(prop_hybrid ~ petal_area_mm * petal_color, rils), rils))
