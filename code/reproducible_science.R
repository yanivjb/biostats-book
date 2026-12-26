# Applied Biostatistics, Chapter 3. Reproducible Science: code and data
# https://yanivjb.github.io/biostats-book/q/rep1

# Load packages and data ------------------------------------------------

library(tidyverse)

path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path)

# load .csv -------------------------------------------------------------

# Reading in .csv data from a web link

# Load packages
library(conflicted)
library(readr)

path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path)

# Load .xlsx ------------------------------------------------------------

# Reading in .xlsx data from a web link

# Load packages
library(conflicted)
library(readxl)

path     <- "https://github.com/yanivjb/biostats-book-data/raw/refs/heads/main/clarkia_rils.xlsx"

# Download the file, and then open it
download.file(path, "clarkia_rils.xlsx", mode = "wb")
ril_data <- read_excel("clarkia_rils.xlsx")

# Loading data from your computer ---------------------------------------

# A relative path. It works on anyone's computer with the same project folder and file structure.
# read_csv("data/clarkia_rils.csv")

# An absolute path. It works on my computer but probably not on yours.
# read_csv("/Users/ybrandvain/Desktop/clarkia_reinforcement/data/clarkia_rils.csv")

# Best practices for managing data in R ---------------------------------

# loading packages
library(dplyr)
library(conflicted)
library(praise)
library(readr)

# loading data
path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path)

# Expand to see how clean_names() changes column names ------------------

library(janitor)
library(dplyr)

# initial names
glimpse(iris)

# clean names
iris <- clean_names(iris)
glimpse(iris)

# Cleaning column names -------------------------------------------------

library(dplyr)
library(readr)

# loading data
path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path) |>        #pipe data
  rename(petal_area = petal_area_mm) #rename(new_name = old_name)

# Selecting columns -----------------------------------------------------

library(dplyr)
library(readr)

# loading data
path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path) |>        #pipe data
 select(location, prop_hybrid, mean_visits, petal_color) 

# Reproducible Code: Example --------------------------------------------

# Yaniv Brandvain
# Loading clarkia data, cleaning names and making a plot
# Feb 18th 2026

#################################################
#                 Loading packages              #
#################################################
library(conflicted)
library(readr)
library(dplyr)
library(janitor)
library(ggplot2)


#################################################
#                  Loading data                 #
#################################################

path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
ril_data <- read_csv(path)


#################################################
#                 Cleaning names                #
#################################################

ril_data <- clean_names(ril_data) |>        # Convert to standard naming 
  rename(petal_area       = petal_area_mm,  # Remove units & clarify names
         petal_perimeter  = petal_perim_mm, 
         stem_diameter    = stem_dia_mm,
         anther_stigma_distance = asd_mm)

##################################################
# Plot pollinator visits by petal size and color #
##################################################

visit_plots <- ril_data |> 
  ggplot(aes(x = petal_perimeter, 
             y = mean_visits,
             color = petal_color ))+
    geom_point()+
    facet_wrap(~petal_color)+
    geom_smooth(method = "lm")+
    theme(legend.position = "bottom")

# save the plot
ggsave("visits_by_petal_perimeter_and_color.png", visit_plots)
