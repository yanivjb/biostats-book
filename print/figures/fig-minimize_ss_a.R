# The animation as a still, redrawn from its own data, with the QR code to the moving version
.print_pending <- c(.print_pending, qr_note("animation-mean-combined", paste0(PRINT_SITE, "figs/summarizing_data/linear_models/mean_combined.gif"), "Watch the animation"))
source(file.path(PRINT_ROOT, "print/figures/_sum_of_squares.R"))
y <- na.omit(gc_rils$prop_hybrid)
ss_figure(data.frame(x = seq_along(y), y = y), function(v) v, values = c(0.3, mean(y)), grid = seq(0, 0.301, length.out = 200), what = "mean", digits = 3, xlab = "Plant")
