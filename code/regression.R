# Applied Biostatistics, Chapter 19. Regression: code and data
# https://yanivjb.github.io/biostats-book/q/reg1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)
library(broom)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
gc_rils <- readr::read_csv(ril_link) |>
  dplyr::mutate(visited = mean_visits > 0) |>
  filter(location == "GC",
         !is.na(prop_hybrid),
         ! is.na(petal_area_mm))|>
  dplyr::select(ril, location, prop_hybrid, petal_area_mm)|>
  mutate(petal_area_quartile =
           cut(petal_area_mm,
               breaks = quantile(petal_area_mm,
                                 probs = seq(0, 1, 0.25),
                                 na.rm = TRUE),
               include.lowest = TRUE))
shoe_link <- "https://raw.githubusercontent.com/yanivjb/biostats-book-data/refs/heads/main/foot.txt"
shoe_data <- read.delim(shoe_link)
set.seed(11)
outlier_point <- slice_sample(tibble(x = c(rnorm(11)), y = c(rnorm(10),-3)),prop = 1)
highleverage_point <-slice_sample( tibble(x = c(rnorm(10),4), y = rnorm(11)),prop = 1)
influential_point <- tibble(x = c(rnorm(10),4), y = c(rnorm(10),-3))

# Why not an ANOVA? -----------------------------------------------------

qual_model <- lm(prop_hybrid ~ petal_area_quartile, data = gc_rils)
coef(qual_model)
anova(qual_model)

# The answer: A linear regression! --------------------------------------

linear_model <- lm(prop_hybrid ~ petal_area_mm, data = gc_rils)
coef(linear_model)
anova(linear_model)

# Example: Petal area predicts  proportion hybrid seeds -----------------

ggplot(gc_rils, aes(x = petal_area_mm, y = prop_hybrid))+
  geom_point(alpha = .5)+
  geom_smooth(method = "lm", se = FALSE)

gc_rils |> 
  summarise(covariance  = cov(petal_area_mm,  prop_hybrid),
            correlation = cor(petal_area_mm,  prop_hybrid),
            slope       = covariance / var(petal_area_mm))

# The correlation as the standardized regression coefficient ------------

gc_rils |>
  mutate(Z_petal  = (petal_area_mm - mean(petal_area_mm))/
                    sd(petal_area_mm),
         Z_hybrid = (prop_hybrid - mean(prop_hybrid))/
                    sd(prop_hybrid))|>
  summarise(standardized_covariance  = cov(Z_petal,  Z_hybrid),
            standardized_correlation = cor(Z_petal,  Z_hybrid),
            standardized_slope       = standardized_covariance /
                                       var(Z_petal))

# Linear regression in R ------------------------------------------------

lm(prop_hybrid ~ petal_area_mm, data = gc_rils)

# Residuals -------------------------------------------------------------

library(broom)

lm(prop_hybrid ~ petal_area_mm, data = gc_rils) |>
  augment()

# Evaluating if data meet assumptions. ----------------------------------

library(broom)
hybrid_lm <- lm(prop_hybrid ~ petal_area_mm, data = gc_rils)
augmented_hybrid_lm <- augment(hybrid_lm)

# Evaluating linearity with the residual vs fitted plot -----------------

# Code for residuals vs fitted plot
ggplot(augmented_hybrid_lm,  aes(x = .fitted, y = .resid)) +
  geom_point()+
  geom_smooth(se = FALSE) 

# Evaluating homoscedasticity with the Scale-Location plot --------------

# Code for Scale-Location plot
ggplot(augmented_hybrid_lm,
       aes(x = .fitted, y = sqrt(abs(.std.resid)))) +
  geom_point()+
  geom_smooth(se = FALSE)

# Evaluating normality of residuals with a QQ plot ----------------------

# Code for Normal QQ plot
augmented_hybrid_lm |>
  ggplot( aes(sample = .resid)) +
  geom_qq()+
  geom_qq_line() 

# Easily making all of these plots at once ------------------------------

library(ggfortify)
autoplot(hybrid_lm,nrow = 1) # or plot(hybrid_lm)

# Uncertainty of parameter estimates ------------------------------------

ggplot(gc_rils , aes(x = petal_area_mm, y = prop_hybrid))+
  geom_point() +
  geom_smooth(method = "lm")

# Uncertainty in the slope ----------------------------------------------

augmented_hybrid_lm |>
    summarise(slope    = (hybrid_lm |> coef())[[2]],
              n        = n(),
              df_error = n - 2,
              crit_t   = abs(qt(0.05/2, df_error)),
              SE_b     = (1/sqrt(n-2))*
                         (sd(.resid)/sd(petal_area_mm)) ,
              lower_95 = slope - crit_t * SE_b,
              upper_95 = slope + crit_t * SE_b)

# Uncertainty in the intercept ------------------------------------------

augmented_hybrid_lm |>
    summarise(intercept= (hybrid_lm |> coef())[[1]],
              n        = n(),
              df_error = n - 2,
              crit_t= abs(qt(0.05/2, df_error)),
              s_e   = sd(.resid),
              s_x   = sd(petal_area_mm),
              x_bar = mean(petal_area_mm),
              SE_a  = (s_e/sqrt(n-2)) *
                      sqrt( (n-1)/n + (x_bar/s_x)^2),
              lower_95 = intercept - crit_t * SE_a,
              upper_95 = intercept + crit_t * SE_a)|>
  dplyr::select(-s_e, -s_x, -x_bar)

# Having R calculate our uncertainty ------------------------------------

tidy(hybrid_lm, conf.int = TRUE, conf.level = 0.95)|>
  dplyr::select(-p.value)

confint(hybrid_lm)
summary(hybrid_lm)

# Bootstrap-based uncertainty -------------------------------------------

