# Run from the repository root. See methodology.md for the input snapshots.
library(ggplot2)
library(grid)
source("R/theme_data_decoded.R")

project <- "visuals/2026-12-gold-and-silver"
local_data <- file.path(project, "data", "local")
plot_dir <- file.path(project, "plots")
stopifnot(dir.exists(project))
start <- as.Date("2026-01-01")
# No argument reproduces the saved December 11 review. A date fetches fresh NBU records.
args <- commandArgs(trailingOnly = TRUE)
stopifnot(length(args) <= 1)
refresh <- length(args) == 1
requested <- as.Date(if (refresh) args[1] else "2026-12-11")
baseline <- as.Date("2025-12-31")
stopifnot(requested >= start, requested <= as.Date("2026-12-31"))
output_data <- file.path(project, "data")
if (refresh) {
  today <- as.Date(format(Sys.time(), tz = "Europe/Kyiv", format = "%Y-%m-%d"))
  stopifnot(requested <= today)
  # The API window is by effective date. Include published records across year-end.
  effective_end <- min(today, requested + 14)
  parent <- file.path(local_data, paste0("review-through-", requested))
  dir.create(parent, recursive = TRUE, showWarnings = FALSE)
  run_dir <- tempfile(pattern = paste0(format(Sys.time(), "%Y%m%d-%H%M%S"), "-"), tmpdir = parent)
  message("NBU refresh outputs: ", run_dir)
  dir.create(run_dir, recursive = TRUE, showWarnings = FALSE)
  plot_dir <- output_data <- run_dir
}

# Resolution 148 (I.2 and III.7-10) and Resolution 125 (III.13, 17-19).
# calcdate is the calculation date of the spot input. exchangedate is the effective date of the accounting
# price. Match XAU, XAG and the official USD rate on both fields before collapsing
# identical observations repeated across effective dates.
nbu_rates <- function(code, name) {
  path <- file.path(local_data, paste0("nbu-", tolower(code), ".json"))
  if (refresh) {
    url <- sprintf(paste0("https://bank.gov.ua/NBU_Exchange/exchange_site?start=20251231",
                          "&end=%s&valcode=%s&sort=exchangedate&order=asc&json"),
                   format(effective_end, "%Y%m%d"), tolower(code))
    path <- file.path(run_dir, basename(path))
    download.file(url, path, mode = "wb", quiet = TRUE)
  }
  if (!file.exists(path)) stop("Missing snapshot ", path, ". See methodology.md for retrieval instructions.")
  raw <- jsonlite::fromJSON(path)
  stopifnot(all(raw$cc == code), all(raw$units == 1),
            all(is.finite(raw$rate_per_unit) & raw$rate_per_unit > 0))
  result <- data.frame(date = as.Date(raw$calcdate, "%d.%m.%Y"),
                       effective = as.Date(raw$exchangedate, "%d.%m.%Y"),
                       rate = raw$rate_per_unit)
  stopifnot(!anyNA(result), !anyDuplicated(result[c("date", "effective")]))
  names(result)[3] <- name
  result
}

rates <- Reduce(function(x, y) merge(x, y, all = TRUE, by = c("date", "effective")),
                list(nbu_rates("XAU", "Gold"), nbu_rates("XAG", "Silver"), nbu_rates("USD", "usd")))
