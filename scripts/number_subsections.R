# Number the subsections of each chapter: "9.1 Bootstrap", "9.2 Confidence Intervals", ...
#
#   Rscript scripts/number_subsections.R          show what would change
#   Rscript scripts/number_subsections.R --write  change the titles
#
# Run it from the book folder. Run it again after adding, moving or removing a page: the order comes
# from _quarto.yml and the chapter number from the chapter's own title ("# 9. Uncertainty").
# For a new page, start the title with the chapter number: "## 9. My new page".
#
# Left without a number:
#   - code pages (files ending in _script.qmd), which are not in the print book, so that web and
#     print numbers match
#   - pages with no number in the title, such as "Optional: Simulating from the Normal Distribution"

write <- "--write" %in% commandArgs(trailingOnly = TRUE)
yml <- if (file.exists("_quarto-web.yml")) "_quarto-web.yml" else "_quarto.yml"
if (!file.exists(yml)) stop("Run this from the book folder (the one with _quarto.yml).")

read <- function(f) readLines(f, warn = FALSE, encoding = "UTF-8")
label <- "([0-9]+|X[A-Z0-9])"                                           # 9, or XX for an unfinished chapter

# the first heading outside code chunks and the settings block at the top
title_line <- function(x) {
  fence <- grepl("^\\s*(```|~~~)", x)
  inside <- cumsum(fence) %% 2 == 1 | fence
  if (length(x) && x[1] == "---") inside[seq_len(which(x == "---")[2])] <- TRUE
  which(grepl("^#+ ", x) & !inside)[1]
}

entry <- "^(\\s*)-\\s+(part:\\s*)?[\"']?([[:alnum:]_./-]+\\.qmd)[\"']?\\s*$"
y <- read(yml)
toc <- regmatches(y, regexec(entry, y))
chapter <- NA; indent <- 0; k <- 0; changed <- 0
for (m in toc[lengths(toc) > 0]) {
  file <- m[4]
  if (!file.exists(file)) next
  x <- read(file); i <- title_line(x)
  if (is.na(i)) next
  if (nzchar(m[3])) {                                                   # a chapter
    hit <- regmatches(x[i], regexec(paste0("^#+ ", label, "\\. "), x[i]))[[1]]
    chapter <- if (length(hit)) hit[2] else NA; indent <- nchar(m[2]); k <- 0
    next
  }
  if (is.na(chapter) || nchar(m[2]) <= indent) { chapter <- NA; next }  # not inside a chapter
  part <- regmatches(x[i], regexec(paste0("^(#+ )(\u2022\\s*)?", label, "\\.([0-9]+)?\\s+(.*)$"), x[i]))[[1]]
  code_page <- grepl("_script\\.qmd$", file)
  if (!length(part)) { if (!code_page) message("no number in the title, left alone: ", file); next }
  if (!code_page) k <- k + 1
  new <- paste0(part[2], if (!code_page) paste0(chapter, ".", k, " "), part[6])
  if (identical(new, x[i])) next
  changed <- changed + 1
  cat(sprintf("%-62s %s\n", sub("\\s*\\{.*", "", x[i]), sub("\\s*\\{.*", "", new)))
  if (write) {
    raw <- readBin(file, "raw", file.size(file)); text <- rawToChar(raw); Encoding(text) <- "UTF-8"
    text <- sub(x[i], new, text, fixed = TRUE)                          # only this line changes
    writeBin(charToRaw(enc2utf8(text)), file)
  }
}
cat("\n", changed, if (write) " titles changed." else " titles would change. Add --write to change them.", "\n", sep = "")
