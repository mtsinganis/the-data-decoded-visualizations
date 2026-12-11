# Final chart rendering. Source through analysis.R.
library(sf)
source(file.path(project, "chart-frame.R"), encoding = "UTF-8")

short_country <- c("United Arab Emirates" = "UAE", "United Kingdom" = "UK", "United States" = "US")
short_query <- c("US dollar to rupiah exchange rate" = "US dollar–rupiah rate")
countries <- country_results |>
  mutate(display_country = recode(country, !!!short_country),
         display_term = recode(non_cup_translation, !!!short_query),
         display_term = if_else(non_cup_topic %in% c("Winter Olympics", "Google Gemini", "Pension"),
                                non_cup_topic, display_term),
         display_term = if_else(non_cup_topic == "Men’s T20 Cricket World Cup",
                                "T20 Cricket World Cup", display_term),
         display_term = coalesce(display_term, "Unavailable"))
region_order <- c("Africa", "Americas", "Asia", "Europe", "Oceania")
stopifnot(setequal(countries$region, region_order))

rank_colors <- c("Rank 1" = blue, "Ranks 2–5" = "#6A8AF5", "Ranks 6–10" = "#B2C1FB")
rank_map_colors <- c(rank_colors, "Outside top 10" = "#82909D", "No comparable list" = no_data)
# Map units avoid assigning national observations to separately coded territories.
# The Natural Earth recommended ISO field covers exceptions such as Norway and France.
earth <- rnaturalearth::ne_countries(scale = 50, type = "map_units", returnclass = "sf") |>
  filter(iso_a2_eh != "AQ") |>
  select(iso2 = iso_a2_eh, map_iso3 = iso_a3_eh)
geo_check <- earth |> st_drop_geometry() |> distinct(iso2, map_iso3) |>
  inner_join(select(countries, iso2, iso3), by = "iso2", relationship = "one-to-one")
stopifnot(nrow(geo_check) == denominator, identical(geo_check$map_iso3, geo_check$iso3))
earth <- earth |>
  left_join(select(countries, iso2, cup_band), by = "iso2", relationship = "many-to-one") |>
  mutate(cup_band = coalesce(cup_band, "No comparable list"))
equal_earth <- st_crs(8857)
world_geo <- st_transform(earth, equal_earth)
world_geo <- st_simplify(world_geo, dTolerance = 6500, preserveTopology = TRUE)

# Preserve the area-level ranking attributes when the inset crops a map unit.
st_agr(earth) <- "constant"
# Crop inset geometry before export so the vector contains only paths in view.
europe_bounds <- c(xmin = 2630000, ymin = 1380000, xmax = 6330000, ymax = 5490000)
europe_neighbors <- c("IS", "NO", "GB", "IE", "PT", "ES", "FR", "BE", "NL", "LU",
                      "DE", "CH", "AT", "DK", "SE", "FI", "EE", "LV", "LT", "PL",
                      "CZ", "SK", "HU", "UA", "RO", "BG", "GR", "AL", "BA", "ME",
                      "RS", "XK", "HR", "SI", "IT", "BY", "RU", "TR", "MD", "MA",
                      "DZ", "TN", "MT", "CY", "MK", "SM", "VA", "AD", "LI", "MC",
                      "FO", "JE", "GG", "IM", "GI")
europe_geo <- earth |> filter(iso2 %in% europe_neighbors) |> st_transform(3035) |>
  st_make_valid() |> st_crop(europe_bounds) |> st_simplify(dTolerance = 3600, preserveTopology = TRUE)

project_xy <- function(lon, lat) {
  coords <- st_as_sf(tibble(lon, lat), coords = c("lon", "lat"), crs = 4326)
  st_coordinates(st_transform(coords, equal_earth))
}
map_plot <- function(field, fills, europe = FALSE) {
  if (europe) {
    map <- europe_geo
    coord <- coord_sf(crs = st_crs(3035), xlim = europe_bounds[c("xmin", "xmax")],
                      ylim = europe_bounds[c("ymin", "ymax")], expand = FALSE, datum = NA)
  } else {
    map <- world_geo
    coord <- coord_sf(crs = equal_earth, xlim = c(-17255000, 17255000),
                      ylim = c(-7150000, 8550000), expand = FALSE, datum = NA)
  }
  plot <- ggplot(map) + geom_sf(aes(fill = .data[[field]]), colour = "#FFFFFF", linewidth = .14) +
    scale_fill_manual(values = fills, guide = "none") + coord + panel_theme
  plot
}