rates <- rates[rates$date >= baseline & rates$date <= requested, ]
complete <- complete.cases(rates)
stopifnot(any(complete))
if (any(!complete)) {
  warning("Incomplete metal/FX date pairs omitted: ", paste(unique(rates$date[!complete]), collapse = ", "))
  rates <- rates[complete, ]
}
stopifnot(all(rates$effective > rates$date))
prices_usd <- transform(rates, Gold = Gold / usd, Silver = Silver / usd)
paired <- unique(prices_usd[c("date", "Gold", "Silver")])
stopifnot(!anyDuplicated(paired$date))
stopifnot(baseline %in% paired$date)
# Global market holidays can still have an NBU accounting record.
market_closed <- as.Date(c("2026-01-01", "2026-04-03", "2026-12-25"))
paired <- subset(paired, date >= baseline & date <= requested & !date %in% market_closed)
paired <- paired[order(paired$date), ]
cutoff <- max(paired$date)
if (cutoff < requested) warning("Latest verified observation is ", cutoff, " for requested ", requested)
stopifnot(cutoff >= start, all(as.POSIXlt(paired$date)$wday %in% 1:5))
calendar <- seq(baseline, cutoff, by = "day")
expected <- calendar[as.POSIXlt(calendar)$wday %in% 1:5 & !calendar %in% market_closed]
missing <- expected[!expected %in% paired$date]
if (length(missing)) warning("Unexplained missing NBU dates: ", paste(missing, collapse = ", "))
paired$section <- findInterval(paired$date, missing)

metal_colors <- c(Gold = "#996100", Silver = "#355B82")
global <- do.call(rbind, lapply(names(metal_colors), function(metal) {
  price <- paired[[metal]]
  data.frame(date = paired$date, metal = metal, usd_per_troy_oz = price,
             since_baseline_pct = 100 * (price / price[1] - 1), section = paired$section)
}))
stats <- do.call(rbind, lapply(split(global, global$metal), function(d) {
  peak <- d[d$usd_per_troy_oz == max(d$usd_per_troy_oz), ]
  end <- d[d$date == cutoff, ]
  data.frame(metal = end$metal, baseline_date = baseline, baseline_usd = d$usd_per_troy_oz[1],
             peak_dates = paste(peak$date, collapse = "; "), peak_usd = peak$usd_per_troy_oz[1],
             peak_from_baseline_pct = peak$since_baseline_pct[1],
             end_date = cutoff, end_usd = end$usd_per_troy_oz,
             baseline_to_end_pct = end$since_baseline_pct,
             peak_to_end_pct = 100 * (end$usd_per_troy_oz / peak$usd_per_troy_oz[1] - 1),
             observations = nrow(d))
}))
write.csv(stats[c("metal", "baseline_date", "peak_dates", "peak_from_baseline_pct", "end_date",
                  "baseline_to_end_pct", "peak_to_end_pct")],
          file.path(output_data, "global-percentage-changes.csv"), row.names = FALSE)
write.csv(stats, file.path(output_data, "global-price-statistics.csv"), row.names = FALSE)

# Retain the raw date pairs in the private audit, including weekend carry-forwards.
audit_dates <- sort(unique(c(baseline, global$date[global$usd_per_troy_oz ==
  stats$peak_usd[match(global$metal, stats$metal)]], as.Date(c("2026-01-30", "2026-11-03", "2026-11-04")), cutoff)))
check <- rates[rates$date %in% audit_dates, ]
audit <- do.call(rbind, lapply(names(metal_colors), function(metal) {
  data.frame(metal = metal, calcdate = check$date, exchangedate = check$effective,
             metal_uah_per_troy_oz = check[[metal]], official_uah_per_usd = check$usd,
             usd_per_troy_oz = check[[metal]] / check$usd)
}))
audit <- audit[order(audit$calcdate, audit$exchangedate, audit$metal), ]
write.csv(audit, file.path(if (refresh) run_dir else local_data, "nbu-date-audit.csv"), row.names = FALSE)

# The layout follows the pinned faces and footer used by recent TDD charts.
paper <- "#FFFFFF"
ink <- "#172033"
support <- "#666666"
blue <- "#2455FF"
grid_color <- "#E5E8EE"
weights <- c(Regular = 400L, Bold = 700L, Black = 900L)
families <- setNames(paste("TDD Lato", names(weights)), names(weights))
fonts <- file.path("assets/fonts/lato", paste0("Lato-", names(weights), ".ttf"))
for (i in seq_along(fonts)) systemfonts::register_font(families[i], plain = fonts[i])
resolved <- vapply(families, function(family) systemfonts::match_fonts(family)$path[1], "")
stopifnot(identical(unname(normalizePath(resolved)), normalizePath(fonts)))
svg_aliases <- setNames(lapply(seq_along(fonts), function(i) {
  list(plain = list(name = families[i], file = fonts[i]))
}), families)

