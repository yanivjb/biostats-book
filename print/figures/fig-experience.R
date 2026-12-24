tibble::tibble(experience = c(1, 1, 2, 2, 2, 2, 3, 3, 3, 3, 4, 4, 5, 5, 5, 5, 7, 8)) |>
  ggplot2::ggplot(ggplot2::aes(x = experience)) +
  ggplot2::geom_histogram(binwidth = 1, color = "white") +
  ggplot2::scale_x_continuous(breaks = c(1, 10), labels = c("Low", "High"), limits = c(0.5, 10.5)) +
  ggplot2::labs(x = "Previous programming experience", y = "Number of students")
