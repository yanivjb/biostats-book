# Applied Biostatistics, Chapter 15. The t Distribution: code and data
# https://yanivjb.github.io/biostats-book/q/t1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)
library(broom)

range_shift_file <- "https://whitlockschluter3e.zoology.ubc.ca/Data/chapter11/chap11q01RangeShiftsWithClimateChange.csv"
range_shift <- read_csv(range_shift_file) |>
  mutate(uphill = elevationalRangeShift > 0)|>
  separate(taxonAndLocation,
           into = c("taxon", "location"),
           sep = "_")
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
lb_sr_data <- read_csv(ril_link) |>
  # keep only the LB and SR sites
  filter(location %in% c("LB", "SR"),
         # drop plants with no hybrid-seed data
         !is.na(prop_hybrid)) |>
  select(ril, location, prop_hybrid)
wide_LB_SR <- lb_sr_data |>
  pivot_wider(id_cols     = ril,
              # creates columns LB and SR
              names_from  = location,
              values_from = prop_hybrid) |>
  # keep only RILs measured at BOTH sites
  drop_na(LB, SR) |>
  mutate(
    # positive = more hybrid seed at SR
    diffs  = SR - LB,
    # which site had more hybrid seed?
    bigger = case_when(diffs > 0 ~ "SR",
                       diffs < 0 ~ "LB",
                       .default   = "tie")
  )

# Data summaries for t --------------------------------------------------

# set null to zero
mu_0 <-0 

# summarize data
range_shift_summary <- range_shift |>
  summarise(mean     = mean(elevationalRangeShift),
            sd       = sd(elevationalRangeShift),
            cohens_d = (mean - mu_0) / sd)  

# Evaluating Assumptions for our Data -----------------------------------

# Code for qq plot

range_shift|>
  ggplot(aes(sample =
               elevationalRangeShift))+
  geom_qq()+
  geom_qq_line()

# The Standard Error ----------------------------------------------------

# summarize data
range_shift_summary <- range_shift |>
  summarise(mean     = mean(elevationalRangeShift),
            sd       = sd(elevationalRangeShift),
            n        = n(),
            se = sd / sqrt(n))  

# Degrees of Freedom ----------------------------------------------------

# summarize data
range_shift_summary <- range_shift_summary  |>
  mutate(df = n -1)

# Worked example --------------------------------------------------------

alpha <- 0.05
range_shift_summary <- range_shift_summary  |>
  mutate(df = n-1,
         crit_val = qt(p = alpha/2, df = df, lower.tail = FALSE),
         lower_CI = mean - se * crit_val,
         upper_CI = mean + se * crit_val)

# Comparison to the bootstrap CI ----------------------------------------

library(infer)
a <- 0.05
set.seed(1) # so you get the same resamples as me
range_shift_boot_summary <-  range_shift                  |>
  specify(response = elevationalRangeShift)          |>  
  generate(reps = 10000, type = "bootstrap")         |>
  summarise(est_shift = mean(elevationalRangeShift)) |>
  summarise(se  = sd(est_shift),
        lower_CI = quantile(est_shift, probs = a/2),
        upper_CI = quantile(est_shift, probs = 1-a/2))

# Visualizing Confidence Intervals --------------------------------------

library(ggplot2)
library(Hmisc)
ggplot(range_shift, aes(x = 0, y =elevationalRangeShift))+
    geom_jitter()+
    stat_summary(fun.data = "mean_cl_normal",
                 geom = "errorbar",
                 width = .2)+
    scale_x_continuous(limits = c(-1,1))

# Calculate the t-value -------------------------------------------------

mu_0  <- 0 # set the null

range_shift_summary <- range_shift |>
  summarise(mean     = mean(elevationalRangeShift),
            sd       = sd(elevationalRangeShift),
            n        = n(),
            se       = sd / sqrt(n),
            df       = n - 1,
            t        = (mean - mu_0) / se) 

