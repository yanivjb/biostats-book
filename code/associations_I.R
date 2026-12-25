# Applied Biostatistics, Chapter 6. Associations: Part I: code and data
# https://yanivjb.github.io/biostats-book/q/asc1

# Load packages and data ------------------------------------------------

library(tidyverse)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
gc_rils <- readr::read_csv(ril_link) |>
    rename(visits = mean_visits)|>
    mutate(visited = ifelse(visits > 0,
                            "some_visits",
                            "no_visits")) |>
    dplyr::filter(location == "GC",
                  !is.na(prop_hybrid),
                  ! is.na(visits),
                  !is.na(petal_color))|>
    select(petal_color, visits, visited, prop_hybrid)
ril_data <- readr::read_csv(ril_link)
pink_gc_rils <- ril_data |>
  dplyr::filter(location == "GC",
                petal_color == "pink",
                !is.na(petal_area_mm),
                !is.na(mean_visits))|>
  mutate(visited = ifelse(mean_visits > 0,
                          "some_visits",
                          "no_visits")) |>
  select( petal_area_mm,  visited)

# Associations: Part I --------------------------------------------------

library(GGally)
ggpairs(gc_rils)

# Unconditional proportions ---------------------------------------------

gc_rils |>
  summarise(n_pink       = sum(petal_color == "pink"),
            n_visits     = sum(visited == "some_visits"),
            n            = n(),
            prop_pink    = mean(petal_color == "pink"),
            prop_visited = mean(visited == "some_visits")) 

# Conditional proportions -----------------------------------------------

library(janitor)
gc_rils |>
  tabyl(petal_color, visited) 

conditional_table <- gc_rils                                |>
  tabyl(petal_color, visited)                               |> 
  mutate(n_tot =  no_visits + some_visits)                  |>
  mutate(prop_visited =  some_visits / n_tot)      

# One categorical variable ----------------------------------------------

# PLOT A 
ggplot(gc_rils,aes(x = 1, fill = visited))+
  geom_bar()

# PLOT B 
ggplot(gc_rils,aes(x = 1, fill = visited))+
  geom_bar(position = "fill")+
  labs(y = "proportion")

# PLOT C 
ggplot(gc_rils,aes(x = visited, fill = visited))+
  geom_bar()

# Two categorical variables ---------------------------------------------

# PLOT A 
ggplot(gc_rils,aes(x = petal_color, fill = visited))+
  geom_bar()

# PLOT B 
ggplot(gc_rils,aes(x = petal_color, fill = visited))+
  geom_bar(position = "fill")+
  labs(y = "proportion")

# PLOT C 
ggplot(gc_rils,aes(x = petal_color, fill = visited))+
  geom_bar(position = "dodge")

# Summarizing associations: ---------------------------------------------

gc_rils |>
  summarise(mean_prop_hybrid = mean(prop_hybrid, na.rm =TRUE))

# Difference in conditional means ---------------------------------------

gc_rils                                                        |>
  group_by(visited)                                            |>
  summarise(mean_prop_hybrid = mean(prop_hybrid, na.rm =T))

# Ratio of conditional means --------------------------------------------

library(tidyr)
gc_rils                                                          |>
    group_by(visited)                                            |>
    summarise(mean_prop_hybrid = mean(prop_hybrid, na.rm =T))    |>
    pivot_wider(names_from = visited, 
                values_from = mean_prop_hybrid)                  |>
  mutate(difference = some_visits - no_visits,
         ratio      = some_visits / no_visits)                     

# Difference in conditional means 
0.375 - 0.076 

# Ratio of conditional means 
0.375 / 0.076

# Summarizing associations: Cohen's d -----------------------------------

each_var <- gc_rils                                              |>
  filter(!is.na(prop_hybrid))                                    |>
  group_by(visited)                                              |>
  summarise(var_prop_hybrid = var(prop_hybrid),
            n_minus_1       = n() - 1,
            mean_prop_hybrid = mean(prop_hybrid))                         

