# Run from the repository root. The archived inputs make the draft reproducible offline.
required <- c("ggplot2", "grid", "readr", "dplyr", "tidyr", "jsonlite",
              "ragg", "svglite", "systemfonts", "rsvg", "png", "magick", "base64enc")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) stop("Install R packages: ", paste(missing, collapse = ", "))
suppressPackageStartupMessages({
  library(ggplot2)
  library(grid)
  library(readr)
  library(dplyr)
  library(tidyr)
})

slug <- "foreign-citizenship-prisons-europe"
project <- file.path("visuals", paste0("2026-11-", slug))
data_dir <- file.path(project, "data")
source("R/theme_data_decoded.R")

# JSON-stat arrays are zero-indexed, with the last dimension varying fastest.
read_eurostat <- function(path) {
  json <- jsonlite::fromJSON(path, simplifyVector = FALSE)
  categories <- lapply(json$id, function(id) {
    index <- unlist(json$dimension[[id]]$category$index)
    names(index)[order(index)]
  })
  names(categories) <- unlist(json$id)
  cells <- do.call(expand.grid, c(rev(categories), KEEP.OUT.ATTRS = FALSE,
                                 stringsAsFactors = FALSE))
  unpack <- function(field) {
    field <- unlist(field)
    if (!length(field)) return(rep(NA, nrow(cells)))
    if (is.null(names(field))) {
      length(field) <- nrow(cells)
      return(field)
    }
    unname(field[as.character(seq_len(nrow(cells)) - 1L)])
  }
  cells$value <- as.numeric(unpack(json$value))
  cells$flag <- as.character(unpack(json$status))
  cells
}

country_code <- function(geo) recode(geo, EL = "GR", UK = "GB")
resident_source <- read_eurostat(file.path(data_dir, "eurostat-migr-pop1ctz-2024-2025.json"))
residents <- resident_source |>
  filter(freq == "A", unit == "NR", age == "TOTAL", sex == "T", geo != "EU27_2020") |>
  transmute(iso2 = country_code(geo), resident_geo = geo, time, citizen, value, flag) |>
  pivot_wider(names_from = citizen, values_from = c(value, flag)) |>
  transmute(
    iso2, resident_geo, resident_date = as.Date(paste0(time, "-01-01")),
    resident_total = value_TOTAL,
    resident_national = value_NAT,
    resident_foreign_or_stateless = value_FOR_STLS,
    resident_stateless = value_STLS,
    resident_recognised_non_citizen = value_RNC,
    resident_other = value_OTH,
    resident_unknown = value_UNK,
    resident_foreign_eu = value_EU27_2020_FOR,
    resident_foreign_non_eu = value_NEU27_2020_FOR,
    resident_flag_total = flag_TOTAL, resident_flag_national = flag_NAT,
    resident_flag_foreign_or_stateless = flag_FOR_STLS, resident_flag_stateless = flag_STLS,
    resident_flag_recognised_non_citizen = flag_RNC, resident_flag_other = flag_OTH,
    resident_flag_unknown = flag_UNK, resident_flag_foreign_eu = flag_EU27_2020_FOR,
    resident_flag_foreign_non_eu = flag_NEU27_2020_FOR
  ) |>
  mutate(
    # Positive STLS, RNC and OTH counts are nested in FOR_STLS in this extract.
    # A missing detail cell leaves the source aggregate intact and remains missing in the CSV.
    resident_foreign = resident_foreign_or_stateless - coalesce(resident_stateless, 0) -
      coalesce(resident_recognised_non_citizen, 0) - coalesce(resident_other, 0),
    resident_known = resident_national + resident_foreign,
    resident_reconciliation = resident_total - resident_national -
      resident_foreign_or_stateless - resident_unknown,
    resident_excluded = resident_total - resident_known,
    resident_share_pct = 100 * resident_foreign / resident_known
  )
stopifnot(!anyDuplicated(residents[c("iso2", "resident_date")]),
          all(residents$resident_reconciliation == 0, na.rm = TRUE),
          all(residents$resident_foreign >= 0, na.rm = TRUE),
          all(residents$resident_excluded >= 0, na.rm = TRUE))

space_source <- read_csv(file.path(data_dir, "space-i-2025-tables-12-13.csv"),
                         col_types = cols(.default = col_character()), na = character())
