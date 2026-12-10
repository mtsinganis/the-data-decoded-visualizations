# Source from analysis.R after calculating the audited chart series.
library(grid)
source("R/theme_data_decoded.R")

left <- .42
ink <- "#172033"
support <- "#666666"
blue <- "#2455FF"
paper <- "#FFFFFF"
resident_fill <- "#A6AFBB"
resident_ink <- "#596473"
teal <- "#14817C"
teal_ink <- "#086963"
grid_colour <- "#E0E4E9"
footer_rule_y <- .65
brand_y <- .29
mark_width <- .48

weights <- c(Regular = 400L, Bold = 700L, Black = 900L)
families <- setNames(paste("TDD Lato", names(weights)), names(weights))
font_files <- file.path("assets/fonts/lato", paste0("Lato-", names(weights), ".ttf"))
stopifnot(all(file.exists(font_files)))
for (i in seq_along(families)) systemfonts::register_font(families[i], plain = font_files[i])
resolved <- vapply(families, function(family) systemfonts::match_fonts(family)$path[1], "")
stopifnot(identical(unname(normalizePath(resolved)), normalizePath(font_files)))
# Give svglite distinct aliases so the same pinned faces can be embedded as three CSS weights.
svg_aliases <- setNames(lapply(seq_along(families), function(i) {
  list(plain = list(name = families[i], file = font_files[i]))
}), families)
logo <- "assets/brand/pterosaur-simplified.svg"
logo_svg <- grep("<path ", readLines(logo, warn = FALSE), value = TRUE)
logo_ratio <- 1220 / 900
logo_raster <- png::readPNG(rsvg::rsvg_png(logo, width = 480), native = TRUE)
stopifnot(length(logo_svg) == 1L)

u <- function(x) unit(x, "in")
pct <- function(x) sprintf("%.1f%%", x)
label <- function(s, x, y, size = 20, face = "Regular", col = ink, align = "left") {
  grid.text(s, u(x), u(y), just = align,
            gp = gpar(fontfamily = families[[face]], fontsize = size, col = col))
}
text_width <- function(s, size, face) {
  convertWidth(grobWidth(textGrob(s, gp = gpar(fontfamily = families[[face]], fontsize = size))),
               "in", valueOnly = TRUE)
}
rule <- function(y, width) grid.lines(u(c(left, width - left)), u(y), gp = gpar(col = grid_colour))
swatch <- function(x, y, fill, dot = FALSE) {
  gp <- gpar(fill = fill, col = NA)
  if (dot) grid.circle(u(x + .1), u(y), r = u(.075), gp = gp)
  else grid.rect(u(x + .1), u(y), width = u(.20), height = u(.12), gp = gp)
}
field <- function(name, body, y, right, type_scale) {
  size <- 16.75 * type_scale
  label(name, left, y, size, "Bold", support)
  x <- left + text_width(name, size, "Bold") + text_width(" ", size, "Regular")
  line <- ""
  for (word in strsplit(body, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(line)) paste(line, word) else word
    if (nzchar(line) && text_width(candidate, size, "Regular") > right - x) {
      label(line, x, y, size, col = support)
      x <- left
      y <- y - .25 * type_scale
      line <- word
    } else line <- candidate
  }
  label(line, x, y, size, col = support)
  y
}
header <- function(height, title, subtitle, subtitle_top, title_size = 38, type_scale = 1, title_step = .56) {
  # Fixed slots from the canvas top, calibrated against the visible title and subtitle bounds.
  title_y <- height - c(.52, .52 + title_step) * type_scale
  subtitle_y <- height - (subtitle_top + c(0, .35)) * type_scale
  for (i in seq_along(title)) label(title[i], left, title_y[i], title_size * type_scale, "Black")
  for (i in seq_along(subtitle)) label(subtitle[i], left, subtitle_y[i], 21 * type_scale, col = support)
}
footer <- function(source, notes, svg, width, source_y, type_scale = 1) {
  y <- field("Source:", source, source_y, width - left, type_scale)
  y <- field("Notes:", notes, y - .29 * type_scale, width - left, type_scale)
  stopifnot(y - footer_rule_y >= .20)
  rule(footer_rule_y, width)
  if (!svg) grid.raster(logo_raster, u(left + mark_width / 2), u(brand_y),
                        width = u(mark_width), height = u(mark_width / logo_ratio))
  label("THE DATA DECODED", left + mark_width + .14, brand_y, 15 * type_scale)
}
plot_box <- function(p, x1, x2, bottom, top) {
  print(p, vp = viewport(x = u((x1 + x2) / 2), y = u((bottom + top) / 2),
                         width = u(x2 - x1), height = u(top - bottom)))
}
panel_theme <- theme_data_decoded() + theme_void() + theme(
  plot.margin = margin(0, 0, 0, 0),
  plot.background = element_rect(fill = paper, colour = NA),
  panel.background = element_rect(fill = paper, colour = NA)
)
ticks <- seq(0, 100, by = 25)
axis_labels <- function(x1, x2, y, values = ticks, maximum = 100, suffix = "%", size = 16) {
  label(paste0(values, suffix), x1 + (x2 - x1) * values / maximum, y, size,
        col = support, align = "centre")
}
source_line <- "NYPD and Chicago open data, U.S. Census Bureau (2025 ACS B03002)."
selected <- c("Listed shooting suspects", "Any listed homicide charge (18+)")
city_order <- c(ny, chi)
lookup <- function(city_name, measure_name, group_name, value = "share_known_pct") {
  get_value(city_name, measure_name, group_name, value)
}

