# Applied Biostatistics, Chapter 9. Uncertainty: code and data
# https://yanivjb.github.io/biostats-book/q/unc1

# Load packages and data ------------------------------------------------

library(tidyverse)
library(infer)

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
         asd_mm )|>
  mutate(id = factor(1:n()))

# Bootstrap -------------------------------------------------------------

gc_rils                          |> 
    filter(!is.na(prop_hybrid))  |>
    summarise(mean(prop_hybrid),
              sample_size = n())

# Introducing the bootstrap ---------------------------------------------

set.seed(10) # so you get the same "random" sample as me
boot_rep1 <- slice_sample(gc_rils, prop = 1, replace = TRUE)

boot_rep1 |>
    summarise(mean(prop_hybrid),
              sample_size = n())

# Building a bootstrap distribution -------------------------------------

boot_dist <- lapply(1:5000,function(i){
    gc_rils |>
        select(prop_hybrid)|>
        slice_sample(replace = TRUE, prop = 1) |>
        summarize(est_prop_hybrid = mean(prop_hybrid))})|>
    bind_rows()

boot_dist |>
  ggplot(aes(x = est_prop_hybrid))+
  geom_histogram(bins = 50, color= "white")+
  labs(title = "The bootstrap distribution of proportion hybrids at GC",
       x = "Mean proportion hybrid (sample estimate)")+
  theme(axis.title.y = element_blank(),
        axis.text.y = element_blank())+
  geom_vline(xintercept = 0.151, color = "red", lty = 2)

# Quantifying uncertainty: The bootstrap standard error -----------------

boot_dist |>
  summarise(se = sd(est_prop_hybrid))

# Calculating Bootstrap Confidence Intervals ----------------------------

alpha <- .05
boot_dist |>
  summarise(lower_cl = quantile(est_prop_hybrid,
                                probs = alpha/2),
            upper_cl = quantile(est_prop_hybrid,
                                probs = 1-alpha/2))

# Visualizing confidence intervals --------------------------------------

ggplot(ril_data,
       aes(x = location, y =prop_hybrid, color = location))+
  geom_jitter(height = 0, width = .2, alpha = .6)+
  # THIS IS WHERE WE ADD BOOTSTRAP CONFIDENCE INTERVALS
  stat_summary(fun.data = "mean_cl_boot", colour = "black")+
  # YAY WE JUST ADDED BOOTSTRAP CONFIDENCE INTERVALS
  theme(legend.position = "none")

# Bootstrapping the mean with infer -------------------------------------

library(infer)
set.seed(1) # so you get the same resamples as me
boot_phyb <-  gc_rils |>
  # Specify variable of interest
  specify(response = prop_hybrid) |>
  # Generate 5000 bootstrap resamples
  generate(reps = 5000, type = "bootstrap")

alpha <- 0.05

boot_phyb |>
  summarise(est_prop_hybrid = mean(prop_hybrid)) |>
  summarise(standard_error  = sd(est_prop_hybrid ),
            lower_cl = quantile(est_prop_hybrid,
                                probs = alpha/2),
            upper_cl = quantile(est_prop_hybrid,
                                probs = 1-alpha/2))

library(infer)
set.seed(1)
boot_dist_phyb <-  gc_rils %>%
  # Specify variable of interest
  specify(response = prop_hybrid)           |>
  # Generate 5000 bootstrap resamples
  generate(reps = 5000, type = "bootstrap") |>
  calculate(stat = "mean")

summarise(boot_dist_phyb , se = sd(stat))

get_ci(boot_dist_phyb, level = .95, type = "percentile")

# Difference in means ---------------------------------------------------

gc_rils                   |> 
 group_by(petal_color)    |>
 summarise(prop_hybrid =
           mean(prop_hybrid))

library(infer)
set.seed(1) # so you get the same resamples as me
boot_diffs <- gc_rils                |>
  filter(!is.na(petal_color))        |>
  # The linear model we're looking into
  specify(prop_hybrid ~ petal_color) |>
  # Bootstrapping
  generate(reps = 5000, type = "bootstrap") |>
  # Summarizing the bootstrap replicate
  calculate(stat = "diff in means", order = c("pink", "white"))

boot_diffs |>
  summarise(se = sd(stat))

boot_diffs |>
  get_ci(level = 0.95, type = "percentile")

# Correlation -----------------------------------------------------------

# Estimate the correlation
gc_rils |>
  dplyr::filter(
      !is.na(petal_area_mm)) |>
  summarise(correlation =
              cor(petal_area_mm,
                  prop_hybrid) )

set.seed(1) # so you get the same resamples as me
boot_cors <- gc_rils                      |>
  dplyr::filter(!is.na(petal_area_mm))             |>
  # The relationship we're looking into
  specify(prop_hybrid ~ petal_area_mm)      |>
  # Bootstrapping
  generate(reps = 5000, type = "bootstrap") |>
  # Summarizing the bootstrap replicate
  calculate(stat = "correlation")

summarise(boot_cors , se = sd(stat))                # find SE
get_ci(boot_cors,level = 0.95, type = "percentile") # 95% CI

# Overview --------------------------------------------------------------

library(readr)
library(dplyr)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)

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
         asd_mm )|>
  mutate(id = factor(1:n()))

# Set up ----------------------------------------------------------------

library(dplyr)
library(infer)
alpha   <- .05
n_boots <- 5000

# For mean prop_hybrid --------------------------------------------------

library(dplyr)
library(infer)
set.seed(1) # so you get the same resamples as me
gc_rils |>
    specify(response = prop_hybrid)               |> 
    generate(reps = n_boots, type = "bootstrap")  |> 
    calculate(stat = "mean")|>
    summarise(se = sd(stat),
            lower_ci = quantile(stat, probs = alpha /2),
            upper_ci = quantile(stat, probs = 1 - alpha /2))

# For differences in mean prop_hybrid by petal color --------------------

set.seed(1)
gc_rils                                                          |>
  filter(!is.na(petal_color))                                    |>
  specify(prop_hybrid ~ petal_color)                             |>                      
  generate(reps = n_boots, type = "bootstrap")                   |>                   
  calculate(stat = "diff in means", order = c("pink", "white"))  |>
  summarise(se = sd(stat),
            lower_ci = quantile(stat, probs = alpha /2),
            upper_ci = quantile(stat, probs = 1 - alpha /2))

# For slopes ------------------------------------------------------------

set.seed(1)
gc_rils                                        |>
  filter(!is.na(petal_area_mm))                |>
  # The linear model we're looking into
  specify(prop_hybrid ~ petal_area_mm)         |>
  # Bootstrapping
  generate(reps = n_boots, type = "bootstrap") |>
  calculate(stat = "slope")                    |>
  summarise(se = sd(stat),
            lower_ci = quantile(stat, probs = alpha /2),
            upper_ci = quantile(stat, probs = 1 - alpha /2))
