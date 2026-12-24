# Applied Biostatistics, Chapter 11. Shuffling: code and data
# https://yanivjb.github.io/biostats-book/q/shu1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)
library(knitr)

frog_link <-"https://raw.githubusercontent.com/ybrandvain/biostat/master/data/Swierk_Langkilde_BEHECO_1.csv"
frogs <- read_csv(frog_link)|>
  dplyr::select(year, pond, treatment,hatched.eggs, 
                total.eggs, num.metamorphosed,field.survival.num) |>
  mutate_at(.vars = c("hatched.eggs", "total.eggs", 
                      "num.metamorphosed" , "field.survival.num"), 
            as.numeric)

# Estimate Parameters ---------------------------------------------------

frog_summary <- frogs       |>
    group_by(treatment)     |>
    summarise( mean_hatched = mean(hatched.eggs),
        sd_hatched = sd(hatched.eggs))

# Calculating a test statistic ------------------------------------------

library(infer)
frogs |>
    specify(hatched.eggs ~ treatment) |>
    calculate(stat = "diff in means", order = c("preferred","nonpreferred"))

# Bootstrap to estimate the difference in means -------------------------

library(infer)
ci_preferred <- frogs |>
    filter(treatment == "preferred")|>
    specify(response = hatched.eggs) |>
    generate(reps = 5000, type = "bootstrap") |>
    calculate(stat = "mean")|>
    get_ci()

ci_nonpreferred <- frogs |>
    filter(treatment == "nonpreferred")|>
    specify(response = hatched.eggs) |>
    generate(reps = 5000, type = "bootstrap") |>
    calculate(stat = "mean")|>
    get_ci()

ci_diff <- frogs |>
    specify(hatched.eggs ~ treatment) |>
    generate(reps = 5000, type = "bootstrap") |>
    calculate(stat = "diff in means", order = c("preferred","nonpreferred"))|>
    get_ci()

kable(bind_rows(ci_preferred,ci_nonpreferred,ci_diff)|>
        mutate_all(round)|>
        mutate(type = c("preferred","nonpreferred","difference in means")))

# Permuting once --------------------------------------------------------

set.seed(1) # so you get the same shuffle as me
one_perm <- frogs |>
  specify(hatched.eggs ~ treatment)   |>
  hypothesize(null = "independence")  |>
  generate(reps = 1, type = "permute")

one_perm |> 
  calculate(stat = "diff in means", order = c("preferred","nonpreferred"))

# The permuted (null) distribution --------------------------------------

set.seed(1) # so you get the same shuffles as me
many_perms <- frogs |>
  specify(hatched.eggs ~ treatment)   |>
  hypothesize(null = "independence")  |>
  generate(reps = 5000, type = "permute")|>
  calculate(stat = "diff in means", order = c("preferred","nonpreferred"))

# The p-value -----------------------------------------------------------

get_p_value(x = many_perms, obs_stat = -68.82, direction = "two-sided")

# The problem of nonindependence ----------------------------------------

library(janitor)
frogs |>
  tabyl(year, treatment)

# Permuting with structure ----------------------------------------------

library(dplyr)
library(tidyr)
# This code creates the structured null distribution.
# It's an advanced example; the goal is to understand the logical steps,
# not to memorize the specific syntax.

# `replicate()` runs the code inside it many times (here, 1000 times).
# We use `simplify = FALSE` so that each result is stored in a list.
structured_perm <- replicate(1000, simplify = FALSE, {
  # The code inside the curly braces is what gets repeated.
  # For each repetition, it starts with the original 'frogs' dataset.
  frogs |>
    # First, group the data by the blocking variable, 'year'.
    group_by(year) |>
    # This is the key permutation step.
    # `sample(treatment)` shuffles the treatment labels *within each year*.
    # We store these newly shuffled labels in a new column.
    mutate(permuted_treatment = sample(treatment)) |>
    # Now that the labels are shuffled correctly, we can forget the  
    # 'year' grouping and re-group the whole dataset by our new
    # shuffled treatment labels to calculate the overall mean difference.
    group_by(permuted_treatment) |>
    summarise(mean_hatched = mean(hatched.eggs, na.rm = TRUE)) |>    # Calculate the mean number of eggs for each shuffled group.
    # Change data from long to wide format, with separate columns for the 'preferred' and 'nonpreferred' means.
    pivot_wider(names_from = permuted_treatment,values_from = mean_hatched) |>
    mutate(diff_in_means = preferred - nonpreferred)}) |> # Calculate the difference in means for this single replicate.
  bind_rows() # stacks all replicates into a single, clean data frame.

# Finding the p-value ---------------------------------------------------

permuted_mean      <- summarise(structured_perm, mean(diff_in_means))|>pull()
observed_mean      <- -68.8
distance_from_null <- abs(observed_mean  - permuted_mean)
right_bound        <- permuted_mean + distance_from_null

structured_perm |>
  mutate(left_tail  = diff_in_means < observed_mean,
         right_tail = diff_in_means > right_bound )|>
  summarise(prop_left_tail = mean(as.numeric(left_tail)),
            prop_right_tail = mean(as.numeric(right_tail)),
            p_value = prop_left_tail + prop_right_tail ) |>
  select(p_value)
