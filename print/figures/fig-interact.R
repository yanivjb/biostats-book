# Four small panels with shorter titles; the lines and labels are the chapter's
.original()
name <- c("A. Main effect of A", "B. Main effect of B", "C. Main effect of B,\nand interaction", "D. No main effect,\nbut interaction")
panels <- Map(function(p, n, first) { p$layers[[2]]$aes_params$size <- 2.9; p$layers[[2]]$aes_params$family <- BOOK_FONT; p$layers[[1]]$aes_params$linewidth <- 0.8
  p + labs(title = n, y = if (first) "Y" else NULL) }, list(plot_a, plot_b, plot_b_interaction, plot_interaction), name, c(TRUE, FALSE, FALSE, FALSE))
patchwork::wrap_plots(panels, nrow = 1) & theme_book() & theme(legend.position = "none", axis.ticks = element_blank(), axis.text.y = element_blank(), panel.grid.major = element_blank())
