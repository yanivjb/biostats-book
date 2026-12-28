// Look of the print book: paragraphs, headings, code, tables, figures, notes. Shared parts are in book.typ.
#import "print/typst/book.typ": *
#show: style.with(title: "$title$", subtitle: "$subtitle$", author: "$for(by-author)$$it.name.literal$$sep$, $endfor$",
  margin: (inside: 0.9in, outside: 0.75in, top: 0.92in, bottom: 0.74in))

// paragraphs: justified, first line indented when one paragraph follows another
#let indent = 1.3em
#set par(justify: true, leading: 0.66em, spacing: 0.66em, first-line-indent: (amount: indent, all: false))
#set list(spacing: 0.62em, indent: 0.35em)
#set enum(spacing: 0.62em, indent: 0.1em)
#set block(spacing: 1.15em)
#show list: set par(justify: false)
#show enum: set par(justify: false)
#show list: set block(above: 1em, below: 1em)
#show enum: set block(above: 1em, below: 1em)
#show list: it => { show list: set block(above: 0.62em, below: 0.62em); it }
#show enum: it => { show list: set block(above: 0.62em, below: 0.62em); it }
// a tall equation inside a line of text pushes the lines apart instead of running into them
#show math.equation.where(block: false): it => context { if measure(it).height > 1.3 * text.size { box(inset: (y: 3.2pt), it) } else { box(it) } }
// an equation wider than the page is set smaller; a number that doesn't fit beside its equation goes under it
#show math.equation.where(block: true): it => layout(size => {
  let w = measure(it).width
  if w <= size.width { it }
  else if it.numbering != none { math.equation(block: true, it.body); block(width: 100%, above: 0.5em, align(right, (it.numbering)(1))) }
  else { align(center, scale(calc.max(62%, size.width / w * 100%), reflow: true, it)) }
})
#let eq-number(n) = text(font: sans, size: 8.5pt, weight: 600, fill: green)[Eq. #n]
#show math.attach.where(base: $$Y$$.body): it => {        // Y with its i: the typeface leaves a gap between them
  if it.fields().at("b", default: none) == $$i$$.body and it.fields().at("t", default: none) == none { math.attach(it.base, b: $$#h(-0.2em) i$$) } else { it }
}
#let plain = body => { set par(justify: false, first-line-indent: 0pt); body }

// headings: a section starts under a full-width rule; two quieter levels below it
#show heading: set text(font: sans, weight: 600, hyphenate: false)
#show heading: set par(justify: false, first-line-indent: 0pt)
#show heading.where(level: 2): it => block(above: 2.9em, below: 1.15em, sticky: true, width: 100%,
  stroke: (top: 0.8pt + black), inset: (top: 8pt),
  text(size: 17pt)[#if it.numbering != none [#text(fill: green, weight: 400, counter(heading).display("1.1"))#h(0.55em)]#it.body])
#show heading.where(level: 3): it => block(above: 1.8em, below: 0.95em, sticky: true, text(size: 12pt, it.body))
#show heading.where(level: 4): it => block(above: 1.5em, below: 0.9em, sticky: true, text(size: 10pt, fill: green, it.body))

// "Step 4: ..." lines, and a sample write-up set as an extract
#let step(body) = block(above: 1.15em, below: 0.95em, sticky: true, { set par(justify: false, first-line-indent: 0pt); show regex("^Step \d+:"): set text(fill: green, weight: 600); text(font: sans, size: 9.4pt, body) })
#let extract(body) = block(above: 0.9em, below: 0.9em, inset: (left: 1.3em, right: 1.3em), { set par(first-line-indent: 0pt); text(size: 9.6pt, body) })
#show link: it => if type(it.dest) == str { show raw: set text(fill: black); text(fill: rgb("#33591f"), it) } else { it }     // web links; each is listed on the chapter's code page
#let pointer(body) = block(above: 1.2em, below: 1.2em, text(font: sans, size: 9pt, fill: pink, weight: 600, body))      // "See the Activity Book ..."
#let subhead(body) = block(above: 1.35em, below: 0.85em, sticky: true, text(font: sans, weight: 600, size: 9.6pt, body))
// code: plain dark type, comments and text in colour; a result sits in the same panel, under a white line
#let _c(s, ..a) = text(..a, raw(s))
#let CommentTok(s) = _c(s, fill: rgb("#6d7a55"))
#let StringTok(s) = _c(s, fill: pink)
#let AttributeTok(s) = _c(s)
#let FunctionTok(s) = _c(s, fill: black)
#let NormalTok(s) = _c(s, fill: black)
#let OtherTok(s) = _c(s)
#let SpecialCharTok(s) = _c(s)
#let DecValTok(s) = _c(s, fill: pink)
#let FloatTok(s) = _c(s, fill: pink)
#let ConstantTok(s) = _c(s, fill: pink)
#let ControlFlowTok(s) = _c(s)
#let KeywordTok(s) = _c(s)
#let _code-size = 8.95pt
#let Skylighting(fill: none, number: false, start: 1, sourcelines) = block(width: 100%, above: 1.15em, below: 1.25em,
  inset: (x: 8pt, y: 7.5pt), fill: tint, breakable: sourcelines.len() > 24,
  { set par(justify: false, first-line-indent: 0pt, leading: 0.58em); text(size: _code-size, sourcelines.join(EndLine())) })
#let _result(body) = { set par(justify: false, first-line-indent: 0pt); text(font: sans, size: _code-size, weight: 600, body) }
#let run(code, result) = block(width: 100%, above: 1.15em, below: 1.25em, breakable: false,
  stack(dir: ttb, code, block(width: 100%, fill: tint, stroke: (top: 1.4pt + white), inset: (x: 8pt, y: 6.5pt), _result(result))))
