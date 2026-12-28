# The app in "Minimizing Sampling Error" (chapter 8): assets/sampling/minimizing_sampling_error/app.R
# To try changes, open this file in RStudio and click Run App.
library(shiny)

sizes <- c(10, 30, 90)      # how many plants can be in a sample
times <- 500                # how many samples we take
bootstrap <- FALSE          # FALSE: every sample is new. TRUE: we take one sample, and bootstrap it

# Every plant on the hillside: our census from 8.1 (subspecies and petal area), and where the plant stands in the picture
hillside <- read.csv("plants.csv")
kinds <- c(both = "both", xantiana = "X", parviflora = "P")

said <- if (bootstrap) {
  list(all = "replicates", y = "Replicates", x = "a bootstrap replicate", another = "Take another sample", again = "Bootstrap it again")
} else {
  list(all = "samples", y = "Samples", x = "a sample of", another = "Show another sample", again = paste("Take", times, "new samples"))
}

server <- function(input, output) {

  # ---- Sampling ----
  plants <- reactive(if (input$who == "both") hillside else hillside[hillside$subspecies == input$who, ])
  n <- reactive(as.numeric(input$n))
  parameter <- reactive(mean(plants()$petal_area))

  take <- function(from, replace = FALSE) from[sample(nrow(from), n(), replace), ]
  one <- reactive({ input$another; take(plants()) })                                           # only for the bootstrap
  samples <- reactive({
    input$again
    lapply(1:times, \(i) if (bootstrap) take(one(), replace = TRUE) else take(plants()))
  })
  estimates <- reactive(sapply(samples(), \(sample) mean(sample$petal_area)))
  standard_error <- reactive(sd(estimates()))

  # We flick through the first eight samples and stop at the last of them. The button shows one more
  looks <- reactiveVal(1:8)
  observeEvent(samples(), looks(1:8), priority = 1)
  observeEvent(input$another, looks(max(looks()) %% times + 1))
  shown <- reactive(if (bootstrap) list("Our sample" = one()) else setNames(samples()[looks()], paste("Sample", looks())))

  # The notebook: every standard error so far
  notes <- reactiveVal(matrix("", 3, 3, dimnames = list(kinds, sizes)))
  observeEvent(estimates(), {
    now <- notes(); now[input$who, input$n] <- sprintf("%.3f", standard_error()); notes(now)
  })

  # ---- The picture ----
  output$flags <- renderUI(one_by_one(shown(), draw_flags))
  output$page <- renderUI(one_by_one(shown(), draw_page))
  output$estimate <- renderUI(one_by_one(shown(), \(sample, name) draw_estimate(mean(sample$petal_area), parameter())))
  output$parameter <- renderText(sprintf("%.2f", parameter()))
  output$n_plants <- renderText(n())
  output$se <- renderText(sprintf("%.3f", standard_error()))
  output$counts <- renderUI({
    top <- max(bars(estimates())) / tallest
    lapply(pretty(c(0, top * tallest), 4), \(count) if (count < top * .8) div(class = "count", style = sprintf("bottom:%.1f%%", 100 * count / top), span(count)))
  })

  # The bars, the red line and the arrow are always there: here they get new sizes and places, and style.css lets them move
  output$places <- renderUI({
    height <- bars(estimates()); height <- 100 * tallest * height / max(height)
    centre <- if (bootstrap) mean(one()$petal_area) else parameter()
    tags$style(HTML(sprintf(".picture { --parameter: %s; --centre: %s; --se: %s; %s }", at(parameter()), at(centre), at(standard_error()),
                            paste0("--bar", seq_along(height), ": ", round(height, 1), "%", collapse = "; "))))
  })

  output$notes <- renderUI(tags$table(
    tags$caption("Standard error"), tags$tr(tags$th(), lapply(sizes, \(n) tags$th(paste("n =", n)))),
    lapply(names(kinds), \(name) tags$tr(tags$td(name), lapply(sizes, \(size) {
      tags$td(class = if (kinds[[name]] == input$who && size == n()) "now", notes()[kinds[[name]], as.character(size)])
    })))
  ))

  output$in_words <- renderText(sprintf("%s %s of %s plants. Parameter: %.2f. Standard error: %.3f.", times, said$all, n(), parameter(), standard_error()))
}

# ---- Drawing: a mean petal area becomes a place on the x-axis ----
widest <- 2.2               # where the x-axis ends
bin <- 0.05                 # how wide the bars are (their width in style.css is bin / widest)
tallest <- 0.6              # how much of the plot the tallest bar takes
at <- function(area) sprintf("%.2f%%", 100 * area / widest)
bars <- function(estimates) as.vector(table(factor(round(estimates / bin), 1:(widest / bin - 1))))