space <- space_source |>
  transmute(
    iso2, jurisdiction, prison_date = as.Date(prison_date),
    prison_total = as.integer(total_3b),
    prison_national_reported = as.integer(na_if(national_12a, "NA")),
    prison_foreign_reported = as.integer(na_if(foreign_12d, "NA")),
    prison_unknown_other_reported = as.integer(na_if(na_if(unknown_other_12i, "NA"), "NAP")),
    prison_unknown_other_source_cell = unknown_other_12i,
    prison_published_foreign_pct = as.numeric(na_if(published_foreign_pct_13d, "***"))
  )
verified <- filter(space, !is.na(prison_published_foreign_pct))
stopifnot(all(abs(100 * verified$prison_foreign_reported / verified$prison_total -
                    verified$prison_published_foreign_pct) <= 0.05 + 1e-8))

# Check the publisher's whole-Spain roll-up against its two reporting rows.
spain <- filter(space, iso2 == "ES")
counts <- c("prison_total", "prison_national_reported", "prison_foreign_reported",
            "prison_unknown_other_reported")
stopifnot(n_distinct(spain$prison_date) == 1L,
          all(colSums(spain[-1, counts]) == unlist(spain[1, counts])))
space_national <- space |>
  filter(!iso2 %in% c("GB", "BA", "ES") | jurisdiction %in% c("BH: BiH (total)", "Spain (total)"))

eurostat_source <- read_eurostat(file.path(data_dir, "eurostat-crim-pris-ctz-2024.json"))
eurostat <- eurostat_source |>
  filter(freq == "A", unit == "NR", time == "2024") |>
  transmute(iso2 = country_code(geo), citizen, value, flag) |>
  pivot_wider(names_from = citizen, values_from = c(value, flag)) |>
  transmute(
    iso2, eurostat_prison_total = value_TOTAL, eurostat_prison_national = value_NAT,
    eurostat_prison_foreign = value_FOR,
    eurostat_prison_flag_total = flag_TOTAL, eurostat_prison_flag_national = flag_NAT,
    eurostat_prison_flag_foreign = flag_FOR,
    eurostat_prison_date = case_when(
      iso2 == "DK" ~ "2024-09-01", iso2 == "SE" ~ "2024-10-01",
      iso2 == "CH" ~ "31 January of following year per Eurostat metadata",
      iso2 == "DE" ~ "30 November and 31 March per Eurostat metadata",
      iso2 == "NO" ~ "2024-01-01",
      iso2 == "SI" ~ "31 January per Eurostat metadata",
      is.na(eurostat_prison_total) ~ NA_character_,
      TRUE ~ "2024-12-31"
    )
  )
stopifnot(!anyDuplicated(space_national$iso2), !anyDuplicated(eurostat$iso2))

decisions <- read_csv(file.path(data_dir, "coverage-decisions.csv"),
                       col_types = cols(.default = col_character()))
res24 <- filter(residents, resident_date == as.Date("2024-01-01"))
res25 <- filter(residents, resident_date == as.Date("2025-01-01"))
coverage <- decisions |>
  left_join(select(space_national, iso2, space_prison_date = prison_date,
                   space_prison_total = prison_total, space_prison_national = prison_national_reported,
                   space_prison_foreign = prison_foreign_reported), by = "iso2") |>
  left_join(eurostat, by = "iso2") |>
  left_join(select(res24, iso2, resident_known_2024 = resident_known), by = "iso2") |>
  left_join(select(res25, iso2, resident_known_2025 = resident_known), by = "iso2") |>
  mutate(
    space_decision = case_when(
      !is.na(space_exclusion) ~ space_exclusion,
      is.na(resident_known_2025) ~ "Eurostat lacks matched 2025 resident citizenship counts",
      is.na(space_prison_national) | is.na(space_prison_foreign) ~ "Prison citizenship counts unavailable",
      TRUE ~ "Included"
    ),
    eurostat_decision = case_when(
      !is.na(eurostat_exclusion) ~ eurostat_exclusion,
      is.na(eurostat_prison_national) | is.na(eurostat_prison_foreign) ~ "Prison citizenship counts unavailable",
      is.na(resident_known_2024) ~ "Eurostat lacks matched 2024 resident citizenship counts",
      TRUE ~ "Eligible"
    ),
    eurostat_prison_unallocated = eurostat_prison_total - eurostat_prison_national -
      eurostat_prison_foreign
  ) |>
  select(-space_exclusion, -eurostat_exclusion)

