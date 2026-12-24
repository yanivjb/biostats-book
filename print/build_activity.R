# Builds the activity book's source files (print/activity/*.qmd) from the chapters and games.
#   Questions: every "Practice Questions" section and every :::exercises box, word for word.
#   Explanations and hints (hide()/unhide()) move to the answers at the back.
#   Puzzles: crossword, word search and connections, from print/games/*.json.
# Nothing here is edited by hand: change the chapter or the game and rebuild.
if (!l10n_info()$`UTF-8`) invisible(Sys.setlocale("LC_CTYPE", "C.UTF-8"))
library(jsonlite)
SITE <- "https://yanivjb.github.io/biostats-book/"
source("print/_print.R")                                         # for qr_file()
chapters <- lapply(strsplit(readLines("print/chapters.txt"), "\t"), function(x)
  list(id = x[1], num = as.integer(sub("\\..*", "", x[2])), title = sub("^\\d+\\. ", "", x[2]), dir = x[3]))
conn <- fromJSON("print/games/connections.json", simplifyVector = FALSE)
cw   <- fromJSON("print/games/crosswords.json", simplifyVector = FALSE)$chapters
ws   <- fromJSON("print/games/strands.json", simplifyVector = FALSE)$chapters
pick <- function(x, n) Filter(function(p) identical(as.integer(suppressWarnings(as.numeric(p$chapter))), n), x)[[1]]
q <- function(s) paste0('"', gsub('"', '\\\\"', gsub("\\\\", "\\\\\\\\", s)), '"')   # text -> Typst string
typ <- function(...) paste0("```{=typst}\n", paste(c(...), collapse = "\n"), "\n```\n")

# ---- questions ---------------------------------------------------------------
mc <- function(opts, ...) { a <- names(opts); if (is.null(a)) a <- rep("", length(opts)); list(kind = "mc", opts = unname(opts), right = which(a == "answer")) }
quiz <- list(mcq = mc, longmcq = mc, torf = function(answer, ...) list(kind = "tf", right = isTRUE(answer)),
             fitb = function(answer, ...) list(kind = "blank", right = answer[1]))
