# Applied Biostatistics, Chapter 21. Interactions: code and data
# https://yanivjb.github.io/biostats-book/q/int1

# Load packages and data ------------------------------------------------

library(tidyverse)

ril_link <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"
rils <- readr::read_csv(ril_link) |>
  dplyr::select( ril,
                prop_hybrid,
                petal_area_mm,
                asd_mm,
                location,
                petal_color)|>
  na.omit()
link <- "https://raw.githubusercontent.com/yanivjb/biostats-book-data/refs/heads/main/speciesXproductivity"
bmass <- read_csv(link)

# Review: Linear models without interactions ----------------------------

lm(prop_hybrid ~ petal_color + petal_area_mm, data = rils)

# Specifying interactions in lm() ---------------------------------------

# A pattern: put in your own names.
# lm(y ~ x1 + x2 + x1:x2, data = dat1)

# The same model, more concise.
# lm(y ~ x1 * x2, data = dat1)

# Linear models with an interaction -------------------------------------

lm(prop_hybrid ~ petal_color + petal_area_mm + petal_color:petal_area_mm, data = rils)

# Visualizing a linear model with an interaction ------------------------

ggplot(rils, aes(x = petal_area_mm, 
                 y = prop_hybrid, 
                 color = petal_color))+
    geom_point()+
    geom_smooth(method = "lm")

# Interactions between categorical explanatory variables ----------------

lm(prop_hybrid ~ location * petal_color, data = rils)

# Interactions between continuous  explanatory vars. --------------------

lm(prop_hybrid ~ petal_area_mm * asd_mm, data = rils)

# Visualizing interacting continuous variables --------------------------

rils <- rils |>
  mutate(asd_quantile = cut(asd_mm,
                            breaks = quantile(asd_mm, na.rm = TRUE),
                            include.lowest = TRUE,
                            labels = c("1st", "2nd","3rd","4th")))

rils|>
  ggplot(aes(x = petal_area_mm, 
                 y = prop_hybrid, 
                 color = asd_quantile))+
    geom_point( alpha = .5) +
    facet_wrap(~asd_quantile, nrow = 1, labeller = "label_both") +
    geom_smooth(method = "lm", color = "black")+    
    theme(legend.position = "none")

# Significant Interactions ----------------------------------------------

model <- lm(prop_hybrid ~ petal_area_mm + petal_color + petal_area_mm:petal_color , data = rils)

# Testing the nulls -----------------------------------------------------

library(car)
Anova(model, type = "II")

# Evaluating Assumptions ------------------------------------------------

ggplot(rils, aes(x = petal_color, y = petal_area_mm))+ 
  geom_jitter(width = .1, height = 0)

# Assumptions about the shape of the residuals: -------------------------

library(ggfortify)
autoplot(model, nrow=1)

# Biological meaning from models ----------------------------------------

model_interaction <- lm(prop_hybrid ~ petal_color * petal_area_mm,data = rils)

# Color: pink; petal area:  45 mm^2 
-.2356 + 45 * .007477                         
# Color: white; petal area: 45 mm^2 
-.2356 + 0.237309  + 45 * (.007477-0.006729)  
 # Color: pink; petal area:  85 mm^2 
-.2356 + 85 * .007477       
# Color: white; petal area: 85 mm^2 
-.2356 + 0.237309  + 85 * (.007477-0.006729)

model_additive <- lm(prop_hybrid ~ petal_color + petal_area_mm,  data = rils)

# Color: pink; petal area:  45 mm^2 
0.007045 + 45 * 0.003563                          
# Color: white; petal area: 45 mm^2 
0.007045 - 0.180748  + 45 * 0.003563  
# Color: pink; petal area:  85 mm^2 
0.007045 + 85 * 0.003563                        
# Color: white; petal area: 85 mm^2 
0.007045 - 0.180748  + 85 * 0.003563 

# How much does the interaction explain? --------------------------------

library(honestlm)
lm(prop_hybrid ~ petal_color + petal_area_mm,  data = rils)|>
    partial_r2()

library(honestlm)
lm(prop_hybrid ~ petal_color * petal_area_mm,  data = rils)|>
    partial_r2()

# Describing uncertainty ------------------------------------------------

library(modelbased)
estimate_means(
    lm(prop_hybrid ~ petal_color * petal_area_mm, data = rils),
    by = list(
        petal_color = c("pink", "white"),
        petal_area_mm = c(45, 85)))

library(modelbased)
estimate_slopes(
    lm(prop_hybrid ~ petal_color * petal_area_mm, data= rils),
    slope = "petal_area_mm",    
    by = list(petal_color = c("pink", "white")))

# Build models to capture the essence of the problem --------------------

lm(prop_hybrid ~ petal_area_mm + petal_color + petal_area_mm:petal_color + location,
   data = rils)

# Biological set up: ----------------------------------------------------

lm(n.species ~ Biomass + taxon, bmass) 

library(car)
lm(n.species ~ Biomass + taxon, bmass) |> Anova()

# Polynomial regression example -----------------------------------------

 lm(n.species ~ taxon + Biomass + I(Biomass^2), bmass)

# Adding Quadratic Terms to Our Plot ------------------------------------

bmass |>
  ggplot(aes(x = Biomass, y = n.species, color = taxon)) +  
  labs(x = expression("Productivity (g " * cm^{-2} * "/15 days)"),   
       y = "Number of species",
       title = "Linear + squared term") +
  geom_point()+
  geom_lm_smooth(formula = y ~ x + I(x^2)) +
  facet_wrap(~taxon, scales = "free_y")+
  theme(legend.position = "none")

# Expand to learn about fitting quadratic models with geom_smooth() -----

bmass |>
    ggplot(aes(x = Biomass, y = n.species, color = taxon)) +
    geom_point() +
    labs(x =
           expression("Productivity (g " * cm^{-2} * "/15 days)"),
         y = "Number of species") +
    geom_smooth(method = "lm", formula = y ~ x + I(x^2)) +
    labs(title = "Linear + squared term")+
    facet_wrap(~taxon, ncol = 2, scales = "free_y")+
    theme(legend.position = "none")

# Does the relationship curve? ------------------------------------------

lm(n.species ~ taxon + Biomass + I(Biomass^2), bmass) |> Anova()

lm(n.species ~ taxon + poly(Biomass ,2, raw = TRUE), bmass) |>
  Anova()