main_width <- 10.8
main_height <- 9
main <- function(svg = FALSE) {
  resident_segment_colour <- "#77869A"
  grid.newpage()
  header(main_height, c("Combined Black and Hispanic shares exceed 97%",
         "in selected NYC and Chicago police records"),
         c("Combined shares of residents, listed shooting suspects in NYC",
           "and adult murder arrests in Chicago, 2025"), 1.565, title_size = 32, title_step = .55)
  swatch(left, 6.56, resident_segment_colour, dot = TRUE)
  label("Residents", left + .29, 6.56, 19)
  swatch(2.38, 6.56, blue, dot = TRUE)
  label("Listed suspects or adult arrests", 2.67, 6.56, 19)
  x1 <- 3.30
  x2 <- main_width - .77
  bottom <- 2.63
  top <- 6.18
  main_data <- tibble(city = city_order, measure = selected, row = c(.72, .28)) |>
    rowwise() |>
    mutate(population = lookup(city, "Resident population", combined),
           record = lookup(city, measure, combined), n = lookup(city, measure, combined, "known"),
           black = lookup(city, measure, "Black"), hispanic = lookup(city, measure, "Hispanic")) |>
    ungroup()
  panel <- ggplot(main_data) +
    geom_vline(xintercept = ticks, colour = grid_colour, linewidth = .35) +
    geom_segment(aes(x = population, xend = record, y = row, yend = row),
                 linewidth = .86, colour = resident_segment_colour) +
    geom_point(aes(x = population, y = row), colour = resident_segment_colour, size = 4.1) +
    geom_point(aes(x = record, y = row), colour = blue, size = 4.1) +
    coord_cartesian(xlim = c(0,100), ylim = c(0,1), expand = FALSE) + panel_theme
  plot_box(panel, x1, x2, bottom, top)
  row_y <- bottom + (top - bottom) * main_data$row
  to_x <- function(x) x1 + (x2 - x1) * x / 100
  description <- c("Listed shooting suspect", "Adult murder arrest")
  samples <- sprintf("records (n = %d)", main_data$n)
  column_width <- x1 - left - .28
  stopifnot(all(vapply(c(description, samples), text_width, 0, size = 18, face = "Regular") < column_width))
  # Align the visible bounds of the mixed-font text block with the dumbbell.
  label_row <- row_y + .025
  label(main_data$city, left, label_row + .26, 23, "Black")
  label(description, left, label_row - .05, 18, col = support)
  label(samples, left, label_row - .30, 18, col = support)
  label(pct(main_data$population), to_x(main_data$population), row_y + .26, 22, "Bold",
        resident_ink, align = "centre")
  label(pct(main_data$record), to_x(main_data$record), row_y + .26, 22, "Bold", blue, align = "centre")
  label(sprintf("%s Black \u00b7 %s Hispanic", pct(main_data$black), pct(main_data$hispanic)),
        to_x(main_data$record) + .28, row_y - .34, 18, col = blue, align = "right")
  axis_labels(x1, x2, 2.41)
  coverage <- scope$value[scope$check == "NYC incidents with a listed suspect (%)"]
  incidents_with <- scope$value[scope$check == "NYC incidents with a listed suspect"]
  incidents_all <- scope$value[scope$check == "NYC shooting incidents"]
  footer(source_line, sprintf(paste("NYC's dataset lists suspects in %d of %d shootings (%s).",
    "Chicago includes adult arrest records with at least one listed completed-murder charge.",
    "The two cities use different police measures.",
    "Hispanic includes any race. Census Black means non-Hispanic Black alone.",
    "Police categories may differ. Suspects and arrests do not establish guilt."),
    incidents_with, incidents_all, pct(coverage)), svg, main_width, 2.00)
}

