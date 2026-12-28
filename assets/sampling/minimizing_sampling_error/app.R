# The app in "Minimizing Sampling Error" (chapter 8): assets/sampling/minimizing_sampling_error/app.R
# To try changes, open this file in RStudio and click Run App.
library(shiny)

sizes <- c(10, 30, 90)      # how many plants can be in a sample
many <- 100                 # how many samples the second button takes
enough <- 30                # how many samples we need before we show the standard error

# Every plant on the hillside: our census from 8.1 (subspecies and petal area)
hillside <- read.csv("plants.csv")
kinds <- c(both = "both", xantiana = "X", parviflora = "P")
names_of <- list(both = "Both", X = HTML("Only <em>xantiana</em>"), P = HTML("Only <em>parviflora</em>"))

server <- function(input, output, session) {
  means <- sds <- list()    # the mean and sd of every sample so far, for each of the nine combinations

  take_samples <- function(times) {
    plants <- if (input$who == "both") hillside else hillside[hillside$subspecies == input$who, ]
    n <- as.numeric(input$n)
    samples <- replicate(times, plants[sample(nrow(plants), n), ], simplify = FALSE)

    combination <- paste0(input$who, n)
    earlier <- length(means[[combination]])
    means[[combination]] <<- c(means[[combination]], sapply(samples, \(sample) mean(sample$petal_area)))
    sds[[combination]] <<- c(sds[[combination]], sapply(samples, \(sample) sd(sample$petal_area)))

    # What the first k samples tell us
    after <- function(k) {
      m <- means[[combination]][1:k]; s <- sds[[combination]][1:k]
      list(mean_of_means = mean(m), mean_of_sds = mean(s), se = if (k >= enough) sd(m))
    }

    # draw.js shows the new samples, one after the other
    session$sendCustomMessage("samples", list(
      combination = combination, n = n, parameter = mean(plants$petal_area),
      title = paste0(if (input$who == "both") "Both subspecies" else names_of[[input$who]], ", <em>n</em> = ", n),
      so_far = as.list(head(means[[combination]], earlier)), before = if (earlier > 0) after(earlier),
      new = lapply(seq_along(samples), \(i) {
        sample <- samples[[i]]; k <- earlier + i
        list(k = k, kinds = paste(sample$subspecies, collapse = ""), areas = sample$petal_area,
             mean = means[[combination]][k], sd = sds[[combination]][k], after = after(k))
      })
    ))
  }

  observeEvent(c(input$who, input$n), take_samples(1))
  observeEvent(input$one, take_samples(1))
  observeEvent(input$many, take_samples(many))
}

ui <- bootstrapPage(
  tags$head(tags$link(rel = "stylesheet", href = "https://fonts.googleapis.com/css2?family=Source+Sans+3:ital,wght@0,400;0,600;1,400&display=swap")),
  includeCSS("style.css"),
  div(class = "app",
    div(class = "ask",
      radioButtons("who", "Which subspecies do we sample?", choiceValues = unname(kinds), choiceNames = unname(names_of), inline = TRUE),
      radioButtons("n", "How many plants in each sample?", sizes, inline = TRUE),
      div(class = "buttons", actionButton("one", "Take one sample"), actionButton("many", paste("Take", many, "samples"))),
      div(class = "sheet", `aria-hidden` = "true")
    ),
    div(class = "picture", `aria-hidden` = "true",
      div(class = "title"),
      div(class = "hist", span(class = "side", "Samples"),
        div(class = "so-far", strong(class = "so-many"), span("Mean of means", strong()), span("Mean of sds", strong())),
        tags$i(class = "red line"), span(class = "red name", "parameter", strong()),
        tags$i(class = "blue line"), span(class = "blue name", HTML("estimate<sub><em>i</em></sub>"), strong()),
        tags$i(class = "arrow"), span(class = "se", "standard error", strong())
      ),
      div(class = "axis", tags$b("Mean petal area in a sample of", span(class = "n"), "(cm\u00b2)"))
    ),

    # What students type stays in their own browser (see draw.js)
    div(class = "yours",
      div(
        p(strong("Your turn."), "For each combination, take a bunch of samples and type the standard error in this table."),
        tags$table(
          tags$tr(tags$td(), lapply(sizes, \(n) tags$th(scope = "col", tags$em("n"), "=", n))),
          lapply(kinds, \(who) tags$tr(tags$th(scope = "row", names_of[[who]]), lapply(sizes, \(n) {
            tags$td(tags$input(type = "text", `data-cell` = paste0(who, n), autocomplete = "off",
                               `aria-label` = paste0("Standard error: ", names(kinds)[kinds == who], ", n = ", n)))
          })))
        )
      ),
      div(
        tags$label("What happens to the standard error as you go from left (smaller sample) to right (bigger sample)? How about the standard deviation in a sample?",
                   tags$textarea(rows = 2, placeholder = "Type your thoughts here")),
        tags$label("What happens as you go from more variable (both taxa) to less variable (one taxon)? What else changes?",
                   tags$textarea(rows = 2, placeholder = "Type your thoughts here"))
      )
    ),
    p(class = "in-words", `aria-live` = "polite")
  ),
  includeScript("draw.js")
)

# In RStudio the petals come from the book's assets folder
if (dir.exists("../../sampling")) addResourcePath("assets", "../..")
shinyApp(ui, server)
