# Applied Biostatistics, Chapter 18. >2 Groups: code and data
# https://yanivjb.github.io/biostats-book/q/aov1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(janitor)
library(broom)

hz_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/zones_df_admix_weight_cutoff0.9_gps_dist2het_phenos_excl_GC.csv"
clarkia_hz <- read_csv(hz_link)|> 
  select(-weighted)|>
  rename(admix_proportion = cutoff0.9) |>
  dplyr::filter(!is.na(admix_proportion))|>
  clean_names() |>
  mutate(site = if_else(site == "SAW", "SR", site)) |>
  dplyr::filter(subsp=="P")|>
  mutate(site = fct_reorder(site, admix_proportion))
plant_growth <- PlantGrowth |> mutate(group = case_when(group == "ctrl"~"control",
                                        group == "trt1"~"cold",
                                        group == "trt2"~"warm"))|>
    rename(biomass = weight)

# Multiple tests make a liar of your p-value ----------------------------

comparisons <-
  tibble(n_groups= 2:15)|>
  mutate(n_comparisons =
           choose(n_groups,2),
         experiment_alpha =
           1-.95^n_comparisons)

ggplot(comparisons,
       aes(x = n_groups,
           y =experiment_alpha))+
    geom_point()+
    geom_line(linetype = 3)+
    labs(
      x = "# groups",
      y = "P(≥ 1 false positive)",
      title =
       "The multiple testing problem")+
    scale_x_continuous(
      breaks = seq(2,14,2))

# Setting up our linear model -------------------------------------------

hybrid_anova <- lm(admix_proportion ~ site, data = clarkia_hz)

# Residuals -------------------------------------------------------------

library(broom)
augment(hybrid_anova)

# Changing reference levels ---------------------------------------------

lm(biomass ~ group, data = plant_growth)

# Replace data with the name of the data object
# Replace x with the name of the explanatory variable
# Replace "<REF LEVEL>" with the name of the reference level

# data <- data |>
#   mutate(x = fct_relevel(x, "<REF LEVEL>"))

# Run the linear model --------------------------------------------------

# load packages: 
library(dplyr)
library(forcats)

# Change reference level
plant_growth <- plant_growth |>
  mutate(group = fct_relevel(group, "control"))
  
# Run the linear model  
lm(biomass ~ group, data = plant_growth)

# ANOVA assumes equal variance among groups -----------------------------

clarkia_hz|>
    group_by(site)|>
    summarise(var_admix =
      var(admix_proportion))

# Welch's ANOVA when variance differs -----------------------------------

oneway.test(admix_proportion ~ site, data = clarkia_hz)

# ANOVA Example ---------------------------------------------------------

ss_site_model <- clarkia_hz |>
  mutate(grand_mean = mean(admix_proportion))|>
  group_by(site)|>
  mutate(y_hat = mean(admix_proportion))|>
  ungroup()|>
  summarise( ss_model = sum((y_hat - grand_mean)^2),
             ss_error = sum((admix_proportion - y_hat)^2),
             ss_total = sum((admix_proportion - grand_mean)^2),
             r2       = ss_model /  ss_total,
             n        = n(),
             n_groups = n_distinct(site))

anova_results <- ss_site_model |>
  mutate(ms_model =  ss_model / (n_groups - 1),
         ms_error =  ss_error / (n - n_groups),
         F_value   =  ms_model / ms_error,
         p_value  = pf(F_value ,
                       n_groups - 1,
                       n - n_groups,
                       lower.tail = FALSE))

# aov() |> summary() ----------------------------------------------------

aov(admix_proportion ~ site, data = clarkia_hz)

aov(admix_proportion ~ site, data = clarkia_hz)|>
  summary()

# lm() |> anova() -------------------------------------------------------

lm(admix_proportion ~ site, data = clarkia_hz)

lm(admix_proportion ~ site, data = clarkia_hz)|>
  anova()

# P-values from the lm()  |> summary() pipeline. ------------------------

lm(admix_proportion ~ site, data = clarkia_hz)|>
    summary()

# From aov(). -----------------------------------------------------------

aov(admix_proportion ~ site, data = clarkia_hz)|> 
  TukeyHSD()

# From lm() -------------------------------------------------------------

library(multcomp)
lm(admix_proportion ~ site, data = clarkia_hz)|>
    glht(linfct = mcp(site = "Tukey"))|>
    summary()

# From Welch's ANOVA ----------------------------------------------------

library(rstatix)
games_howell_test(admix_proportion ~ site, data = clarkia_hz)

# Significance groups ---------------------------------------------------

library(ggforce)
hz_summary <-clarkia_hz |>
  group_by(site)|>
  summarise(mean_admix_proportion = mean(admix_proportion ),
            mean_plus_two_sd = mean_admix_proportion +
                               2*sd(admix_proportion))|>
  mutate(sig_group = case_when(site %in% c("SR","SM")~"a",
                               site %in% c("S22","S6")~"b"))

clarkia_hz |>
  ggplot(aes(x = site, y = admix_proportion , color = site))+
  geom_boxplot(outliers = FALSE)+
  geom_sina(alpha = .64)+
  geom_text(data = hz_summary, aes(y = .05, label = sig_group),
            size = 6, position = position_nudge(x = .3))+
  theme(legend.position = "none")

# R automation ----------------------------------------------------------

library(multcomp)
lm(admix_proportion ~ site, data = clarkia_hz)|>
    glht(linfct = mcp(site = "Tukey"))|>
    cld()

# ANOVA calculations by hand --------------------------------------------

SS_iris <- iris |>
  mutate(grand_mean = mean(Sepal.Width))|>
  group_by(Species)|>
  mutate(group_mean = mean(Sepal.Width))|>
  ungroup()|>
  summarise(SS_model = sum((group_mean   - grand_mean)^2) , 
            SS_error = sum((Sepal.Width - group_mean)^2) , 
            SS_total = sum((Sepal.Width - grand_mean)^2),
            n_total  = n(),
            n_groups = n_distinct(Species))

anova_results <- SS_iris |>
  mutate(df_model = n_groups - 1,
         df_error  = n_total  - n_groups,
         MS_model  = SS_model / df_model,
         MS_error  = SS_error / df_error,
         F_stat    = MS_model / MS_error,
         r2        = SS_model / SS_total,
         p_value   = pf(F_stat , df1 = df_model, df2 = df_error, 
                        lower.tail = FALSE)) 

# Or R can do this for you ----------------------------------------------

lm(Sepal.Width ~ Species, data = iris) |> 
  anova()

library(broom)
lm(Sepal.Width ~ Species, data = iris) |> 
  anova()|>
  tidy()

# Posthoc tests and significance groups ---------------------------------

library(multcomp)
lm(Sepal.Width ~ Species, data = iris)|>
   glht(linfct = mcp(Species = "Tukey"))|> 
   summary()

lm(Sepal.Width ~ Species, data = iris)|>
   glht(linfct = mcp(Species = "Tukey"))|> 
   cld()
