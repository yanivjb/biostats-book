# Loaded into every page while the website is built (see _environment-web).
# A data file that doesn't download is tried again: one slow answer from another site used to stop the whole build.
# If it never downloads, the copy in datasets/ is used, when there is one with the same file name.
if (file.exists("~/.Rprofile")) source("~/.Rprofile")      # your own settings, which R would otherwise skip
book_folder <- normalizePath(getwd())      # R starts in the book's folder, then moves to each page's
setHook(packageEvent("readr", "onLoad"), function(...) {
  read_once <- readr::read_csv
  no_answer <- function(w) if (startsWith(conditionMessage(w), "Failed to open")) invokeRestart("muffleWarning")
  utils::assignInNamespace("read_csv", function(file, ...) {
    if (is.character(file) && length(file) == 1 && grepl("^https?://", file)) for (seconds in c(5, 15, 30, 60)) {
      d <- tryCatch(withCallingHandlers(read_once(file, ...), warning = no_answer), error = identity)
      if (!inherits(d, "error")) return(d)
      cat("Could not download ", file, "\nTrying again in ", seconds, " seconds\n", sep = "", file = stderr())
      Sys.sleep(seconds)
    }
    if (is.character(file) && length(file) == 1 && grepl("^https?://", file)) {
      saved <- file.path(book_folder, "datasets", basename(file))
      if (file.exists(saved)) {
        cat("Still could not download ", file, "\nUsing the copy in datasets/\n", sep = "", file = stderr())
        return(read_once(saved, ...))
      }
    }
    read_once(file, ...)
  }, "readr")
})
# A table made with datatable() takes its caption from `tbl-cap`, as other tables do.
setHook(packageEvent("DT", "onLoad"), function(...) {
  registerS3method("knit_print", "datatables", function(x, options = list(), ...) {
    caption <- options$`tbl-cap`
    if (is.character(caption) && is.null(x$x$caption)) {
      caption <- gsub("`([^`]+)`", "<code>\\1</code>", htmltools::htmlEscape(caption))
      x$x$caption <- as.character(htmltools::tags$caption(htmltools::HTML(caption)))
    }
    utils::getFromNamespace("knit_print.htmlwidget", "htmlwidgets")(x, options = options, ...)
  }, envir = asNamespace("knitr"))
})
