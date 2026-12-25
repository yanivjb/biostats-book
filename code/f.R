# Applied Biostatistics, Chapter 17. F this!: code and data
# https://yanivjb.github.io/biostats-book/q/f1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(knitr)
library(janitor)
library(broom)

hz_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/zones_df_admix_weight_cutoff0.9_gps_dist2het_phenos_excl_GC.csv"
clarkia_hz <- read_csv(hz_link)|> 
  dplyr::select(-weighted)|>
  dplyr::rename(admix_proportion = `cutoff0.9`) |>
  dplyr::filter(!is.na(admix_proportion))|>
  clean_names() |>
  mutate(site = if_else(site == "SAW", "SR", site)) |>
  dplyr::filter(subsp=="P")|>
  dplyr::filter(site == "SM") |>
  mutate(tmp = as.numeric(factor(petal_color)) + admix_proportion,
         id = factor(id),
         id = fct_reorder(id, tmp))

# Building a linear model -----------------------------------------------

# Data already filtered to be from squirrel mountain
sm_lm <- lm(admix_proportion ~ petal_color, data = clarkia_hz)

# SS  Calculations ------------------------------------------------------

library(broom)
sm_lm_augment <- augment(sm_lm) |>
  select(admix_proportion, petal_color, .fitted, .resid)|>
  mutate(grand_mean = mean(admix_proportion))

sm_lm_augment |>
  summarise(SS_model = sum((.fitted - grand_mean)^2),
            # OR alternatively
            SS_resid  = sum((.fitted - admix_proportion)^2),
            other_SS_resid_calc = sum(.resid^2),
            SS_total = sum((admix_proportion- grand_mean)^2),
            n = n(),
            n_groups = n_distinct(petal_color))

# The aov() |> summary() pipeline ---------------------------------------

admix_anova <- aov(admix_proportion ~ petal_color,
                   data= clarkia_hz )

summary(admix_anova)

library(broom)
tidy(admix_anova)
glance(admix_anova)

# The lm() |> anova() pipeline. -----------------------------------------

lm(admix_proportion ~ petal_color, data= clarkia_hz ) |>
  anova()

lm(admix_proportion ~ petal_color, data= clarkia_hz ) |>
  glance()

# Comparing F and t -----------------------------------------------------

t.test(admix_proportion ~ petal_color,
       data = clarkia_hz,
       var.equal=TRUE)

lm(admix_proportion ~ petal_color, data = clarkia_hz) |>
  anova()

# finding the pooled variance
clarkia_hz |>
    filter(!is.na(petal_color))|>
    group_by(petal_color)|>
    mutate(mean_admix = mean(admix_proportion ))|>
    ungroup()|>
    mutate(deviation = admix_proportion - mean_admix) |>
    summarise(pooled_var = sum(deviation^2) / (n() - 2))

# R^2 is the square of r ------------------------------------------------

library(broom)
aov(admix_proportion ~ petal_color, data = clarkia_hz) |>
    glance()|> 
    kable()

clarkia_hz |> 
  filter(!is.na(petal_color))|>
  mutate(petal_color_num = ifelse(petal_color == "white", 0, 1))|>
  summarise(r = cor(petal_color_num , admix_proportion),
            r.squared = r^2)
