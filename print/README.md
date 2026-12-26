# Print edition

Covers Chapters 1 to 21 (Sections I to III). Tested with Quarto 1.9.18 and 1.11.9. R packages beyond the book's own:
qrcode, magick, yaml, fs, svglite.

## Making the PDFs
Open `make_pdfs.R` in RStudio and click Source (or run `Rscript make_pdfs.R`). Both PDFs land in `pdfs/`. The first run draws every
plot, so it is slow; later runs redo only the chapters that changed, or everything if a print setting changed. Then commit any
changes in `q/`, `code/` and `print/`, so new QR codes work. `pdfs/` stays on your computer (it is in `.gitignore`).

`_quarto.yml` is now a few lines that select the web book by default. The web settings are
unchanged, in `_quarto-web.yml`. `quarto render` builds the web book as before.

What `make_pdfs.R` runs, if you want one step at a time:

    quarto render --profile print                                       # print book -> _print/
    Rscript print/build_activity.R && quarto render print/activity      # activity book -> print/activity/_book/
    Rscript print/postrender.R                                          # refresh the QR forwarding pages

If you run the steps yourself after changing figures.yml, code-and-tables.yml, _print.R or anything in `print/figures/`, delete the
saved results first, or some pages keep their old plots:

    rm -rf _freeze .quarto && find book_sections -type d -name "*_files" -prune -exec rm -r {} +

## Adding a chapter
How we work, what we settled and the checks to run are in the Google Doc "Biostats book: print and web notes".

1. List its files under `chapters:` in `_quarto-print.yml`.
2. Add a line to `print/chapters.txt` (name, title, folder, separated by tabs).
3. List any figures to leave out in `print/figures.yml`. A crowded or many-panel plot may need its own print version in `print/figures/`.
4. If puzzles changed, run `python3 print/extract_games.py`.

`scripts/number_subsections.R` numbers the web subsections (9.1, 9.2) to match print. Run it after adding or moving
a page. The print build prints `NUMBER CHECK:` if a web number and a print number disagree.

## Choices you can make
- Nothing prints in the margin: asides become footnotes, margin plots print small with the caption beside them, and QR codes sit beside the text.
- Design: `print/typst/book.typ` has the type, colours, page size, cover, contents and chapter openings, shared
  by both books. `print/typst/typst-show.typ` has paragraphs, headings, code, tables, figures and notes. Fonts are
  in `print/fonts` (all under the SIL Open Font License). `print/make_cover.R` draws the cover from the chapter 9 data. `print/make_stamp.py` cuts the
  cover stamp out of `figs/fun_figs/stamp.png`.
- Plots: `print/_figures.R` gives every ggplot the same type, colours and line weights, drawn at the size it prints.
  A plot that needs its own print version gets `print/figures/<chunk label>.R`.
- Pictures on other websites (chapter 8 has two) are downloaded into `print/pictures/` when you build. If one can't be
  downloaded, a labeled box prints in its place and the build prints `PICTURE CHECK:`. `drop-pictures-from:` in
  figures.yml leaves out every picture from a site (xkcd now).
- `inline:` in figures.yml keeps a wide figure where the chapter puts it. `crop-top:` trims a title drawn into a picture.
- Interactive (webR) chunks print only if `code-and-tables.yml` lists them. Chapter 8 prints the results of its three
  steps, with a QR code to the live version.
