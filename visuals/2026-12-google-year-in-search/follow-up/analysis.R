# Run from the repository root. The input is the audited regional aggregate.
base <- "visuals/2026-12-google-year-in-search"
project <- file.path(base, "follow-up")
source(file.path(base, "chart-frame.R"), encoding = "UTF-8")

regions <- read.csv(file.path(project, "ai-regions.csv"), fileEncoding = "UTF-8")
regions <- regions[match(c("Asia", "Europe", "Americas", "Africa", "Oceania"), regions$region), ]
stopifnot(nrow(regions) == 5L, !anyNA(regions), all(regions$locations > 0),
          all(regions$claude >= 0 & regions$claude <= regions$locations),
          all(regions$gemini >= 0 & regions$gemini <= regions$locations),
          sum(regions$locations) == 57L, sum(regions$claude) == 21L, sum(regions$gemini) == 20L)

regions$row <- rev(seq_len(nrow(regions)))
marks <- rbind(
  data.frame(regions[c("region", "locations")], product = "Google Gemini",
             count = regions$gemini, y = regions$row + .155),
  data.frame(regions[c("region", "locations")], product = "Claude",
             count = regions$claude, y = regions$row - .155)
)
marks$share <- 100 * marks$count / marks$locations
colors <- c("Google Gemini" = blue, "Claude" = "#56677E")
ticks <- seq(0, 100, 25)
height <- 7.82

draw <- function(svg) {
  grid.newpage()
  title <- c("Gemini’s search trends were", "concentrated in Asia")
  subtitle <- c("Share of included countries and territories where each AI product",
                "appeared among Google’s top 10 trending searches in 2026.")
  stopifnot(all(vapply(title, label_width, numeric(1), size = 34, face = "Black") <= chart_width - 2 * left),
            all(vapply(subtitle, label_width, numeric(1), size = 19) <= chart_width - 2 * left))
  for (i in seq_along(title)) label(title[i], left, height - c(.688, 1.092)[i], 34, "Black", vjust = 0)
  for (i in seq_along(subtitle)) label(subtitle[i], left, height - c(1.348, 1.648)[i], 19,
                                       color = support, vjust = 0)
  x0 <- 1.90
  x1 <- 7.12
  low <- 1.80
  high <- 5.05
  plot_x <- function(pct) x0 + pct / 100 * (x1 - x0)
  plot_y <- function(row) low + (row - .5) / 5 * (high - low)

  legend_items(colors, x0, 5.63, size = 17, gap = .35)
  bars <- ggplot(marks) +
    geom_vline(xintercept = ticks, color = line, linewidth = .24) +
    geom_rect(data = subset(marks, count > 0),
              aes(xmin = 0, xmax = share, ymin = y - .108, ymax = y + .108, fill = product)) +
    scale_fill_manual(values = colors, guide = "none") +
    scale_x_continuous(limits = c(0, 100), expand = c(0, 0)) +
    scale_y_continuous(limits = c(.5, 5.5), expand = c(0, 0)) +
    panel_theme
  place_plot(bars, x0, x1, low, high)

  for (i in seq_along(ticks)) label(paste0(ticks[i], "%"), plot_x(ticks[i]), 5.24, 13,
                                   color = support, align = "center")
  for (i in seq_len(nrow(regions))) label(regions$region[i], left, plot_y(regions$row[i]), 17, "Bold")
  for (i in seq_len(nrow(marks))) {
    x <- plot_x(marks$share[i]) + .10
    y <- plot_y(marks$y[i])
    pct <- sprintf("%d%%", floor(marks$share[i] + .5))
    count <- sprintf("(%d/%d)", marks$count[i], marks$locations[i])
    label(pct, x, y, 16, "Bold", colors[[marks$product[i]]])
    label(count, x + label_width(pct, 16, "Bold") + .095, y, 14, color = support)
  }

  footer(paste("Rankings measure surges in search interest, not total search volume or product adoption.",
               "Regional coverage varies across the 57 included countries and territories.",
               "Japan’s cutoff was Nov 20."),
         svg, y = 1.56)
}
export_chart("ai-regional-prevalence", height, draw)