demographic_labels <- function(y, size, line_gap = .22) {
  label(c("Black", "Hispanic", "White", "Asian/Pacific", "Other"), left,
        y + c(0, 0, 0, line_gap / 2, 0), size)
  label("Islander", left, y[4] - line_gap / 2, size)
}

detail_width <- 3440 / 300
detail_height <- 18.6
detail <- function(svg = FALSE) {
  grid.newpage()
  # Keep the same text size at a fixed display width after widening the export.
  type_scale <- detail_width / 10
  header(detail_height, c("Victim demographics broadly mirror those of",
         "suspects and arrestees in NYC and Chicago"),
         "Shares of residents, victims and suspect or arrest records, 2025", 1.53,
         title_size = 37.5 / type_scale, type_scale = type_scale, title_step = .535)
  # Vertical dimensions are in inches here so bar thickness and group gaps are independent.
  bar_offset <- .252
  bar_height <- .10 * type_scale
  group_gap <- .40
  group_pitch <- 2 * bar_offset + bar_height + group_gap
  panel_height <- 4.70
  group_y <- (panel_height - 4 * group_pitch) / 2 + (4:0) * group_pitch
  city_tops <- c(14.72, 7.80)
  city_heading_offset <- 1.32
  sample_offset <- .85
  legend_offset <- .43
  axis_offset <- .23
  fills <- c(resident_fill, teal, blue)
  label_colours <- c(resident_ink, teal_ink, blue)
  victim_measures <- c("Shooting victims", "Homicide victims")
  breaks <- seq(0, 80, 20)
  for (i in seq_along(city_order)) {
    city_name <- city_order[i]
    measures <- c("Resident population", victim_measures[i], selected[i])
    legend <- c("Residents", victim_measures[i], c("Listed shooting suspects", "Adult murder arrests")[i])
    top <- city_tops[i]
    bottom <- top - panel_height
    x1 <- 2.06 * type_scale
    x2 <- 8.87 * type_scale
    label(city_name, left, top + city_heading_offset, 23 * type_scale, "Black")
    count_text <- sprintf(c("%s shooting victims \u00b7 %s listed suspect records",
                            "%s homicide victims \u00b7 %s adult murder arrest records")[i],
      lookup(city_name, victim_measures[i], combined, "known"),
      lookup(city_name, selected[i], combined, "known"))
    label(count_text, left, top + sample_offset, 17 * type_scale, col = support)
    for (j in seq_along(legend)) {
      legend_x <- c(left, c(2.18, 4.92) * type_scale)[j]
      swatch(legend_x, top + legend_offset, fills[j])
      label(legend[j], legend_x + .29, top + legend_offset, 17.5 * type_scale)
    }
    marks <- filter(composition, city == city_name, group %in% groups[1:5], measure %in% measures) |>
      mutate(r = match(measure, measures), group_slot = group_y[match(group, groups)],
             y = group_slot + c(bar_offset, 0, -bar_offset)[r], fill = fills[r])
    stopifnot(nrow(marks) == 15L, all(marks$share_known_pct <= 80))
    panel <- ggplot(marks) + geom_vline(xintercept = breaks, colour = grid_colour, linewidth = .34) +
      geom_rect(data = filter(marks, share_known_pct > 0),
        aes(xmin = 0, xmax = share_known_pct, ymin = y - bar_height / 2, ymax = y + bar_height / 2, fill = fill)) +
      scale_fill_identity() +
      coord_cartesian(xlim = c(0,80), ylim = c(0,panel_height), expand = FALSE) + panel_theme
    plot_box(panel, x1, x2, bottom, top)
    demographic_labels(bottom + group_y, 18 * type_scale, line_gap = .22 * type_scale)
    label(pct(marks$share_known_pct), x1 + (x2 - x1) * marks$share_known_pct / 80 + .095,
          bottom + marks$y, 17.5 * type_scale, "Bold", col = label_colours[marks$r])
    axis_labels(x1, x2, bottom - axis_offset, breaks, 80, size = 16 * type_scale)
  }
  rule(mean(c(city_tops[1] - panel_height - axis_offset, city_tops[2] + city_heading_offset)) + .085, detail_width)
  coverage <- scope$value[scope$check == "NYC incidents with a listed suspect (%)"]
  footer(source_line, sprintf(paste("NYC's dataset lists suspects in %s of shootings. Chicago arrests cover adults and may concern earlier incidents.",
    "Victim shares exclude unknown demographics. Hispanic includes any race. Other Census groups are non-Hispanic.",
    "Police classifications may differ. Suspects and arrests do not establish guilt."), pct(coverage)), svg, detail_width, 2.31,
    type_scale = type_scale)
}