# Find the p-value ------------------------------------------------------

# Our p-value
2 * pt(7.1413, df= 30, lower.tail = FALSE) 

# t.test() --------------------------------------------------------------

 # **Note:** Because `x` must be a vector,
 # I pull the column out of its tibble.
t.test(x = pull(range_shift,elevationalRangeShift) , mu = 0)

# Tidying up R model outputs --------------------------------------------

library(broom)
t.test(x = pull(range_shift,elevationalRangeShift) , mu = 0) |>
  tidy() 

# The general linear model framework in R -------------------------------

lm(elevationalRangeShift ~ 1, data = range_shift)

# summary() provides p-values and test statistics -----------------------

lm(elevationalRangeShift ~ 1, data = range_shift) |>
  summary()

# tidy() cleans up the output -------------------------------------------

library(broom)
lm(elevationalRangeShift ~ 1, data = range_shift) |>
  tidy()

# augment() shows residuals (and more) ----------------------------------

library(broom)
lm(elevationalRangeShift ~ 1, data = range_shift) |>
  augment()|>
  select(1:3)|>
  slice_head(n = 5)

# Evaluating assumptions ------------------------------------------------

ggplot(wide_LB_SR,
       aes(sample = diffs))+
  geom_qq()+
  geom_qq_line()+
  labs(
    title = "QQ-plot",
    subtitle =
      "Difference in hybridization",
    x = "Theoretical quantile",
    y= "Observed (SR - LB)")

# Summarizing data ------------------------------------------------------

diffs_summaries <- wide_LB_SR  |>
  summarise(n = n(),
            mean_diff = mean(diffs), 
            sd_diffs  = sd(diffs),
            cohens_d  = (mean_diff - 0) / sd_diffs,
            
            se_diffs  = sd_diffs / sqrt(n),
            t         = (mean_diff - 0) /  se_diffs)

# One sample t-test version ---------------------------------------------

t.test(x = pull(wide_LB_SR, diffs))

# Paired t-test version -------------------------------------------------

t.test(x      = pull(wide_LB_SR, SR), 
       y      = pull(wide_LB_SR, LB), 
       paired = TRUE)

# R packages and websites for power planning ----------------------------

library(pwr)
pwr.t.test(d = 0.2,
           n = 60,
           sig.level = 0.05,
           type = "paired",
           alternative = "two.sided")

library(presize)
prec_mean(
  mean = 0.2,
  sd = 1,
  n = 270,
  conf.level = 0.95
)

# OPTIONAL: Simulation for power and precision --------------------------

library(dplyr)
library(broom)


# ONE SIMULATION
simulatePairs <- function(n_pairs, diff, sd){
  # simulate paired data
  pairs <- tibble(control = rnorm(n_pairs)) |>
    mutate(treatment = control + rnorm(n_pairs,
                                       mean = diff,
                                       sd = sd))

  # paired t-test
  test_result <- with(pairs,
    t.test(treatment, control, paired = TRUE))

  # return the quantities we're interested in
  glance(test_result) |>
    mutate(cohens_d_estimate = statistic / sqrt(parameter + 1)) |>
    dplyr::select(diff_estimate = estimate,
                  cohens_d_estimate,
                  p.value)
  }

# MANY REPS (1000 is default)
pairedPower <- function(n_pairs, diff, sd, n_reps = 1000){
  many_sims <- replicate( n = n_reps,
    expr = simulatePairs(n_pairs, diff, sd),
    simplify = FALSE) |>
    bind_rows() |>
    mutate(diff_param = diff,
           replicate = 1:n(),
           n_pairs = n_pairs,
           cohens_d_param = diff / sd)
  return(many_sims)
}

set.seed(1) # so you get the same random numbers as me
power_sim <- pairedPower(n_pairs = 270, diff = 0.2, sd = 1)

power_sim |>
  mutate(significant = p.value < 0.05)|>
  summarise(power = mean(significant))
