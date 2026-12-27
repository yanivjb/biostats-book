# One look for every plot in the book, on the website and in print. A page gets it by loading this file, after _common.R.
# (The two chapters on better figures do not load it, so their plots keep ggplot's own look.)
# Set text sizes, colours and plot sizes here, not in a chapter.
#   In the main column:   6 inches wide (the default); set only #| fig-height
#   In the margin:        #| column: margin, #| fig-width: 3, and a fig-height that suits it
#   Across the page:      #| column: page-right, #| fig-width: 8 (10 for four plots in a row), and a fig-height that suits it
# White or pale points: use shape = 21 with a dark outline, so they show on a white background.
# At these sizes the text is about the size of the page's own text, and still readable on a phone.
# Print draws the same plots smaller, so it sets a smaller size and its own font (print/_figures.R).
library(ggplot2)

# The font of the captions, Source Sans 3 (its files are in print/fonts), for every plot on a web page, whatever its theme.
# "" is the font R uses when a plot does not name one; "symbol" is the one it uses for Greek letters in expression().
# try(): if this ever fails, the page still builds, with R's own font in its plots.
use_book_font <- function() try({
  folder <- "print/fonts"; while (!dir.exists(folder) && nchar(folder) < 60) folder <- file.path("..", folder)
  file <- function(style) normalizePath(file.path(folder, paste0("SourceSans3-", style, ".otf")), mustWork = TRUE)
  systemfonts::register_font("", plain = file("Regular"), bold = file("Semibold"), italic = file("It"), bolditalic = file("SemiboldIt"))
  systemfonts::register_font("symbol", plain = file("Regular"))
  if (isNamespaceLoaded("showtext")) {      # with the emojifont package (the GLM chapter) showtext draws all the text, so it needs the font and the size too
    sysfonts::font_add("Source Sans 3", regular = file("Regular"), bold = file("Semibold"), italic = file("It"), bolditalic = file("SemiboldIt"))
    showtext::showtext_opts(dpi = 192)
    theme_set(theme_book(font = "Source Sans 3")); update_geom_defaults("text", list(family = "Source Sans 3"))
  }
  knitr::opts_chunk$set(dev = "ragg_png")
})
if (knitr::is_html_output()) use_book_font()

# For a page whose plots change as the text scrolls (assets/plot-steps.html, chapter 2): R saves each plot as an .svg file, too, which says where every
# point is. Put it in the page's first chunk, after this file is loaded.
plots_that_move <- function() if (knitr::is_html_output() && requireNamespace("svglite", quietly = TRUE)) {
  folder <- "print/fonts"; while (!dir.exists(folder) && nchar(folder) < 60) folder <- file.path("..", folder)
  font <- function(style) list(alias = "Source Sans 3", file = normalizePath(file.path(folder, paste0("SourceSans3-", style, ".otf"))))
  knitr::opts_chunk$set(dev = c("ragg_png", "svglite"), dev.args = list(svglite = list(user_fonts = list(sans = list(plain = font("Regular"), bold = font("Semibold"), italic = font("It"), bolditalic = font("SemiboldIt"))))))
}

