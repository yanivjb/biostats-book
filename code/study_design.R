# Applied Biostatistics, Chapter 12. Study Design: code and data
# https://yanivjb.github.io/biostats-book/q/des1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
rils <- readr::read_csv(ril_link) |>
  dplyr::select(ril, prop_hybrid, petal_area_mm, asd_mm, location, petal_color) |>
  na.omit()