# Validate named map units independently of their visual prominence.
geo_codes <- earth |> st_drop_geometry() |> distinct(iso2, map_iso3)
stopifnot(all(c("MA", "EH", "HK", "TW", "PS", "SG") %in% geo_codes$iso2),
          !any(earth$iso2 == "EH" & earth$cup_band != "No comparable list"))
points_small <- tibble(iso2 = c("HK", "TW", "PS", "SG", "LU", "QA"),
                       lon = c(114.15, 120.95, 35.23, 103.82, 6.13, 51.22),
                       lat = c(22.31, 23.65, 31.91, 1.35, 49.61, 25.28))
coords <- project_xy(points_small$lon, points_small$lat)
points_small$x <- coords[, 1]
points_small$y <- coords[, 2]
stopifnot(all(points_small$iso2 %in% countries$iso2))

map_height2 <- 8.55
trend_note <- "Search surges rather than total volume. Japan’s reporting period ended three days earlier."
world_map2 <- function(svg = FALSE) {
  grid.newpage()
  header(map_height2, c("The World Cup dominated", "Google search trends in 2026"),
         c("The men’s FIFA World Cup ranked first in 41 of 57",
           "countries and territories with comparable data."))
  fill <- rank_map_colors
  legend <- setNames(fill, c("Ranked first", "Ranks 2–5", "Ranks 6–10", "Outside top 10", "No comparable data"))
  legend_items(legend, left, 6.27, size = 14, gap = .18)
  dots <- left_join(points_small, select(countries, iso2, cup_band), by = "iso2")
  plot <- map_plot("cup_band", fill) +
    geom_point(data = dots, aes(x, y, fill = cup_band), shape = 21, colour = "#FFFFFF",
               size = 1.75, stroke = .25, inherit.aes = FALSE)
  place_plot(plot, .26, chart_width - .26, 2.52, 6.10)
  place_plot(map_plot("cup_band", fill, europe = TRUE), .39, 2.58, 1.79, 3.27)
  label("Europe detail", .43, 3.36, 13, "Bold", support)
  label("The World Cup appeared in 91% of top 10 lists", 2.66, 2.47, 17, "Bold")
  label("Gold prices led in India; the men’s T20 Cricket World Cup led in Pakistan.",
        2.66, 2.15, 12.7, color = support)
  footer("General FIFA World Cup search topic. Ranks reflect search surges rather than total volume. Japan’s cutoff was Nov 20.",
         svg, " · Natural Earth", y = 1.47)
}

bars2 <- topics |> filter(countries >= 6L) |>
  arrange(desc(countries), desc(rank_1), desc(ranks_2_5), topic) |>
  mutate(row = rev(seq_len(n())))
bar_height2 <- 10.05
bars_chart2 <- function(svg = FALSE) {
  grid.newpage()
  header(bar_height2, c("The most widespread", "Google search trends of 2026"),
         c("Countries and territories where each topic made Google’s",
           "general top 10, out of 57 comparable locations"))
  x0 <- 3.32
  x1 <- 7.92
  y1 <- 7.35
  dy <- .405
  y0 <- y1 - dy * nrow(bars2)
  max_x <- 54
  marks <- bars2 |> pivot_longer(c(rank_1, ranks_2_5, ranks_6_10), names_to = "band", values_to = "n") |>
    mutate(band = factor(band, levels = c("rank_1", "ranks_2_5", "ranks_6_10"))) |>
    arrange(row, band) |> group_by(row) |> mutate(end = cumsum(n), start = end - n) |>
    ungroup() |> filter(n > 0)
  stopifnot(all(tapply(marks$n, marks$topic, sum)[bars2$topic] == bars2$countries))
  legend_items(rank_colors, x0, 7.72, size = 14)
  plot <- ggplot(marks) +
    geom_rect(aes(xmin = start, xmax = end, ymin = row - .29, ymax = row + .29, fill = band)) +
    scale_fill_manual(values = unname(rank_colors), guide = "none") +
    scale_x_continuous(limits = c(0, max_x), expand = c(0, 0)) +
    scale_y_continuous(limits = c(.5, nrow(bars2) + .5), expand = c(0, 0)) + panel_theme
  place_plot(plot, x0, x1, y0, y1)
  for (i in seq_len(nrow(bars2))) {
    b <- bars2[i, ]
    y <- y0 + dy * (b$row - .5)
    stopifnot(label_width(b$topic, 15) < x0 - left - .08)
    label(b$topic, left, y, 15, if (b$topic == world_cup) "Bold" else "Regular")
    label(b$countries, x0 + b$countries / max_x * (x1 - x0) + .10, y, 16, "Bold")
    if (b$topic == world_cup) label(b$rank_1, x0 + 20.5 / max_x * (x1 - x0), y, 15, "Bold", paper, "center")
  }
  label("Claude or Gemini appeared in 31 of 57 lists. Both appeared in 10.", left, y0 - .19, 16, "Bold")
  footer("Search surges rather than total volume. Each place counts once per topic at its best rank. Japan’s cutoff was Nov 20.",
         svg, y = 1.43)
}

