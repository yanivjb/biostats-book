# Cover art: the chapter 9 bootstrap distribution, with the 2.5% tails picked out. Run once.
b <- read.csv("https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/gc_hyb_prop_boot.csv")$est_prop_hybrid
h <- hist(b, breaks = seq(min(b), max(b), length.out = 34), plot = FALSE)
ci <- quantile(b, c(0.025, 0.975)); mid <- h$mids; n <- length(mid)
W <- 700; H <- 610; g <- 4; w <- (W + g) / n; y <- h$counts / max(h$counts) * (H - 20)
bars <- sprintf('<rect x="%.1f" y="%.1f" width="%.1f" height="%.1f" fill="%s" fill-opacity="%s"/>', (seq_len(n) - 1) * w, H - pmax(y, 3), w - g, pmax(y, 3),
  ifelse(mid < ci[1] | mid > ci[2], "#F3B3CE", "#FFFFFF"), ifelse(mid < ci[1] | mid > ci[2], "1", "0.2"))
writeLines(c(sprintf('<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 %d %d">', W, H), bars, "</svg>"), "print/typst/cover.svg")
