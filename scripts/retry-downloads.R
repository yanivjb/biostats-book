# Loaded into every page while the website is built (see _environment-web).
# A data file that doesn't download is tried again: one slow answer from another site used to stop the whole build.
if (file.exists("~/.Rprofile")) source("~/.Rprofile")      # your own settings, which R would otherwise skip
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
    read_once(file, ...)
  }, "readr")
})
