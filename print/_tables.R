# How tables look in print. Used by the print book (through _print.R) and by the activity book.
.cur <- NULL                                             # the plan for the chunk being run (print/code-and-tables.yml)

# A number too small for the decimals shown is written 1.65 × 10^-4, never 0.000
.tiny <- function(v) { k <- floor(log10(abs(v))); paste0(formatC(v / 10^k, digits = 2, format = "f"), " \u00d7 10^\u2212", -k, "^") }
# Tables: clean headings, sensible decimals, and a caption
.show_table <- function(x, gap = NULL, caption = NULL, digits = NULL, names = NULL) {
  if (inherits(x, "tbl_df") || inherits(x, "grouped_df")) x <- dplyr::ungroup(x)
  if (is.atomic(x) && is.null(dim(x))) x <- data.frame(term = base::names(x), value = unname(x))                # a named vector, coef()
  d <- as.data.frame(x, check.names = FALSE, stringsAsFactors = FALSE); e <- .cur
  if (is.character(attr(d, "row.names")) && any(nzchar(rownames(d)))) d <- cbind(term = rownames(d), d, stringsAsFactors = FALSE)
  d[] <- lapply(d, function(v) { base::names(v) <- NULL; if (is.factor(v)) as.character(v) else v })
  if (!is.null(names) && length(names) == ncol(d)) base::names(d) <- names
  if (is.null(e$caption) && length(caption) && !all(is.na(caption)))                                            # the web's own caption
    e$caption <- gsub("\n", " ", caption)
  if (is.null(e$digits)) e$digits <- digits
  d[] <- lapply(d, function(v) if (is.character(v) && all(v %in% names(TRAITS))) unname(TRAITS[v]) else v)      # traits in words
  num <- vapply(d, is.numeric, TRUE); dg <- rep_len(if (is.null(e$digits)) 3 else e$digits, ncol(d))
  d[] <- Map(function(v, dg, name) if (is.numeric(v)) {
    out <- if (all(v == round(v), na.rm = TRUE)) format(v, trim = TRUE) else formatC(v, digits = dg, format = "f")
    out[!is.na(v) & v == 0 & grepl("^p[._ ]|^p$|adj|Pr\\(", name) & !grepl("signif", name)] <- "&lt; 0.0001"
    small <- !is.na(v) & v != 0 & abs(v) < 0.5 * 10^-dg; out[small] <- .tiny(v[small]); out[is.na(v)] <- ""
    sub("^-", "&minus;", out)
  } else ifelse(is.na(v), "NA", gsub("<(?=[A-Za-z/])", "&lt;", gsub(" \\+/- ", " \u00b1 ", as.character(v)), perl = TRUE)), d, dg, base::names(d))
  num <- num | vapply(d, function(v) all(grepl("^(&minus;|-)?[0-9.]+(e-?[0-9]+)?$", v[!is.na(v)])), TRUE)        # numbers the chapter had already formatted
  if (!is.null(e$columns)) {
    if ("#" %in% names(e$columns)) { d[["#"]] <- as.character(seq_len(nrow(d))); num["#"] <- TRUE }
    d <- d[names(e$columns)]; num <- num[names(e$columns)]; names(d) <- unlist(e$columns)
  }
  if (!is.null(gap)) { d <- rbind(d[1:gap, , drop = FALSE], d[1, , drop = FALSE], d[-(1:gap), , drop = FALSE]); d[gap + 1, ] <- "&#8942;" }     # rows left out
  md <- paste(knitr::kable(d, format = "pipe", align = ifelse(num, "r", "l"), row.names = FALSE), collapse = "\n")
  if (is.null(e$caption) || isTRUE(getOption("activity.book"))) return(knitr::asis_output(paste0("\n\n", md, "\n\n")))
  knitr::asis_output(paste0("\n\n:::: {.print-table", if (!is.null(e$label)) sprintf(" for=\"%s\"", e$label), "}\n\n", md, "\n\n::: {.table-caption}\n", e$caption, "\n:::\n\n::::\n\n"))
}
kable <- function(x, ..., caption = NULL, digits = NULL, col.names = NULL)
  if (identical(.cur$rows, "first and last")) datatable(x) else if (.single(x)) .one_row(if (is.null(col.names)) x else stats::setNames(as.data.frame(x), col.names)) else
    .show_table(x, caption = caption, digits = digits, names = col.names)
gt <- function(data, ..., caption = NULL) if (.single(data)) .one_row(data) else .show_table(data, caption = caption)
.single <- function(x) identical(nrow(x), 1L) && !identical(.cur$rows, "all")
kable_styling <- kable_classic <- kable_paper <- function(kable_input, ...) kable_input      # web styling, from kableExtra
kbl <- function(x, ...) kable(x, ...)
opt_css <- opt_table_font <- tab_options <- function(data, ...) data
# Interactive tables: the first and last rows, so readers see what the data look like
datatable <- function(data, ...) {
  if (ncol(data) > 6 && is.null(.cur$columns)) return(invisible(NULL))
  data <- dplyr::ungroup(data)
  if (identical(.cur$rows, "all")) return(.show_table(data))
  .show_table(if (nrow(data) > 6) data[c(1:3, nrow(data) - 1:0), ] else data, gap = if (nrow(data) > 6) 3)
}
# One row of results prints as a line, "p_value = 0.231", not as a table (unless the plan says `rows: all`)
.one_row <- function(x) {
  x <- as.data.frame(x, check.names = FALSE); if (!is.null(.cur$columns)) x <- x[intersect(names(.cur$columns), names(x))]
  dg <- if (is.null(.cur$digits)) 3 else .cur$digits[1]
  val <- vapply(x, function(v) if (is.numeric(v)) { if (!is.na(v) && v != 0 && abs(v) < 0.5 * 10^-dg) formatC(v, digits = 2, format = "e") else format(round(v, dg), scientific = FALSE, trim = TRUE) } else as.character(v), "")
  val <- gsub(" ", "\u00a0", val, fixed = TRUE)
  if (is.null(.cur$columns)) out <- paste0("`", names(x), "\u00a0=\u00a0", val, "`", collapse = " &emsp; ")
  else out <- paste0(gsub(" ", "\u00a0", unlist(.cur$columns[names(x)])), "\u00a0=\u00a0", sub("^-", "&minus;", val), collapse = " &emsp; ")
  knitr::asis_output(paste0("\n\n::: {.result}\n", out, "\n:::\n\n"))
}
# Small result tables print nicely; anything larger is left out.
.print_table <- function(x, ...) {
  if (inherits(x, c("emmGrid", "htest"))) return(knitr::normal_print(x))
  if (isTRUE(.cur$output)) return(knitr::normal_print(x))                 # shown just as R prints it
  if (inherits(x, "tbl_df") || inherits(x, "grouped_df")) x <- dplyr::ungroup(x)
  if (nrow(x) > 8 || (ncol(x) > 6 && is.null(.cur$columns)) || any(vapply(x, is.list, TRUE))) return(invisible(NULL))
  if (nrow(x) == 1) return(.one_row(x))
  .show_table(x)
}
.register_tables <- function() for (cl in c("data.frame", "tbl_df"))
  registerS3method("knit_print", cl, .print_table, envir = asNamespace("knitr"))

