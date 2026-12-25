# Applied Biostatistics, Chapter 20. Multiple Predictors: code and data
# https://yanivjb.github.io/biostats-book/q/mul1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(broom)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
rils <- readr::read_csv(ril_link) |>
  dplyr::select( ril,
                prop_hybrid,
                petal_area_mm,
                asd_mm,
                location,
                petal_color)|>
  na.omit()

# Proportion hybrid seed increases with ASD -----------------------------

lm(prop_hybrid ~ asd_mm, 
   data = rils) 

# White-flowered RILs have smaller ASD than pink-flowered RILs ----------

lm(asd_mm ~ petal_color, 
   data = rils) 

# ASD increases with petal area -----------------------------------------

lm(asd_mm ~ petal_area_mm, 
   data = rils) 

# Adjusting for petal color ---------------------------------------------

lm(prop_hybrid ~ petal_color + asd_mm, data = rils) 

# Adjusting for petal area ----------------------------------------------

lm(prop_hybrid ~ petal_area_mm + asd_mm, data = rils) 

# Three predictors ------------------------------------------------------

lm(prop_hybrid ~ petal_area_mm + asd_mm + petal_color, data = rils) 

# Four predictors -------------------------------------------------------

lm(prop_hybrid ~ location + petal_area_mm + petal_color + asd_mm, data = rils) 

# Always Be Visualizing! ------------------------------------------------

library(remotes)         
install_github("yanivjb/honestlm")  # To get my package

library(honestlm)                   # To load my package

# A continuous and categorical explanatory variable ---------------------

library(honestlm)
ggplot(rils, aes(x = asd_mm,
                 y = prop_hybrid,
                 color = petal_color)) +
  geom_point() +
  geom_lm_smooth()

# Two categorical explanatory variables ---------------------------------

library(honestlm)
rils |>
  ggplot(aes(x = petal_color,
             y = prop_hybrid,
             color = petal_color)) +
  geom_jitter() +
  facet_wrap(~location, nrow = 1) +
  stat_lm_means(color = "black")

# Two continuous explanatory variables ----------------------------------

library(honestlm)
av_data <- av_transform(rils,
        y = prop_hybrid,
        x = asd_mm,
        adjust = c(petal_area_mm, petal_color))

ggplot(av_data,
       aes(x = .adjusted_asd_mm, y = .adjusted_prop_hybrid))+
  geom_point() +
  geom_smooth(method = "lm")+
  av_labs(av_data)

# Multiple regression assumes no multicollinearity ----------------------

library(car)
lm(prop_hybrid ~ petal_area_mm + petal_color + asd_mm , data = rils) |>
    vif()

library(car)
lm(prop_hybrid ~ petal_area_mm + petal_color + asd_mm + location, data = rils) |>
    vif()

# Evaluating other assumptions ------------------------------------------

 rils |> 
     group_by(ril) |> 
     tally()|>
     ggplot(aes(x = n))+
     geom_histogram()

library(ggfortify)
lm(prop_hybrid ~ petal_area_mm + petal_color + location + asd_mm, data = rils)|>
  autoplot(nrow=1)

# Model coefficients ----------------------------------------------------

lm(prop_hybrid ~ petal_area_mm + petal_color+ asd_mm,
   data = rils) |>
  coef()

# Standardizing continuous explanatory variables ------------------------

lm(scale(prop_hybrid) ~ scale(petal_area_mm) + scale(asd_mm) + petal_color, data = rils)

# Partial R^2 as a measure of effect size. ------------------------------

full_model <- lm( prop_hybrid ~ petal_area_mm + asd_mm + petal_color +location, data = rils)

drop1(full_model)

drop1(full_model)|> 
  dplyr::select(RSS )|>
  as_tibble(rownames = "term")|>
  mutate(partial_r2 = 1 - min(RSS) / RSS)

# partial_r2()  in  honestlm --------------------------------------------

library(honestlm)
partial_r2(full_model)

# Calculating SS_term ---------------------------------------------------

library(broom)

full_model     <- lm(prop_hybrid ~  asd_mm + petal_color + petal_area_mm + location, data = rils )
reduced_model  <- lm(prop_hybrid ~ petal_color + petal_area_mm + location, data = rils )

ss_model_full <- augment(full_model) |> 
  summarize(ss_model_full = sum((.fitted - mean(prop_hybrid))^2))|>
  pull()