#let result(body) = block(above: 1em, below: 1em, inset: (left: 8pt), _result(body))
// what R prints, under the code that made it
#let _output(body) = { show raw.where(block: true): set block(fill: none, inset: 0pt, above: 0pt, below: 0pt); set par(justify: false, first-line-indent: 0pt, leading: 0.58em); show raw: set text(size: _code-size); body }
#let console(body) = block(width: 100%, above: 1em, below: 1.2em, breakable: false, fill: tint, inset: (x: 8pt, y: 6.5pt), _output(body))
#let code-and-output(code, out) = block(width: 100%, above: 1.15em, below: 1.25em, breakable: false,
  stack(dir: ttb, code, block(width: 100%, fill: tint, stroke: (top: 1.4pt + white), inset: (x: 8pt, y: 6.5pt), _output(out))))
#let excerpt-note(body) = block(above: 0.55em, below: 1em, width: 100%, align(right, text(font: sans, size: 8pt, fill: quiet, body)))

// captions: small sans, the number in green
#show figure.caption: it => context {
  set align(left); set par(justify: false, first-line-indent: 0pt, leading: 0.56em)
  text(font: sans, size: 8.5pt, fill: luma(45))[#if it.numbering != none [#text(weight: 600, fill: green)[#it.supplement #it.counter.display(it.numbering)]#h(0.7em)]#it.body]
}
// tables: sans type, thin rules, caption beside the table or above it when stacked
#set table(inset: (x: 7pt, y: 3.4pt), stroke: none)
#set table.cell(breakable: false)                                             // a row stays on one page
#set table.hline(stroke: 0.5pt)
#show table: set text(font: sans, size: 8.8pt, number-width: "tabular")
#show table: set par(justify: false, first-line-indent: 0pt, leading: 0.5em)
#show table: it => block(stroke: (top: 0.9pt, bottom: 0.9pt), inset: (y: 1pt), it)
#show table.cell.where(y: 0): set text(weight: 600)
#let captioned(num: none, lab: none, stacked: false, cap, body) = {
  // a table wider than about two thirds of the page gets its caption on top
  show figure: it => block(width: 100%, above: 1.35em, below: 1.45em, breakable: false, layout(size => if stacked or measure(it.body).width > 0.68 * size.width {
    set align(left); block(below: 0.75em, it.caption); it.body
  } else { grid(columns: (auto, 1fr), column-gutter: 16pt, align: (left + top, left + top), it.body, it.caption) }))
  [#figure(kind: "quarto-float-tbl", supplement: [Table], placement: none, numbering: _ => num, caption: figure.caption(position: top, cap), body) #lab]
}
#let two-up(n, ..cols) = block(width: 100%, above: 1.1em, below: 1.1em, breakable: false, layout(size => {
  // the first paragraphs get equal heights, so what follows lines up
  let w = (size.width - 22pt * (n - 1)) / n
  let h = calc.max(..cols.pos().map(c => measure(block(width: w, plain(c.at(0)))).height))
  plain(grid(columns: (w,) * n, column-gutter: 22pt, ..cols.pos().map(c => { block(width: w, height: h, below: 0pt, c.at(0)); c.at(1) })))
}))