# split a line into text and inline `r quiz()` calls (backticks and quotes inside calls are fine)
inline_calls <- function(line) {
  out <- list(); repeat {
    m <- regexpr("`r (mcq|longmcq|fitb|torf|hide|unhide)\\(", line)
    if (m < 0) break
    ch <- strsplit(substring(line, m + 3), "")[[1]]; depth <- 0; str <- FALSE; end <- NA
    for (i in seq_along(ch)) {
      if (ch[i] == "\"" && (i == 1 || ch[i - 1] != "\\")) str <- !str
      if (!str && ch[i] == "(") depth <- depth + 1
      if (!str && ch[i] == ")") { depth <- depth - 1; if (depth == 0) { end <- i; break } }
    }
    out[[length(out) + 1]] <- substring(line, 1, m - 1)
    call <- paste(ch[seq_len(end)], collapse = "")
    out[[length(out) + 1]] <- structure(call, class = "call_text")
    line <- sub("^\\s*`", "", substring(line, m + 3 + end))
  }
  c(out, line)
}
# a plot that questions refer to: drawn in the book's style, at the size it prints (size: in figures.yml)
plot_chunk <- function(code) {
  lab <- sub("^#\\|\\s*label:\\s*[\"']?([^\"' ]+).*", "\\1", grep("^#\\|\\s*label:", code, value = TRUE))
  if (!grepl("^```\\{r", code[1]) || any(grepl("include_graphics", code)) || !any(grepl("ggplot\\(", code)) && !length(lab)) return(code)
  own <- function(k, else_) { v <- as.numeric(sub(".*: *", "", grep(paste0("^#\\| *fig[.-]", k, ":"), code, value = TRUE))); if (length(v)) v[1] else else_ }
  if (!length(lab)) v <- c(4.8, max(1.1, round(4.8 * own("height", 5) / own("width", 7), 1)))      # no label: 4.8 in wide, its own shape
  else if (!grepl("^fig-", lab[1])) return(code)
  else { sz <- .figs$size[[lab[1]]]; v <- if (is.null(sz)) c(3.8, 2.1) else as.numeric(strsplit(sz, "x")[[1]]) }
  code <- code[!grepl("^#\\|\\s*(column|fig[.-]height|fig[.-]width|out[.-]width):", code)]
  append(code, c(sprintf("#| fig-width: %s", v[1]), sprintf("#| fig-height: %s", v[2]), sprintf("#| out-width: \"%sin\"", v[1]), "#| dev: svglite"), 1)
}
convert <- function(x, prefix, n = 0) {          # x: lines; n: concept checks so far in the chapter; returns list(questions, answers)
  ask <- character(); ans <- list(); cur <- ""; hidden <- 0; fence <- FALSE; in_ex <- FALSE; need_label <- FALSE
  add_ans <- function(label, text, key = FALSE) ans[[length(ans) + 1]] <<- list(label = label, text = text, key = key)
  skip <- FALSE; code <- NULL; own <- any(grepl("\\*\\*Q\\d+", x))            # the box numbers its own questions
  for (l in x) {
    if (grepl("^\\s*```", l)) {                  # code blocks: web-R consoles print as plain code
      if (!fence) { fence <- TRUE; code <- l; next }
      fence <- FALSE; code <- c(code, l)
      web <- grepl("webr", code[1]); body <- code[-c(1, length(code))]
      off <- any(grepl("^#\\| *eval: *false", body))
      if (hidden == 0 && (any(grepl("context: *setup", body)) || (off && any(grepl("^#\\| *(echo: *false|code-fold: *true)", body))))) next   # loads data for the web page's consoles
      if (hidden > 0 && any(grepl("include_graphics", body))) next                                # a comic in an answer
      if (off) code <- c("```r", body[!grepl("^#\\|", body)], "```")                                # code to read, not to run
      if (web || hidden > 0) code <- c("```r", body[!grepl("^#\\|", body)], "```")
      if (web && !any(nzchar(trimws(code[-c(1, length(code))])))) code <- c("```r", "# your R code", "```")
      code <- code[!grepl("^#\\|\\s*(column|fig-column|cap-location|fig-cap-location):", code)]
      if (any(grepl("emmeans\\(", code)) && grepl("^```\\{r", code[1])) code <- append(code, "#| message: true", 1)      # its warning is part of the question
      if (hidden > 0) { if (length(ans)) ans[[length(ans)]]$text <- c(ans[[length(ans)]]$text, "", code, "") } else ask <- c(ask, if (web) c("", "<<web-r>>"), if (web) code else plot_chunk(code))
      next
    }
    if (fence) { code <- c(code, l); next }
    if (grepl("^:::+ *\\{?\\.?exercises", l)) { in_ex <- TRUE; need_label <- !own; next }
    if (grepl("^:::+ *\\{?\\.?[a-z]", l)) next                                       # a note or warning box around part of an answer
    if (grepl("^:::+\\s*$", l)) { in_ex <- FALSE; next }
    if (grepl("^\\s*-{3,}\\s*$", l)) { need_label <- in_ex && !own; next }
    if (grepl("^Try these questions!", l)) next
    if (grepl("^\\*?Enjoy this video", l)) next                                      # the video itself is only online
    if (grepl("<textarea", l)) {                 # a box to type in becomes lines to write on
      ask <- c(ask, trimws(gsub("</?html>|<textarea.*</textarea>", "", l)), "", typ("#write-lines(5)"), ""); next
    }
    lab <- regmatches(l, regexec("\\*\\*Q(\\d+\\.?[A-Za-z]?)(\\)|\\.?\\*\\*)", l))[[1]]
    if (length(lab)) { cur <- sub(".", "", lab[2], fixed = TRUE); need_label <- FALSE }
    if (need_label && grepl("^#+ ", l)) next                                             # "#### Have a try!"
    if (need_label && prefix != "" && nzchar(trimws(l)) && hidden == 0 && !grepl("`r (hide|unhide)", l)) {
      n <- n + 1; cur <- paste0(prefix, n); if (grepl("^\\s*[-*] ", l)) ask <- c(ask, paste0("**", cur, ")**"), "") else l <- paste0("**", cur, ")** ", l); need_label <- FALSE
    }
    text <- ""; after <- character()
    for (p in inline_calls(l)) {
      if (!inherits(p, "call_text")) { text <- paste0(text, p); next }
      fn <- sub("\\(.*", "", p)
      if (fn == "hide") {
        hidden <- hidden + 1; t <- eval(parse(text = sub("^hide", "(function(x = \"Answer\", ...) x)", p)))
        t <- sub("^Click (here )?(for|to see) (the |an )?", "", t); substr(t, 1, 1) <- toupper(substr(t, 1, 1))
        add_ans(cur, paste0("*", t, "*")); next
      }
      if (fn == "unhide") { hidden <- max(0, hidden - 1); next }
      r <- eval(parse(text = p), quiz)
      sub_lab <- regmatches(l, regexec("^\\s*[-*]\\s+\\*?([0-9]*[A-Za-z]):", l))[[1]]
      label <- if (length(sub_lab)) (if (grepl("^\\d", sub_lab[2])) sub_lab[2] else paste0(cur, sub_lab[2])) else cur
      if (r$kind == "mc") {
        fun <- grepl("^\\*?[a-z_.]+\\(.*(~|\\|>)", r$opts)                              # "*lm(y ~ x) |> anova()*": code, not italics
        r$opts[fun] <- vapply(strsplit(r$opts[fun], " OR "), function(s) paste0("`", gsub(")|>", ") |>", trimws(gsub("*", "", s, fixed = TRUE)), fixed = TRUE), "`", collapse = " or "), "")
        after <- c(after, "", paste0(LETTERS[seq_along(r$opts)], ".  ", sub("^(>|[#+*-](?=\\s)|\\d+[.)](?=\\s))", "\\\\\\1", sub("^\\(?[A-H]\\) ", "", r$opts), perl = TRUE)), "")
        add_ans(label, paste0("", paste(LETTERS[r$right], collapse = ", ")), key = TRUE)
      } else if (r$kind == "tf") { text <- paste0(text, "`#tf`{=typst}"); add_ans(label, if (r$right) "True" else "False", key = TRUE) }
      else { text <- paste0(text, "`#blank`{=typst}"); add_ans(label, if (is.numeric(r$right) && abs(r$right) > 1e9) "no number is right (see below)" else paste0("", r$right), key = TRUE) }
    }
    if (length(after)) text <- sub("\\s*\\.?\\s*$", "", sub("\\s+\\.$", "", text))
    text <- sub("(`\\{=typst\\})\\s*\\.\\s*$", "\\1", text)
    if (hidden > 0) { if (length(ans) && nzchar(trimws(text))) ans[[length(ans)]]$text <- c(ans[[length(ans)]]$text, text) else if (length(ans)) ans[[length(ans)]]$text <- c(ans[[length(ans)]]$text, "") }
    else ask <- c(ask, text, after)
  }
  list(ask = ask, ans = ans, n = n)
}
# A question about a figure in the chapter gets that figure under it (as drawn for the print book, so build that first);
# a comic or photo that print leaves out becomes a link.
add_figures <- function(x, f) {
  labs <- unique(unlist(regmatches(x, gregexpr("(?<=@)fig-[A-Za-z0-9_-]+", x, perl = TRUE)))); src <- readLines(f, warn = FALSE, encoding = "UTF-8")
  for (l in labs) {
    if (any(grepl(paste0("label: *[\"']?", l, "\\b"), x))) next                                # the question brings its own figure
    svg <- file.path("_freeze", sub("\\.qmd$", "", f), "figure-typst", paste0(l, "-1.svg"))
    if (l %in% .figs$drop || !file.exists(svg)) {
      x <- gsub(paste0("@", l, "\\b"), sprintf("[the figure online](%s%s#%s)", SITE, sub("\\.qmd$", ".html", f), l), x); next
    }
    dir.create("print/activity/figs", showWarnings = FALSE); file.copy(svg, "print/activity/figs", overwrite = TRUE)
    cap <- src[grep(paste0("label: *[\"']?", l, "\\b"), src)[1] + 0:8]; cap <- sub("^#\\| *fig-cap: *\"(.*)\" *$", "\\1", grep("^#\\| *fig-cap:", cap, value = TRUE)[1])
    at <- grep(paste0("@", l, "\\b"), x)[1]
    inches <- as.numeric(sub(".*?width=['\"]([0-9.]+)pt.*", "\\1", paste(readLines(svg, n = 4, warn = FALSE), collapse = " "), perl = TRUE)) / 72
    x <- append(x, c("", sprintf("![%s](figs/%s){#%s width=%.1fin}", cap, basename(svg), l, min(4.4, 1.2 * inches, na.rm = TRUE)), ""), at)
  }
  x
}
fences <- function(x) cumsum(grepl("^\\s*```", x)) %% 2 == 1 | grepl("^\\s*```", x)
practice <- function(f) {                        # list of question blocks in one chapter file
  x <- readLines(f, warn = FALSE, encoding = "UTF-8"); code <- fences(x); out <- list()
  heads <- which(grepl("^#{1,4} ", x) & !code); p <- heads[grepl("practice[-_]questions", x[heads], ignore.case = TRUE)]
  span <- integer()
  if (length(p)) {
    level <- function(h) nchar(sub("^(#+) .*", "\\1", h))                                        # the section ends at the next heading as big as its own
    nx <- heads[heads > p[1] & level(x[heads]) <= level(x[p[1]])]; e <- if (length(nx)) nx[1] - 1 else length(x)
    span <- p[1]:e; out[[1]] <- list(head = NULL, lines = x[(p[1] + 1):e], prefix = "")
  }
  opens <- setdiff(which(grepl("^:::+ *\\{?\\.?exercises", x) & !code), span)
  for (o in opens) {
    e <- o + which(grepl("^:::+\\s*$", x[(o + 1):length(x)]))[1]
    body <- x[o:e]; if (!any(grepl("`r (mcq|longmcq|fitb|torf)\\(", body))) next
    h <- x[max(heads[heads < o])]; at <- if (grepl("\\{#", h)) sub(".*\\{#([^ }]+).*", "\\1", h) else gsub("[^a-z0-9_-]", "", gsub(" ", "-", tolower(trimws(sub("^#+ ", "", h)))))
    title <- sub("^#+ ((• )?\\d+\\.\\d* )?", "", sub("\\s*\\{.*\\}\\s*$", "", x[heads[1]]))
    out[[length(out) + 1]] <- list(head = paste0(title, ": ", trimws(sub("^#+ ", "", sub("\\s*\\{.*\\}\\s*$", "", x[max(heads[heads < o])])))), lines = body, prefix = "C", at = at)
  }
  # set-up: the file's first chunk, and any others before the questions that load packages or data
  setup <- if (length(out)) {
    s <- which(grepl("^```\\{r", x)); s <- if (length(p) && any(s < p[1])) s[s < p[1]] else s[1]
    off <- vapply(s, function(k) any(grepl("^#\\| *eval: *false", x[k + 1:6])), TRUE); s <- s[!off | seq_along(s) == 1]
    parts <- lapply(s, function(k) grep("^#\\|", x[(k + 1):(k + which(grepl("^```\\s*$", x[(k + 1):length(x)]))[1] - 1)], invert = TRUE, value = TRUE))
    use <- vapply(parts, function(b) any(grepl("library\\(|read_csv\\(|source\\(", b)) && !any(grepl("include_graphics|ggplot\\(", b)), TRUE); use[1] <- TRUE
    paste(c("```{r}", "#| include: false", unlist(parts[use]), "```"), collapse = "\n")
  }
  list(blocks = out, setup = setup, file = f, page = sub("\\.qmd$", ".html", f))
}

