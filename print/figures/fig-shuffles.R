# The chapter's plot with smaller ids on the cards, and a QR code to the website, where the labels get shuffled
.print_pending <- c(.print_pending, qr_note("animation-shuffles", paste0(PRINT_SITE, "book_sections/shuffling/permute.html#fig-shuffles"), "Watch the animation"))
.original()
plot_cards <- .book_plot(plot_cards, FALSE); plot_cards$layers[[4]]$aes_params$size <- 2
plot_cards / .book_plot(plot_perms, FALSE) + plot_layout(heights = c(1.6, 1))