chart <- coverage |>
  filter(space_decision == "Included") |>
  select(iso2, country, prison_scope_note = space_note) |>
  inner_join(res25, by = "iso2") |>
  inner_join(space_national, by = "iso2") |>
  mutate(
    prison_source = "Council of Europe SPACE I 2025, Table 12",
    resident_source = "Eurostat migr_pop1ctz",
    prison_note_unknown_inside_foreign = if_else(iso2 == "FI", 12L, NA_integer_),
    prison_note_stateless_inside_foreign = if_else(iso2 == "FI", 5L, NA_integer_),
    prison_foreign = prison_foreign_reported -
      coalesce(prison_note_unknown_inside_foreign, 0L) -
      coalesce(prison_note_stateless_inside_foreign, 0L),
    prison_known = prison_national_reported + prison_foreign,
    prison_excluded_or_residual = prison_total - prison_known,
    prison_count_reconciliation = prison_total - prison_national_reported -
      prison_foreign_reported - coalesce(prison_unknown_other_reported, 0L),
    prison_share_pct = 100 * prison_foreign / prison_known,
    gap_pp = prison_share_pct - resident_share_pct,
    citizenship_material = 100 * abs(prison_excluded_or_residual) / prison_total >= 1 |
      100 * resident_excluded / resident_total >= 1,
    prison_citizenship_note = case_when(
      iso2 == "FI" ~ "Table 12 note separates 12 unknown and 5 stateless people from the foreign count",
      iso2 == "EE" ~ "376 unclassified in Table 12 despite a zero in 12I",
      iso2 %in% c("HR", "LU", "PL") ~ "A small 12I count overlaps the classified counts. Its allocation is unavailable.",
      iso2 == "IE" ~ "Classified counts exceed stock by two. Used the sum of classified counts.",
      TRUE ~ NA_character_
    )
  ) |>
  arrange(desc(gap_pp), iso2) |>
  select(iso2, country, resident_geo, jurisdiction, resident_source, prison_source,
         resident_date, prison_date, resident_share_pct, prison_share_pct, gap_pp,
         citizenship_material, everything())
stopifnot(nrow(chart) == sum(coverage$space_decision == "Included"),
          !anyDuplicated(chart$iso2), all(is.finite(chart$gap_pp)), any(chart$gap_pp < 0),
          all(diff(chart$gap_pp) <= 0),
          all(chart$resident_share_pct >= 0 & chart$resident_share_pct <= 100),
          all(chart$prison_share_pct >= 0 & chart$prison_share_pct <= 100),
          all(chart$prison_count_reconciliation >= 0 |
                abs(chart$prison_count_reconciliation) / chart$prison_total < .002),
          chart$prison_foreign[chart$iso2 == "CH"] == 5069,
          chart$prison_known[chart$iso2 == "EE"] == 1261,
          chart$prison_foreign[chart$iso2 == "FI"] == 734)
write_csv(coverage, file.path(data_dir, "coverage.csv"), na = "")
write_csv(chart, file.path(data_dir, "chart-data.csv"), na = "")

cat(sprintf("SPACE I plot: %d countries. Eurostat common-year comparison: %d eligible countries.\n",
            nrow(chart), sum(coverage$eurostat_decision == "Eligible")))

# The bar panel uses a positive percentage scale. Names, flags and the frame
# are drawn in fixed physical columns so both devices use the same layout.
font_dir <- "assets/fonts/lato"
font_paths <- setNames(file.path(font_dir, paste0("Lato-", c("Regular", "Bold", "Black"), ".ttf")),
                       c("400", "700", "900"))
italic_path <- file.path(font_dir, "Lato-Italic.ttf")
regular <- "TDD Lato Regular"
bold <- "TDD Lato Bold"
black <- "TDD Lato Black"
systemfonts::register_font(regular, plain = font_paths[[1]], italic = italic_path)
systemfonts::register_font(bold, plain = font_paths[[2]])
systemfonts::register_font(black, plain = font_paths[[3]],
  features = systemfonts::font_feature(ligatures = NULL, liga = 0, clig = 0,
                                      dlig = 0, hlig = 0, calt = 0))

