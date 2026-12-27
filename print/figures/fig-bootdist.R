# The chapter's plot, with a QR code to the website, where the replicates are picked one plant at a time
.print_pending <- c(.print_pending, qr_note("animation-boot-dist-cartoon", paste0(PRINT_SITE, "book_sections/uncertainty/bootstrap.html#fig-bootdist"), "Watch the animation"))
.original()
.book_plot(plot_boot)
