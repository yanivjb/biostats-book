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
  list(one = "Our sample", all = "replicates", of = "of our", y = "Replicates", another = "Take another sample", again = "Bootstrap it again")
} else {
  list(one = "One sample", all = "samples", of = "of", y = "Samples", another = "Show another sample", again = paste("Take", times, "new samples"))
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
  shown <- reactive(if (bootstrap) list(one()) else samples()[looks()])

  # The notebook: a sketch of every sampling distribution so far, and its standard error
  notes <- reactiveVal(matrix("", 3, 3, dimnames = list(kinds, sizes)))
  observeEvent(estimates(), {
    now <- notes(); now[input$who, input$n] <- draw_sketch(estimates(), parameter(), standard_error()); notes(now)
  })

  # ---- The picture ----
  output$flags <- renderUI(one_by_one(shown(), draw_flags))
  output$petals <- renderUI(one_by_one(shown(), draw_petals))
  output$estimate <- renderUI(one_by_one(shown(), draw_estimate))
  output$parameter <- renderText(sprintf("%.2f", parameter()))
  output$n_plants <- renderText(n())
  output$se <- renderUI(name_it("standard error", "SE", sprintf("%.3f", standard_error())))
  output$counts <- renderUI({
    top <- max(bars(estimates())) / tallest
    lapply(pretty(c(0, top * tallest), 4), \(count) if (count < top * .8) div(class = "count", style = sprintf("bottom:%.1f%%", 100 * count / top), span(count)))
  })

  # The bars, the red line and the arrow are always there: here they get new sizes and places, and style.css lets them move
  output$places <- renderUI({
    height <- bars(estimates()); height <- 100 * tallest * height / max(height)
    centre <- if (bootstrap) mean(one()$petal_area) else parameter()
    tags$style(HTML(sprintf(".picture { --parameter: %s; --centre: %s; --se: %s; --flip-parameter: %d; --flip-se: %d; %s }",
                            at(parameter()), at(centre), at(standard_error()), parameter() > 1.1, centre > 1.1,      # large petals: the names go to the left
                            paste0("--bar", seq_along(height), ": ", round(height, 1), "%", collapse = "; "))))
  })

  output$notes <- renderUI(tags$table(
    tags$caption("Standard error"), tags$tr(tags$th(), lapply(sizes, \(n) tags$th(paste("n =", n)))),
    lapply(names(kinds), \(name) tags$tr(tags$td(name), lapply(sizes, \(size) {
      tags$td(class = if (kinds[[name]] == input$who && size == n()) "now", HTML(notes()[kinds[[name]], as.character(size)]))
    })))
  ))

  output$in_words <- renderText(sprintf("%s %s %s %s plants. Parameter: %.2f. Standard error: %.3f.", times, said$all, said$of, n(), parameter(), standard_error()))
}

# ---- Drawing: a petal area becomes a place on the x-axis ----
widest <- 2.95              # where the x-axis ends (the largest petal area is 2.85)
bin <- 0.05                 # how wide the bars are (their width in style.css is bin / widest)
tallest <- 0.69             # how much of the plot the tallest bar takes
at <- function(area) sprintf("%.2f%%", 100 * area / widest)
bars <- function(estimates) as.vector(table(factor(round(estimates / bin), 1:(widest / bin - 1))))

one_by_one <- function(samples, draw) {
  HTML(paste0('<b class="turn" style="--turn:', seq_along(samples) - 1, '">', sapply(samples, draw), "</b>", collapse = ""))
}
name_it <- function(long, short, value) {
  HTML(sprintf('<span class="long">%s</span><span class="short">%s</span> <strong>%s</strong>', long, short, value))      # short names on phones
}
side <- function(m, s) if (m > 1.1 || m + s > 1.7) "before" else "after"                       # where there is room for the names
draw_flags <- function(sample) {
  paste0('<i class="flag', ifelse(sample$left > 97.5, " turned", ""), '" style="left:', sample$left, "%;top:", sample$top, '%"></i>', collapse = "")
}
draw_estimate <- function(sample) {
  m <- mean(sample$petal_area); s <- sd(sample$petal_area)
  sprintf('<i class="line blue" style="left:%s"><span class="%s">estimate <strong>%.2f</strong></span></i>', at(m), side(m, s), m)
}