rates_width <- 10
rates_height <- 12.5
rates_chart <- function(svg = FALSE) {
  grid.newpage()
  ratio <- sprintf("%.1f", citywide_checks$chicago_to_nyc_rate_ratio)
  header(rates_height, c("Chicago's recorded shooting victimization",
         paste("rate was", ratio, "times New York City's")),
         "Fatal and non-fatal shooting victimizations per 100,000 residents, 2025", 1.56, title_size = 35)
  fills <- c(blue, teal)
  label_colours <- c(blue, teal_ink)
  x1 <- 2.06
  x2 <- 9.01
  bottom <- 2.66
  top <- 7.87
  max_rate <- 200
  breaks <- seq(0, max_rate, 50)
  categories <- groups[1:5]
  bar_offset <- .20
  bar_height <- .20
  marks <- filter(shooting_rates, group %in% categories) |>
    mutate(i = match(city, city_order), y = 6 - match(group, categories) + c(bar_offset, -bar_offset)[i],
           fill = fills[i])
  label("Citywide rates", left, 10.25, 19, "Bold")
  for (i in 1:2) {
    x <- c(left, 4.90)[i]
    totals <- filter(shooting_rates, city == city_order[i], group == "Total")
    label(city_order[i], x, 9.84, 22, "Bold", label_colours[i])
    rate <- sprintf("%.1f", totals$rate_per_100k)
    label(rate, x, 9.34, 40, "Black", label_colours[i])
    label(sprintf("%s recorded victimizations", format(totals$victimizations, big.mark = ",")),
          x, 8.86, 18, col = support)
  }
  rule(8.48, rates_width)
  label("Rates by race and ethnicity", left, 8.16, 20, "Bold")
  top_slot <- 5.5
  stopifnot(all(marks$rate_per_100k <= max_rate))
  panel <- ggplot(marks) + geom_vline(xintercept = breaks, colour = grid_colour, linewidth = .35) +
    geom_rect(aes(xmin = 0, xmax = rate_per_100k, ymin = y - bar_height / 2, ymax = y + bar_height / 2, fill = fill)) +
    scale_fill_identity() +
    coord_cartesian(xlim = c(0,max_rate), ylim = c(.5,top_slot), expand = FALSE) + panel_theme
  plot_box(panel, x1, x2, bottom, top)
  y_inches <- function(y) bottom + (top - bottom) * (y - .5) / (top_slot - .5)
  demographic_labels(y_inches(5:1), 18.5, line_gap = .24)
  label(sprintf("%.1f", marks$rate_per_100k), x1 + (x2 - x1) * marks$rate_per_100k / max_rate + .08,
        y_inches(marks$y), 18.5, "Bold", col = label_colours[marks$i])
  axis_labels(x1, x2, bottom - .22, breaks, max_rate, "")
  footer(source_line, paste("Crude rates use each group's city-proper population. Victims may include nonresidents.",
    "Citywide rates include unknown demographics. Hispanic includes any race.",
    "Other Census groups are non-Hispanic. Some rates use very small counts.",
    "Police classifications and reporting definitions may differ."), svg, rates_width, 2.00)
}

