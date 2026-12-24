# The animation as a still, redrawn from its own data, with the QR code to the moving version
.print_pending <- c(.print_pending, qr_note("animation-slope-combined", paste0(PRINT_SITE, "figs/summarizing_data/linear_models/slope_combined.gif"), "Watch the animation"))
source(file.path(PRINT_ROOT, "print/figures/_sum_of_squares.R"))
d <- setNames(na.omit(gc_rils[c("petal_area_mm", "prop_hybrid")]), c("x", "y"))
ss_figure(d, function(v) mean(d$y) + v * (d$x - mean(d$x)), values = c(-0.01, cov(d$x, d$y) / var(d$x)), grid = seq(-0.01, 0.02, length.out = 200),
          what = "slope", digits = 4, xlab = "Petal area (mm\u00b2)")
