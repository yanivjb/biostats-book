# Applied Biostatistics, Chapter 4. Data in R: code and data
# https://yanivjb.github.io/biostats-book/q/dat1

# Load packages and data ------------------------------------------------

library(tidyverse)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)

# Tibbles ---------------------------------------------------------------

library(readr)
library(dplyr)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)
ril_data 

# Prepping data ---------------------------------------------------------

library(dplyr)
library(readr)
library(tidyr)
library(conflicted)
conflicts_prefer(dplyr::select)

path <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path)

# A glimpse() at our data. ----------------------------------------------

glimpse(ril_data)

# select()ing columns of interest ---------------------------------------

ril_data |> 
  select(location,   prop_hybrid,  mean_visits, petal_color, 
         petal_area_mm,  asd_mm, growth_rate)

# rename()ing columns of interest ---------------------------------------

ril_data |> 
  select(location,  prop_hybrid,  mean_visits, petal_color, 
         petal_area_mm, asd_mm, growth_rate) |>
  rename(petal_area = petal_area_mm, 
         asd        = asd_mm,
         visits = mean_visits)

# Warning: R doesn't remember changes until you assign them. ------------

ril_data <- ril_data |> 
  select(location,  prop_hybrid,  mean_visits, petal_color, 
         petal_area_mm, asd_mm, growth_rate) |>
  rename(petal_area = petal_area_mm, 
         asd        = asd_mm,
         visits     = mean_visits)
  

# Warning: Consider order -----------------------------------------------

# Load the data again, so the columns have their old names
ril_data <- read_csv(path)

# A)
ril_data |> 
  select(location,  prop_hybrid,  
         mean_visits, petal_color, 
         petal_area_mm, asd_mm, growth_rate) |>
  rename(petal_area = petal_area_mm, 
         asd        = asd_mm,
         visits     = mean_visits)

# B) 
# This one gives an error. Can you see why?
# ril_data |> 
#   rename(petal_area = petal_area_mm,  
#          asd        = asd_mm,
#          visits     = mean_visits) |>
#   select(location,  prop_hybrid,  
#          mean_visits, petal_color, 
#          petal_area_mm, asd_mm, growth_rate) 

# C) 
ril_data |> 
  rename(petal_area = petal_area_mm,
         asd        = asd_mm,
         visits     = mean_visits) |>
  select(location,  prop_hybrid,  
         visits, petal_color, petal_area, 
         asd, growth_rate) 

# Now make the changes and keep them
ril_data <- ril_data |> 
  select(location,  prop_hybrid,  mean_visits, petal_color, 
         petal_area_mm, asd_mm, growth_rate) |>
  rename(petal_area = petal_area_mm, 
         asd        = asd_mm,
         visits     = mean_visits)

# Why clean a column? ---------------------------------------------------

library(ggplot2)
ggplot(ril_data, aes(x = growth_rate,  y = petal_area))+
  geom_point()

# Using dplyr's mutate() to change columns ------------------------------

ril_data <- ril_data      |>
  mutate(growth_rate = as.numeric(growth_rate))

library(ggplot2)
library(dplyr)

ggplot(ril_data, aes(x = growth_rate, y = petal_area))+
  geom_point()

# Using dplyr's mutate() to add columns ---------------------------------

ril_data <- ril_data             |>
  mutate(visited      = visits > 0,
         has_hyb      = prop_hybrid > 0,
         rel_asd      = asd / petal_area)  

library(dplyr)
ril_data |>
  rename(prop_hyb = prop_hybrid)|>
  select(-location) # select everything but location

# Remove rows with filter() ---------------------------------------------

ril_data_no_missing_visits <- ril_data |> 
  dplyr::filter(!is.na(visits))

ril_data_no_missing_visits |>
    ggplot(aes(x = petal_color, fill = visited))+
    geom_bar()+
    facet_wrap(~location, nrow = 1)

# Pay attention to two choices I made above. ----------------------------

library(conflicted)
conflicts_prefer(dplyr::filter)

# Reproducible script ---------------------------------------------------

# Yaniv Brandvain
# Feb 21 2026
# Goal to load, and clean Clarkia data for analysis

###--------------------------
### Load packages
library(dplyr)
library(ggplot2)
library(readr)
library(conflicted)
conflicts_prefer(dplyr::filter) # Prefer dplyr's filter function.


###--------------------------
### Load data
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)

###--------------------------
### Format data. Note the many line breaks make code easier to
### read, but don't change how it works
ril_data <- ril_data |>
  # Focus on a few columns of interest
  select(location,
         prop_hybrid,
         mean_visits,
         petal_color,
         petal_area_mm,
         asd_mm,
         growth_rate) |>
  # Makes names better
  rename(petal_area  = petal_area_mm,
         asd         = asd_mm,
         visits      = mean_visits)|>
  # Improve and add columns
  mutate(growth_rate = as.numeric(growth_rate),
         visited = ifelse(visits       > 0,
                          "visited",
                          "not visited"),
         has_hyb = ifelse(prop_hybrid > 0,
                          "yes hybrid",
                          "no hybrid"),
         relative_asd = asd / petal_area) |>
  # Remove NA data
  filter(!is.na(visited),
         !is.na(has_hyb))

###--------------------------
### Plot the association between receiving a
### visit and having a hybrid by location
final_plot <- ggplot(ril_data, aes(x = has_hyb, fill = visited))+
  geom_bar()+
  facet_wrap(~location, labeller = "label_both")+
  # tricks to make better plots
  theme(legend.position = "bottom",
        # we didn't learn these tricks yet
        axis.title.x    = element_blank(),
        # we will learn this later in the book
        legend.title    = element_blank())