# (inherit.blank: a chapter can still switch things off with element_blank())
theme_book <- function(size = getOption("book.text", 12.5), font = getOption("book.font", "")) theme_minimal(base_size = size, base_family = font) + theme(
  text = element_text(colour = "grey15"),
  plot.background = element_rect(fill = "white", colour = NA),        # so plots stay readable in dark mode
  axis.title = element_text(size = size), axis.text = element_text(size = size * 0.9, colour = "grey30"),
  axis.title.x = element_text(margin = margin(t = size / 2), inherit.blank = TRUE), axis.title.y = element_text(margin = margin(r = size / 1.7), inherit.blank = TRUE),
  panel.border = element_rect(colour = "grey65", fill = NA, linewidth = 0.5),        # a thin box around every plot and every facet
  axis.ticks = element_line(colour = "grey45", linewidth = 0.3), axis.ticks.y = element_blank(),
  axis.ticks.length = unit(size / 4, "pt"),
  panel.grid.minor = element_blank(), panel.grid.major.x = element_blank(),
  panel.grid.major.y = element_line(colour = "grey90", linewidth = 0.3, inherit.blank = TRUE), panel.spacing.x = unit(size * 1.2, "pt"), panel.spacing.y = unit(size * 0.5, "pt"),
  plot.title = element_text(size = size * 1.05, face = "bold", margin = margin(b = size * 0.6)), plot.title.position = "plot",
  plot.tag = element_text(size = size * 1.1, face = "bold"),
  strip.background = element_rect(fill = "grey90", colour = "grey65", linewidth = 0.5),   # a shaded title bar on facets
  strip.text = element_text(size = size, face = "bold", margin = margin(size * 0.25, size * 0.25, size * 0.25, size * 0.25)),
  legend.title = element_text(size = size * 0.95), legend.text = element_text(size = size * 0.93),
  legend.key.size = unit(size * 1.05, "pt"), legend.margin = margin(0, 0, 0, 0), legend.box.spacing = unit(size * 0.6, "pt"),
  plot.margin = margin(size / 4, size / 2, size / 4, size / 4))

# Colours for groups: one set each for two, three, four and five groups (ggplot picks the right one).
# Red with teal, and red, green, blue, as in ggplot's own colours, so captions that name a colour stay true,
# but darker, to show up on white and be told apart by colour-blind readers.
book_colours <- list(c("#B02E30", "#1391B5"),
                     c("#B02E30", "#3F9A60", "#3A78D8"),
                     c("#B02E30", "#CC8412", "#1391B5", "#6B45B0"),
                     c("#B02E30", "#C27A12", "#3F9A6C", "#3A7FDD", "#6B45B0"))
book_colours <- c(book_colours, lapply(6:10, function(n) scales::hue_pal(l = 50)(n)))     # six to ten groups: ggplot's own colours, darker

theme_set(theme_book())
options(ggplot2.discrete.colour = book_colours, ggplot2.discrete.fill = book_colours)

# Plot sizes. Plots fill the column; pictures keep the size they had
knitr::opts_chunk$set(fig.width = 6, fig.height = 3.4)
knitr::opts_hooks$set(dev = function(options) {
  picture <- any(grepl("include_graphics", options$code))
  if (!picture && (is.null(options$out.width) || options$out.width == "95%")) options$out.width <- "100%"     # 95% is the default in _common.R
  options
})

# Animations, in the same style. The chapters load the finished GIF, so this runs only when you want to make it again:
# run the page's chunks down to the one with save_animation() in it. (It needs the gifski package.)
#   draw:     a function that makes the plot for one frame
#   frames:   what to give it, one at a time
#   seconds:  how long a frame shows: one number, or one for each frame
#   width, height: in inches, as for other plots
save_animation <- function(draw, frames, file, width = 8, height = 3, seconds = 0.5, dpi = 160) {
  folder <- tempfile(); dir.create(folder); tick <- min(seconds)
  use_book_font(); ragg::agg_png(file.path(folder, "%04d.png"), width = width, height = height, units = "in", res = dpi)
  for (f in frames) print(draw(f))
  dev.off()
  gifski::gifski(rep(list.files(folder, full.names = TRUE), times = round(rep_len(seconds, length(frames)) / tick)), file,
                 width = width * dpi, height = height * dpi, delay = tick, progress = FALSE)
  invisible(file)
}
no_y_axis <- function() theme(axis.text.y = element_blank(), axis.title.y = element_blank(), panel.grid.major.y = element_blank())
true_line <- function(x) geom_vline(xintercept = x, color = "#C03A3A", linetype = "42", linewidth = 0.8)      # the parameter, or the original sample
estimate_line <- function(x) geom_vline(xintercept = x, color = "#2F62B5", linetype = "42", linewidth = 0.8)  # the estimate in this frame
