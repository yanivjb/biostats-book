# An imagined census of every Clarkia plant at Sawmill Road (SR), for the scrolling figures in Sections 8.1 and 8.2.
# Nobody has counted or measured all of these plants! We made up 5,362 of them. Each one is modeled on a plant we really measured at SR,
# with a little variation added, and the means are set to those of the plants we really measured.
# Run this from the book's folder. It writes datasets/sr_census.csv (the plants) and assets/sampling/spots.csv (where each one stands in the picture).
suppressPackageStartupMessages({library(dplyr); library(readr)})
set.seed(1)
n_plants <- 5362

real <- read_csv("datasets/clarkia_hz_phenotypes.csv", show_col_types = FALSE) |>
  filter(site == "SAW") |>
  transmute(subspecies = ifelse(subspecies == "P", "P", "X"), node, herkogamy = avg_herkogamy, petal_area = avg_petal_area)
truth  <- summarise(real, across(-subspecies, \(x) mean(x, na.rm = TRUE)), prop_xan = mean(subspecies == "X"))
models <- na.omit(real)

# The traits. We write down herkogamy to the nearest half mm, nodes as whole numbers, and petal area to two digits
n_xan  <- round(n_plants * truth$prop_xan)
census <- bind_rows(slice_sample(filter(models, subspecies == "X"), n = n_xan, replace = TRUE),
                    slice_sample(filter(models, subspecies == "P"), n = n_plants - n_xan, replace = TRUE)) |>
  group_by(subspecies) |>
  mutate(node       = node + rnorm(n(), 0, .35 * sd(node)),
         herkogamy  = pmax(0, herkogamy + (herkogamy > 0) * rnorm(n(), 0, .3 * sd(herkogamy))),
         petal_area = petal_area * exp(rnorm(n(), 0, .12))) |>
  ungroup()
half <- function(x) round(2 * x) / 2
to   <- function(x, goal, write_down) { by <- 1; for (i in 1:40) by <- by * goal / mean(write_down(x * by)); write_down(x * by) }
census <- census |>
  mutate(node       = to(node, truth$node, \(x) pmax(8, round(x))),
         herkogamy  = to(herkogamy, truth$herkogamy, \(x) pmax(half(x), ifelse(subspecies == "X", .5, 0))),   # every xantiana we measured had some
         petal_area = to(petal_area, truth$petal_area, \(x) round(pmax(.05, x), 2)))

# Where each plant stands in the picture of the hillside: x from left (0) to right (1000), y from the top of the picture (0) to the bottom (510).
# Plants far up the hill look smaller and closer together. They grow in loose patches, and thin out toward the top of the hill
crest   <- function(x) 125 + 14 * ((x - 430) / 430)^2
size_at <- function(y) .4 + .6 * (y - 125) / (516 - 125)
bumps   <- data.frame(x = runif(26, 0, 1000), y = runif(26, 130, 516), r = runif(26, 60, 170), h = runif(26, -1, 1))
patches <- function(x, y) { v <- sum(bumps$h * exp(-((x - bumps$x)^2 + (1.8 * (y - bumps$y))^2) / (2 * bumps$r^2))); min(1, max(.3, .72 + .55 * v)) }
cell <- 10; taken <- vector("list", 101 * 66); spots <- matrix(NA_real_, n_plants, 2); k <- 0; tries <- 0
while (k < n_plants) {
  tries <- tries + 1; x <- runif(1, 3, 997); y <- runif(1, crest(x), 516); s <- size_at(y)
  if (runif(1) > (.4 / s)^2 * patches(x, y) * min(1, .12 + (y - crest(x)) / 45)) next
  i <- x %/% cell; j <- (1.25 * y) %/% cell; near <- NULL
  for (a in max(0, i - 1):min(100, i + 1)) for (b in max(0, j - 1):min(65, j + 1)) near <- c(near, taken[[a * 66 + b + 1]])
  apart <- s * (if (tries < 4e5) 8.6 else 7)
  if (length(near) && min((spots[near, 1] - x)^2 + (1.25 * (spots[near, 2] - y))^2) < apart^2) next
  k <- k + 1; spots[k, ] <- c(x, y); taken[[i * 66 + j + 1]] <- c(taken[[i * 66 + j + 1]], k)
}
message(tries, " tries to find a spot for every plant")

# Plant 1 is on the left of the hillside, and plant 5362 on the right
# (We tried a few thousand shuffles, and picked one with seven xantiana in our first sample and four in our second. Both are ordinary samples:
#  seven or more xantiana happens in about one of every five samples of ten, and four or fewer in about one of every three.)
set.seed(5865)
census <- census |>
  slice_sample(prop = 1) |>
  mutate(x = round(spots[, 1], 1), y = round(spots[, 2], 1)) |>
  arrange(x) |>
  mutate(id = row_number(), .before = 1)

# The plants in our first three samples trade places with a close neighbor if their flags and flowers would cover each other in the picture.
# (Only their spots change, not their traits. A flagged plant is drawn larger than the rest: about 80 wide and 110 tall.)
set.seed(215); samples <- lapply(1:3, \(i) slice_sample(census, n = 10)$id)                           # as in the chapter
set.seed(2)
for (s in 1:3) {
  ids <- sort(samples[[s]])
  near <- lapply(ids, \(i) which(abs(census$x - min(915, max(65, census$x[i]))) < 24 & census$y > 215 & census$y < 497 &
                                 !(s == 1 & census$x > 700 & census$y < 375) & !census$id %in% unlist(samples[1:max(2, s)])))
  repeat {
    new <- sapply(near, \(spots) spots[sample(length(spots), 1)])
    dx <- abs(outer(census$x[new], census$x[new], "-")); dy <- abs(outer(census$y[new], census$y[new], "-"))
    if (all((dx > 92 | dy > 118)[upper.tri(dx)]) && all(diff(census$x[new]) > 0) && diff(range(census$y[new])) > 170) break
  }
  old <- census[ids, c("x", "y")]; census[ids, c("x", "y")] <- census[new, c("x", "y")]; census[new, c("x", "y")] <- old
}

to_write <- if (length(commandArgs(TRUE))) commandArgs(TRUE) else c("datasets/sr_census.csv", "assets/sampling/spots.csv")
write_csv(select(census, id, subspecies, node, herkogamy, petal_area), to_write[1])
write_csv(select(census, x, y), to_write[2])
