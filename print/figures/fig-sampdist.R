# The chapter's plot, with a QR code to the website, where it builds up one sample at a time
.print_pending <- c(.print_pending, qr_note("animation-petal-area-sampling-dist-cartoon", paste0(PRINT_SITE, "book_sections/sampling/sampling_error.html#fig-sampdist"), "Watch the animation"))
.original()
.book_plot(last_plot())