logo <- "assets/brand/pterosaur-simplified.svg"
logo_path <- grep("<path ", readLines(logo, warn = FALSE), value = TRUE)
stopifnot(length(logo_path) == 1L)
logo_image <- png::readPNG(rsvg::rsvg_png(logo, width = 480), native = TRUE)
logo_ratio <- 1220 / 900
mark_width <- .49
width <- 10
height <- 3002 / 300
left <- .42
right <- width - left
u <- function(x) unit(x, "in")

label <- function(text, x, y, size, face = "Regular", color = ink, align = "left") {
  grid.text(text, u(x), u(y), just = align,
            gp = gpar(fontfamily = families[[face]], fontsize = size, col = color))
}
measure <- function(text, face, size) {
  gp <- gpar(fontfamily = families[[face]], fontsize = size)
  convertWidth(grobWidth(textGrob(text, gp = gp)), "in", valueOnly = TRUE)
}
left_label <- function(text, y, size, face = "Regular", color = ink) {
  first <- substr(text, 1, 1)
  glyph <- systemfonts::glyph_info(first, path = fonts[match(face, names(weights))],
                                   size = size, res = 300)
  label(text, left - glyph$x_bearing / 300, y, size, face, color)
}
header <- function(title, subtitle) {
  # Fixed steps for the visible title lines, then the supporting copy.
  title_slots <- .55 + .62 * (seq_along(title) - 1)
  subtitle_slots <- tail(title_slots, 1) + .53 + .30 * (seq_along(subtitle) - 1)
  for (i in seq_along(title)) {
    stopifnot(measure(title[i], "Black", 39) <= right - left)
    left_label(title[i], height - title_slots[i], 39, "Black")
  }
  for (i in seq_along(subtitle)) {
    stopifnot(measure(subtitle[i], "Regular", 21) <= right - left)
    left_label(subtitle[i], height - subtitle_slots[i], 21, color = support)
  }
}
wrap_field <- function(name, value, size) {
  indent <- measure(name, "Bold", size) + measure(" ", "Regular", size)
  lines <- character()
  line <- ""
  for (word in strsplit(value, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(line)) paste(line, word) else word
    max_width <- right - left - if (length(lines)) 0 else indent
    if (nzchar(line) && measure(candidate, "Regular", size) > max_width) {
      lines <- c(lines, line)
      line <- word
    } else {
      line <- candidate
    }
  }
  list(name = name, indent = indent, lines = c(lines, line))
}
footer <- function(source, notes = "", svg = FALSE) {
  size <- 17
  fields <- list(wrap_field("Source:", source, size))
  if (nzchar(notes)) fields[[2]] <- wrap_field("Notes:", notes, size)
  # Work back from the bottom line so either metadata block sits close to the rule.
  row_step <- .25
  field_step <- .27
  y <- .922 + row_step * sum(vapply(fields, function(field) length(field$lines) - 1L, integer(1))) +
    field_step * (length(fields) - 1)
  for (field in fields) {
    label(field$name, left, y, size, "Bold", support)
    for (i in seq_along(field$lines)) {
      x <- left + if (i == 1) field$indent else 0
      label(field$lines[i], x, y, size, color = support)
      if (i < length(field$lines)) y <- y - row_step
    }
    y <- y - field_step
  }
  grid.lines(u(c(left, right)), u(.65), gp = gpar(col = grid_color))
  if (!svg) {
    grid.raster(logo_image, u(left + mark_width / 2), u(.30),
                width = u(mark_width), height = u(mark_width / logo_ratio))
  }
  label("THE DATA DECODED", left + mark_width + .13, .30, 15)
}

