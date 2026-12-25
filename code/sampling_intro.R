# Applied Biostatistics, Chapter 8. Intro to Sampling: code and data
# https://yanivjb.github.io/biostats-book/q/sam1

# Load packages and data ------------------------------------------------

library(tidyverse)

hz_pheno_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_hz_phenotypes.csv"
saw_hz_pop <- read_csv(hz_pheno_link)|>
  filter(site == "SAW") |>
  select(id,
         subspecies,
         node,
         protandry = avg_protandry,
         herkogamy = avg_herkogamy,
         petal_area = avg_petal_area)|>
  mutate(petal_area = round(petal_area, digits = 2))

# Random sampling example -----------------------------------------------

# set sample size to ten
sample_size <- 10

# make a sample 
saw_hz_sample <- saw_hz_pop|> 
 slice_sample(n=sample_size)