paper <- "#FFFFFF"
ink <- "#172033"
support <- "#666666"
warm_grey <- "#B2A69B"
blue <- "#2455FF"
bar_colours <- c("People in prison" = blue, "Residents" = warm_grey)
label_colours <- c("Residents" = "#514840", "People in prison" = blue)
gap_colours <- c(Positive = "#347D77", Negative = "#A34D45")
footnotes <- c(
  "\u00b9 Prison shares exclude people recorded under unknown or other citizenship.",
  "\u00b2 Latvia: resident share excludes recognised non-citizens. Prison figures do not identify this group separately.",
  "\u00b3 Estonia's prison share excludes 376 people absent from the citizenship breakdown."
)
chart <- mutate(chart, row = rev(row_number()), marker = case_when(
  iso2 %in% c("BE", "NL") ~ "\u00b9", iso2 == "LV" ~ "\u00b2",
  iso2 == "EE" ~ "\u00b3", TRUE ~ ""
), display_name = paste0(country, marker))
layout_scale <- 1.05
font_scale <- layout_scale * 1.15
make_plot <- function(bars, label_size, bar_half, y_limits, x_limits, ticks) ggplot(bars) +
  geom_vline(xintercept = ticks[ticks != 0], colour = "#EEECE9", linewidth = .35) +
  geom_rect(aes(xmin = pmin(0, value), xmax = pmax(0, value),
                ymin = y - bar_half, ymax = y + bar_half, fill = group)) +
  geom_text(aes(x = label_x, y = y, label = label, colour = group, hjust = label_just),
            family = regular, size = label_size / ggplot2::.pt) +
  scale_fill_manual(values = c(bar_colours, gap_colours)) +
  scale_colour_manual(values = c(label_colours, gap_colours)) +
  scale_x_continuous(limits = x_limits, expand = c(0, 0)) +
  scale_y_continuous(limits = y_limits, expand = c(0, 0)) +
  theme_data_decoded() +
  theme(axis.text = element_blank(), axis.title = element_blank(), axis.ticks = element_blank(),
        panel.grid = element_blank(), legend.position = "none", plot.margin = margin(0, 0, 0, 0),
        panel.background = element_rect(fill = paper, colour = NA))

read_flag <- function(iso2) {
  name <- tolower(iso2)
  local_svg <- file.path(data_dir, "flags", paste0(name, ".svg"))
  if (file.exists(local_svg)) {
    svg <- paste(readLines(local_svg, warn = FALSE), collapse = "\n")
    svg <- sub(">", paste0('><defs><clipPath id="round-flag"><circle cx="256" cy="256" ',
                          'r="256"/></clipPath></defs><g clip-path="url(#round-flag)">'), svg)
    svg <- sub("</svg>", "</g></svg>", svg, fixed = TRUE)
    return(png::readPNG(rsvg::rsvg_png(charToRaw(svg), width = 144, height = 144), native = TRUE))
  }
  path <- file.path("visuals/2025-12-import-flags-ggplot/data/country_flags/round", paste0(name, ".png"))
  flag <- magick::image_resize(magick::image_read(path), "144x144")
  png::readPNG(magick::image_write(flag, format = "png"), native = TRUE)
}
flags <- setNames(lapply(chart$iso2, read_flag), chart$iso2)
logo_path <- "assets/brand/pterosaur-simplified.svg"
logo_ratio <- 1220 / 900
logo <- png::readPNG(rsvg::rsvg_png(logo_path, width = 360,
                                   height = round(360 / logo_ratio)), native = TRUE)

text_gp <- function(size, family = regular, colour = support, ...) {
  gpar(fontfamily = family, fontsize = font_scale * size, col = colour, ...)
}
inches <- function(x) unit(x, "in")
text_width <- function(text, gp) {
  convertWidth(grobWidth(textGrob(text, gp = gp)), "in", valueOnly = TRUE)
}
wrap_lines <- function(text, available_width, gp) {
  lines <- character()
  current <- ""
  for (word in strsplit(text, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(current)) paste(current, word) else word
    if (nzchar(current) && text_width(candidate, gp) > available_width) {
      lines <- c(lines, current)
      current <- word
    } else {
      current <- candidate
    }
  }
  c(lines, current)
}
draw_field <- function(label, content, top, left, right, size = 14.5, leading = .235) {
  label_gp <- text_gp(size, bold)
  body_gp <- text_gp(size)
  offset <- text_width(label, label_gp) + text_width(" ", body_gp)
  # First line has less room because the field label owns its own space.
  paragraphs <- strsplit(content, "\n", fixed = TRUE)[[1]]
  words <- strsplit(paragraphs[1], " ", fixed = TRUE)[[1]]
  first_width <- right - left - offset
  first_end <- max(which(vapply(seq_along(words), function(end) {
    text_width(paste(words[seq_len(end)], collapse = " "), body_gp) <= first_width
  }, logical(1))))
  lines <- paste(words[seq_len(first_end)], collapse = " ")
  if (first_end < length(words)) {
    lines <- c(lines, wrap_lines(paste(words[(first_end + 1L):length(words)], collapse = " "),
                                right - left, body_gp))
  }
  for (paragraph in paragraphs[-1L]) {
    lines <- c(lines, wrap_lines(paragraph, right - left, body_gp))
  }
  grid.text(label, inches(left), inches(top), just = c("left", "top"), gp = label_gp)
  grid.text(lines, inches(left + c(offset, rep(0, length(lines) - 1L))),
            inches(top - (seq_along(lines) - 1L) * leading),
            just = c("left", "top"), gp = body_gp)
  top - length(lines) * leading
}