panels <- theme_data_decoded() + theme(
  plot.margin = margin(0, 0, 0, 0),
  plot.background = element_rect(fill = paper, colour = NA),
  panel.background = element_rect(fill = paper, colour = NA),
  panel.grid = element_blank(), axis.title = element_blank(), axis.ticks = element_blank(),
  axis.text.y = element_text(family = families[["Regular"]], colour = support, size = 17,
                             margin = margin(r = 8)),
  axis.text.x = element_text(family = families[["Regular"]], colour = support, size = 17,
                             margin = margin(t = 9))
)
plot_box <- function(p, bottom, top) {
  print(p, newpage = FALSE, vp = viewport(
    x = u((left + right) / 2), y = u((bottom + top) / 2),
    width = u(right - left), height = u(top - bottom)
  ))
}
month_ticks <- as.Date(paste0("2026-", sprintf("%02d", c(1, 3, 5, 7, 9, 11)), "-01"))
month_labels <- c("Jan", "Mar", "May", "Jul", "Sep", "Nov")
pct <- function(x) paste0(ifelse(x < 0, "\u2212", "+"), sprintf("%d%%", round(abs(x))))

draw_global <- function(svg = FALSE) {
  endpoints <- global[global$date == cutoff, ]
  endpoints$label <- paste0(endpoints$metal, " ", pct(endpoints$since_baseline_pct))
  peaks <- merge(global, stats[c("metal", "peak_usd")], by = "metal")
  peaks <- peaks[peaks$usd_per_troy_oz == peaks$peak_usd, ]
  peaks$annot <- paste(month.abb[as.integer(format(peaks$date, "%m"))], as.integer(format(peaks$date, "%d")))
  peaks$label <- paste0(peaks$annot, " \u00b7 ", pct(peaks$since_baseline_pct))
  # Label the first occurrence of a tied maximum. The statistics retain all dates.
  peaks <- peaks[!duplicated(peaks$metal), ]
  peaks$label_y <- peaks$since_baseline_pct + ifelse(peaks$metal == "Gold", 15.8, 5)
  yrange <- range(c(-49, 77, global$since_baseline_pct - 4, peaks$label_y + 11))
  ticks <- seq(ceiling(yrange[1] / 20) * 20, floor(yrange[2] / 20) * 20, 20)
  ticks <- ticks[ticks <= max(global$since_baseline_pct) & ticks >= min(global$since_baseline_pct)]
  p <- ggplot(global, aes(date, since_baseline_pct, colour = metal)) +
    geom_hline(yintercept = setdiff(ticks, 0), color = grid_color, linewidth = .42) +
    geom_hline(yintercept = 0, color = "#A2AAB8", linewidth = .58) +
    geom_line(aes(group = interaction(metal, section)), linewidth = 1.05) +
    geom_segment(data = subset(peaks, metal == "Gold"),
                 aes(xend = date + 8, yend = label_y - 3), linewidth = .4) +
    geom_point(data = peaks, size = 2.7) +
    geom_point(data = endpoints, size = 2.4) +
    geom_segment(data = endpoints, aes(xend = date + 6, yend = since_baseline_pct), linewidth = .65) +
    geom_text(data = endpoints, aes(date + 9, label = label), hjust = 0, size = 21,
              size.unit = "pt", family = families[["Bold"]]) +
    geom_text(data = peaks, aes(date + 9, label_y, label = label), hjust = 0, size = 18,
              size.unit = "pt", family = families[["Bold"]]) +
    scale_colour_manual(values = metal_colors, guide = "none") +
    scale_y_continuous(breaks = ticks, labels = ifelse(ticks == 0, "0%", pct(ticks)),
                       limits = yrange, expand = expansion(0)) +
    scale_x_date(breaks = month_ticks, labels = month_labels,
                 limits = c(baseline - 3, cutoff + 100), expand = expansion(0)) +
    panels
  grid.newpage()
  plot_box(p, 1.63, 6.84 + (height - 8.7))
  header(global_title, paste("Change in USD spot prices,", short_date(baseline), "\u2013", short_date(cutoff)))
  footer("National Bank of Ukraine, based on Bloomberg BFIX.",
         "From Nov 4, an intraday average normally replaces the 15:00 Kyiv fixing.", svg)
}

