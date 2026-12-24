# Applied Biostatistics, Chapter 10. Null Hypothesis Significance Testing: code and data
# https://yanivjb.github.io/biostats-book/q/nhs1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link) |>
  dplyr::mutate(growth_rate = case_when(growth_rate =="1.8O" ~ "1.80",
                                          .default = growth_rate),  
                growth_rate = as.numeric(growth_rate),
                visited = mean_visits > 0)
