# The chapter's plot with text that fits in the tables, and a QR code to the website, where the labels get shuffled
.print_pending <- c(.print_pending, qr_note("animation-shuffles", paste0(PRINT_SITE, "book_sections/shuffling/permute.html#fig-shuffles"), "Watch the animation"))
.original()
plot_table <- .book_plot(plot_table, FALSE)
plot_table$layers <- lapply(plot_table$layers, function(l) { if (inherits(l$geom, "GeomText")) l$aes_params$size <- 2.6; l })
plot_table / .book_plot(plot_perms, FALSE) + plot_layout(heights = c(1.7, 1))