save_png <- function(draw, stem, height) {
  file <- file.path(plot_dir, paste0(stem, ".png"))
  ragg::agg_png(file, width = width, height = height, units = "in", res = 300, background = paper)
  on.exit(dev.off(), add = TRUE)
  draw()
}
save_svg <- function(draw, stem, height) {
  raw <- tempfile(fileext = ".svg")
  output <- file.path(plot_dir, paste0(stem, ".svg"))
  on.exit(unlink(raw), add = TRUE)
  svglite::svglite(raw, width, height, bg = paper, user_fonts = svg_aliases)
  tryCatch(draw(svg = TRUE), finally = dev.off())
  svg <- paste(readLines(raw, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  for (face in names(families)) {
    alias <- paste0("font-family: \"", families[[face]], "\";")
    stopifnot(grepl(alias, svg, fixed = TRUE))
    svg <- gsub(alias, sprintf('font-family: "Lato"; font-weight: %d;', weights[[face]]),
                svg, fixed = TRUE)
  }
  mark_height <- mark_width / logo_ratio
  mark <- sprintf('<svg x="%.3f" y="%.3f" width="%.3f" height="%.3f" viewBox="20 180 1220 900">%s</svg>',
                  left * 72, (height - .30 - mark_height / 2) * 72,
                  mark_width * 72, mark_height * 72, trimws(logo_path))
  license <- paste(readLines("assets/fonts/lato/Lato-OFL.txt", warn = FALSE), collapse = "\n")
  svg <- sub("</svg>", paste0(mark, "\n<metadata><![CDATA[\n", license, "\n]]></metadata>\n</svg>"),
             svg, fixed = TRUE)
  # The repo optimizer replaces the first style block. Keep svglite's own drawing styles.
  svg <- sub("(<svg\\b[^>]*>)", '\\1\n<style type="text/css"><![CDATA[]]></style>', svg, perl = TRUE)
  writeLines(svg, raw, useBytes = TRUE)
  optimizer <- "visuals/2026-10-eu-youth-unemployment/optimize-svg-fonts.py"
  local_python <- file.path(local_data, "svg-env", if (.Platform$OS.type == "windows") "Scripts/python.exe" else "bin/python")
  python <- Sys.getenv("TDD_PYTHON", if (file.exists(local_python)) local_python else "python")
  stopifnot(system2(python, shQuote(c(optimizer, raw, output))) == 0)
}

short_date <- function(d) paste(month.abb[as.integer(format(d, "%m"))],
                                paste0(as.integer(format(d, "%d")), ","), format(d, "%Y"))
g <- stats[stats$metal == "Gold", ]
s <- stats[stats$metal == "Silver", ]
global_title <- if (s$peak_from_baseline_pct > g$peak_from_baseline_pct &&
                    s$peak_to_end_pct < g$peak_to_end_pct) {
  c("Silver soared higher", "and fell further than gold")
} else c("How gold and silver", "prices changed in 2026")
alt <- paste("Two lines show changes in gold and silver USD spot prices from", short_date(baseline), "through", short_date(cutoff),
             sprintf(". Gold peaked at %s on %s and ended at %s.",
                     pct(g$peak_from_baseline_pct), sub(";.*", "", g$peak_dates), pct(g$baseline_to_end_pct)),
             sprintf("Silver peaked at %s on %s and ended at %s.",
                     pct(s$peak_from_baseline_pct), sub(";.*", "", s$peak_dates), pct(s$baseline_to_end_pct)),
             "The National Bank of Ukraine changed from the 15:00 Kyiv fixing to an intraday average on November 4.")
alt <- sub(" \\.", ".", alt)
stopifnot(nchar(alt) <= 1000)
if (refresh) {
  writeLines(alt, file.path(run_dir, "global-alt.txt"), useBytes = TRUE)
} else {
  for (name in c("story.md", "post.md")) {
    path <- file.path(project, name)
    lines <- readLines(path, encoding = "UTF-8", warn = FALSE)
    if (name == "story.md") {
      row <- grep("file: plots/gold-silver-global-2026.png", lines, fixed = TRUE) + 1L
      stopifnot(length(row) == 1, startsWith(trimws(lines[row]), "alt:"))
      lines[row] <- paste0('    alt: "', alt, '"')
    } else {
      row <- match("## Global image ALT", lines) + 2L
      stopifnot(!is.na(row), nzchar(lines[row]))
      lines[row] <- alt
    }
    writeLines(enc2utf8(lines), path, useBytes = TRUE)
  }
}
global_stem <- "gold-silver-global-2026"
save_png(draw_global, global_stem, height)
save_svg(draw_global, global_stem, height)

if (refresh) quit(save = "no", status = 0)
google_csv <- file.path(local_data, "google-trends-in-gold-rate-today-weekly.csv")
ibja_csv <- file.path(local_data, "ibja-gold-999-pm.csv")
if (!file.exists(google_csv) || !file.exists(ibja_csv)) {
  message("India diagnostic pending inputs. See methodology.md for the exact export files.")
} else {
  india <- read.csv(ibja_csv)
  india$date <- as.Date(india$date)
  india <- india[order(india$date), ]
  stopifnot(!anyNA(india), !anyDuplicated(india$date), all(india$inr_per_10g > 0),
            min(india$date) == start, max(india$date) == cutoff)
  stopifnot(trimws(readLines(google_csv, n = 1, encoding = "UTF-8")) == "Category: All categories")
  prices <- read.csv(google_csv, skip = 2, check.names = FALSE, fileEncoding = "UTF-8-BOM")
  stopifnot(identical(names(prices), c("Week", "gold rate today: (India)")))
  weeks <- data.frame(week_start = as.Date(prices[[1]]), score = as.numeric(prices[[2]]))
  weeks$week_end <- weeks$week_start + 6
  weeks$complete <- weeks$week_start >= start & weeks$week_end <= cutoff
  stopifnot(!anyNA(weeks), all(diff(weeks$week_start) == 7),
            all(as.POSIXlt(weeks$week_start)$wday == 0), all(weeks$score >= 0 & weeks$score <= 100),
            min(weeks$week_start) <= start, max(weeks$week_end) >= cutoff)
  weeks$xmin <- pmax(weeks$week_start, start)
  weeks$xmax <- pmin(weeks$week_end + 1, cutoff + 1)
  complete <- weeks[weeks$complete, ]
  high <- complete[complete$score == max(complete$score), ]
  high$label <- paste0(format(high$week_start, "%b %d"), "\u2013", format(high$week_end, "%d"))
  high$label <- paste(high$label, "\u00b7 Peak interest")
  november <- subset(complete, format(week_start, "%m") == "11")
  november <- november[which.max(november$score), ]
  stopifnot(november$week_start == as.Date("2026-11-22"), november$score == 29,
            nrow(high) == 1, high$week_start == as.Date("2026-03-22"), high$score == 100)
  peak <- india[india$inr_per_10g == max(india$inr_per_10g), ]
  stopifnot(nrow(peak) == 1, peak$date == as.Date("2026-01-29"))
  india$previous_pm <- c(NA_real_, head(india$inr_per_10g, -1))
  india$previous_date <- c(as.Date(NA), head(india$date, -1))
  india$pm_change_pct <- 100 * (india$inr_per_10g / india$previous_pm - 1)
  march_prices <- india[india$date == as.Date("2026-03-23"), ]
  stopifnot(nrow(march_prices) == 1L, round(march_prices$pm_change_pct, 1) == -5.2)
  fall <- india[which(india$pm_change_pct == min(india$pm_change_pct, na.rm = TRUE)), ]
  market_holidays <- as.Date(c("2026-01-15", "2026-01-26", "2026-03-03", "2026-03-26",
                               "2026-03-31", "2026-04-03", "2026-04-14", "2026-05-01",
                               "2026-05-28", "2026-06-26", "2026-09-14", "2026-10-02",
                               "2026-10-20", "2026-11-09", "2026-11-10", "2026-11-24"))
  india_calendar <- seq(start, cutoff, by = "day")
  expected_pm <- india_calendar[as.POSIXlt(india_calendar)$wday %in% 1:5 & !india_calendar %in% market_holidays]
  missing_pm <- expected_pm[!expected_pm %in% india$date]
  if (length(missing_pm)) warning("Unexplained missing IBJA PM dates: ", paste(missing_pm, collapse = ", "))
  india$section <- findInterval(india$date, missing_pm)
  weeks$ibja_peak_in_week <- vapply(seq_len(nrow(weeks)),
    function(i) any(peak$date >= weeks$week_start[i] & peak$date <= weeks$week_end[i]), logical(1))
  weeks$ibja_largest_fall_in_week <- vapply(seq_len(nrow(weeks)),
    function(i) any(fall$date >= weeks$week_start[i] & fall$date <= weeks$week_end[i]), logical(1))
  write.csv(weeks[c("week_start", "week_end", "score", "complete", "ibja_peak_in_week",
                    "ibja_largest_fall_in_week")],
            file.path(local_data, "india-weekly-audit.csv"), row.names = FALSE)
  print(high[c("week_start", "week_end", "score")], row.names = FALSE)
  print(peak[c("date", "inr_per_10g")], row.names = FALSE)
  print(fall[c("previous_date", "date", "previous_pm", "inr_per_10g", "pm_change_pct")], row.names = FALSE)

  draw_india <- function(svg = FALSE) {
    extra <- height - 8.7
    price_top <- 6.12 + 0.74 * extra
    price_bottom <- 4.02 + 0.22 * extra
    price_limits <- c(112000, 203000)

    # Equal-width grid viewports and y-axis labels with four glyph slots.
    time_scale <- scale_x_date(breaks = month_ticks, labels = month_labels,
                              limits = c(start - 3, cutoff + 2), expand = expansion(0))
    price_ticks <- c(120, 140, 160, 180) * 1000
    search_ticks <- c(0, 25, 50, 75, 100)
    price <- ggplot(india, aes(date, inr_per_10g)) +
      geom_rect(data = high, aes(xmin = week_start, xmax = week_end + 1),
                ymin = -Inf, ymax = Inf, inherit.aes = FALSE, fill = "#EAF0FF") +
      geom_hline(yintercept = price_ticks, color = grid_color, linewidth = .4) +
      geom_line(aes(group = section), color = metal_colors[["Gold"]], linewidth = .91) +
      geom_point(data = march_prices, color = metal_colors[["Gold"]], size = 2) +
      geom_point(data = peak, color = metal_colors[["Gold"]], size = 2.7) +
      time_scale +
      scale_y_continuous(breaks = price_ticks, labels = paste0(price_ticks / 1000, "k"),
                         limits = price_limits, expand = expansion(0)) +
      panels + theme(axis.text.x = element_blank())
    # Convert physical text offsets to the shared price-panel coordinate system.
    units_per_in <- diff(price_limits) / (price_top - price_bottom)
    # Keep the March detail clear of the 120k rule, while retaining a vertical leader.
    january_gap <- .30
    march_gap <- .225
    line_step <- .215
    annotations <- data.frame(
      date = c(peak$date, march_prices$date),
      price = c(peak$inr_per_10g, march_prices$inr_per_10g),
      leader_start = c(.073, -.060),
      leader_end = c(.18, -.124),
      heading = c(paste(month.abb[as.integer(format(peak$date, "%m"))], format(peak$date, "%d"), "\u00b7 Peak"),
                  sprintf("%s \u00b7 \u2212%.1f%%", paste(month.abb[as.integer(format(march_prices$date, "%m"))], format(march_prices$date, "%d")),
                          abs(march_prices$pm_change_pct))),
      detail = c(paste0("\u20b9", formatC(peak$inr_per_10g, format = "f",
                                           digits = 0, big.mark = ",")), "from the previous quote")
    )
    annotations$heading_y <- annotations$price + units_per_in * c(january_gap + line_step, -march_gap)
    annotations$detail_y <- annotations$price + units_per_in * c(january_gap, -march_gap - line_step)
    price <- price + geom_segment(data = annotations, inherit.aes = FALSE,
      aes(x = date, xend = date, y = price + leader_start * units_per_in,
          yend = price + leader_end * units_per_in),
      colour = "#B48B4D", linewidth = .35)
    price <- price +
      geom_text(data = annotations, aes(date, heading_y, label = heading), hjust = .5,
                colour = metal_colors[["Gold"]], family = families[["Bold"]], size = 16, size.unit = "pt") +
      geom_text(data = annotations, aes(date, detail_y, label = detail), hjust = .5,
                colour = metal_colors[["Gold"]], family = families[["Regular"]], size = 14, size.unit = "pt")
    searches <- ggplot(weeks) +
      geom_hline(yintercept = search_ticks, color = grid_color, linewidth = .4) +
      geom_rect(data = complete, aes(xmin = xmin + .5, xmax = xmax - .5, ymin = 0, ymax = score),
                fill = "#90A7CA") +
      geom_rect(data = high, aes(xmin = xmin + .5, xmax = xmax - .5, ymin = 0, ymax = score),
                fill = blue) +
      geom_rect(data = weeks[!weeks$complete, ],
                aes(xmin = xmin, xmax = xmax, ymin = 0, ymax = score),
                fill = "#E4E9F0", color = "#708095", linewidth = .4) +
      geom_text(data = november, aes(week_start + 3.5, score + 8, label = score),
                color = "#526781", size = 15, size.unit = "pt", family = families[["Regular"]]) +
      geom_text(data = high,
                aes(week_end + 5, score - 7, label = label), hjust = 0,
                color = blue, size = 18, size.unit = "pt", family = families[["Bold"]]) +
      time_scale +
      scale_y_continuous(breaks = search_ticks, labels = paste0(search_ticks, " "),
                         limits = c(0, 106), expand = expansion(0)) +
      panels
    # Read the larger label column from each plot and apply it to both panels.
    price <- ggplotGrob(price)
    searches <- ggplotGrob(searches)
    aligned <- unit.pmax(price$widths, searches$widths)
    price$widths <- searches$widths <- aligned
    draw_panel <- function(grob, bottom, top) {
      pushViewport(viewport(x = u((left + right) / 2), y = u((bottom + top) / 2),
                            width = u(right - left), height = u(top - bottom)))
      grid.draw(grob)
      popViewport()
    }
    grid.newpage()
    header(c("Gold prices peaked in January.", "Search interest peaked in March."),
           c("\u2018Gold rate today\u2019 was India\u2019s top trending Google search",
             "of 2026, ahead of the Indian Premier League."))
    left_label("Gold price (\u20b9 per 10 g)", price_top + .25, 20, "Bold")
    draw_panel(price, price_bottom, price_top)
    left_label("Weekly search interest (0\u2013100)", 3.77, 20, "Bold")
    draw_panel(searches, 1.68, 3.56)
    footer("India Bullion and Jewellers Association (999 PM) and Google Trends.",
           "Outlined bars mark partial weeks. Google scales the highest interest to 100.", svg)
  }
  save_svg(draw_india, "india-gold-price-search-interest-2026", height)
  save_png(draw_india, "india-gold-price-search-interest-2026", height)
}