# ---- puzzles -----------------------------------------------------------------
crossword <- function(p, solved = FALSE) {
  nums <- unique(vapply(p$entries, function(e) sprintf('"%d-%d": %d', e$r, e$c, e$number), ""))
  side <- p$width <= 12                         # narrow grid: clues beside it; wide grid: clues below
  size <- if (solved) min(0.17, 2.5 / p$width) else if (side) min(0.32, 6.0 / p$height, 3.7 / p$width) else min(0.32, 4.1 / p$height, 6.2 / p$width)
  grid <- sprintf("crossword((%s,), (%s), size: %.3fin, solved: %s)", paste(q(unlist(p$grid)), collapse = ", "), paste(nums, collapse = ", "), size, tolower(solved))
  if (solved) return(paste0("#", grid))
  clue <- function(d, name) { e <- Filter(function(e) e$dir == d, p$entries); e <- e[order(vapply(e, `[[`, 0, "number"))]
    sprintf("#clues(%s, (%s,))", q(name), paste(vapply(e, function(e) sprintf("(%d, %s)", e$number, q(e$clue)), ""), collapse = ", ")) }
  c(sprintf("#puzzle-title(%s, %s)", q("Crossword"), q(p$title)),
    if (side) c(sprintf("#grid(columns: (auto, 1fr), gutter: 1.4em, %s, [", grid), clue("A", "Across"), clue("D", "Down"), "])")
    else c(sprintf("#align(center, %s)", grid), "#v(0.4em)", "#columns(2, gutter: 1.6em)[", clue("A", "Across"), clue("D", "Down"), "]"))
}
wordsearch <- function(p, solved = FALSE) {
  paths <- vapply(p$entries, function(e) sprintf("(%s,)", paste(unlist(e$path), collapse = ",")), "")
  grid <- sprintf("#wordsearch(%s, %d, (%s,), size: %s, solved: %s)", q(p$letters), p$cols, paste(paths, collapse = ", "), if (solved) "0.24in" else "0.44in", tolower(solved))
  if (solved) return(c(grid, sprintf("#v(0.3em)#text(size: 8pt)[%s]", paste0("#", q(paste(vapply(p$entries, `[[`, "", "word"), collapse = ", "))))))
  c(sprintf("#puzzle-title(%s, %s)", q("Word search"), q(p$title)), sprintf("#text(style: \"italic\")[#%s]", q(p$tease)), "#v(0.4em)",
    sprintf("#align(center)[%s]", grid), "#v(0.4em)",
    sprintf("#align(center)[#%s]", q(sprintf("%d words, including the spangram", length(p$entries)))))
}
connections <- function(p, solved = FALSE) {
  if (solved) return(vapply(p$groups, function(g) sprintf("#text(size: 8.5pt)[*#%s* #%s] #linebreak()", q(paste0(g$name, ":")), q(paste(unlist(g$tiles), collapse = ", "))), ""))
  set.seed(p$id); tiles <- sample(unlist(lapply(p$groups, `[[`, "tiles")))
  c(sprintf("#puzzle-title(%s, %s)", q("Connections"), q(p$title)), sprintf("#connections((%s,))", paste(q(tiles), collapse = ", ")))
}

