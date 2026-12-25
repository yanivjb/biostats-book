# Applied Biostatistics, Chapter 16. Comparing Two Means: code and data
# https://yanivjb.github.io/biostats-book/q/2t1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)
library(broom)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
SR_visits <- readr::read_csv(ril_link) |>
  dplyr::rename(visits = mean_visits)  |>
  dplyr::filter(location == "SR",
                !is.na(petal_color),
                !is.na(visits))        |>
  dplyr::select(petal_color, visits )

# Visualizing width and center ------------------------------------------

library(Hmisc)

SR_visits |>
    ggplot(aes(x = petal_color, y = visits)) +
    geom_point()+
    stat_summary(fun.data = "mean_cl_normal")

# Overplotting and its solution -----------------------------------------

library(Hmisc)
library(ggforce)

SR_visits |>
    ggplot(aes(x = petal_color, y = visits)) +
    geom_sina(alpha = .5)+
    stat_summary(fun.data = "mean_cl_normal", color = "red")

# Variance is similar among groups --------------------------------------

# Transform data
SR_visits  <- SR_visits                      |> 
  mutate(log_visits = log(.2 + visits))

# Compare variance
SR_visits                                    |> 
  group_by(petal_color)                      |>
  summarise(var_visits     = var(visits),
            var_log_visits = var(log_visits))

# Residual thinking -----------------------------------------------------

library(broom)
petal_color_model   <- lm(visits ~ petal_color, data = SR_visits)
petal_color_details <- augment(petal_color_model)  

SR_visits |> 
  group_by(petal_color) |>
  summarise(Y = mean(visits))

petal_color_details  |>
    ggplot(aes( x = .resid, fill = petal_color))+
    geom_density(alpha = .85, adjust = 1.5)+
    scale_fill_manual(values= c("pink","white"))

# What to do when data violate assumptions ------------------------------

wilcox.test(visits ~ petal_color, data = SR_visits, exact = FALSE)

# Estimating summaries of each group: -----------------------------------

color_visit_summaries <- SR_visits |>
  group_by(petal_color)|>
  summarise(MEAN  = mean(visits),
            VAR   = var(visits),
            N     = n())

# Estimating summaries of differences: ----------------------------------

color_visit_summaries|>
    summarise(mean_diff  = diff(MEAN) |> abs(), 
              pooled_var = sum((N-1)*(VAR)) / (sum(N)-2),
              pooled_sd  = sqrt(pooled_var),
              cohens_d   = mean_diff / pooled_sd)

# Not working? Install the effectsize package!

library(effectsize) 
cohens_d(visits ~ petal_color, data = SR_visits )

# Estimating uncertainty in the mean difference -------------------------

color_visit_summaries|>
  mutate(DF = N-1)|>
  summarise(mean_diff   = diff(MEAN) |> abs(),
            pooled_var  = sum((N-1)*(VAR)) / (sum(N)-2),
            df_total    = sum(DF),
            se          = sqrt(pooled_var*(sum(1/N))),
            crit_t      = qt(p = 0.025, 
                             df = df_total, 
                             lower.tail = FALSE),
            lower_95_CI = mean_diff - se * crit_t,
            upper_95_CI = mean_diff + se * crit_t)

# A complement: Bootstrap to quantify uncertainty -----------------------

library(infer)

# SUMMARIZE THE DATA
raw_diff <- SR_visits %>%
  # response ~ explanatory
  specify(visits ~ petal_color) |>
  # difference in group means
  calculate(stat = "diff in means",
            order = c("pink", "white"))

# BOOTSTRAP
set.seed(1) # so you get the same resamples as me
boot_SR_visits <-  SR_visits %>%
  # specify response ~ explanatory
  specify(visits ~ petal_color) |>
  # resample
  generate(reps = 50000, type = "bootstrap") |>
  # calculate difference in means
  calculate(stat = "diff in means",
            order = c("pink", "white"))

# SUMMARIZE THE BOOTSTRAP
bootsummary <- boot_SR_visits |>
  summarise(
    se = sd(stat),
    lower_95 = quantile(stat, prob = 0.025),
    estimate = pull(raw_diff ),
    upper_95 = quantile(stat, prob = 0.975)
    )

# A two-sample t-test in R ----------------------------------------------

t.test(visits ~ petal_color, data = SR_visits, var.equal = TRUE)

library(broom)
t.test(visits ~ petal_color, data = SR_visits, var.equal = TRUE)|>
  tidy()

# A two-sample t-test is often robust -----------------------------------

color_visit_summaries <- SR_visits |>
  group_by(petal_color)|>
  summarise(MEAN = mean(visits),
            VAR  = var(visits),
            N                 = n()) |>
    summarise(mean_diff  = diff(MEAN) |> abs(), 
              pooled_var = sum((N-1)*(VAR)) / (sum(N)-2),
              pooled_sd  = sqrt(pooled_var),
              cohens_d   = mean_diff / pooled_sd)

library(broom)

bind_rows(
  t.test(visits ~ petal_color,
         data = SR_visits,
         var.equal = TRUE)|>
    tidy(),
  t.test(visits ~ petal_color,
         data = SR_visits,
         var.equal = FALSE)|>
    tidy()
)

# Permutation test ------------------------------------------------------

library(infer)
raw_diff <- SR_visits %>%
  specify(visits ~ petal_color) |>    # response ~ explanatory
  calculate(stat = "diff in means",   # difference in group means
            order = c("pink", "white"))

# PERMUTE
set.seed(12) # so you get the same shuffles as me
perm_SR_visits <-  SR_visits %>%
  specify(visits ~ petal_color) |> # specify response ~ explanatory
  hypothesize(null = "independence") |>
  generate(reps = 1000000, type = "permute") |>
  calculate(stat = "diff in means", order = c("pink", "white"))

perm_SR_visits  |>
  get_p_value(obs_stat = pull(raw_diff) , direction = "two-sided")

# Power and Precision Analyses for Two Sample designs -------------------

library(pwr)
pwr.t2n.test(d = 0.2,
            n1 = 270,
            n2 = 270,
            sig.level = 0.05,
    alternative = "two.sided")

library(presize)
prec_meandiff(delta = .2, sd1 = 1,  n1 = 270, r = 1) |>
  as_tibble()
