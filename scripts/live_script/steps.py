B="#"*49
HEAD='''# Yaniv Brandvain
# Loading clarkia data, cleaning names and making a plot
# Feb 18th 2026
'''
PK_H=f'''
{B}
#                 Loading packages              #
{B}
'''
PK='''library(conflicted)
library(readr)
library(dplyr)
library(janitor)
library(ggplot2)
'''
LD_H=f'''

{B}
#                  Loading data                 #
{B}

'''
LD1='path     <- "https://raw.githubusercontent.com/ybrandvain/datasets/refs/heads/master/clarkia_rils.csv"\n'
LD2='ril_data <- read_csv(path)\n'
CL_H=f'''

{B}
#                 Cleaning names                #
{B}

'''
CL='''ril_data <- clean_names(ril_data) |>        # Convert to standard naming 
  rename(petal_area       = petal_area_mm,  # Remove units & clarify names
         petal_perimeter  = petal_perim_mm, 
         stem_diameter    = stem_dia_mm,
         anther_stigma_distance = asd_mm)
'''
PL_H=f'''
{B}#
# Plot pollinator visits by petal size and color #
{B}#

'''
P0='''ril_data |> 
  ggplot(aes(x = petal_perimeter, 
             y = mean_visits,
             color = petal_color ))+
    geom_point()'''
P1='+\n    facet_wrap(~petal_color)'
P2='+\n    geom_smooth(method = "lm")'
P3='+\n    theme(legend.position = "bottom")'
A='visit_plots <- '
SV_H='\n\n# save the plot\n'
SV='ggsave("visits_by_petal_perimeter_and_color.png", visit_plots)'
# title, actions. Each action: (what, text, (start, end)). The times are seconds into the step's voice clip: typing fills start to end, a run starts at start.
# what: "type" at the end | "front" before the plot | "run" | "console" | "look" (on a phone, show this pane)
H=HEAD.splitlines(True); L=PK.splitlines(True); C=CL.splitlines(True); G=P0.splitlines(True)
STEPS=[
 ("Empty script",[]),
 ("Name, purpose and date",[("type",H[0],(2.3,3.9)),("type",H[1],(4.1,6.3)),("type",H[2],(6.4,7.7))]),
 ("Loading packages",[("type",PK_H,(.5,3.2)),("type",L[0],(3.8,5.8)),("type",L[1],(10.6,12)),("type",L[2],(12.8,14.1)),("type",L[3],(15.7,16.9)),("type",L[4],(18,19.4)),("run",PK,(20.7,))]),
 ("Loading data",[("type",LD_H,(1,7.4)),("type",LD1,(8.4,14.6)),("run",LD1,(18.4,)),("type",LD2,(20.3,27.2)),("run",LD2,(28.6,)),("look","env",(30.6,))]),
 ("glimpse() in the console",[("console","glimpse(ril_data)",(2.4,5.8))]),
 ("Cleaning names",[("type",CL_H,(.6,5.5)),("type","ril_data <- clean_names(ril_data)",(8.4,11.2)),("type",C[0][len("ril_data <- clean_names(ril_data)"):],(17,20.6)),
   ("type","  rename(",(23.6,25.6)),("type",C[1][len("  rename("):],(26.4,32.4)),("type",C[2]+C[3],(35,37.8)),("type",C[4],(38.2,44.3)),("run",CL,(44.9,))]),
 ("geom_point()",[("type",PL_H,(.3,3)),("type",G[0],(3.6,5.1)),("type","  ggplot(aes(",(5.6,7.9)),("type",G[1][len("  ggplot(aes("):],(9.9,11.7)),("type",G[2],(12,14)),("type",G[3],(14.6,16.2)),("type",G[4],(16.7,18)),("run",P0,(18.3,))]),
 ("facet_wrap()",[("type",P1,(4.9,7.1)),("run",P0+P1,(7.4,))]),
 ("geom_smooth()",[("type",P2,(5.4,8.9)),("run",P0+P1+P2,(9.1,))]),
 ("Legend at the bottom",[("type",P3,(8.3,11)),("run",P0+P1+P2+P3,(11.2,))]),
 ("Assigning the plot to visit_plots",[("front",A,(4.6,7.1)),("run",A+P0+P1+P2+P3,(7.5,))]),
 ("Saving the plot",[("type",SV_H+SV,(1.1,7.8)),("run",SV,(8.4,))]),
]
# The line above the panes. The words are Yaniv's, from section 3.5
NOTES=[
 "Note that I wrote this interactively.",
 "Note that I wrote this interactively.",
 "Loads necessary packages.",
 "Loads my data.",
 "After entering `ril_data <- read_csv(path)`, I went into the console and entered `glimpse(ril_data)`.",
 "Cleans up column names.",
 "I made my plot a few lines at a time. First typing and entering `ril_data |>` `ggplot(...)+` `geom_point()`",
 "I then added `facet_wrap(~petal_color)`",
 "and then `geom_smooth(method = \"lm\")`",
 "and then `theme(legend.position = \"bottom\")`",
 "and finally assigning the plot to `visit_plots`",
 "Save the plot.",
]
