# Run from the repository root using the processed data from analysis.R.
suppressPackageStartupMessages(library(grid))
source("R/theme_data_decoded.R")
project <- "visuals/2026-12-eu-population-change-2025"
source(file.path(project, "demographic-groups.R"))
demographics <- read_demographic_groups(project)
d <- demographics$data
members <- demographics$members
benchmark <- demographics$benchmark
groups <- demographics$groups
group_counts <- demographics$group_counts
growing <- demographics$growing
shrinking <- demographics$shrinking
headlines <- sprintf("%d of %d", group_counts, rep(c(growing, shrinking), each = 2))
annotations <- list(
  c("EU countries that gained population did so", "despite more deaths than births."),
  c("EU countries that gained population had", "both more births than deaths and", "positive net migration."),
  c("EU countries that lost population still", "had positive net migration."),
  c("Shrinking EU countries, Estonia and Latvia,", "had both more deaths than births", "and negative net migration.")
)
fonts <- c(WorkRegular = "brand-exploration/fonts/WorkSans-Regular.ttf",
           WorkMedium = "brand-exploration/fonts/WorkSans-Medium.ttf",
           WorkSemibold = "brand-exploration/fonts/WorkSans-SemiBold.ttf",
           WorkBold = "brand-exploration/fonts/WorkSans-Bold.ttf",
           LatoRegular = "assets/fonts/lato/Lato-Regular.ttf",
           LatoBold = "assets/fonts/lato/Lato-Bold.ttf")
for (face in names(fonts)) {
  systemfonts::register_font(face, plain = fonts[[face]])
  sysfonts::font_add(face, regular = fonts[[face]])
}
ink <- "#172033"
blue <- "#2455FF"
country_ink <- "#182033"
support <- "#666666"
logo <- "assets/brand/pterosaur-simplified.svg"
width <- 12
left <- .4
right <- width - left
panel_left <- 1.43
panel_right <- 11.55
panel_bottom <- 2.85
panel_top <- panel_bottom + panel_right - panel_left
height <- panel_top + 1.67
x_limits <- c(-.95, .60)
y_limits <- c(-.54, 2.56)
stopifnot(all(d$natural_pct > x_limits[1] & d$natural_pct < x_limits[2]),
          all(d$migration_pct > y_limits[1] & d$migration_pct < y_limits[2]))
x_ticks <- seq(-.8, .6, .2)
y_ticks <- seq(-.5, 2.5, .5)

