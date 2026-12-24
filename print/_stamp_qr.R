# A QR code drawn as a postage stamp in the colours of the Clarkia stamp on the cover (SVG, so it prints sharp at any size).
# Square corner marks and at least 0.85 in wide: rounded ones, or smaller, stop some phones from reading it.
.stamp <- list(paper = "#F6F0E2", wine = "#5E1026", frame = "#7A2036", pink = "#8E1457")
.flower <- function(cx, cy, r, turn = 0) {                                  # a four-petalled Clarkia, drawn from scratch
  petal <- "M-0.055,-0.05 C-0.07,-0.30 -0.16,-0.36 -0.38,-0.50 C-0.56,-0.62 -0.55,-0.84 -0.42,-0.92 C-0.33,-0.98 -0.27,-0.93 -0.2,-1.0 C-0.12,-1.07 -0.03,-1.0 0.03,-1.04 C0.12,-1.09 0.19,-0.98 0.28,-0.98 C0.42,-0.97 0.56,-0.82 0.5,-0.66 C0.43,-0.48 0.17,-0.38 0.13,-0.28 C0.08,-0.2 0.06,-0.1 0.055,-0.05 Z"
  vein <- "M0,-0.28 L0.01,-0.88 M-0.03,-0.36 C-0.08,-0.5 -0.2,-0.6 -0.29,-0.78 M0.03,-0.36 C0.08,-0.5 0.2,-0.6 0.29,-0.78"
  one <- vapply(c(45, 135, 225, 315) + turn, function(a) sprintf('<g transform="rotate(%s)"><path d="%s" fill="url(#p)"/><path d="%s" stroke="#7E0F4A" stroke-width="0.035" stroke-opacity="0.55" fill="none" stroke-linecap="round"/></g>', a, petal, vein), "")
  mid <- paste0('<circle r="0.17" fill="#5A0B2A"/>', paste(vapply(c(0, 90, 180, 270), function(a) sprintf('<ellipse cx="0" cy="-0.10" rx="0.05" ry="0.09" fill="#FFF6FA" transform="rotate(%s)"/>', a), ""), collapse = ""))
  sprintf('<g transform="translate(%s %s) scale(%s)">%s%s</g>', cx, cy, r, paste(one, collapse = ""), mid)
}
stamp_qr <- function(url, word, id, file, ecl = "Q", flower = TRUE, gap = 3, rx = c(0, 0), pupil = .stamp$pink, paper = .stamp$paper, frame = TRUE, clear = 5.1) {
  m <- unclass(qrcode::qr_code(url, ecl = ecl)) * 1; m <- m[rowSums(m) > 0, colSums(m) > 0]; n <- nrow(m)      # without qrcode's own margin
  mar <- 2.0; q <- gap; top <- 5.2                                           # edge to frame, frame to code, room for the words
  W <- n + 2 * (mar + q); H <- n + 2 * (mar + q) + top - q + 0.2; x0 <- mar + q; y0 <- mar + top
  # perforated edge: evenly spaced bites on all four sides
  k <- round(W / 2.05); sx <- W / k; kh <- round(H / sx); sy <- H / kh; r <- 0.33 * sx
  bite <- c(sprintf("%.3f,%.3f", (0:k) * sx, 0), sprintf("%.3f,%.3f", (0:k) * sx, H), sprintf("%.3f,%.3f", 0, (1:(kh - 1)) * sy), sprintf("%.3f,%.3f", W, (1:(kh - 1)) * sy))
  holes <- paste(vapply(strsplit(bite, ","), function(p) sprintf('<circle cx="%s" cy="%s" r="%.3f" fill="#000"/>', p[1], p[2], r), ""), collapse = "")
  eye <- function(i, j) i <= 7 & j <= 7 | i <= 7 & j > n - 7 | i > n - 7 & j <= 7
  fr <- if (flower) clear else 0; mid <- (n + 1) / 2
  runs <- character()
  for (i in 1:n) { row <- m[i, ] == 1; for (j in 1:n) if (eye(i, j) || sqrt((i - mid)^2 + (j - mid)^2) < fr) row[j] <- FALSE
    rl <- rle(row); e <- cumsum(rl$lengths); s <- e - rl$lengths
    for (z in which(rl$values)) runs <- c(runs, sprintf("M%s,%sh%sv1h-%sz", s[z] + x0, i - 1 + y0, rl$lengths[z], rl$lengths[z])) }
  eyes <- paste(vapply(list(c(0, 0), c(n - 7, 0), c(0, n - 7)), function(p) sprintf('<rect x="%s" y="%s" width="6" height="6" rx="%s" fill="none" stroke="%s" stroke-width="1"/><rect x="%s" y="%s" width="3" height="3" rx="%s" fill="%s"/>', p[1] + x0 + 0.5, p[2] + y0 + 0.5, rx[1], .stamp$wine, p[1] + x0 + 2, p[2] + y0 + 2, rx[2], pupil), ""), collapse = "")
  svg <- c(sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %.3f %.3f" width="%.1f" height="%.1f">', W, H, W * 10, H * 10),
    sprintf('<defs><radialGradient id="p" gradientUnits="userSpaceOnUse" cx="0" cy="0" r="1.05"><stop offset="0.12" stop-color="#8E0F55"/><stop offset="0.5" stop-color="#B81F78"/><stop offset="1" stop-color="#DE5FA2"/></radialGradient><mask id="m"><rect width="%.3f" height="%.3f" fill="#fff"/>%s</mask></defs>', W, H, holes),
    sprintf('<rect width="%.3f" height="%.3f" fill="%s" mask="url(#m)"/>', W, H, paper),
    if (frame) sprintf('<rect x="%.2f" y="%.2f" width="%.2f" height="%.2f" fill="none" stroke="%s" stroke-width="0.34"/>', mar, mar, W - 2 * mar, H - 2 * mar, .stamp$frame),
    sprintf('<text x="%.2f" y="%.2f" font-family="Source Serif 4, Source Serif Pro, serif" font-style="italic" font-size="3.55" fill="%s">%s</text>', x0, mar + 3.75, .stamp$wine, word),
    sprintf('<text x="%.2f" y="%.2f" text-anchor="end" font-family="Source Sans 3, sans-serif" font-weight="600" font-size="3.2" fill="#8E1457">%s</text>', x0 + n, mar + 3.75, id),
    sprintf('<path d="%s" fill="%s" shape-rendering="crispEdges"/>', paste(runs, collapse = ""), .stamp$wine), eyes, if (flower) .flower(x0 + n / 2, y0 + n / 2, 5.0), "</svg>")
  writeLines(svg, file); invisible(c(modules = n, W = W, H = H))
}