grid_data <- countries |>
  mutate(display_term = recode(display_term, "Fuel Pass 2026" = "Fuel subsidy (Fuel Pass)",
                               "Power outage schedule" = "Power outage schedule",
                               "Sadeed platform" = "Sadeed platform",
                               "SIR TV" = "SIR TV streaming app"))
flags <- setNames(lapply(grid_data$iso2, function(code) {
  path <- file.path(project, "data", "flags", paste0(tolower(code), ".svg"))
  png::readPNG(rsvg::rsvg_png(path, width = 96, height = 72), native = TRUE)
}), grid_data$iso2)
grid_regions <- region_order
grid_layout <- function(svg = FALSE, regions = region_order, panel = NULL) {
  rows <- grid_data |> filter(region %in% regions) |> arrange(country)
  n_columns <- if (is.null(panel)) 3L else 2L
  term_size <- if (is.null(panel)) 15.6 else 18
  pitch <- .64
  section <- .37
  grid_top <- if (is.null(panel)) 2.53 else 2.81
  h <- if (is.null(panel)) grid_height(regions) else split_height
  grid.newpage()
  header(h, c("What the world Googled", "beyond the World Cup"),
         c("Highest-ranked Google trends in 57 places in 2026",
           "after removing FIFA World Cup-related searches"))
  y <- h - 2.05
  label("Removing FIFA World Cup searches revealed 33 distinct leading topics.", left, y, 16, "Bold")
  if (!is.null(panel)) label(panel, left, y - .31, 15, "Bold")
  gap <- .19
  w <- (chart_width - 2 * left - (n_columns - 1) * gap) / n_columns
  y <- h - grid_top
  for (region_name in regions) {
    members <- filter(rows, region == region_name)
    label(region_name, left, y, 16, "Black")
    y <- y - section
    for (i in seq_len(nrow(members))) {
      item <- members[i, ]
      x <- left + ((i - 1) %% n_columns) * (w + gap)
      grid.raster(flags[[item$iso2]], inch(x + .14), inch(y), inch(.28), inch(.21))
      label(item$country, x + .35, y, 13.5, "Bold")
      label(paste0("#", item$non_cup_rank), x + w - .04, y, 12, color = support, align = "right")
      stopifnot(label_width(item$country, 13.5, "Bold") + .65 < w)
      words <- wrap_text(item$display_term, term_size, w)
      stopifnot(length(words) <= 2L)
      for (j in seq_along(words)) label(words[j], x, y - .23 - (j - 1) * .20, term_size)
      if (i %% n_columns == 0L || i == nrow(members)) y <- y - pitch
    }
  }
  notes <- "Ranks are from Google’s original lists and reflect search surges rather than volume."
  if ("Asia" %in% regions) notes <- paste(notes, "Japan’s cutoff was Nov 20.")
  footer(notes, svg, " · flag-icons", y = 1.39)
}
grid_height <- function(regions, columns = 3L) {
  sum(ceiling(table(filter(grid_data, region %in% regions)$region) / columns)) * .64 +
    length(regions) * .37 + 1.55 + if (columns == 2L) 2.81 else 2.53
}
regions_eao <- c("Africa", "Europe", "Oceania")
regions_aa <- c("Americas", "Asia")
split_height <- max(grid_height(regions_eao, 2), grid_height(regions_aa, 2))
stopifnot(length(intersect(regions_eao, regions_aa)) == 0L,
          setequal(c(regions_eao, regions_aa), region_order))