draw_chart <- function(width, height, variant) {
  prison_only <- variant == "prison-only"
  gap_chart <- variant == "gap"
  countries <- chart
  if (prison_only) {
    countries <- countries |>
      arrange(desc(prison_share_pct), country) |>
      mutate(row = rev(row_number()))
  }
  name_size <- 20.5
  label_size <- name_size * .83
  y_limits <- c(.5, .5 + nrow(countries) * 1.01)
  x_limits <- if (gap_chart) c(-10.5, 54) else c(0, 105)
  ticks <- if (gap_chart) seq(-10, 50, 10) else seq(0, 100, 20)
  panel_top <- height - if (prison_only) 2.11 else 3.42
  panel_bottom <- 2.88
  panel_height <- panel_top - panel_bottom
  row_height <- panel_height / diff(y_limits)
  # Keep bar thickness independent of the height assigned to each country.
  bar_height <- if (prison_only) .28 else .1655955
  bar_half <- bar_height / (2 * row_height)
  bar_offset <- .131 / row_height
  bars <- if (gap_chart) {
    transmute(countries, y = row, group = if_else(gap_pp < 0, "Negative", "Positive"), value = gap_pp)
  } else if (prison_only) {
    transmute(countries, y = row, group = "People in prison", value = prison_share_pct)
  } else {
    countries |>
      select(row, `People in prison` = prison_share_pct, Residents = resident_share_pct) |>
      pivot_longer(-row, names_to = "group", values_to = "value") |>
      mutate(y = row + if_else(group == "People in prison", bar_offset, -bar_offset))
  }
  bars <- if (gap_chart) {
    mutate(bars, label = sub("^-", "\u2212", sprintf("%+.1f pp", value)),
           label_x = value + if_else(value < 0, -.65, .65), label_just = as.numeric(value < 0))
  } else {
    mutate(bars, label = sprintf("%.1f%%", value), label_x = value + 1.25, label_just = 0)
  }
  plot <- make_plot(bars, label_size * font_scale, bar_half, y_limits, x_limits, ticks)
  left <- .36 * font_scale
  right <- width - left
  panel_left <- 2.70 * font_scale
  panel_width <- right - panel_left
  plot_x <- function(x) panel_left + panel_width * (x - x_limits[1]) / diff(x_limits)
  flag_width <- .52 * font_scale
  flag_diameter <- .265 * font_scale
  name_x <- panel_left - flag_width - .015

  grid.newpage()
  grid.rect(gp = gpar(fill = paper, col = NA))

  title_gp <- text_gp(39.5, black, ink)
  subtitle_gp <- text_gp(19, lineheight = .94)
  if (gap_chart) {
    stopifnot(nrow(countries) == 29L, sum(countries$gap_pp > 0) == 25L)
    title <- c("Foreign citizens\u2019 share is higher in prison",
               "than among residents in 25 of 29 countries")
    subtitle <- c("In Switzerland, foreign citizens made up 72.5% of people in prison",
                  "and 27.4% of residents in 2025, a gap of 45.1 percentage points.")
    subtitle_offset <- 1.17
  } else if (prison_only) {
    title <- "Foreign citizenship in Europe\u2019s prisons"
    subtitle <- "Share of people in prison with foreign citizenship in 29 European countries, 2025"
    subtitle_offset <- .63
  } else {
    title <- c("Foreign citizenship in Europe\u2019s", "population and prisons")
    subtitle <- "Share of residents and people in prison with foreign citizenship, 2025"
    subtitle_offset <- 1.17
  }
  # Keep the title lines compact and leave a wider gap above the subtitle.
  top <- height - .30 * layout_scale
  stopifnot(all(vapply(title, text_width, numeric(1), gp = title_gp) < right - left),
            all(vapply(subtitle, text_width, numeric(1), gp = subtitle_gp) < right - left))
  grid.text(title, inches(left), inches(top - (seq_along(title) - 1L) * .54 * font_scale),
            just = c("left", "top"), gp = title_gp)
  grid.text(subtitle, inches(left),
            inches(top - (subtitle_offset + (seq_along(subtitle) - 1L) * .27) * font_scale),
            just = c("left", "top"), gp = subtitle_gp)

  if (!gap_chart && !prison_only) {
    grid.text("Countries ordered by the prison share minus the resident share.",
              inches(left), inches(height - 2.24), just = "left", gp = text_gp(name_size * .75))
  }
  if (!prison_only) {
    legend_y <- panel_top + if (gap_chart) .75 else .625
    legend_gp <- text_gp(18.7, regular, ink)
    swatch_width <- .368
    legend_colours <- if (gap_chart) gap_colours else bar_colours
    legend_names <- if (gap_chart) {
      c("Higher share among people in prison", "Higher share among residents")
    } else {
      names(bar_colours)
    }
    legend_x <- left + c(0, swatch_width + .11 + text_width(legend_names[1], legend_gp) + .31)
    stopifnot(legend_x[2] + swatch_width + .11 + text_width(legend_names[2], legend_gp) < right)
    grid.rect(inches(legend_x), inches(legend_y), width = inches(swatch_width), height = inches(bar_height),
              just = "left", gp = gpar(fill = legend_colours, col = NA))
    grid.text(legend_names, inches(legend_x + swatch_width + .11), inches(legend_y),
              just = "left", gp = legend_gp)
  }

  name_gp <- text_gp(name_size, regular, ink)
  stopifnot(all(vapply(countries$display_name, text_width, numeric(1), gp = name_gp) < name_x - left))
  label_width <- vapply(bars$label, text_width, numeric(1), gp = text_gp(label_size))
  label_anchors <- plot_x(bars$label_x)
  stopifnot(all(label_anchors - bars$label_just * label_width > panel_left),
            all(label_anchors + (1 - bars$label_just) * label_width < right))
  plot_y <- panel_bottom + (countries$row - .5) * row_height
  grid.text(countries$display_name, inches(name_x), inches(plot_y), just = "right", gp = name_gp)
  pushViewport(viewport(x = inches(panel_left - flag_width), y = inches(panel_bottom),
                        width = inches(flag_width), height = inches(panel_height),
                        just = c("left", "bottom")))
  for (i in seq_len(nrow(countries))) {
    y <- inches(plot_y[i] - panel_bottom)
    grid.raster(flags[[countries$iso2[i]]], x = .5, y = y,
                width = inches(flag_diameter), height = inches(flag_diameter))
    grid.circle(x = .5, y = y, r = inches(flag_diameter / 2),
                gp = gpar(fill = NA, col = "#00000024", lwd = .55))
  }
  popViewport()

  pushViewport(viewport(x = inches(panel_left), y = inches(panel_bottom),
                        width = inches(panel_width), height = inches(panel_height),
                        just = c("left", "bottom")))
  grid.draw(ggplotGrob(plot))
  popViewport()
  grid.lines(inches(plot_x(0)), inches(c(panel_bottom, panel_top)),
             gp = gpar(col = if (gap_chart) "#777F8B" else "#ADB2BB", lwd = 1))
  tick_labels <- if (gap_chart) sub("^-", "\u2212", as.character(ticks)) else paste0(ticks, "%")
  grid.text(tick_labels, inches(plot_x(ticks)),
            inches(panel_top + .18), gp = text_gp(15.5))

  footer_leading <- (if (gap_chart) .21 else .23) * font_scale
  footer_size <- 16.2
  source_text <- if (prison_only) "Council of Europe SPACE I 2025." else
    "Council of Europe SPACE I 2025, Eurostat (migr_pop1ctz)."
  chart_notes <- footnotes
  if (prison_only) {
    chart_notes[2] <- "\u00b2 Latvia reports no separate prison count for recognised non-citizens."
  }
  gap_definition <- if (gap_chart) {
    "Gap = share with foreign citizenship among people in prison minus the share among residents."
  }
  footer_top <- panel_bottom - if (gap_chart) .18 else .25
  next_top <- draw_field("Source:", source_text,
                         footer_top, left, right, size = footer_size, leading = footer_leading)
  notes <- paste(c(gap_definition,
                   "Prison figures include pre-trial detainees and can include people who live outside the country.",
                   chart_notes), collapse = "\n")
  next_top <- draw_field("Notes:", notes, next_top - .035, left, right,
                         size = footer_size, leading = footer_leading)
  # Scale the existing signature by 20%, independently of the 10% canvas increase.
  logo_scale <- width / 8.8 * (1.20 / 1.10)
  logo_w <- .60 * logo_scale
  logo_h <- logo_w / logo_ratio
  logo_y <- .10 + logo_h / 2
  divider_y <- .30 + logo_h
  stopifnot(next_top > divider_y)
  grid.lines(inches(c(left, right)), inches(divider_y), gp = gpar(col = "#DEE1E5", lwd = .7))
  grid.raster(logo, x = inches(left + logo_w / 2), y = inches(logo_y),
              width = inches(logo_w), height = inches(logo_h))
  grid.text("THE DATA DECODED", inches(left + logo_w + .14 * logo_scale), inches(logo_y),
            just = "left", gp = gpar(fontfamily = regular, fontsize = 14 * logo_scale, col = ink))
}