one_by_one <- function(samples, draw) {
  HTML(paste0('<div class="turn" style="--turn:', seq_along(samples) - 1, '">', mapply(draw, samples, names(samples)), "</div>", collapse = ""))
}
draw_flags <- function(sample, name) {
  paste0('<i class="flag', ifelse(sample$left > 97.5, " turned", ""), '" style="left:', sample$left, "%;top:", sample$top, '%"></i>', collapse = "")
}
draw_estimate <- function(estimate, parameter) {                             # its name stays away from the red line
  sprintf('<i class="blue line" style="left:%s"></i><span class="blue name%s" style="left:%s">estimate <strong>%.2f</strong></span>', at(estimate),
          if (estimate < parameter && estimate > 0.4) " before" else "", at(if (parameter < 0.4) max(estimate, parameter) else estimate), estimate)
}

# The page with the petals of a sample, as in 8.2. The petals are cut out of petals.webp (see style.css). This is how large each of them is there, in pixels
petal_size <- c(P1 = 7529, P2 = 7286, P3 = 8669, X1 = 10595, X2 = 9087, X3 = 9459, X4 = 9466, X5 = 9075)
draw_page <- function(sample, name) {
  id <- as.integer(rownames(sample)); petal <- paste0(sample$subspecies, 1 + id %% ifelse(sample$subspecies == "X", 5, 3))
  petals <- sprintf('<i style="--size:%.4f;--turned:%.0fdeg"><b class="petal %s"></b>%.2f</i>',
                    sqrt(sample$petal_area / petal_size[petal]), (id * 37) %% 30 - 15, petal, sample$petal_area)
  sprintf('<p>%s <span class="blue">mean %.2f</span></p><div class="petals n%d">%s</div><p>standard deviation %.2f</p>',
          name, mean(sample$petal_area), nrow(sample), paste0(petals, collapse = ""), sd(sample$petal_area))
}

bar_at <- (1:(widest / bin - 1) - .5) * bin
ui <- bootstrapPage(
  includeCSS("style.css"),
  tags$head(
    tags$link(rel = "stylesheet", href = "https://fonts.googleapis.com/css2?family=Source+Sans+3:ital,wght@0,400;0,600;1,400&display=swap"),
    tags$script(HTML("addEventListener('load', () => {                      // in the book: the app gets the room it needs, also on a phone
      const app = document.querySelector('.app'), room = window.frameElement && frameElement.closest('.shinylive-container');
      if (!room) return;
      document.documentElement.style.overflow = 'hidden';                  // so it needs no scrollbar
      new ResizeObserver(() => room.style.height = app.offsetHeight + 'px').observe(app);
    });"))
  ),
  div(class = "app",
    div(class = "ask",
      radioButtons("who", "Which subspecies do we sample?", choiceValues = unname(kinds), inline = TRUE,
                   choiceNames = list("Both", HTML("Only <em>xantiana</em>"), HTML("Only <em>parviflora</em>"))),
      radioButtons("n", "How many plants in each sample?", sizes, inline = TRUE),
      div(class = "buttons", actionButton("another", said$another), actionButton("again", said$again)),
      uiOutput("page", class = "page"),
      uiOutput("notes", class = "notes"),
      textOutput("in_words")
    ),
    div(class = paste("picture", if (bootstrap) "bootstrap"), `aria-hidden` = "true",
      uiOutput("places"),
      div(class = "hill", tags$img(class = "P", src = "../../../assets/sampling/plants_P.webp", alt = ""), tags$img(class = "X", src = "../../../assets/sampling/plants_X.webp", alt = ""), uiOutput("flags")),
      div(class = "hist",
        uiOutput("counts"),
        HTML(paste0('<i class="bar" style="left:', at(bar_at), ";height:var(--bar", seq_along(bar_at), ', 0)"></i>', collapse = "")),
        strong(class = "title", times, said$all), span(class = "side", said$y),
        tags$i(class = "red line"), span(class = "red name", "parameter", strong(textOutput("parameter", inline = TRUE))),
        tags$i(class = "arrow"), span(class = "se", span(class = "long", "standard error"), span(class = "short", "SE"), strong(textOutput("se", inline = TRUE))),
        uiOutput("estimate")
      ),
      div(class = "axis",
        lapply(seq(0, 2, .5), \(area) span(style = paste0("left:", at(area)), format(area, nsmall = 1))),
        tags$b("Mean petal area in", said$x, if (!bootstrap) textOutput("n_plants", inline = TRUE), "(cm\u00b2)")
      )
    )
  )
)

# In RStudio the pictures come from the book's assets folder
if (dir.exists("../../sampling")) addResourcePath("assets", "../..")
shinyApp(ui, server)