draw_sketch <- function(estimates, parameter, standard_error) {
  height <- bars(estimates); up <- round(20 - 18 * height / max(height), 1); x <- seq_along(up)
  sprintf('<svg viewBox="0 0 %1$.0f 20" preserveAspectRatio="none"><path class="red" d="M%2$.1f 0V20"/><path d="M0 20%3$sL%1$.0f 20"/></svg>%4$.3f',
          widest / bin, parameter / bin, paste0("L", x - .5, " ", up, "H", x + .5, collapse = ""), standard_error)
}

# The petals are cut out of petals.webp (see style.css). This is how large each of them is there, in pixels
petal_size <- c(P1 = 7529, P2 = 7286, P3 = 8669, X1 = 10595, X2 = 9087, X3 = 9459, X4 = 9466, X5 = 9075)
draw_petals <- function(sample) {
  sample <- sample[order(sample$petal_area), ]; id <- as.integer(rownames(sample)); n <- nrow(sample)
  petal <- paste0(sample$subspecies, 1 + id %% ifelse(sample$subspecies == "X", 5, 3))
  cm <- c(27, 23, 18)[match(n, sizes)]                                       # fewer pixels for a centimeter if there are many petals
  petals <- sprintf('<i class="petal %s" style="left:%s;top:%.0f%%;--size:%.3f;--turned:%.0fdeg"></i>', petal, at(sample$petal_area),
                    50 + 36 * (1:n * 0.618) %% 1, cm * sqrt(sample$petal_area / petal_size[petal]), (id * 37) %% 40 - 20)
  m <- mean(sample$petal_area); s <- sd(sample$petal_area)
  paste0(paste0(petals, collapse = ""), sprintf('<i class="arrow" style="left:%s;width:%s"></i>', at(m), at(s)),
         sprintf('<span class="said %s" style="left:%s">%s</span>', side(m, s), at(if (side(m, s) == "after") m + s else m), name_it("standard deviation", "SD", sprintf("%.2f", s))))
}

bar_at <- (1:(widest / bin - 1) - .5) * bin
ui <- bootstrapPage(
  includeCSS("style.css"),
  tags$head(
    tags$link(rel = "stylesheet", href = "https://fonts.googleapis.com/css2?family=Source+Sans+3:ital,wght@0,400;0,600;1,400&display=swap"),
    tags$script(HTML("addEventListener('load', () => {                      // in the book: the app gets the room it needs, also on a phone
      const app = document.querySelector('.app'), room = window.frameElement && frameElement.closest('.shinylive-container');
      if (room) new ResizeObserver(() => room.style.height = app.offsetHeight + 'px').observe(app);
    });"))
  ),
  div(class = "app",
    div(class = "ask",
      radioButtons("who", "Which subspecies do we sample?", choiceValues = unname(kinds), inline = TRUE,
                   choiceNames = list("Both", HTML("Only <em>xantiana</em>"), HTML("Only <em>parviflora</em>"))),
      radioButtons("n", "How many plants in each sample?", sizes, inline = TRUE),
      div(class = "buttons", actionButton("another", said$another), actionButton("again", said$again)),
      uiOutput("notes", class = "notes"),
      textOutput("in_words")
    ),
    div(class = paste("picture", if (bootstrap) "bootstrap"), `aria-hidden` = "true",
      uiOutput("places"),
      div(class = "hill", tags$img(class = "P", src = "../../../assets/sampling/plants_P.webp", alt = ""), tags$img(class = "X", src = "../../../assets/sampling/plants_X.webp", alt = ""), uiOutput("flags")),
      div(class = "plots",
        div(class = "page", span(class = "title", tags$strong(said$one)), uiOutput("petals", class = "petals")),
        div(class = "hist",
          uiOutput("counts"),
          HTML(paste0('<i class="bar" style="left:', at(bar_at), ";height:var(--bar", seq_along(bar_at), ', 0)"></i>', collapse = "")),
          span(class = "title", tags$strong(times, if (bootstrap) span(class = "long", "bootstrap"), said$all), said$of, textOutput("n_plants", inline = TRUE), "plants"),
          span(class = "side", said$y), tags$i(class = "arrow"), uiOutput("se", class = "said")
        ),
        div(class = "lines", tags$i(class = "line red", span("parameter", tags$strong(textOutput("parameter", inline = TRUE)))), uiOutput("estimate")),
        div(class = "axis", lapply(seq(0, 2.5, .5), \(area) span(style = paste0("left:", at(area)), format(area, nsmall = 1))), tags$b("Petal area (cm\u00b2)"))
      )
    )
  )
)

# In RStudio the pictures come from the book's assets folder
if (dir.exists("../../sampling")) addResourcePath("assets", "../..")
shinyApp(ui, server)
