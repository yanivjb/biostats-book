# Makes the print book and the activity book as PDFs.
#   In RStudio: open this file and click Source (top right of this pane).
#   In a terminal: Rscript make_pdfs.R
# The PDFs land in the folder pdfs/. The first run draws every plot, so it is slow; after that only changed chapters are redone.
# Needs an internet connection, because the chapters load their data from links.

# Find the book's folder from this file, so it doesn't matter which folder or project R is in
here <- tryCatch(dirname(normalizePath(sys.frame(1)$ofile)), error = function(e) {
  f <- gsub("~+~", " ", sub("^--file=", "", grep("^--file=", commandArgs(), value = TRUE)), fixed = TRUE); if (length(f)) dirname(normalizePath(f[1])) else getwd()
})
if (!file.exists(file.path(here, "_quarto-print.yml"))) stop("Open make_pdfs.R from the book's folder, then click Source.", call. = FALSE)

make_pdfs <- function(book) {
  old <- setwd(book); on.exit(setwd(old))

  # ---- packages the chapters and the print design use ----
  chapters <- sub("^ *- *", "", grep("^ *- .*\\.qmd", readLines("_quarto-print.yml", warn = FALSE), value = TRUE))
  used <- unlist(lapply(chapters, function(f) {                       # packages in the code that runs
    x <- readLines(f, warn = FALSE); start <- grep("^ *```\\{r", x); end <- grep("^ *```\\s*$", x)
    unlist(lapply(start, function(i) {
      code <- x[i:min(end[end > i], length(x))]; if (any(grepl("eval: *(false|F\\b)", code))) return(NULL)
      regmatches(code, regexpr("(?<=^library\\()[A-Za-z0-9.]+", code, perl = TRUE))
    }))
  }))
  need <- unique(c("rmarkdown", "qrcode", "magick", "yaml", "fs", "svglite", "jsonlite", used))
  missing <- need[!vapply(need, requireNamespace, TRUE, quietly = TRUE)]
  if (length(missing)) {
    github <- c(honestlm = "yanivjb/honestlm"); cran <- setdiff(missing, names(github)); away <- github[intersect(missing, names(github))]
    stop("First install these packages:", if (length(cran)) c("\n  install.packages(c(", paste0('"', cran, '"', collapse = ", "), "))"),
         if (length(away)) c("\n  remotes::install_github(\"", away, "\")"), call. = FALSE)
  }

  # ---- Quarto: the newest one on this computer (RStudio brings its own) ----
  places <- c(Sys.which("quarto"), Sys.getenv("QUARTO_PATH"), "/usr/local/bin/quarto", "/Applications/quarto/bin/quarto",
              "/Applications/RStudio.app/Contents/Resources/app/quarto/bin/quarto",
              "C:/Program Files/Quarto/bin/quarto.exe", file.path(Sys.getenv("LOCALAPPDATA"), "Programs/Quarto/bin/quarto.exe"),
              "C:/Program Files/RStudio/resources/app/bin/quarto/bin/quarto.exe")
  places <- unique(places[nzchar(places) & file.exists(places)])
  if (!length(places)) stop("Quarto isn't installed. Get it from https://quarto.org/docs/get-started/", call. = FALSE)
  version <- function(q) tryCatch(numeric_version(system2(q, "--version", stdout = TRUE)[1]), error = function(e) numeric_version("0"))
  found <- lapply(places, version); best <- 1; for (i in seq_along(found)) if (found[[i]] > found[[best]]) best <- i
  if (found[[best]] < "1.9") stop("These books need Quarto 1.9 or newer, and this computer has ", found[[best]], ". Get it from https://quarto.org/docs/get-started/", call. = FALSE)
  Sys.setenv(QUARTO_BIN_PATH = dirname(places[best]))                          # the online pages use its Markdown reader
  quarto <- function(...) if (system2(places[best], c("render", ...)) != 0) stop("Quarto stopped: the last lines above say why.", call. = FALSE)
  rscript <- function(file) if (system2(file.path(R.home("bin"), "Rscript"), file) != 0) stop(file, " stopped: the last lines above say why.", call. = FALSE)

  # ---- if a print setting changed since last time, redraw everything ----
  settings <- c("print/_print.R", "print/_tables.R", "print/_figures.R", "print/figures.yml", "print/code-and-tables.yml", "_plot_style.R", "_common.R",
                list.files("print/figures", full.names = TRUE))
  now <- paste(settings, tools::md5sum(settings)); stamp <- "_freeze/print-settings.txt"
  if (!file.exists(stamp) || !identical(readLines(stamp), now)) {
    saved <- list.files(c("_freeze", ".quarto/_freeze"), "^typ\\.json$", recursive = TRUE, full.names = TRUE)      # only what print saved: the web book's results stay
    unlink(saved)
  }

  message("1 of 2: the print book"); quarto("--profile", "print")
  dir.create("_freeze", showWarnings = FALSE); writeLines(now, stamp)
  message("2 of 2: the activity book"); rscript("print/build_activity.R"); quarto("print/activity")
  rscript("print/postrender.R")                                          # web pages behind the QR codes, now with the activity book's

  dir.create("pdfs", showWarnings = FALSE)
  file.copy("_print/Applied-Biostatistics.pdf", "pdfs/print-book.pdf", overwrite = TRUE)
  file.copy("print/activity/_book/Applied-Biostatistics.pdf", "pdfs/activity-book.pdf", overwrite = TRUE)
  message("Done. The PDFs are in ", file.path(book, "pdfs")); if (interactive()) utils::browseURL(file.path(book, "pdfs"))
}
make_pdfs(here)