each_var |> 
  summarise(pooled_var = sum(var_prop_hybrid * n_minus_1) / 
                                                   sum(n_minus_1),
            pooled_sd  = sqrt(pooled_var),
            difference = diff(mean_prop_hybrid), 
            cohens_d   = abs(difference)  / pooled_sd )

library(effectsize)
cohens_d(prop_hybrid ~ visited, data = gc_rils)

# Visualizing two distributions -----------------------------------------

# Plot A
ggplot(gc_rils, aes(x = prop_hybrid))+
  geom_histogram(binwidth = 1/8,color = "white")+
  facet_wrap(~visited, ncol=2)

# Plot B
ggplot(gc_rils, aes(x = prop_hybrid, fill = visited))+
  geom_density(alpha = .3)

# Visualizing two sets of points ----------------------------------------

#plot a) 
ggplot(gc_rils, aes(x = visited, y = prop_hybrid))+
  geom_point()

#plot b) Jittering
ggplot(gc_rils, aes(x = visited, y = prop_hybrid))+
    geom_jitter(height = 0, width = .2, alpha = .5)

#plot c) Bells and whistles
ggplot(gc_rils, aes(x = visited, y = prop_hybrid))+
    geom_jitter(height = 0, width = .2, alpha = .5)+
    stat_summary(fun = "mean",color = "red", alpha = .5)+
    stat_summary(aes(group =  1), fun= "mean", geom = "line", linetype = 2)

# Two categorical variables ---------------------------------------------

library(tidyr) # for "uncount"
library(dplyr)
library(janitor)
library(ggplot2)
set.seed(1) # so you get the same row order as me
titanic_first_class_adults <- Titanic["1st",,,]  |>
    data.frame()                                 |> 
    filter(Age == "Adult")                       |> 
    select(-Age)                                 |>
    uncount(weights = Freq)                      |>
  slice_sample(prop = 1)

glimpse(titanic_first_class_adults)

library(dplyr)
library(janitor)
library(ggplot2)

# making plot
titanic_first_class_adults |>
  ggplot(aes(x = Sex, fill = Survived))+
  geom_bar()

# finding conditional proportions
titanic_first_class_adults                     |>
  tabyl(Sex, Survived)                         |> 
  mutate(n_tot =  No + Yes)                    |>
  mutate(prop_survived =  Yes / n_tot)         |>
  select(Sex, prop_survived)

# Dealing with Count Data -----------------------------------------------

titanic_first_class_adults_counts  <- Titanic["1st",,,]  |>
    data.frame()                                 |> 
    filter(Age == "Adult")                       |> 
    select(-Age)  

titanic_first_class_adults_counts

library(dplyr)
library(janitor)
library(ggplot2)
library(tidyr)
# making plot
titanic_first_class_adults_counts |>
  ggplot(aes(x = Sex, y = Freq, fill = Survived))+
  geom_col()

# finding conditional proportions
titanic_first_class_adults_counts                        |>
  #make it wide
  pivot_wider(names_from = Survived, values_from = Freq) |>
  # now were back to the previous version after tabyl
  mutate(n_tot =  No + Yes)                    |>
  mutate(prop_survived =  Yes / n_tot)         |>
  select(Sex, prop_survived)

# A binary and continuous variable --------------------------------------

library(readr)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)

pink_gc_rils <- ril_data |>
  dplyr::filter(location == "GC",
                petal_color == "pink",
                !is.na(petal_area_mm),
                !is.na(mean_visits))|>
  mutate(visited = ifelse(mean_visits > 0,
                          "some_visits",
                          "no_visits")) |>
  select( petal_area_mm,  visited)

library(effectsize)
library(ggplot2)
library(dplyr)

# Make a plot
pink_gc_rils |> 
    ggplot(aes(x = visited, y = petal_area_mm))+ 
    geom_jitter(width = .2)+
    stat_summary(aes(group = 1), geom = "line", lty = 2)+
    stat_summary(geom = "point", color = "red",size = 2)

# Conditional means
pink_gc_rils |> 
    group_by(visited) |>
    summarise(mean_petal_area = mean(petal_area_mm))

library(effectsize)
cohens_d(petal_area_mm ~ visited,
         data = pink_gc_rils,
         reference = "no_visits" )