plot_dir <- file.path(project, "plots")
dir.create(plot_dir, showWarnings = FALSE)
# Embed the pinned Lato faces and license, as in the recent Israel project.
license <- paste(readLines(file.path(font_dir, "Lato-OFL.txt"), warn = FALSE), collapse = "\n")
license <- gsub("&", "&amp;", license, fixed = TRUE)
license <- gsub("<", "&lt;", license, fixed = TRUE)
font_css <- vapply(names(font_paths), function(weight) {
  paste0('@font-face{font-family:"Lato";font-weight:', weight, ';src:url(data:font/ttf;base64,',
         base64enc::base64encode(font_paths[[weight]], linewidth = 0), ') format("truetype");}')
}, character(1))
italic_css <- paste0('@font-face{font-family:"Lato";font-weight:400;font-style:italic;',
                     'src:url(data:font/ttf;base64,', base64enc::base64encode(italic_path, linewidth = 0),
                     ') format("truetype");}')
title_css <- paste0('text[style*="font-weight: 900"]{font-variant-ligatures:none;',
                    'font-feature-settings:"liga" 0,"clig" 0,"dlig" 0,"hlig" 0,"calt" 0;}')
export_chart <- function(width, height, dpi, variant) {
  path <- file.path(plot_dir, paste(slug, variant, sep = "-"))
  png_temp <- tempfile(fileext = ".png")
  on.exit(unlink(png_temp))
  ragg::agg_png(png_temp, width = round(width * dpi), height = round(height * dpi), units = "px",
                res = dpi, background = paper)
  draw_chart(width, height, variant)
  invisible(dev.off())
  stopifnot(file.copy(png_temp, paste0(path, ".png"), overwrite = TRUE))
  svg_path <- paste0(path, ".svg")
  svglite::svglite(svg_path, width = width, height = height, bg = paper)
  draw_chart(width, height, variant)
  invisible(dev.off())
  svg <- paste(readLines(svg_path, warn = FALSE, encoding = "UTF-8"), collapse = "\n")
  stopifnot(grepl('font-family: "Lato";', svg, fixed = TRUE),
            grepl("font-weight: 900;", svg, fixed = TRUE))
  svg <- sub('(<svg\\b[^>]*>)',
             paste0('\\1\n<metadata>', license, '</metadata><style type="text/css"><![CDATA[',
                    paste(font_css, collapse = ""), italic_css, title_css, ']]></style>'), svg, perl = TRUE)
  writeLines(svg, svg_path, useBytes = TRUE)
}
stopifnot(nrow(chart) == 29)
chart_width <- 2870 / 300 * layout_scale * 1.15 * 1.12 * 1.10
export_chart(chart_width, 25.7204167, 300, "tall")
export_chart(chart_width, 25.7204167, 300, "prison-only")
export_chart(chart_width, 25.7204167, 300, "gap")