# Fixed label offsets in points, positive up and to the right.
x_per_pt <- diff(x_limits) / (72 * (panel_right - panel_left))
y_per_pt <- diff(y_limits) / (72 * (panel_top - panel_bottom))
labels <- read.table(text = "
code dx dy leader
MT 25 0 FALSE
ES -24 0 FALSE
CY -8 16 FALSE
LU 20 9 FALSE
IE 21 -8 FALSE
BE -4 15 FALSE
DK 24 4 FALSE
NL -21 -6 TRUE
FR -23 -2 FALSE
PT -4 15 FALSE
FI 15 12 FALSE
AT 0 -15 FALSE
SI 23 5 FALSE
SE 23 -1 FALSE
CZ -16 16 TRUE
HR 10 14 FALSE
IT 12 -20 TRUE
RO -12 22 TRUE
GR -23 -16 TRUE
LT 0 -15 FALSE
DE 0 -16 FALSE
SK -19 13 FALSE
BG -22 1 FALSE
PL 0 14 FALSE
HU 0 14 FALSE
EE 23 0 FALSE
LV -20 -11 FALSE
EU-27 32 0 FALSE", header = TRUE)
codes <- ifelse(is.na(d$iso2), "EU-27", d$iso2)
stopifnot(nrow(labels) == nrow(d), setequal(labels$code, codes))
labels <- cbind(labels, d[match(labels$code, codes), c("natural_pct", "migration_pct")])
labels$label_x <- labels$natural_pct + labels$dx * x_per_pt
labels$label_y <- labels$migration_pct + labels$dy * y_per_pt
boundary_left <- c(x_limits[1], -x_limits[1])
boundary_bottom <- c(-y_limits[1], y_limits[1])
decline_region <- rbind(boundary_left, boundary_bottom, c(x_limits[1], y_limits[1]))
growth_region <- rbind(boundary_left, c(x_limits[1], y_limits[2]),
                       c(x_limits[2], y_limits[2]), c(x_limits[2], y_limits[1]), boundary_bottom)
region <- function(vertices) data.frame(x = vertices[, 1], y = vertices[, 2])

panel <- function(highlight) ggplot() +
  geom_polygon(data = region(growth_region), aes(x, y), fill = "#F7F7F7") +
  geom_polygon(data = region(decline_region), aes(x, y), fill = "#EAE5E0") +
  geom_vline(xintercept = 0, colour = "#BFC4CD", linewidth = .34) +
  geom_hline(yintercept = 0, colour = "#BFC4CD", linewidth = .34) +
  geom_abline(slope = -1, intercept = 0, colour = "#626B7B", linewidth = .84,
              linetype = "dashed") +
  geom_segment(data = subset(labels, leader), aes(x = natural_pct, y = migration_pct,
                    xend = natural_pct + .62 * dx * x_per_pt,
                    yend = migration_pct + .62 * dy * y_per_pt),
               colour = "#939EAE", linewidth = .30) +
  geom_point(data = members[!highlight, ], aes(natural_pct, migration_pct),
             size = 3.28, shape = 21, stroke = .40, colour = "white", fill = "#737B87") +
  geom_point(data = members[highlight, ], aes(natural_pct, migration_pct),
             size = 4.10, shape = 21, stroke = .40, colour = "white", fill = blue) +
  geom_point(data = benchmark, aes(natural_pct, migration_pct),
             size = 4.85, shape = 21, stroke = 1.24, fill = "#FFFFFF", colour = country_ink) +
  coord_cartesian(xlim = x_limits, ylim = y_limits, expand = FALSE) +
  theme_data_decoded() + theme_void() + theme(plot.margin = margin(0, 0, 0, 0))

inch <- function(x) unit(x, "in")
text_style <- function(size, face, col = ink) gpar(fontfamily = face, fontsize = size, col = col)
label <- function(s, x, y, size, face = "WorkRegular", col = ink, align = "left", rot = 0) {
  grid.text(s, inch(x), inch(y), just = align, rot = rot, gp = text_style(size, face, col))
}
text_width <- function(s, gp) {
  convertWidth(grobWidth(textGrob(s, gp = gp)), "in", valueOnly = TRUE)
}
field <- function(name, body, y) {
  regular <- text_style(16.5, "LatoRegular", support)
  label(name, left, y, 16.5, "LatoBold", support)
  line_left <- left + text_width(name, text_style(16.5, "LatoBold")) + text_width(" ", regular)
  line <- ""
  for (word in strsplit(body, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(line)) paste(line, word) else word
    if (nzchar(line) && text_width(candidate, regular) > right - line_left) {
      label(line, line_left, y, 16.5, "LatoRegular", support)
      y <- y - .27
      line_left <- left
      line <- word
    } else {
      line <- candidate
    }
  }
  stopifnot(y >= 1.15)
  label(line, line_left, y, 16.5, "LatoRegular", support)
}
plot_x <- function(x) panel_left + (x - x_limits[1]) / diff(x_limits) * (panel_right - panel_left)
plot_y <- function(y) panel_bottom + (y - y_limits[1]) / diff(y_limits) * (panel_top - panel_bottom)
tick_text <- function(x) sub("-", "\u2212", ifelse(abs(x) < 1e-9, "0%", sprintf("%+.1f%%", x)))
draw <- function(chart_panel, highlighted_codes, headline, annotation, sequence, svg = FALSE) {
  grid.newpage()
  print(chart_panel, vp = viewport(x = inch((panel_left + panel_right) / 2),
                             y = inch((panel_top + panel_bottom) / 2),
                             width = inch(panel_right - panel_left),
                             height = inch(panel_top - panel_bottom)))
  label(sequence, panel_right - .28, panel_top - .29,
        16, "WorkMedium", "#626B7B", align = "right")
  if (svg) showtext::showtext_begin()
  # Compensate for the F side bearing to align the headline and y-axis title.
  label("Four demographic patterns across the EU", left - .033, height - .48, 39, "WorkBold")
  label("Natural change and net migration as a percentage of population, 2025",
        left, height - .927, 19, col = support)
  if (svg) showtext::showtext_end()

  tick_style <- gpar(col = "#BFC4CD", lwd = .65, lineend = "butt")
  grid.segments(inch(plot_x(x_ticks)), inch(panel_bottom),
                inch(plot_x(x_ticks)), inch(panel_bottom - .052), gp = tick_style)
  grid.segments(inch(panel_left), inch(plot_y(y_ticks)),
                inch(panel_left - .060), inch(plot_y(y_ticks)), gp = tick_style)
  label(tick_text(x_ticks), plot_x(x_ticks), panel_bottom - .14, 15, col = support, align = "centre")
  label(tick_text(y_ticks), panel_left - .12, plot_y(y_ticks), 15, col = support, align = "right")
  label("Births minus deaths (%)", (panel_left + panel_right) / 2, panel_bottom - .44,
        18, "WorkMedium", align = "centre")
  # Offset the rotation anchor so the visible edge aligns with the headline.
  if (svg) showtext::showtext_begin()
  label("Net migration and adjustments (%)", left + .11, (panel_bottom + panel_top) / 2,
        18, "WorkMedium", align = "centre", rot = 90)
  if (svg) showtext::showtext_end()
  label("Population growth", plot_x(.34), plot_y(.21), 18, "WorkBold", "#626B7B", "centre")
  label("Population decline", plot_x(.20), plot_y(-.443), 18, "WorkBold", "#75685C", "centre")
  angle <- -atan(x_per_pt / y_per_pt) * 180 / pi
  label("Zero population change", plot_x(.32), plot_y(-.25), 15.5, "WorkMedium",
        support, "centre", rot = angle)
  insight_x <- plot_x(x_limits[1] / 2)
  label(headline, insight_x, plot_y(2.18),
        33, "WorkBold", blue, align = "centre")
  label(annotation, insight_x, plot_y(2.01 - .102 * (seq_along(annotation) - 1)),
        17, col = country_ink, align = "centre")
  for (i in seq_len(nrow(labels))) {
    is_benchmark <- labels$code[i] == "EU-27"
    is_highlighted <- labels$code[i] %in% highlighted_codes
    if (svg && is_benchmark) showtext::showtext_begin()
    label(labels$code[i], plot_x(labels$label_x[i]), plot_y(labels$label_y[i]),
          if (is_benchmark) 14 else 15.5,
          if (is_benchmark) "WorkSemibold" else if (is_highlighted) "WorkBold" else "WorkRegular",
          col = if (is_benchmark) country_ink else if (is_highlighted) blue else "#5E6672",
          align = "centre")
    if (svg && is_benchmark) showtext::showtext_end()
  }
  if (svg) showtext::showtext_begin()
  field("Source:", "Eurostat, demo_gind (2025).", 1.95)
  field("Notes:", paste(
    "Net migration is calculated as population change not explained by births and deaths.",
    "It also includes corrections and revisions to population figures. Percentages use average annual population.",
    sprintf("The diagonal is zero total change. Italy sits just below it (\u2212%s residents).",
            format(abs(d$GROW[d$geo == "IT"]), big.mark = ","))
  ), 1.70)
  if (svg) showtext::showtext_end()
  grid.lines(inch(c(left, right)), inch(rep(.88, 2)), gp = gpar(col = "#D7DAE1"))
  if (!svg) grid.raster(png::readPNG(rsvg::rsvg_png(logo, width = 360), native = TRUE),
                       inch(left + .36), inch(.46), width = inch(.72), height = inch(.72 * 900 / 1220))
  label("THE DATA DECODED", left + .86, .46, 17, "LatoRegular")
}

export <- function(i) {
  highlight <- groups[[i]]
  chart_panel <- panel(highlight)
  highlighted_codes <- members$iso2[highlight]
  points <- tail(ggplot_build(chart_panel)$data, 3)
  stopifnot(identical(points[[1]]$x, members$natural_pct[!highlight]),
            identical(points[[1]]$y, members$migration_pct[!highlight]),
            identical(points[[2]]$x, members$natural_pct[highlight]),
            identical(points[[2]]$y, members$migration_pct[highlight]),
            identical(points[[3]]$x, benchmark$natural_pct),
            identical(points[[3]]$y, benchmark$migration_pct))
  message(headlines[i], ": ", paste(members$country[highlight], collapse = ", "))
  out <- file.path(project, "plots", sprintf("eu-population-change-2025-scatterplot-thread-%d-%s",
                                              i, names(groups)[i]))
  png_path <- tempfile(fileext = ".png")
  ragg::agg_png(png_path, width, height, units = "in", res = 300, background = "white")
  sequence <- sprintf("%d/%d", i, length(groups))
  draw(chart_panel, highlighted_codes, headlines[i], annotations[[i]], sequence)
  dev.off()
  png_out <- paste0(out, ".png")
  # A Windows overwrite can fail on first access to an existing workspace file.
  if (!suppressWarnings(file.copy(png_path, png_out, overwrite = TRUE))) {
    if (!file.copy(png_path, png_out, overwrite = TRUE)) stop("Could not write ", png_out)
  }
  unlink(png_path)
  svg_path <- paste0(out, ".svg")
  svglite::svglite(svg_path, width, height, bg = "white")
  showtext::showtext_opts(nseg = 3)
  draw(chart_panel, highlighted_codes, headlines[i], annotations[[i]], sequence, svg = TRUE)
  dev.off()
  svg <- readLines(svg_path, encoding = "UTF-8", warn = FALSE)
  svg <- gsub('font-family: "Work Sans";', 'font-family: "Work Sans", Arial, sans-serif;', svg, fixed = TRUE)
  svg <- gsub('font-family: "Lato";', 'font-family: "Lato", Arial, sans-serif;', svg, fixed = TRUE)
  mark <- grep("<path ", readLines(logo, warn = FALSE), value = TRUE)
  stopifnot(length(mark) == 1)
  svg <- sub("</svg>", sprintf(
  '<svg x="%.4f" y="%.4f" width="51.84" height="%.4f" viewBox="20 180 1220 900">%s</svg></svg>',
  72 * left, 72 * (height - .46 - .36 * 900 / 1220), 51.84 * 900 / 1220, mark
  ), svg, fixed = TRUE)
  writeLines(svg, svg_path, useBytes = TRUE)
}
for (i in seq_along(groups)) export(i)
