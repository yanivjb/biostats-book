// Shared by the print book and the activity book: type, colours, page, cover, contents, chapter
// openings, running heads. (print/build_activity.R copies this file next to the activity book.)
#let serif = "Source Serif 4"            // text
#let display = "Source Serif 4 Display"  // chapter titles, cover
#let sans = "Source Sans 3"              // headings, captions, tables, notes; also used inside the plots
#let mono = "Inconsolata"                // code
#let green = rgb("#3A5F0B")
#let pink = rgb("#9B2D5F")
#let tint = rgb("#f3f5ec")               // panels
#let quiet = luma(90)
#let title-qr = state("title-qr", none)

// Running heads: page number on the outside; chapter on left pages, section on right pages.
// Chapter openings have no head, just a page number at the foot.
#let _opener() = query(heading.where(level: 1)).any(h => h.location().page() == here().page())
#let _last(lv) = { let p = here().page(); let h = query(heading.where(level: lv)).filter(x => x.location().page() <= p); if h.len() > 0 { h.last() } }   // in force at the end of the page
#let _name(hd) = { if hd.numbering != none { counter(heading).at(hd.location()).slice(0, hd.level).map(str).join("."); h(0.6em) }; hd.body }
#let running-head() = context {
  let ch = _last(1)
  if ch == none or _opener() { return }
  let pg = text(weight: 600, fill: black, counter(page).display("1"))
  set text(font: sans, size: 8.3pt, fill: quiet)
  let sec = _last(2)
  if sec == none or sec.location().page() < ch.location().page() { sec = ch }
  if calc.even(here().page()) [#pg #h(1.6em) #_name(ch)] else [#h(1fr) #_name(sec) #h(1.6em) #pg]
}
#let running-foot() = context { if _opener() {
  set text(font: sans, size: 8.3pt, weight: 600)
  align(if calc.even(here().page()) { left } else { right }, counter(page).display("1"))
} }

// a title that needs two lines is broken evenly
#let balanced(body) = layout(size => {
  let tall = w => measure(block(width: w, body)).height
  let h = tall(size.width); let lo = 0.4 * size.width; let hi = size.width
  if h > 45pt { for _ in range(12) { let mid = (lo + hi) / 2; if tall(mid) <= h { hi = mid } else { lo = mid } } }
  block(width: hi, body)
})

// contents
#let contents() = {
  heading(level: 1, numbering: none, outlined: false)[Contents]
  show outline.entry: it => {
    let top = it.level == 1; let n = if it.element.numbering != none { numbering("1.1", ..counter(heading).at(it.element.location())) }
    block(width: 100%, above: if top { 15.5pt } else { 6.4pt }, below: 0pt, link(it.element.location(),
      if top { grid(columns: (0.5in, 1fr, auto), align: (left + bottom, left + bottom, right + bottom),
        text(font: display, size: 17pt, fill: green, n), text(font: display, size: 17pt, weight: 600, it.element.body), text(font: sans, size: 9.5pt, weight: 600, it.page())) }
      else { grid(columns: (0.5in, 1fr, auto), text(font: sans, size: 9.5pt, fill: quiet, n), text(font: sans, size: 9.5pt, it.element.body), text(font: sans, size: 9.5pt, it.page())) }))
  }
  outline(title: none, depth: 2)
}

#let style(title: "", subtitle: "", author: "", cover-fill: green, size: 10pt, width: 7in, height: 10in, margin: (:), compact: false, body) = {
  set document(title: title, author: author)
  set text(font: serif, size: size, lang: "en", number-type: "lining")
  show math.equation: set text(font: "STIX Two Math")
  show raw: set text(font: mono, size: 1.27em)          // raw text starts at 0.8em; this matches the text around it
  show strong: set text(weight: 600)
  set enum(numbering: "1.a.i.", body-indent: 0.55em)
  set list(marker: ([•], [–], [◦]), body-indent: 0.55em)
  set heading(numbering: (..n) => { let v = n.pos(); if v.len() <= 2 { numbering("1.1", ..v) } })
  set math.equation(numbering: n => numbering("(1.1)", counter(heading).get().first(), n))
  set figure(numbering: n => numbering("1.1", counter(heading).get().first(), n))
  set page(width: width, height: height, margin: margin, header-ascent: 0.33in, header: running-head(), footer: running-foot())
  // chapter opening: a large number, the title, and the chapter's code QR at the right
  show heading.where(level: 1): it => {
    pagebreak(weak: true)
    context {
      set par(justify: false, first-line-indent: 0pt, leading: 0.35em)
      let qr = title-qr.get()
      block(width: 100%, above: 0pt, below: if compact { 0.24in } else { 0.36in }, inset: (bottom: if compact { 10pt } else { 13pt }), stroke: (bottom: 0.8pt + black), {
        if not compact { v(0.3in) }
        if compact { grid(columns: (auto, 1fr), align: left + bottom,
          if it.numbering != none { pad(right: 0.2in, text(font: display, size: 44pt, weight: 400, fill: cover-fill, top-edge: "cap-height", bottom-edge: "baseline", counter(heading).display("1"))) },
          text(font: display, size: 25pt, weight: 600, hyphenate: false, bottom-edge: "baseline", it.body)) } else { grid(columns: (1fr, auto), align: (left + bottom, center + bottom), column-gutter: 0.3in, {
            if it.numbering != none { block(below: 0.27in, text(font: display, size: 74pt, weight: 400, fill: green, top-edge: "cap-height", bottom-edge: "baseline", counter(heading).display("1"))) }
            balanced(text(font: display, size: 30pt, weight: 600, hyphenate: false, bottom-edge: "baseline", it.body))
          }, if qr != none { block(below: 5pt, qr.pic); text(font: sans, size: 8pt, weight: 400, fill: quiet, qr.label) }) }
      })
    }
  }
  // cover: the chapter 9 bootstrap distribution, 5,000 resampled means (cover.svg), and the Clarkia stamp (stamp.png)
  page(margin: 0pt, fill: cover-fill, header: none, footer: none, {
    set text(fill: white); set par(justify: false, first-line-indent: 0pt, leading: 0.3em)
    place(bottom + left, dy: -1.15in, image("cover.svg", width: 100%, height: height - 4.1in, fit: "stretch"))
    place(top + right, dx: -0.5in, dy: 0.55in, image("stamp.png", width: 1.85in))
    place(top + left, dx: 0.75in, dy: 0.95in, block(width: width - 3.2in, {
      block(below: 0.24in, text(font: display, size: 50pt, weight: 600, hyphenate: false, title))
      text(font: sans, size: 13pt, subtitle)
    }))
    place(bottom + left, dx: 0.75in, dy: -0.52in, text(font: sans, size: 16pt, weight: 600, author))
  })
  body
}
