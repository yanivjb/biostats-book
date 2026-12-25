// Look of the activity book, plus the puzzle drawing functions. Shares book.typ with the print book.
#import "book.typ": *
#show: style.with(title: "$title$", subtitle: "$subtitle$", author: "$for(by-author)$$it.name.literal$$sep$, $endfor$",
  margin: (x: 0.9in, top: 0.9in, bottom: 0.7in), width: 8in, cover-fill: pink, compact: true)
#set par(justify: false, leading: 0.65em, spacing: 0.95em)
#set math.equation(numbering: none)
#show link: it => if type(it.dest) == str { text(fill: rgb("#33591f"), it) } else { it }
#set enum(indent: 1.1em)
#show heading: set text(font: sans, weight: 600)
#show heading.where(level: 2): it => block(above: 2em, below: 1.1em, sticky: true, width: 100%, stroke: (top: 0.8pt + black), inset: (top: 7pt), text(size: 15pt, it.body))
#show heading.where(level: 3): it => block(above: 1.6em, below: 0.9em, sticky: true, text(size: 11.5pt, it.body))
#show raw.where(block: true): set block(width: 100%, fill: tint, inset: (x: 8pt, y: 7pt), radius: 0pt, above: 1em, below: 1em, breakable: false)
#show raw.where(block: true): set par(leading: 0.55em)
#show raw.where(block: true): set text(size: 0.95em)
#let subtle = body => text(font: sans, size: 8.5pt, fill: quiet, body)

#let tf = box(inset: (left: 6pt))[#box(baseline: 1.5pt, circle(radius: 4pt, stroke: 0.6pt)) True #h(6pt) #box(baseline: 1.5pt, circle(radius: 4pt, stroke: 0.6pt)) False]
#let blank = box(width: 1.1in, baseline: 1pt, line(length: 100%, stroke: 0.6pt))
#let puzzle-title(kind, name) = block(above: 1em, below: 1em, sticky: true)[#text(font: sans, size: 14pt, weight: 600, kind) #h(0.6em) #text(font: sans, size: 11pt, fill: pink, name)]
#let qr-note(path, label) = image(path, width: 0.95in, alt: label)
#let chapter-answers(t) = block(above: 1.6em, below: 1.1em, sticky: true, width: 100%, stroke: (top: 0.8pt + black), inset: (top: 7pt), text(font: sans, size: 13pt, weight: 600, t))

#let crossword(rows, nums, size: 0.3in, solved: false) = box(grid(
  columns: (size,) * rows.at(0).clusters().len(), rows: size,
  ..rows.enumerate().map(((r, row)) => row.clusters().enumerate().map(((c, ch)) => if ch == "#" { grid.cell(stroke: none, []) } else {
    let k = str(r) + "-" + str(c)
    grid.cell(stroke: 0.6pt + luma(60), {
      if k in nums and not solved { place(top + left, dx: 1.5pt, dy: 1.5pt, text(font: sans, size: calc.max(size * 0.3, 6pt), str(nums.at(k)))) }
      if solved { align(center + horizon, text(font: sans, size: size * 0.62, ch)) }
    })
  })).flatten()))
#let clue-list(title, items) = (block(sticky: true, below: 0.6em, text(font: sans, weight: 600, title)),) + items.map(((n, t)) => block(below: 0.6em, breakable: false, text(font: sans, size: 8.8pt, grid(columns: (1.5em, 1fr), str(n), t))))
// the grid, with as many clues beside it as fit and the others below in two even columns
#let crossword-page(board, across, down) = layout(page => context {
  let gap = 1.4em.to-absolute()
  let all = clue-list("Across", across) + (v(0.3em),) + clue-list("Down", down)
  let tall(xs, w) = measure(block(width: w, xs.join())).height
  let size = measure(board); let side = page.width - size.width - gap; let two = (page.width - gap) / 2
  let k = all.len()
  while k > 0 and tall(all.slice(0, k), side) > size.height { k -= 1 }
  while k > 0 and k < all.len() and k in (1, across.len() + 1, across.len() + 2, across.len() + 3) { k -= 1 }      // no heading by itself
  let rest = all.slice(k); let j = calc.quo(rest.len() + 1, 2)
  if rest.len() > 1 { j = 1; while j < rest.len() and tall(rest.slice(0, j), two) < tall(rest.slice(j), two) { j += 1 } }
  grid(columns: (auto, 1fr), gutter: gap, board, all.slice(0, k).join())
  if rest.len() > 0 { v(0.5em); grid(columns: (1fr, 1fr), gutter: gap, rest.slice(0, j).join(), rest.slice(j).join()) }
})

#let tints = (rgb("#cfe3b4"), rgb("#bcd8ea"), rgb("#f6d3b0"), rgb("#e3c9e6"), rgb("#f3e6a2"), rgb("#c8ddd6"), rgb("#f2c4c4"), rgb("#d9d4c3"), rgb("#c9cdf0"))
#let wordsearch(letters, cols, paths, size: 0.44in, solved: false) = box(stroke: if solved { none } else { 0.6pt + luma(120) }, inset: if solved { 0pt } else { 5pt }, radius: 4pt, grid(
  columns: (size,) * cols, rows: size, align: center + horizon,
  ..letters.clusters().enumerate().map(((i, ch)) => {
    let w = paths.position(p => p.contains(i))
    grid.cell(fill: if solved and w != none { tints.at(calc.rem(w, tints.len())) } else { none }, text(font: sans, size: size * 0.5, ch))
  })))
#let connections(tiles) = {
  grid(columns: (1fr,) * 4, rows: 0.5in, gutter: 5pt, ..tiles.map(t => rect(width: 100%, height: 100%, radius: 4pt, stroke: 0.6pt + luma(120), align(center + horizon, text(font: sans, size: 8.2pt, t)))))
  v(0.5em)
  for i in range(4) [#block(above: 1.3em, line(length: 100%, stroke: 0.5pt + luma(150)))]
}
#contents()

// figures that questions refer to, and lines to write on
#show figure.caption: it => context {
  set align(left); set par(justify: false, first-line-indent: 0pt, leading: 0.56em)
  text(font: sans, size: 8.5pt, fill: luma(45))[#text(weight: 600, fill: green)[#it.supplement #it.counter.display(it.numbering)]#h(0.7em)#it.body]
}
#show figure: set block(above: 1.3em, below: 1.3em)
#let write-lines(n) = block(above: 1.5em, below: 1.3em, stack(spacing: 1.55em, ..range(n).map(_ => line(length: 100%, stroke: 0.5pt + luma(150)))))
#show table: it => block(breakable: false, it)                               // a table stays on one page