library(infer)
set.seed(1) # so you get the same resamples as me
boot_regression <- gc_rils |>
  specify(prop_hybrid ~ petal_area_mm) |>
  generate(reps = 10000, type = "bootstrap") |>
  fit()

boot_regression |>
  group_by(term)|>
  summarise(se = sd(estimate), 
            lower_95_CI = quantile(estimate, prob = 0.025),
            upper_95_CI = quantile(estimate, prob = 0.975)) 

# Does the slope differ from zero? --------------------------------------

hybrid_lm <- lm(prop_hybrid ~ petal_area_mm, data = gc_rils)
slope     <- coef(hybrid_lm)["petal_area_mm"]

hybrid_lm                                                     |>
  augment()                                                   |>
  summarise(slope        = slope,
            se_numerator = (sd(.resid) / sd(petal_area_mm) ),
            se           = se_numerator / (sqrt(n()-2)) ,
            abs_t        = abs(slope / se),
            df           = n() - 2,
            p            = 2 * pt(abs_t,
                                  df = df,
                                  lower.tail = FALSE))

# Interpreting R's output -----------------------------------------------

tidy(hybrid_lm)

# Does the model explain more variation than we would expect under the null? ----

hybrid_anova <- hybrid_lm                                     |>
    augment()                                                 |>
    summarise(ss_model = sum( (mean(prop_hybrid)-.fitted)^2),
              ss_error = sum( .resid^2),
              df_model = 1,
              df_error = n()-2,
              ms_model = ss_model / df_model,
              ms_error = ss_error / df_error,
              F.value  = ms_model / ms_error,
              p = pf(F.value, 
                     df1 = df_model, 
                     df2 = df_error, 
                     lower.tail=FALSE))

hybrid_anova                            |>
  dplyr::select(ss_model, ss_error)     |>
  mutate(ss_total = ss_model + ss_error,
         R2 = ss_model / ss_total)

# R's anova() table -----------------------------------------------------

anova(hybrid_lm)

anova(hybrid_lm) |>
  tidy()

# Permutation based NHST ------------------------------------------------

library(infer)
set.seed(7) # so you get the same shuffles as me
perm_dist <- gc_rils|>
    specify(prop_hybrid ~ petal_area_mm) |> 
    hypothesize(null = "independence") |>
    generate(reps = 100000, type = "permute") |>
    calculate(stat = "slope")

perm_dist |>
    mutate(as_or_more = abs(stat) >= abs(slope))|>
    summarise(p_value = mean(as_or_more))

# Identifying extreme points with augment() -----------------------------

extreme_example <- lm(y ~ x, data = influential_point)
augment(extreme_example)

# Identifying extreme points with plot() or autoplot() ------------------

extreme_example <- lm(y ~ x, data = influential_point)
plot(extreme_example, which = 5)

# An extreme example ----------------------------------------------------

# Loading the data and libraries
library(readr)
library(ggplot2)
library(broom)
library(plotly)
library(dplyr)

shoe_link <- "https://raw.githubusercontent.com/yanivjb/biostats-book-data/refs/heads/main/foot.txt"
# I use read_delim instead of read_csv
# because it's a .txt file, not a .csv
shoe_data <- read.delim(shoe_link)
shoe_lm <- lm( height ~ foot , data = shoe_data)
augmented_shoe <- augment(shoe_lm)  |>
  mutate(sample_id = 1:n())|>
  mutate_all(round, digits = 3)

shoe_plot <- augmented_shoe |>
  ggplot(aes(x = foot,
             y = height,
             ID = sample_id,
             Leverage = .hat,
             Std_Resid = .std.resid,
             Influence = .cooksd))+
  geom_point() +
  geom_smooth(method = "lm")

ggplotly(shoe_plot)

plot(shoe_lm , which = 5)

# Full data set
lm( height ~ foot , data = shoe_data)  |> 
  coef() |> 
  round(digits = 3)
lm( height ~ foot , data = slice(shoe_data , -28))  |> 
  coef() |> 
  round(digits = 3)

# Step 1: Plot the data -------------------------------------------------

ggplot(gc_rils, aes(x = petal_area_mm, y = prop_hybrid)) +
  geom_point() +
  geom_smooth(method = "lm", se = TRUE)

# Step 2: Build a model -------------------------------------------------

hybrid_lm <- lm(prop_hybrid ~ petal_area_mm, data = gc_rils)

# Step 3: Extract estimates and uncertainty -----------------------------

summary(hybrid_lm)

tidy(hybrid_lm, conf.int = TRUE)

# Step 4: Generate diagnostic plots -------------------------------------

plot(hybrid_lm)

par(mfrow = c(2, 2))
plot(hybrid_lm)      # make base r plots 2x2
par(mfrow = c(1, 1)) # reset layout

# Bootstrap based Uncertainty -------------------------------------------

set.seed(1) # so you get the same resamples as me
boot_dist <- gc_rils |>
  specify(prop_hybrid ~ petal_area_mm) |> 
  generate(reps = 10000, type = "bootstrap") |>
  calculate(stat = "slope")

boot_dist |>
  get_confidence_interval(level = 0.95, type = "percentile")

# Permutation based NHST ------------------------------------------------

library(infer)
set.seed(1) # so you get the same shuffles as me
perm_dist <- gc_rils |>
  specify(prop_hybrid ~ petal_area_mm) |>
  hypothesize(null = "independence") |>
  generate(reps = 10000, type = "permute") |>
  calculate(stat = "slope")

obs_slope <- coef(hybrid_lm)["petal_area_mm"]

perm_dist |>
  mutate(as_or_more_extreme = abs(stat) >= abs(obs_slope)  )|>
  summarise(p_value = mean(as_or_more_extreme))