export_chart <- function(name, width, height, draw) {
  plot_dir <- file.path(project, "plots")
  out <- file.path(plot_dir, name)
  temp_png <- tempfile(".render-", tmpdir = plot_dir, fileext = ".png")
  temp_svg <- tempfile(fileext = ".svg")
  temp_subset <- tempfile(".render-", tmpdir = plot_dir, fileext = ".svg")
  on.exit(unlink(c(temp_png, temp_svg, temp_subset)))
  ragg::agg_png(temp_png, width, height, units = "in", res = 300, background = paper)
  draw()
  invisible(dev.off())

  svglite::svglite(temp_svg, width, height, bg = paper, user_fonts = svg_aliases)
  draw(TRUE)
  invisible(dev.off())
  svg <- paste(readLines(temp_svg, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  svg <- gsub("font-weight: (bold|900);", "", svg)
  for (face in names(weights)) {
    alias <- paste0('font-family: "', families[[face]], '";')
    stopifnot(grepl(alias, svg, fixed = TRUE))
    svg <- gsub(alias, sprintf('font-family: "Lato"; font-weight: %d;', weights[[face]]), svg, fixed = TRUE)
  }
  mark_height <- mark_width / logo_ratio
  mark <- sprintf('<svg x="%.3f" y="%.3f" width="%.3f" height="%.3f" viewBox="20 180 1220 900">%s</svg>',
                  left * 72, (height - brand_y - mark_height / 2) * 72,
                  mark_width * 72, mark_height * 72, trimws(logo_svg))
  license <- paste(readLines("assets/fonts/lato/Lato-OFL.txt", warn = FALSE), collapse = "\n")
  svg <- sub("</svg>", paste0(mark, "\n<metadata><![CDATA[\n", license, "\n]]></metadata>\n</svg>"),
             svg, fixed = TRUE)
  # The optimizer replaces the first style block. Retain svglite's drawing CSS.
  svg <- sub("(<svg\\b[^>]*>)", '\\1\n<style type="text/css"><![CDATA[]]></style>', svg, perl = TRUE)
  writeLines(svg, temp_svg, useBytes = TRUE)
  optimizer <- "visuals/2026-10-eu-youth-unemployment/optimize-svg-fonts.py"
  python <- Sys.getenv("TDD_SVG_PYTHON", "python")
  status <- system2(python, shQuote(c(optimizer, temp_svg, temp_subset)))
  stopifnot(status == 0L, file.rename(temp_png, paste0(out, ".png")),
            file.rename(temp_subset, paste0(out, ".svg")))
}

export_chart("shooting-victimization-rates", rates_width, rates_height, rates_chart)
export_chart("demographic-breakdown", detail_width, detail_height, detail)
export_chart("population-and-police-records", main_width, main_height, main)