- A sound clip (chapter 12) gets a QR code.
- QR codes: one per chapter (in the title: it opens the chapter's online page), plus animations, web
  apps and videos, each of which opens its own part of that page. `skip-video:` in figures.yml leaves a video out.
- `print/figures.yml`: figures to drop or resize (practice-question figures too, for the activity book); which frame of a GIF to print.
- `print/code-and-tables.yml`: for each code chunk, whether print shows the code, an excerpt, or only the result,
  with the reason and the learning goal it serves. Also table captions, column names and decimals.
  A chunk not listed prints its code if the chapter shows it openly on the web. The build prints `CODE CHECK:`
  for a chunk with no decision yet, or an entry that no longer matches any chunk.
- Folded code ("Code" buttons on the web) prints only if its entry in `code-and-tables.yml` says `folded: true`.
  The other keys an entry can have are explained at the top of that file.
- Tables: `print/_tables.R` prints `kable()`, `gt()` and `datatable()` as plain book tables, in both books.
- Diagnostic plots: `.diagnostics(model)` and `.leverage_plot(model)` in `print/_figures.R` stand in for `autoplot(model)` and `plot(model)`.
- Chapter summaries print without their glossary (the whole one is at the back), R functions and R packages: `SECTION_DROP`
  in `print/print-book.lua`. The website keeps them.
- `pipelines:` in figures.yml: sections that gather a chapter's R code in one place (seven, in chapters 4 to 7 and 18 to 20). Print keeps
  the opening words and a QR code. The code opens the chapter's online page at the whole script. The website's chapters keep these sections as they are.
- `wording:` in figures.yml: phrases that only make sense on the web page ("see margin") and what print says instead.
  The chapters keep their own words.
- `qr-instead:` in figures.yml: videos used as a figure, which print as a QR code with the figure's number under it. `leave-out:` skips a folded box.
- `web-only:` in figures.yml: things that need a screen (a rollover plot, an app). Print shows a QR code, or a still picture
  drawn by `print/web-pictures.R`.
- A chunk result with one row prints as a line (`p_value = 0.302`) instead of a table.
- Big figures float to the top or bottom of a page.

## Numbers of figures, tables and equations
Print, the activity book and the website use the same numbers. The second figure on the page of Section 12.1 is Figure 12.1.2, and a
chapter's opening page counts as 12.0. `assets/label-numbers.lua` works them out from the labels in the chapters (`fig-`, `tbl-` and
`eq-`), so leaving a figure out of print doesn't change any number.

- Where print leaves a figure out, the next caption explains the gap: "Figure 12.1.1, a tweet, is online only." The words
  for "a tweet" are under `online:` in figures.yml.
- An equation has a number only if it has a label: `$$ ... $$ {#eq-name}`. Mention it with `@eq-name`.
- A table with a caption only in print (from `code-and-tables.yml`) takes the next number on its page.
- The build prints `NUMBER CHECK:` if something has a label but no number.

## QR codes
Each code is drawn as a stamp (`print/_stamp_qr.R`) that says what it opens (Digital resources, R code, Run it, Watch, Listen, Try it, Practice, Answer)
and shows its short name. It points to `q/<name>/` on the book's website, which forwards to the page. So a printed code never goes
out of date: to change where one leads, change its target and rebuild.

- `print/qr/names.tsv` has the short names. Never change a name that has been printed. A new code gets the next number, and the
  build prints `QR CHECK:`.
- `q/`, `code/` and `run/` are published with the web book (`resources:` in `_quarto-web.yml`). Commit them after a build:
  - `q/`: the forwarding pages, made by `print/postrender.R`
  - `code/`: each chapter's online page and its code as one R file, made by `print/chapter_pages.R` from the chapter itself: a picture
    or video, the data and code, the section that gathers the R code (if it has one), animations and videos, things to try, resources,
    and a link to the practice questions.
    `print/chapter-pages.yml` picks the picture or video at the top, and `print/scripts.yml` lists what the R file
    needs to run from top to bottom: code that gets a # in front (an error made on purpose, a pattern to fill in), and pages
    that make a table their own way; nothing else is chosen by hand
  - `run/`: one small page for each live R box that has a code

After changing a live R box, or `print/run-boxes.yml`:

    Rscript print/build_run.R && quarto render print/run                # R box pages -> run/

## Data sets
Wherever a page of the web book loads or links to one of the book's data files, a line under it offers the file to download, the
link to copy, and a page that goes through the data one column at a time. Chapter code pages and R box pages have it too. The list
is in `scripts/datasets.yml`, and all the pages are listed at `datasets/index.html`.

To add a data set, or to say what a column holds, edit `scripts/datasets.yml`, then run this and commit `datasets/`:

    Rscript scripts/build_datasets.R

The data set, chapter code and R box pages share one stylesheet, `scripts/small-pages.css`, with the fonts and colours of
`assets/reading.css`. Change it there, then run the same command.

## Sentences that mention a dropped figure
"(@fig-x)" and "(see @fig-x)" are removed with their brackets. A mention inside a sentence
("As @fig-x shows") becomes a link, "Figure 19.6.1 (online)", and the build prints a line starting
`PRINT CHECK:` so you can keep the figure or reword. "Below" or "the comic above" with no
@fig reference can't be detected.