ss_model_reduced <- augment(reduced_model)  |> 
  summarize(ss_model_reduced = sum((.fitted - mean(prop_hybrid))^2))|>
  pull()

ss <- tibble(ss_model_full  , ss_model_reduced  ) |>
  mutate(ss_asd = ss_model_full - ss_model_reduced)

ss_error_full <- augment(full_model) |> 
  summarize(ss_error_full = sum((.fitted - prop_hybrid)^2))|>
  pull()

ss_asd        <- pull(ss,ss_asd )
df_asd        <- 1
ms_asd        <- ss_asd / df_asd
ss_error      <- ss_error_full
df_error      <- df.residual(full_model)
ms_error      <- ss_error  / df_error
f_val         <- ms_asd / ms_error
p_val         <- pf(f_val, df_asd, df_error,lower.tail = FALSE)

tibble(ss_asd, df_asd, ms_asd, ss_error, df_error, ms_error, f_val, p_val)

# The Anova() function can use Type II Sums of Squares ------------------

library(car)
lm(prop_hybrid ~  asd_mm + petal_color + petal_area_mm + location, data = rils ) |>
  Anova(type = "II")

# Watch out for Type I Sums of Squares ----------------------------------

lm(prop_hybrid ~  asd_mm + petal_color + petal_area_mm + location, data = rils ) |>
    anova()

lm(prop_hybrid ~   petal_color + petal_area_mm + location + asd_mm, data = rils ) |>
    anova()

# Post-hoc tests --------------------------------------------------------

library(emmeans)
location_means <- emmeans(full_model, ~ location)

emmeans(full_model, ~ location) |>
  contrast(method = "pairwise", adjust = "tukey")

# Uncertainty -----------------------------------------------------------

library(broom)
library(dplyr)

full_model <- lm(prop_hybrid ~  asd_mm + petal_color + petal_area_mm + location, data = rils )

# Because tidy provides a column called `p.value` which can mislead us, 
# I make sure we don't  see it with select(-p.value). 

# I also rename the column `statistic` to t.value, so its meaning is more obvious 

broom::tidy(full_model, conf.int = TRUE)|> 
  dplyr::select(-p.value)|>
  rename(t.value = statistic)

# Uncertainty in model-adjusted means -----------------------------------

library(emmeans)
emmeans(full_model, ~ location)

emmeans(full_model, ~ petal_color)

rils |> 
  group_by(petal_color)|> 
  summarise(simple_mean = mean(prop_hybrid))

library(modelbased)
col_est <- estimate_means(full_model, by="petal_color")
col_est

# Visualizing uncertainty in estimates ----------------------------------

library(modelbased)

# Visualizing uncertainty in a continuous explanatory variable ----------

estimate_means(full_model, by = "petal_area_mm") |>
  plot()

# Visualizing uncertainty by levels of a categorical explanatory variable ----

estimate_means(full_model, by = "location") |>
  plot()

# Visualizing uncertainty by two categorical explanatory variables ------

estimate_means(full_model, by = c("location", "petal_color")) |>
  plot()

# Visualizing uncertainty by many explanatory variables -----------------

estimate_means(full_model,
  by = c("petal_area_mm", "petal_color", "location")) |>
  plot()

# Getting started with multiple regression ------------------------------

library(car)
library(ggplot2)
library(dplyr)
library(honestlm)
library(emmeans)
library(modelbased)
library(parameters)
library(broom)
penguins <- penguins |>
  filter(!is.na(sex),!is.na(body_mass),!is.na(flipper_len))

# Model building --------------------------------------------------------

full_model <- lm(flipper_len ~ body_mass  + species +  sex, data = penguins)
coef(full_model)

# Evaluating assumptions ------------------------------------------------

vif(full_model)

plot(full_model)

# Parsing effect sizes --------------------------------------------------

partial_r2(full_model)

# Evaluating significance -----------------------------------------------

Anova(full_model, type = "II")

emmeans(full_model, ~ species) |>
  contrast(method = "pairwise", adjust = "tukey")

# Summarizing uncertainty -----------------------------------------------

model_parameters(full_model)

# Ignore these p-values -------------------------------------------------

estimate_means(full_model, by="sex")

estimate_means(full_model, by="species")
