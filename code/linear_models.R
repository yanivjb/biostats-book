# Applied Biostatistics, Chapter 13. Linear Models: code and data
# https://yanivjb.github.io/biostats-book/q/lin1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(broom)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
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

# The lm() function in R ------------------------------------------------

lm(prop_hybrid ~ 1, data = gc_rils)

gc_rils |>
  summarise(mean_p_hyb = mean(prop_hybrid, na.rm=TRUE))

# Use augment() to show residuals (and more!) ---------------------------

library(broom)
lm(prop_hybrid ~ 1, data = gc_rils)     |>
  augment()                             |>
  select(prop_hybrid, .fitted, .resid)

# Calculating SS_residual from augment() output -------------------------

library(broom)
lm(prop_hybrid ~ 1, data = gc_rils)        |>
 augment()                |>
 mutate(sq_resid=.resid^2)|>
 summarise(SS=sum(sq_resid))

# The standard deviation again? -----------------------------------------

lm(prop_hybrid ~ 1, data = gc_rils)        |>
 augment()                |>
 mutate(sq_resid=.resid^2)|>
 summarise(SS_resid = sum(sq_resid), 
           n        = n(),
           sd_resid = sqrt(SS_resid / (n - 1)))

lm(prop_hybrid ~ 1, data = gc_rils) |>
  sigma()

# Building a model with lm() --------------------------------------------

lm(prop_hybrid ~ petal_color, data = gc_rils)

# Predicted values are simply conditional means! ------------------------

gc_rils                                             |>
  filter(!is.na(petal_color) , !is.na(prop_hybrid)) |>
  group_by(petal_color)                             |>
  summarise(mean_prop_hybrid = mean(prop_hybrid))

# Residual Sum of Squares & Residual Standard Deviation -----------------

library(broom)
library(dplyr)
lm(prop_hybrid ~ petal_color, data = gc_rils)         |>
  augment()                                           |>
  select(prop_hybrid,  petal_color, .fitted, .resid)

lm(prop_hybrid ~ petal_color, data = gc_rils)         |>
  augment()                                           |>
  mutate(sq_resid=.resid^2)|>
  summarise(SS_resid = sum(sq_resid), 
            n        = n(),
            sd_resid = sqrt(SS_resid / (n - 2)))

lm(prop_hybrid ~ petal_color, data = gc_rils)         |>
  sigma()

# Using the lm() function -----------------------------------------------

gc_rils <- ril_data |>
  filter(location == "GC",
         !is.na(prop_hybrid),
         ! is.na(petal_area_mm))|>
  select(petal_color,
         petal_area_mm,
         num_hybrid,
         offspring_genotyped,
         prop_hybrid,
         mean_visits ,
         asd_mm,
         visited )|>
  mutate(log10_petal_area_mm = log10(petal_area_mm))

lm(prop_hybrid ~ petal_area_mm, data = gc_rils)

# Residuals with lm()|>augment() pipeline -------------------------------

library(broom)
lm(prop_hybrid ~ petal_area_mm, data = gc_rils)         |>
  augment()        

# Residual Sum of Squares & Residual Standard Deviation -----------------

lm(prop_hybrid ~ petal_area_mm, data = gc_rils)       |>
  augment()                                           |>
  mutate(sq_resid=.resid^2)|>
  summarise(SS_resid = sum(sq_resid), 
            n        = n(),
            sd_resid = sqrt(SS_resid / (n - 2)))

lm(prop_hybrid ~ petal_area_mm, data = gc_rils)         |>
  sigma()

# General Linear models in R --------------------------------------------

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

lm(prop_hybrid ~ petal_area_mm + petal_color, data = gc_rils)

# A worked example and challenge questions ------------------------------

# prediction for i = 1
# prediction = intercept + slope * petal area + effect of white * white (1) or pink(0)
y_1_pred <- -0.0914 + 0.00576 * 44 - 0.2392 * 1       

### The prediction for individual 1 is
y_1_pred

# Residual equals observation minus prediction 
# So the residual for individual 1 is (the observed value is 0, from the table above)
0 - y_1_pred 

# residual for i = 3 ----------------------------------------------------

# Prediction for i = 3
# b0   + b1 * petal area + b2 * white
-0.0914 + 5.76e-3 * 51.7 #   no b2 because it is pink  

# Residual for ind i = 3
0.25 - (-0.0914 + 5.76e-3 * 51.7)

# Residual Sum of Squares & Residual Standard Deviation -----------------

lm(prop_hybrid ~ petal_area_mm + petal_color, data = gc_rils)  |>
  augment()                                                    |>
  mutate(sq_resid=.resid^2)                                    |>
  summarise(SS_resid = sum(sq_resid),
            n        = n(),
            # three parameters to estimate
            sd_resid = sqrt(SS_resid / (n - 3)))

lm(prop_hybrid ~ petal_area_mm + petal_color, data = gc_rils) |>
  sigma()
