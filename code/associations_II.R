# Applied Biostatistics, Chapter 7. Associations: Part II: code and data
# https://yanivjb.github.io/biostats-book/q/asc5

# Load packages and data ------------------------------------------------

library(tidyverse)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
gc_rils <- readr::read_csv(ril_link) |>
    rename(visits = mean_visits)|>
    mutate(visited = ifelse(visits > 0,
                            "some_visits",
                            "no_visits")) |>
    dplyr::filter(location == "GC",
                  !is.na(prop_hybrid),
                  ! is.na(visits),
                  !is.na(petal_color))|>
    select(petal_color, visits, visited, prop_hybrid)
ril_data <- readr::read_csv(ril_link) |>
  dplyr::mutate(growth_rate =
                  case_when(growth_rate =="1.8O" ~ "1.80",
                            .default = growth_rate),
                growth_rate = as.numeric(growth_rate),
                visited = mean_visits > 0)
gc_rils <- ril_data |>
  filter(location == "GC",
         !is.na(prop_hybrid),
         ! is.na(mean_visits))|>
  select(petal_color,
         petal_area_mm,
         num_hybrid,
         offspring_genotyped,
         prop_hybrid,
         mean_visits ,
         asd_mm,
         visited )|>
  mutate(log10_petal_area_mm = log10(petal_area_mm))
ril_data <- readr::read_csv(ril_link)
pink_sr_rils <- ril_data |>
    dplyr::filter(location == "SR",  petal_color == "pink", 
                  !is.na(petal_area_mm), !is.na(mean_visits)) |>
    rename(visits = mean_visits)

# Associations: Part II -------------------------------------------------



# Unconditional & joint proportions -------------------------------------

gc_rils |>
  summarise(n_pink             = sum(petal_color == "pink"),
            n_visited          = sum(visited == "some_visits"),
            n_pink_visited     = sum(petal_color == "pink" & visited == "some_visits"),
            n_total            = n(),                           #assuming no NAs
            prop_pink          = n_pink / n_total,
            prop_visited       = n_visited / n_total,
            p_pink_AND_visited = n_pink_visited / n_total) 

gc_rils |>
  summarise(n_white             = sum(petal_color == "white"),
            n_visited           = sum(visited == "some_visits"),
            n_white_AND_visited = sum(petal_color == "white" & visited == "some_visits"),
            n_total             = n(),                           #assuming no NAs
            prop_white          = n_white / n_total,
            prop_visited        = n_visited / n_total,
            p_white_AND_visited = n_white_AND_visited / n_total) 

# Conditional proportions -----------------------------------------------

gc_rils |>
  summarise(n_pink        = sum(petal_color == "pink"),
            n_white       = sum(petal_color == "white"),
            p_visit_pink  = sum(petal_color == "pink"  & visited == "some_visits") / n_pink ,
            p_visit_white = sum(petal_color == "white" & visited == "some_visits") / n_white) 

# Covariance ------------------------------------------------------------

gc_rils |>
  summarise(p_pink_and_visited   = mean(petal_color == "pink" & visited  == "some_visits"),
            p_pink               = mean(petal_color == "pink"),
            p_visited            = mean(visited  == "some_visits"),
            cov_pink_and_visited = p_pink_and_visited - p_pink  * p_visited)

gc_rils |>
  summarise(cov_pink_visited = cov(petal_color == "pink", visited  == "some_visits"))

# From covariance to correlation ----------------------------------------

gc_rils |>
  summarise(var_pink = mean(petal_color == "pink") * (1 - mean(petal_color == "pink")),
            var_visited = mean(visited == "some_visits") * (1 -  mean(visited == "some_visits")),
            cov_pink_visited = cov(petal_color == "pink", visited  == "some_visits"),
            cor_pink_visited =  cov_pink_visited / (sqrt(var_pink) * sqrt(var_visited ))) 

gc_rils |>
  summarise(cor_pink_visited = cor(petal_color == "pink", visited  == "some_visits"))

# The covariance as a deviation from expectations -----------------------

gc_rils |>
  filter(!is.na(log10_petal_area_mm), !is.na(prop_hybrid))|>
  summarise(mean_product        = mean(log10_petal_area_mm * prop_hybrid),
            product_of_mean     = mean(log10_petal_area_mm) * mean(prop_hybrid),
            approx_covariance   = mean_product - product_of_mean,
            sample_covariance   = approx_covariance * n() / (n()-1) )

# The covariance as the mean of cross products --------------------------

gc_rils                                                        |>
  filter(!is.na(log10_petal_area_mm),   !is.na(prop_hybrid))   |>
  rename(x      = log10_petal_area_mm,  y = prop_hybrid )      |> # easier to read, not essential
  mutate(mean_x = mean(x),              mean_y = mean(y) )     |> 
  mutate(dev_x  = x - mean(x),          dev_y  = y - mean(y))  |>
  summarise(sum_X_prod = sum(dev_x * dev_y),
            covar   = sum_X_prod / (n()-1))

# The cov() function ----------------------------------------------------

gc_rils |>
  summarise(covariance = cov(log10_petal_area_mm, prop_hybrid, use = "pairwise.complete.obs"))

# The correlation -------------------------------------------------------

gc_rils |>
  dplyr::filter(!is.na(log10_petal_area_mm))  |>
  dplyr::filter(!is.na(prop_hybrid))          |>
  summarise(r = cov(log10_petal_area_mm, prop_hybrid) /
              ## -- Divide by product of standard deviations -- ##
                   (sd(log10_petal_area_mm) * sd(prop_hybrid)))

# Two categorical variables ---------------------------------------------

library(tidyr) # for "uncount"
library(dplyr)
library(janitor)
library(ggplot2)
set.seed(1) # so you get the same row order as me
titanic_first_class_adults <- Titanic["1st",,,]  |>
    data.frame()                                 |> 
    filter(Age == "Adult")                       |> 
    select(-Age)                                 |>
    uncount(weights = Freq)                      |>
  slice_sample(prop = 1)

titanic_first_class_adults                                      |>
  # turn sex and survival into new, logical columns
  mutate(   female     = Sex == "Female",
         lived = Survived == "Yes") |>
  summarise(sample_cov = cov(female, lived),
            sample_cor = cor(female, lived))

# Two continuous variables ----------------------------------------------

library(readr)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link) 

pink_sr_rils <- ril_data |>
    dplyr::filter(location == "SR",  petal_color == "pink", 
                  !is.na(petal_area_mm), !is.na(mean_visits)) |>
    rename(visits = mean_visits)

library(effectsize)
library(ggplot2)
library(dplyr)

# Make a plot
pink_sr_rils |>
  ggplot(aes(x = petal_area_mm, y = visits))+
  geom_point(alpha = .4)+
  geom_smooth(method = "lm", se = FALSE)

# Covariance & Correlation
pink_sr_rils |> 
    summarise(cov_petal_area_visited = cov(petal_area_mm, visits),
              cor_petal_area_visited = cor(petal_area_mm, visits))