heat_topics <- filter(bars2, countries >= 7L)$topic
heat_cols <- length(heat_topics)
heat_regions <- grid_data |> mutate(region = factor(region, levels = region_order)) |> arrange(region, country)
dy_heat <- .25
region_gap <- .20
heat_height <- 3.16 + nrow(heat_regions) * dy_heat + length(region_order) * region_gap + 1.62
heat <- expand_grid(iso2 = heat_regions$iso2, topic = heat_topics) |>
  left_join(rankings |> filter(harmonized_topic %in% heat_topics) |>
              first_per_group(iso2, harmonized_topic) |> transmute(iso2, topic = harmonized_topic, rank),
            by = c("iso2", "topic"), relationship = "many-to-one")
stopifnot(nrow(heat) == 57L * heat_cols,
          all(as.integer(table(factor(heat$topic[!is.na(heat$rank)], levels = heat_topics))) ==
                topics$countries[match(heat_topics, topics$topic)]))
heatmap2 <- function(svg = FALSE) {
  grid.newpage()
  header(heat_height, c("Where Google’s leading", "search trends appeared"),
         c("Original ranks for 12 recurring topics in 57 general",
           "top 10 trending lists in 2026"))
  fills <- c(rank_colors, "Outside top 10" = no_data)
  legend_items(fills, left, heat_height - 2.11, size = 14)
  x0 <- 1.84
  dx <- (chart_width - left - x0) / heat_cols
  title_y <- heat_height - 2.57
  for (j in seq_along(heat_topics)) {
    headers <- c("FIFA World Cup" = "FIFA\nWorld\nCup", "Winter Olympics" = "Winter\nGames",
                 "Google Gemini" = "Gemini", "Grand Theft Auto VI" = "GTA VI",
                 "Hantavirus" = "Hanta-\nvirus", "Dolly Parton" = "Dolly\nParton",
                 "Heat wave" = "Heat\nwave", "Iran War" = "Iran\nWar", "67 meme" = "67\nmeme")
    name <- recode(heat_topics[j], !!!headers)
    words <- strsplit(name, "\n", fixed = TRUE)[[1]]
    for (k in seq_along(words)) label(words[k], x0 + (j - .5) * dx, title_y - .14 * (k - 1), 9.6, "Bold", align = "center")
  }
  y <- heat_height - 3.16
  for (region_name in region_order) {
    label(region_name, left, y + .025, 11.8, "Black")
    y <- y - region_gap
    for (i in which(heat_regions$region == region_name)) {
      loc <- heat_regions[i, ]
      label(loc$display_country, left, y, 11.8)
      vals <- heat$rank[heat$iso2 == loc$iso2]
      for (j in seq_along(vals)) {
        r <- vals[j]
        x <- x0 + (j - .5) * dx
        fill <- if (is.na(r)) no_data else unname(rank_colors[as.character(rank_band(r))])
        grid.rect(inch(x), inch(y), inch(dx - .023), inch(dy_heat - .025), gp = gpar(fill = fill, col = NA))
        if (!is.na(r)) label(r, x, y, 11, "Bold", if (r == 1) paper else ink, "center")
      }
      y <- y - dy_heat
    }
  }
  footer("Blank cells mean outside the published top 10. Ranks measure search surges rather than volume. Japan ended three days earlier.",
         svg, y = 1.41)
}

export_chart("world-cup-rank-bands-v2", map_height2, world_map2)
export_chart("top-trends-rank-bands-v2", bar_height2, bars_chart2)
export_chart("beyond-world-cup-grid-minimal-v2", grid_height(region_order), grid_layout)
export_chart("top-trends-country-heatmap-v2", heat_height, heatmap2)

export_chart("beyond-world-cup-grid-africa-europe-oceania-v2", split_height,
             function(svg) grid_layout(svg, regions = regions_eao, panel = "Part 1 of 2 · Africa, Europe & Oceania · 28 of 57 places"))
export_chart("beyond-world-cup-grid-americas-asia-v2", split_height,
             function(svg) grid_layout(svg, regions = regions_aa, panel = "Part 2 of 2 · Americas & Asia · 29 of 57 places"))