// figures: full width at the top of a page, or small with the caption beside them
#show figure: set align(center)
#set figure(gap: 0.75em, placement: top)
#show figure.where(kind: "quarto-float-tbl"): set figure(placement: none)       // tables stay with the text that explains them
#set place(clearance: 2.1em)
#show figure: set block(above: 1.35em, below: 1.35em)
#let side-caption(body) = {
  show figure: it => block(width: 100%, above: 1.35em, below: 1.45em, breakable: false,
    grid(columns: (2.5in, 1fr), column-gutter: 16pt, align: top, it.body, pad(top: 3pt, it.caption)))
  body
}

// a sentence kept with the result, list or table it introduces
#let stay(indented: false, body) = block(width: 100%, above: 0.66em, below: 0.66em, sticky: true, {
  context { let now = par.first-line-indent; set par(first-line-indent: (amount: if type(now) == dictionary { now.amount } else { now }, all: indented)); body } })
#let stay-code(body) = block(width: 100%, above: 1.15em, below: 0.6em, sticky: true, body)
#let keep(body) = block(width: 100%, above: 1em, below: 1em, breakable: false, body)

// a figure that stays where the chapter puts it (`inline:` in figures.yml)
#let in-place(body) = { show figure: set figure(placement: none); body }
// a list set apart from the text around it; long items get space between them
#let spaced(long: false, body) = block(width: 100%, above: 1em, below: 1em, { set list(spacing: if long { 1.02em } else { 0.62em }); set enum(spacing: if long { 1.02em } else { 0.62em }); body })
#let quote-by(body) = block(above: 0.7em, below: 0pt, text(font: sans, size: 8.6pt, fill: quiet, body))      // who said it

// scenario and learning goals: label on the left, text on the right
#let goals(..rows) = block(width: 100%, above: 1.3em, below: 1.7em, breakable: false, fill: tint, inset: (x: 11pt, y: 10pt), {
  set text(font: sans, size: 9pt); set par(justify: false, first-line-indent: 0pt, leading: 0.56em, spacing: 0.72em)
  set list(spacing: 0.56em); set enum(spacing: 0.56em)
  show list: set block(above: 0.62em, below: 0.62em); show enum: set block(above: 0.62em, below: 0.62em)
  let cells = rows.pos()
  grid(columns: (0.86in, 1fr), column-gutter: 11pt, row-gutter: 9pt,
    ..cells.enumerate().map(((i, c)) => if calc.even(i) { text(weight: 600, fill: green, c) } else { c }))
})
// notes, and warnings in pink
#let note-title(body) = block(below: 0.65em, sticky: true, text(size: 11pt, weight: 600, body))
#let note(warning: false, whole: false, body) = block(width: 100%, above: 1.3em, below: 1.4em, breakable: not whole,
  stroke: (top: 1.6pt + if warning { pink } else { green }), fill: if warning { rgb("#faf1f5") } else { tint }, inset: (x: 11pt, y: 9pt), {
  set text(font: sans, size: 9pt); set par(justify: false, first-line-indent: 0pt, leading: 0.58em, spacing: 0.75em)
  set list(spacing: 0.56em); set enum(spacing: 0.6em)
  body })