file.copy(c("print/typst/book.typ", "print/typst/cover.svg", "print/typst/stamp.png"), "print/activity", overwrite = TRUE)
# The activity book has no reference list and only its own pages: citations are written out, links to the chapters go to the website
.bib <- readLines("assets/modeling.bib", warn = FALSE, encoding = "UTF-8")
cite <- function(key) {
  i <- grep(paste0("\\{", key, " *,"), .bib)[1]; if (is.na(i)) return(NULL)
  b <- .bib[i:min(length(.bib), i + 20)]; field <- function(f) gsub("[{}\"]", "", sub("^[^=]*= *(.*?),? *$", "\\1", grep(paste0("^\\s*", f, "\\s*="), b, value = TRUE, ignore.case = TRUE)[1]))
  who <- trimws(sub(",.*", "", strsplit(field("author"), " and ")[[1]]))
  c(if (length(who) > 2) paste(who[1], "et al.") else paste(who, collapse = " and "), field("year"))
}
.ids <- read.delim("print/ids.tsv", header = FALSE, quote = "")
stand_alone <- function(x) {
  for (i in grep("^\\s*\\\\begin\\{align", x)) if (!grepl("\\$\\$\\s*$", tail(c("", x[seq_len(i - 1)][nzchar(trimws(x[seq_len(i - 1)]))]), 1))) {      # bare LaTeX becomes a displayed equation
    e <- i + grep("\\\\end\\{align", x[i:length(x)])[1] - 1; x[i] <- "$$\\begin{aligned}"; x[e] <- "\\end{aligned}$$"
    blank <- which(!nzchar(trimws(x[i:e]))) + i - 1; x[blank] <- "<<drop>>"
  }
  x <- x[x != "<<drop>>"]
  for (k in unique(unlist(regmatches(x, gregexpr("(?<![A-Za-z0-9])@(?!fig-)[A-Za-z][A-Za-z0-9_:-]+", x, perl = TRUE))))) {
    r <- cite(sub("^@", "", k)); if (is.null(r)) next
    x <- gsub(paste0("\\[", k, "\\]"), sprintf("(%s, %s)", r[1], r[2]), x); x <- gsub(paste0(k, "\\b"), sprintf("%s (%s)", r[1], r[2]), x)
  }
  for (id in unique(unlist(regmatches(x, gregexpr("(?<=\\]\\(#)[A-Za-z0-9_.-]+(?=\\))", x, perl = TRUE))))) {
    page <- .ids$V2[match(id, .ids$V1)]; if (!is.na(page)) x <- gsub(paste0("](#", id, ")"), sprintf("](%s%s#%s)", SITE, page, id), x, fixed = TRUE)
  }
  x
}
# ---- write the book -----------------------------------------------------------
answers <- c("# Answers {.unnumbered}", "")
for (ch in chapters) {
  p <- list(cw = pick(cw, ch$num), ws = pick(ws, ch$num), co = pick(conn, ch$num))
  files <- chapter_files(ch$id)
  sets <- Filter(function(s) length(s$blocks), lapply(files, practice))
  out <- c(sprintf("# %s {#act-%s}", ch$title, ch$id), "",
           "```{r}", "#| include: false", "PRINT_ROOT <- normalizePath(\"../..\")", "source(file.path(PRINT_ROOT, \"print/_figures.R\")); source(file.path(PRINT_ROOT, \"print/_tables.R\"))", "options(activity.book = TRUE); knitr::opts_chunk$set(message = FALSE, warning = FALSE); autoplot <- function(object, ...) if (inherits(object, \"lm\")) .diagnostics(object, nrow = 2, number = 3) else ggplot2::autoplot(object, ...); ggplot2::theme_set(theme_book()); .use_book_plots(); .register_tables()", "```", "",
           typ(crossword(p$cw)), typ("#pagebreak(weak: true)", wordsearch(p$ws), "#v(1fr)", connections(p$co), "#v(1fr)", "#pagebreak(weak: true)"))
  key <- c(typ("#block(breakable: false)[", sprintf("#chapter-answers(%s)", q(sprintf("Chapter %d. %s", ch$num, ch$title))),
               "#grid(columns: (1fr, 1fr), gutter: 1em, align: top, [*Crossword*#v(0.3em)", crossword(p$cw, TRUE), "], [*Word search*#v(0.3em)", wordsearch(p$ws, TRUE), "])", "#v(0.4em)", "*Connections* #linebreak()", connections(p$co, TRUE), "]", "#v(0.4em)"), "", typ("#columns(2, gutter: 1.4em)[#set text(size: 8.4pt); #set par(spacing: 0.75em); #show raw.where(block: true): set block(breakable: true)"), "")
  checks <- 0
  for (s in sets[order(!vapply(sets, function(s) is.null(s$blocks[[1]]$head), TRUE), decreasing = TRUE)]) for (b in s$blocks) {
    r <- convert(b$lines, b$prefix, checks); checks <- r$n
    r$ask <- add_figures(r$ask, s$file); r$ans <- lapply(r$ans, function(a) { if (!isTRUE(a$key)) a$text <- gsub("@(fig-[A-Za-z0-9_-]+)", sprintf("[the figure online](%s%s#\\1)", SITE, s$page), a$text); a })
    head <- if (is.null(b$head)) "Practice questions" else b$head
    out <- c(out, "", if (!is.null(s$setup)) s$setup, "", paste0("## ", head, " {.unnumbered}"), "")
    if (any(r$ask == "<<web-r>>")) {
      at <- if (is.null(b$at)) sub(".*#([A-Za-z0-9_-]*[Pp]ractice[-_]questions[A-Za-z0-9_-]*).*", "\\1", grep("#[A-Za-z0-9_-]*[Pp]ractice[-_]questions", readLines(s$file, warn = FALSE), value = TRUE)[1]) else b$at
      name <- if (is.null(b$at)) paste0("practice-", ch$id) else paste0("try-", sub("\\.html$", "", basename(s$page)))
      own <- Filter(function(r) r$qr == name, yaml::read_yaml("print/run-boxes.yml"))                                     # a live R box with a page of its own
      f <- qr_file(name, if (length(own)) paste0(SITE, "run/", own[[1]]$page, ".html") else paste0(SITE, s$page, "#", at), paste("Practice questions, chapter", ch$num))
      dir.create("print/activity/qr", showWarnings = FALSE); file.copy(f, "print/activity/qr", overwrite = TRUE)
      w <- which(r$ask == "<<web-r>>")
      qr <- typ(sprintf("], [#qr-note(%s, %s)])", q(paste0("qr/", basename(f))), q("Run it online")))
      for (i in seq_along(w)) { e <- w[i] + which(r$ask[(w[i] + 2):length(r$ask)] == "```")[1] + 1
        r$ask[w[i]] <- if (i == 1) typ("#grid(columns: (1fr, 0.95in), gutter: 0.8em, align: horizon, [") else ""
        if (i == 1) r$ask[e] <- paste0("```\n\n", qr) }
    }
    out <- c(out, r$ask)
    key <- c(key, if (!is.null(b$head) || sum(lengths(lapply(sets, `[[`, "blocks"))) > 1) c("", paste0("**", gsub("**", "", head, fixed = TRUE), "**"), ""))
    lab <- function(l) if (grepl("^\\d", l)) paste0("Q", l) else l
    k <- Filter(function(a) isTRUE(a$key), r$ans); w <- Filter(function(a) !isTRUE(a$key), r$ans)
    for (i in rev(seq_along(k))[-length(k)]) if (length(k) > 1 && k[[i]]$label == k[[i - 1]]$label) {      # parts of one question: "Q10 E; E"
      k[[i - 1]]$text <- paste0(k[[i - 1]]$text, "; ", k[[i]]$text); k[[i]] <- NULL
    }
    key <- c(key, "", paste(vapply(k, function(a) sprintf("**%s**&nbsp;%s", lab(a$label), gsub(" ", "&nbsp;", gsub("_", "\\\\_", a$text))), ""), collapse = " &ensp; "), "")
    last <- ""
    for (a in w) {
      txt <- a$text; if (a$label != last) txt[1] <- paste0("**", lab(a$label), "** ", txt[1])
      last <- a$label; key <- c(key, "", txt, "")
    }
  }
  key <- c(key, "", typ("]"), "")
  nxt <- which(vapply(chapters, `[[`, 1L, "num") == ch$num) + 1          # keep the book's chapter numbers
  if (nxt <= length(chapters)) out <- c(out, "", typ(sprintf("#counter(heading).update(%d)", chapters[[nxt]]$num - 1)))
  figs <- unique(unlist(regmatches(out, gregexpr("(?<=\\.\\./\\.\\./)figs/[^\"' )]+", out, perl = TRUE))))   # figures used in questions
  for (g in figs) { dir.create(dirname(file.path("print/activity", g)), recursive = TRUE, showWarnings = FALSE); file.copy(g, file.path("print/activity", g), overwrite = TRUE) }
  out <- gsub("../../figs/", "figs/", out, fixed = TRUE)
  writeLines(stand_alone(out), sprintf("print/activity/ch%02d.qmd", ch$num)); answers <- c(answers, key)
  cat(sprintf("chapter %d: %d question blocks\n", ch$num, sum(lengths(lapply(sets, `[[`, "blocks")))))
}
answers <- gsub("https?://[^ )]*undefined", "", answers)
writeLines(stand_alone(answers), "print/activity/answers.qmd")
# How to play: the directions from the web games
writeLines(c("# How to play {.unnumbered}", "",
  "**Crossword.** Fill in the grid from the clues.", "",
  "**Word search.** Find words connected to the theme. The spangram names the big idea and connects opposite edges. Every letter belongs to an answer.", "",
  "**Connections.** Find four groups of four. Some clues fit more than one possible idea; all sixteen must fit four groups.", "",
  "Answers to all puzzles and questions are at the back.", "", typ(sprintf("#counter(heading).update(%d)", chapters[[1]]$num - 1))), "print/activity/index.qmd")
writeLines(c("# Generated by print/build_activity.R", "project:", "  type: book", "  output-dir: _book",
  "book:", "  title: \"Applied Biostatistics\"", "  subtitle: \"Activity Book · pilot\"", "  author: \"Yaniv Brandvain\"", "  chapters:", "    - index.qmd",
  sprintf("    - ch%02d.qmd", vapply(chapters, `[[`, 1L, "num")), "    - answers.qmd",
  "filters: [../activity.lua]",
  "format:", "  typst:", "    template-partials: [../typst/activity/typst-show.typ]", "    keep-typ: true", "    font-paths: [print/fonts, ../fonts]", "    toc: false", "    number-sections: true", "    fig-format: svg", "    fig-width: 6", "    fig-height: 3.4", "    highlight-style: none", "knitr:", "  opts_chunk:", "    out.width: \"62%\""),
  "print/activity/_quarto.yml")
