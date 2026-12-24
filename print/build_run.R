# Makes one small web page for each live R box that has a QR code: run/<page>.html. See print/run-boxes.yml.
#   Rscript print/build_run.R && quarto render print/run
if (!l10n_info()$`UTF-8`) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))
source("print/_print.R")                                          # for qr_address()
SITE <- "https://yanivjb.github.io/biostats-book/"
.data <- yaml::read_yaml("scripts/datasets.yml")                         # the data files that have a page
.ids <- read.delim("print/ids.tsv", header = FALSE, quote = "")
online <- function(x, page) {                                     # links and figure references go to the chapter on the website
  for (id in unique(unlist(regmatches(x, gregexpr("(?<=\\]\\(#)[A-Za-z0-9_.-]+(?=\\))", x, perl = TRUE))))) {
    p <- .ids$V2[match(id, .ids$V1)]; if (!is.na(p)) x <- gsub(paste0("](#", id, ")"), sprintf("](%s%s#%s)", SITE, p, id), x, fixed = TRUE)
  }
  gsub("@(fig-[A-Za-z0-9_-]+)", sprintf("[the figure in the chapter](%s%s#\\1)", SITE, page), x)
}
slug <- function(h) if (grepl("\\{[^}]*#", h)) sub(".*#([^ }]+).*", "\\1", h) else gsub(" ", "-", gsub("[^a-z0-9 _.-]", "", tolower(trimws(gsub("[*`$\\\\]|\\{[-.#][^}]*\\}|^#+ ", "", gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", h))))))
plain <- function(h) trimws(gsub("[*]|\\s*\\{[-.#][^}]*\\}\\s*$|^#+ ", "", gsub("\\[([^]]*)\\]\\([^)]*\\)", "\\1", h)))
dir.create("print/run/_extensions", showWarnings = FALSE); invisible(file.copy("_extensions/coatless", "print/run/_extensions", recursive = TRUE))      # Quarto looks for the webr extension here
invisible(file.copy(c("assets/webex.css", "assets/webex.js"), "print/run", overwrite = TRUE))                                                # the answer blanks
for (b in yaml::read_yaml("print/run-boxes.yml")) {
  f <- file.path("book_sections", paste0(b$`in`, ".qmd")); page <- sub("\\.qmd$", ".html", f)
  x <- readLines(f, warn = FALSE, encoding = "UTF-8"); fence <- grepl("^\\s*```", x); inside <- cumsum(fence) %% 2 == 1 | fence
  has <- function(s) which(vapply(x, function(l) grepl(s, l, fixed = TRUE), TRUE))
  to <- has(b$to); from <- has(b$from); if (!length(to) || !length(from)) stop("run-boxes.yml: can't find the words for ", b$page)
  to <- to[to >= min(from)][1]; from <- max(from[from <= to])
  open <- function(i) max(which(fence[1:i])); shut <- function(i) i + which(fence[(i + 1):length(x)])[1]                    # keep code boxes whole
  h <- which(grepl("^#{1,5} ", x) & !inside); head <- x[max(h[h < from])]; if (slug(head) == slug(x[h[1]])) head <- x[h[1]]
  if (inside[from]) from <- open(from); if (inside[to]) to <- shut(to)
  part <- x[from:to]; hidden <- sum(grepl("`r hide\\(", part)) - sum(grepl("`r unhide\\(", part)); if (hidden > 0) { to <- to + grep("`r unhide\\(", x[(to + 1):length(x)])[1]; part <- x[from:to] }
  if (any(grepl("panel-tabset", part)) && sum(grepl("^:::+ *[^: ]", part)) == sum(grepl("^:::+ *$", part)) + 1) part <- c(part, ":::")
  if (!any(grepl("panel-tabset", part)) || sum(grepl("^:::+ *[^: ]", part)) != sum(grepl("^:::+ *$", part))) part <- part[!grepl("^:::", part)]      # whole tabs are kept
  k <- grep("^#{1,5} ", part); k <- k[!(cumsum(grepl("^\\s*```", part)) %% 2 == 1)[k]]; if (length(k) == 1) { head <- part[k]; part <- part[-k] }      # a single heading inside becomes the page's title
  chunk <- function(test) {                                       # the chapter's own set-up chunk for the live boxes
    s <- grep("^```\\{webr-r\\}", x); s <- s[vapply(s, function(i) any(grepl("context: *setup", x[i + 1:3])), TRUE)]
    if (length(s)) x[s[1]:shut(s[1])]
  }
  setup <- if (isTRUE(b$setup)) chunk(); if (!is.null(b$drop)) setup <- setup[!grepl(paste0("library\\((", paste(b$drop, collapse = "|"), ")\\)"), setup)]
  in_part <- grep("context: *setup", part); if (length(in_part)) part <- part[-((in_part[1] - 1):(in_part[1] + which(grepl("^```\\s*$", part[in_part[1]:length(part)]))[1] - 1))]
  if (!is.null(b$heading)) head <- b$heading
  data <- if (isTRUE(b$data)) c("library(dplyr)", grep("^#\\||^```", chunk(), invert = TRUE, value = TRUE))
  sec <- plain(x[h[1]]); here <- plain(head); id <- qr_address(b$qr)
  mine <- Filter(function(d) any(grepl(d$url, c(setup, data), fixed = TRUE)), .data)
  out <- c("---", sprintf("title: '%s'", gsub("'", "''", if (here == sec) sub("^[0-9.]+ ", "", sec) else here)), sprintf("subtitle: 'Applied Biostatistics, Section %s'", gsub("'", "''", sec)),
    "webr:", sprintf("  packages: [%s]", paste(sprintf("'%s'", b$packages), collapse = ", ")), "  autoload-packages: true", "---", "",
    "```{r}", "#| include: false", "library(webexercises); library(knitr)", data, "```", "", setup, "", online(part, page), "",
    vapply(mine, function(d) sprintf("<div data-file=\"%s\"></div>\n", d$name), ""),
    "::: back", sprintf("[Read this part of the chapter](%s%s#%s)", SITE, page, slug(head)), "", sprintf("On a computer, type `%s`", sub("^https://", "", id)), ":::")
  writeLines(out, sprintf("print/run/%s.qmd", b$page)); cat(b$page, "from", basename(f), from, "to", to, "|", here, "\n")
}
