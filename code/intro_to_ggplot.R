# Applied Biostatistics, Chapter 2. Introduction to ggplot: code and data
# https://yanivjb.github.io/biostats-book/q/ggp1

# Load packages and data ------------------------------------------------

library(tidyverse)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)
gc_sr_rils <- ril_data |> 
  dplyr::filter(location == "GC" | location == "SR")
ril_data_binary <- ril_data |> 
    filter(!is.na(petal_color), !is.na(mean_visits))|>
    mutate(visited = mean_visits >0)
aggregated_pollinator_obs <- ril_data_binary |>
    group_by(location, petal_color, visited)|>
    tally()

# The idea of ggplot ----------------------------------------------------

install.packages("ggplot2") # Do this the 1st time!

library(ggplot2)

# Unscroll for code to access the ril_data dataset for this section -----

# Be sure the readr, dplyr, and ggplot2 packages are installed
library(readr)
library(dplyr)
library(ggplot2)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)

# Set up ----------------------------------------------------------------

ggplot(data = ril_data, aes(x = mean_visits))

# Adding a geom ---------------------------------------------------------

ggplot(ril_data,aes(x = mean_visits))+
  geom_histogram()

# Elaborations ----------------------------------------------------------

ggplot(ril_data, aes(x = mean_visits))+
  geom_histogram(binwidth = .2, color = "white", fill = "pink")

# Density plot ----------------------------------------------------------

ggplot(ril_data, aes(x = mean_visits))+
  geom_density(color = "white", fill = "pink")

# Unscroll for code to access the ril_data dataset for this section -----

# Be sure the readr, dplyr, and ggplot2 packages are installed
library(readr)
library(dplyr)
library(ggplot2)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)

# Saving Your ggplot. ---------------------------------------------------

ggplot(ril_data, aes(x = mean_visits))+
  geom_histogram(binwidth = .2, color = "white", fill = "pink")

ggsave("ril_visit_hist.pdf", width = 6, height = 4)

my_plot <- ggplot(ril_data, aes(x = mean_visits))+
  geom_histogram(binwidth = .2, color = "white", fill = "pink")

ggsave("ril_visit_hist.pdf", plot = my_plot,  width = 6, height = 4)

# Unscroll for code to access the ril_data and gc_sr_rils datasets for this section ----

# Be sure the readr, dplyr, and ggplot2 packages are installed
library(readr)
library(dplyr)
library(ggplot2)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)

gc_sr_rils <- ril_data |> 
  dplyr::filter(location == "GC" | location == "SR")

# Visualizing associations between a continuous response and a categorical explanatory variable. ----

gc_sr_rils <- ril_data |> 
  dplyr::filter(
      location == "GC" | 
      location == "SR")

# Example: Pipe data into ggplot
gc_sr_rils |>                           
  ggplot(aes(x = location, y = mean_visits))

# point() ---------------------------------------------------------------

gc_sr_rils |>
  ggplot(aes(x = location, y = mean_visits)) +
  geom_point(size =2, alpha = 0.5) +
  stat_summary(size = 1.2, color = "red")

# jitter() --------------------------------------------------------------

gc_sr_rils|>
  ggplot(aes(x = location, y = mean_visits))+
  geom_jitter(height = 0, width = .3, size = 3, alpha = .5)+
  stat_summary(size = 1.2,color = "red")

# boxplot() + jitter() --------------------------------------------------

gc_sr_rils |>
  ggplot(aes(x = location, y = mean_visits))+
  geom_boxplot(outlier.shape = NA) + 
  geom_jitter(height = 0, width = .3, size = 3, alpha = .5)

# Unscroll for code to access the ril_data & ril_data_binary datasets for this section ----

# Be sure the readr, dplyr, and ggplot2 packages are installed
library(readr)
library(dplyr)
library(ggplot2)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)

ril_data_binary <- ril_data |> 
    filter(!is.na(petal_color), !is.na(mean_visits))|>
    mutate(visited = mean_visits >0)

# Stacked barplot -------------------------------------------------------

ril_data_binary |>
  ggplot(aes(x = petal_color, fill = visited))+
  geom_bar()

# Grouped barplot -------------------------------------------------------

ril_data_binary |>
  ggplot(aes(x = petal_color, fill = visited))+
  geom_bar(position = "dodge")

# Aggregated data -------------------------------------------------------

ggplot(data = aggregated_pollinator_obs, 
       aes(x = petal_color, y = n, fill = visited))+
  geom_col()

# Unscroll for code to access the ril_data dataset for this section -----

# Be sure the readr, dplyr, and ggplot2 packages are installed
library(readr)
library(dplyr)
library(ggplot2)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)

# point() ---------------------------------------------------------------

ggplot(ril_data, aes(x = mean_visits, y  = prop_hybrid))+
  geom_point(size = 3, alpha = .4)

# transform -------------------------------------------------------------

ggplot(ril_data, aes(x = mean_visits, y  = prop_hybrid))+
  geom_point(size = 3, alpha = .4)+
  scale_x_continuous(trans = "log1p")

# linear trend ----------------------------------------------------------

ggplot(ril_data, aes(x = mean_visits, y  = prop_hybrid))+
  geom_point(size = 3, alpha = .4)+
  geom_smooth(method = "lm")+
  scale_x_continuous(trans = "log1p")

# smoothed average ------------------------------------------------------

ggplot(ril_data, aes(x = mean_visits, y  = prop_hybrid))+
  geom_point(size = 3, alpha = .4)+
  geom_smooth(method = "loess", se = FALSE)+
  scale_x_continuous(trans = "log1p")

# Unscroll for code to access the ril_data dataset for this section -----

# Be sure the readr, dplyr, and ggplot2 packages are installed
library(readr)
library(dplyr)
library(ggplot2)
ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- readr::read_csv(ril_link)|>
  dplyr::select(location,  ril, prop_hybrid,  mean_visits,  
                petal_color, petal_area_mm,  asd_mm)|>
  dplyr::mutate(visited = mean_visits > 0)

# Two explanatory variables ---------------------------------------------

ril_data |>
  filter(!is.na(petal_color))|>
  ggplot(aes(x = petal_area_mm, 
             y = mean_visits, 
             color  = petal_color))+
  geom_point(size = 3, alpha = .4)+
  geom_smooth(method = "lm", se = FALSE)

# Three explanatory variables -------------------------------------------

ril_data |>
  filter(!is.na(petal_color))|>
  ggplot(aes(x = petal_area_mm, 
             y = mean_visits, 
             color  = petal_color))+
  geom_point(aes(size = asd_mm), alpha = .4)+
  geom_smooth(method = "lm",show.legend = FALSE, se = FALSE)

# One explanatory "facet" -----------------------------------------------

ril_data |>
  filter(!is.na(petal_color))|>
  ggplot(aes(x = petal_area_mm, 
             y = prop_hybrid, 
             color  = petal_color))+
  geom_point(size = 3, alpha = .4)+
  facet_wrap(~ location, nrow = 1, labeller = "label_both")+
  geom_smooth(method = "lm", se = FALSE)+
  theme(legend.position = "bottom")

# Two explanatory "facets" ----------------------------------------------

ril_data |>
  filter(!is.na(petal_color))|>
  ggplot(aes(x = petal_area_mm, 
             y = prop_hybrid))+ 
  geom_point(size = 3, alpha = .4)+
  facet_grid(petal_color ~ location, labeller = "label_both")+
  geom_smooth(method = "lm", se = FALSE)