// glossary, packages, functions: term on the left, meaning on the right
#let def-text(body) = block(above: 1em, below: 1em, text(font: sans, size: 9pt, plain(body)))      // a sentence between the entries
#let def(term, body) = block(width: 100%, above: 0pt, below: 0pt, breakable: false, stroke: (top: 0.4pt + luma(170)), inset: (y: 4.2pt), {
  set text(font: sans, size: 9pt); set par(justify: false, first-line-indent: 0pt, leading: 0.56em)
  grid(columns: (1.35in, 1fr), column-gutter: 12pt, text(weight: 600, hyphenate: false, term), body) })
// the glossary at the back: small type in two columns, each word run in with its meaning
#let back-glossary(body) = columns(2, gutter: 18pt, {
  set text(font: sans, size: 8.6pt); set par(justify: false, first-line-indent: 0pt, hanging-indent: 0.9em, leading: 0.52em, spacing: 0.78em)
  body })

// QR code, drawn as a stamp that says what it opens, set beside a paragraph or a caption
#let qr-mark(path, label) = image(path, width: 0.95in, alt: label)
// (a video that has a figure number on the website keeps it, under its code)
#let beside-qr(path, label, num: none, body) = block(width: 100%, above: 1.05em, below: 1.05em, breakable: false,
  grid(columns: (1fr, 0.95in), gutter: 13pt, align: (left + top, center + top), plain(body), {
    qr-mark(path, label)
    if num != none { v(-0.75em); text(font: sans, size: 7.5pt, weight: 600, fill: green)[Figure #num] }
  }))
#let caption-qr(path, label, num: none, body) = {
  show figure.caption: it => grid(columns: (1fr, 0.95in), gutter: 13pt, align: (left + top, center + top), it, qr-mark(path, label))
  body
}
// a still picture of something interactive on the web, with its QR code beside the caption
#let web-picture(path, width, float: false, qr, label, body) = {
  let it = block(width: 100%, above: 1.35em, below: 1.45em, breakable: false, {
    align(center, image(path, width: width))
    v(0.1em)
    grid(columns: (1fr, 0.95in), gutter: 13pt, align: (left + top, center + top), { set par(justify: false, first-line-indent: 0pt, leading: 0.56em); text(font: sans, size: 8.5pt, fill: luma(45), body) }, qr-mark(qr, label))
  })
  if float { place(top, float: true, it) } else { it }
}
#let display-line(body) = block(width: 100%, above: 0.9em, below: 0.9em, sticky: true, align(center, text(font: sans, size: 21pt, fill: pink, body)))
#show quote.where(block: true): it => block(above: 1.15em, below: 1.15em, breakable: false, inset: (left: 1.5em, right: 1.5em), { set par(first-line-indent: 0pt); it.body })
#show <refs>: it => { set text(size: 9pt); set par(justify: false, hanging-indent: 1.4em, first-line-indent: 0pt); set block(spacing: 0.95em); it }
// footnotes (the web book's asides)
#set footnote.entry(separator: line(length: 0.9in, stroke: 0.5pt + luma(110)), gap: 0.7em, clearance: 1.2em, indent: 0pt)
#show footnote: set text(font: sans, fill: green, weight: 600)
#show footnote.entry: set text(font: sans, size: 8.5pt)
#show footnote.entry: set block(breakable: false)
#show footnote.entry: set par(justify: false, first-line-indent: 0pt, leading: 0.52em)
#contents()
