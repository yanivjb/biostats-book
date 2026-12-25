# Applied Biostatistics, Chapter 14. Normal Distribution: code and data
# https://yanivjb.github.io/biostats-book/q/nor1

# Load packages and data ------------------------------------------------

library(tidyverse)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link) |>
  dplyr::mutate(growth_rate = case_when(growth_rate =="1.8O" ~ "1.80",
                                          .default = growth_rate),  
                growth_rate = as.numeric(growth_rate),
                visited = mean_visits > 0)
gc_rils <- ril_data |>
  filter(location == "GC", !is.na(prop_hybrid), ! is.na(mean_visits))
gc_rils <- gc_rils|>
  mutate(log10_petal_area_mm = log10(petal_area_mm))

# A normal-ish distribution ---------------------------------------------

gc_petal_summaries <- gc_rils  |> 
  summarise(mean = mean(log10_petal_area_mm, na.rm = TRUE),
            sd   = sd(log10_petal_area_mm, na.rm = TRUE))

# Probability density functions -----------------------------------------

value   <- 1.873892
my_mean <- 1.7815
my_sd   <- 0.0998
dnorm(x     =  value, 
      mean  =  my_mean, 
      sd    =  my_sd)

# "Quantile-Quantile" plots  and the eye test ---------------------------

gc_rils |>
  ggplot(aes(sample = petal_area_mm))+
  geom_qq()+
  geom_qq_line()+
  labs(x = "Theoretical quantiles",
       y = "Observed petal area",
       title =
         "Normal QQ plot of petal area among parviflora RILs")

# Transformation example: The log transformation ------------------------

# Transform
gc_rils <-gc_rils |>
    mutate(log10_petal_area = log10(petal_area_mm))

# Simple Simulation with rnorm() ----------------------------------------

set.seed(1) # so you get the same random numbers as me
normal_sim <- tibble(x = rnorm(mean = 1.78, sd = 0.1, n = 1000) )

normal_sim |>
  mutate(within_sd = x > 1.68 & x < 1.88) |>
  summarise( prop_within_sd = mean(within_sd))

# Multiple samples from a normal ----------------------------------------

mu               <- 0 
sigma            <- 1
sample_size      <- 9 
n_samples        <- 100000

set.seed(1) # so you get the same random numbers as me
normal_sampling_sim <- tibble(
  x = rnorm(mean = mu, sd = sigma, n = sample_size * n_samples),
  group = rep(1:n_samples, each = sample_size)
)

sample_means <- normal_sampling_sim |>
  group_by(group)   |>
  summarise(mean_x = mean(x))

sample_means |> 
  summarise(se = sd(mean_x))

# Multiple samples from a normal within a range -------------------------

se    <- sigma / sqrt(sample_size)

sample_means |>
  mutate(within_one_se     = mean_x > mu - se &
                             mean_x < mu + se) |>
  summarise(prop_within_se = mean(within_one_se))
