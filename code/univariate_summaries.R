# Applied Biostatistics, Chapter 5. Simple Summaries: code and data
# https://yanivjb.github.io/biostats-book/q/sum1

# Load packages and data ------------------------------------------------

library(tidyverse)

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
         asd_mm )
ril_data <- readr::read_csv(ril_link)
gc_visits <- ril_data           |>
  # Focus on two columns of interest
  select(location, mean_visits) |>
  # "mean visits" confuses me because it was mean per plant,
  # so let's call it visits
  rename(visits = mean_visits)  |>
  # let's focus on plants at GC
  filter(location == "GC",
         # with non-na-visits
         !is.na(visits))

# Simple Summaries ------------------------------------------------------

library(ggplot2)
gc_rils |> 
  filter(!is.na(petal_color))|>
  ggplot(aes(x = petal_color))+
  geom_bar()

gc_rils |>
  summarise(mean(petal_color == "white", na.rm = TRUE))

# summarize()ing data ---------------------------------------------------

ril_data      |>
  summarize(avg_visits = mean(mean_visits))

ril_data      |>
  summarize(avg_visits = mean(mean_visits, na.rm = TRUE))

# Num hybrid bar plot ---------------------------------------------------

gc_rils |> 
  ggplot(aes(x = num_hybrid))+
  geom_bar()+
  scale_x_continuous(breaks = 0:8)

# Prop hybrid bar plot --------------------------------------------------

gc_rils |> 
  ggplot(aes(x = prop_hybrid))+
  geom_bar()

# Prop hybrid hist ------------------------------------------------------

gc_rils |> 
  ggplot(aes(x = prop_hybrid))+
  geom_histogram(binwidth = 1/8, color = "white")+
  scale_x_continuous(breaks= seq(0,1,1/8))

# Transformation in R ---------------------------------------------------

gc_rils  <- gc_rils |>
  mutate(log10_petal_area = log10(petal_area_mm))

# Parametric summaries --------------------------------------------------

gc_rils|>
  mutate(log10_petal_area_mm = log10(petal_area_mm))|>
  summarise(mean_log10_petal_area_mm = mean(log10_petal_area_mm, na.rm=TRUE),
            median_log10_petal_area_mm = median(log10_petal_area_mm, na.rm = TRUE))

# and

gc_rils|>
  mutate(mean_mean_visits = mean(mean_visits, na.rm=TRUE),
         median_mean_visits = median(mean_visits, na.rm = TRUE))

# Nonparametric measures of variability ---------------------------------

gc_rils |>
  ggplot(aes(x = 1,
      y = petal_area_mm))+
  geom_boxplot()

gc_rils |>
  summarise(Q3 = quantile(petal_area_mm,.75, na.rm = TRUE),
            Q1 = quantile(petal_area_mm,.25, na.rm = TRUE),
            iqr_petal_area = IQR(petal_area_mm, na.rm = TRUE))

# Parametric summaries of variability: Example --------------------------

# Using equations to calculate summaries of variability in R
gc_rils |>
  filter(!is.na(petal_area_mm))|>
  summarise(mean_petal_area = mean(petal_area_mm),
            ss_petal_area = sum((petal_area_mm -
                                   mean_petal_area)^2),
            var_petal_area = ss_petal_area / (n()-1),
            sd_petal_area = sqrt(var_petal_area),
            CV_petal_area = sd_petal_area / mean_petal_area )

# Using R functions to calculate summaries of variability
gc_rils |>
  filter(!is.na(petal_area_mm))|>
  summarise(mean_petal_area = mean(petal_area_mm),
            var_petal_area = var(petal_area_mm),
            sd_petal_area  = sd(petal_area_mm),
            CV_petal_area = sd_petal_area / mean_petal_area,
            mad_petal_area = mad(petal_area_mm ))

# Overview --------------------------------------------------------------

###--------------------------
### Load Packages
library(dplyr)
library(readr)
library(ggplot2)


###--------------------------
### Load data
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)

###--------------------------
### Format data
gc_visits <- ril_data           |>
  # Focus on two columns of interest
  select(location, mean_visits) |>
  # "mean visits" confuses me because it was mean per plant,
  # so let's call it visits
  rename(visits = mean_visits)  |>
  # let's focus on plants at GC
  filter(location == "GC",
         # with non-na-visits
         !is.na(visits))

###--------------------------
### Visualize before you summarize
# Boxplot
ggplot(gc_visits, aes(x = location, y = visits))+
  geom_boxplot()

# histogram
ggplot(gc_visits, aes(x = visits))+
  geom_histogram(binwidth = 0.15, color = "white")

# The plots show highly right skewed data - most plants
#   receive zero or few visits, some receive many
# I will continue with the standard run of summaries,
#   but note, some are less appropriate for this shape

###--------------------------
### Data summaries

## Summarizing center
gc_visits |>
  # Mean
  summarise(mean_visits   = mean(visits),
            # Median
            median_visits = median(visits))

## Summarizing variability
gc_visits |>
  # Interquartile range
  summarise(iqr_visits    = IQR(visits),
            # Standard deviation
            sd_visits     = sd(visits),
            # Variance
            var_visits    = var(visits),
            # Coefficient of variation
            coef_var_visits = sd(visits) / mean(visits))
