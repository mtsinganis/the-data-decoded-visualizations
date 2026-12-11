# Run from the repository root: Rscript examples/isometric-bar/demo.R [output_dir]
source("R/geom_isometric_bar.R")

output <- commandArgs(trailingOnly = TRUE)
if (!length(output)) output <- "examples/isometric-bar/exports"
compact_only <- length(output) == 2L && output[2] == "compact"
stopifnot(length(output) == 1L || compact_only)
output <- output[1]
optimizer <- "visuals/2026-10-eu-youth-unemployment/optimize-svg-fonts.py"
python <- Sys.getenv("TDD_PYTHON", unset = Sys.which("python"))
font_format <- Sys.getenv("TDD_SVG_FONT_FORMAT", unset = "woff2")
if (!nzchar(python)) stop("Set TDD_PYTHON to a Python with the SVG font tools installed.")
run_optimizer <- function(args) {
  log <- suppressWarnings(system2(python, c(shQuote(optimizer), args), stdout = TRUE, stderr = TRUE))
  if (!is.null(attr(log, "status"))) stop(paste(log, collapse = "\n"), call. = FALSE)
}
run_optimizer("--check")
dir.create(output, recursive = TRUE, showWarnings = FALSE)

fonts <- setNames(file.path("assets/fonts/lato", paste0("Lato-", c("Regular", "Bold", "Black"), ".ttf")),
                  c("Regular", "Bold", "Black"))
stopifnot(all(file.exists(fonts)))
font_weights <- c(Regular = "normal", Bold = "bold", Black = "heavy")
for (face in names(fonts)) {
  info <- systemfonts::font_info(path = fonts[[face]])
  stopifnot(info$family == "Lato", as.character(info$weight) == font_weights[[face]])
}
body_family <- "TDD Demo Body"
title_family <- "TDD Demo Title"
systemfonts::register_font(body_family, plain = fonts[["Regular"]], bold = fonts[["Bold"]])
systemfonts::register_font(title_family, plain = fonts[["Black"]])
matched <- systemfonts::match_fonts(c(body_family, body_family, title_family), weight = c(400, 700, 400))
stopifnot(identical(normalizePath(matched$path), normalizePath(unname(fonts))))

# Synthetic grids, in their natural left-to-right and front-to-back orders.
trend <- expand.grid(year = 1981:2025, month = factor(month.abb, levels = month.abb))
trend$value <- with(trend, (year - 2001) * .035 + .14 * sin(2 * pi * as.integer(month) / 12) +
                      .15 * sin((year - 1981) * 1.3) + .09 * cos(year + as.integer(month) * 1.5))
age <- expand.grid(year = 2000:2025, age = seq(18, 72, by = 2))
age$value <- with(age, {
  progress <- (year - 2000) / 25
  ridge <- (1 - .43 * progress) * exp(-.5 * ((age - (30 + 23 * progress)) / 6.5)^2)
  100 * ridge * ifelse(year == 2013, .33, 1)
})
solar <- expand.grid(year = 1985:2025, latitude = seq(-48, 48, by = 4))
solar$value <- with(solar, {
  phase <- ((year - 1985) %% 11) / 10
  centre <- 36 - 30 * phase
  envelope <- .22 + .78 * sin(pi * phase)^.7
  100 * envelope * (exp(-.5 * ((latitude - centre) / 5.2)^2) +
                      .88 * exp(-.5 * ((latitude + centre) / 5.2)^2))
})
power <- expand.grid(year = 2000:2025, hour = 0:23)
power$value <- with(power, {
  progress <- (year - 2000) / 25
  2.2 * exp(-.5 * ((hour - 7) / 2.3)^2) + 2.8 * exp(-.5 * ((hour - 19) / 2.5)^2) -
    (4.9 * progress^1.2) * exp(-.5 * ((hour - 12.5) / (2.3 + progress))^2) - .45
})
edge <- expand.grid(column = LETTERS[1:6], row = factor(1:5), stringsAsFactors = FALSE)
edge$value <- c(
  0, 19, 17, -13, NA, 3,
  10, 21, -10, -17, 4, 6,
  -14, -16, 3, 23, 20, NA,
  -9, 13, 0, -5, 2, -7,
  3, NA, 15, -12, 17, 0
)
edge <- edge[-which(edge$column == "E" & edge$row == "3"), ]

paper <- "#FFFFFF"
ink <- "#172033"
grey <- "#666666"
trend_palette <- c("#234A83", "#80ACCD", "#F3F1E9", "#E6A06B", "#A63C22")
diverging_palette <- c("#17375D", "#6F9FC5", "#F2EFE8", "#E5A470", "#A6452C")
chart <- function(data, y, ..., legend_title) {
  # Pass a literal column name to the chart function.
  plot <- do.call(isometric_bar_chart,
                  c(list(data = data, x = "year", y = y, z = "value",
                         label_family = body_family, label_colour = grey,
                         axis_text_size = 4, legend_title = legend_title), list(...)))
  plot + ggplot2::theme(legend.title = ggplot2::element_text(size = 12, colour = grey),
                        legend.text = ggplot2::element_text(size = 10.5, colour = grey),
                        legend.key.width = grid::unit(.53, "in"),
                        legend.key.height = grid::unit(.13, "in"))
}

geometry_chart <- function(rotation, labelled_column, labelled_row, direction) {
  p <- isometric_bar_chart(
    edge, column, row, value, rotation = rotation, angle = 34, baseline = 3,
    bar_width = .85, bar_depth = .81, height_scale = .17, palette = diverging_palette,
    colour_limits = c(-17, 23), label_family = body_family, label_colour = grey,
    axis_text_size = 4, legend_title = "Synthetic value") +
    ggplot2::theme(legend.title = ggplot2::element_text(size = 12, colour = grey),
                   legend.text = ggplot2::element_text(size = 10.5, colour = grey))
  cell <- project_isometric(p, labelled_column, labelled_row, 3)
  far_edge <- project_isometric(p, "F", "5", 3, x_offset = .5, y_offset = .5)
  end <- data.frame(x = far_edge$x + .22 * direction, y = cell$y - .26)
  p + ggplot2::expand_limits(x = end$x + 1.45 * direction) +
    ggplot2::annotate("segment", x = cell$x, y = cell$y, xend = end$x, yend = end$y,
                      colour = grey, linewidth = .28) +
    ggplot2::annotate("text", x = end$x + .09 * direction, y = end$y,
                      label = "At baseline", hjust = if (direction > 0) 0 else 1,
                      family = body_family, colour = grey, size = 4)
}

demo <- function(key, title, subtitle, plot, notes = NULL, width = 11.5) {
  list(key = key, title = title, subtitle = subtitle, plot = plot, notes = notes, width = width)
}
geometry_note <- "Outlined tiles mark value 3. Empty cells are missing. Values below 3 extend downward."
demos <- list(
  demo("a-diverging-trend", "Monthly values shift from cool to warm",
       "Synthetic monthly anomalies, 1981\u20132025",
       chart(trend, "month", rotation = 315, angle = 31, height_scale = 8.8,
             x_breaks = c(1981, 1990, 2000, 2010, 2020, 2025),
             y_breaks = month.abb[c(1, 4, 7, 10, 12)], palette = trend_palette,
             colour_limits = c(-1.2, 1.3), legend_title = "Anomaly (arbitrary units)")),
  demo("a-diverging-trend-compact", "Monthly values shift from cool to warm",
       "Synthetic monthly anomalies, 1981\u20132025",
       chart(trend, "month", axis_style = "compact", rotation = 315, angle = 31, height_scale = 8.8,
             x_breaks = c(1981, 1990, 2000, 2010, 2020, 2025),
             y_breaks = month.abb[c(1, 4, 7, 10, 12)], palette = trend_palette,
             colour_limits = c(-1.2, 1.3), legend_title = "Anomaly (arbitrary units)")),
  demo("b-demographic-ridge", "The age profile shifts older and shrinks",
       "Synthetic distribution by year and age, with a one-year drop in 2013",
       chart(age, "age", rotation = 311, angle = 35, height_scale = .125,
             x_breaks = c(2000, 2005, 2010, 2013, 2020, 2025),
             y_breaks = c(18, 28, 38, 48, 58, 68), palette_type = "sequential",
             palette = c("#E6F0FA", "#72A6D7", "#1C55A0", "#102F62"),
             legend_title = "Relative frequency (index)")),
  demo("c-latitude-cycles", "Paired latitude peaks converge in each cycle",
       "Synthetic activity by year and latitude in degrees, 1985\u20132025",
       chart(solar, "latitude", rotation = 318, angle = 39, height_scale = .105,
             x_breaks = c(1985, 1995, 2005, 2015, 2025),
             y_breaks = c(-48, -32, -16, 0, 16, 32, 48), palette_type = "sequential",
             palette = c("#FAEFD9", "#EFBD64", "#D87330", "#9D301D"),
             legend_title = "Activity (index)")),
  demo("d-midday-canyon", "A deeper midday trough splits the daily peaks",
       "Synthetic balance by year and hour of day (0\u201323), 2000\u20132025",
       chart(power, "hour", rotation = 310, angle = 36, height_scale = 2.25,
             x_breaks = c(2000, 2005, 2010, 2015, 2020, 2025),
             y_breaks = c(0, 4, 8, 12, 16, 20, 23), palette = diverging_palette,
             colour_limits = c(-5.5, 3), legend_title = "Balance (arbitrary units)")),
  demo("d-midday-canyon-compact", "A deeper midday trough splits the daily peaks",
       "Synthetic balance by year and hour of day (0\u201323), 2000\u20132025",
       chart(power, "hour", axis_style = "compact", rotation = 310, angle = 36, height_scale = 2.25,
             x_breaks = c(2000, 2005, 2010, 2015, 2020, 2025),
             y_breaks = c(0, 4, 8, 12, 16, 20, 23), palette = diverging_palette,
             colour_limits = c(-5.5, 3), legend_title = "Balance (arbitrary units)")),
  demo("e-geometry-315", "Tall bars flank deep drops and open cells",
       "Synthetic geometry test by column and row, viewed at 315\u00b0 with a baseline of 3",
       geometry_chart(315, "F", "1", 1), geometry_note, width = 9.6),
  demo("e-geometry-135", "Tall bars flank deep drops and open cells",
       "Synthetic geometry test by column and row, viewed at 135\u00b0 with a baseline of 3",
       geometry_chart(135, "A", "5", -1), geometry_note, width = 9.6)
)

logo_path <- "assets/brand/pterosaur-simplified.svg"
logo_view <- "20 180 1220 900"
logo_width <- .60
logo_height <- logo_width * 900 / 1220
logo_y <- .37
logo_line <- grep("<path ", readLines(logo_path, warn = FALSE), value = TRUE)
stopifnot(length(logo_line) == 1L)
logo <- png::readPNG(rsvg::rsvg_png(logo_path, width = 360), native = TRUE)
licence_lines <- readLines("assets/fonts/lato/Lato-OFL.txt", warn = FALSE)
licence <- paste(sub("[[:blank:]]+$", "", licence_lines), collapse = "\n")
stopifnot(!grepl("]]>", licence, fixed = TRUE))

height <- 8.4
left <- .42
inches <- function(n) grid::unit(n, "in")
draw_text <- function(text, x, y, size, face = "Regular", colour = grey, align_ink = FALSE) {
  if (align_ink) {
    # Align the first glyph's visible left edge. Use high-resolution metrics
    # to avoid FreeType's rounding to whole pixels at 72 dpi.
    glyph <- systemfonts::glyph_info(substr(text, 1, 1), size = size, res = 720, path = fonts[[face]])
    x <- x - glyph$bbox[[1]][1] / 720
  }
  gp <- grid::gpar(col = colour, fontsize = size,
                   fontfamily = if (face == "Black") title_family else body_family,
                   fontface = if (face == "Bold") "bold" else "plain")
  grid::grid.text(text, inches(x), inches(y), just = c("left", "bottom"), gp = gp)
}

field <- function(label, body, y, right) {
  size <- 11.5
  x <- left
  draw_text(label, x, y, size, "Bold", align_ink = TRUE)
  metrics <- function(text, face) {
    systemfonts::string_width(text, size = size, res = 720, path = fonts[[face]]) / 720
  }
  bearing <- systemfonts::glyph_info(substr(label, 1, 1), size = size, res = 720,
                                    path = fonts[["Bold"]])$bbox[[1]][1] / 720
  x <- x - bearing + metrics(label, "Bold") + metrics(" ", "Regular")
  stopifnot(x + metrics(body, "Regular") < right)
  draw_text(body, x, y, size)
}

draw <- function(demo, vector) {
  right <- demo$width - left
  grid::grid.newpage()
  # Shared, single-line font-metric slots across all six canvases.
  draw_text(demo$title, left, height - .64, 32, "Black", ink, align_ink = TRUE)
  draw_text(demo$subtitle, left, height - .93, 15.5, align_ink = TRUE)
  plot_top <- height - 1.02
  plot_bottom <- if (is.null(demo$notes)) 1.12 else 1.31
  panel <- grid::viewport(x = inches((left + right) / 2), y = inches((plot_top + plot_bottom) / 2),
                          width = inches(right - left), height = inches(plot_top - plot_bottom))
  print(demo$plot, vp = panel, newpage = FALSE)
  field("Source:", "Synthetic demonstration data generated in R.", if (is.null(demo$notes)) .88 else 1.08, right)
  if (!is.null(demo$notes)) field("Notes:", demo$notes, .88, right)
  grid::grid.lines(inches(c(left, right)), inches(c(.70, .70)), gp = grid::gpar(col = "#D7DAE1"))
  if (!vector) {
    grid::grid.raster(logo, inches(left + logo_width / 2), inches(logo_y),
                      inches(logo_width), inches(logo_height))
  }
  draw_text("THE DATA DECODED", left + logo_width + .14, logo_y - .068, 12, colour = ink)
}

export <- function(demo) {
  width <- demo$width
  png_path <- file.path(output, paste0(demo$key, ".png"))
  svg_path <- file.path(output, paste0(demo$key, ".svg"))
  png_temp <- tempfile(fileext = ".png")
  svg_temp <- tempfile(fileext = ".svg")
  on.exit(unlink(c(png_temp, svg_temp)), add = TRUE)
  render <- function(device, vector) {
    device()
    on.exit(grDevices::dev.off())
    draw(demo, vector)
  }
  render(function() ragg::agg_png(png_temp, width, height, units = "in", res = 300,
                                  background = paper), FALSE)
  render(function() svglite::svglite(svg_temp, width, height, bg = paper, fix_text_size = FALSE), TRUE)
  svg <- paste(readLines(svg_temp, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  # The aliases distinguish the exact registered faces on the R devices.
  # In the SVG use CSS weights and embed only the glyphs needed by each chart.
  svg <- gsub('font-family: "TDD Demo Title";', 'font-weight: 900; font-family: "Lato";', svg, fixed = TRUE)
  svg <- gsub('font-family: "TDD Demo Body";', 'font-family: "Lato";', svg, fixed = TRUE)
  stopifnot(grepl("font-weight: 900;", svg, fixed = TRUE),
            grepl("font-weight: bold;", svg, fixed = TRUE))
  css <- paste0("<style type=\"text/css\"></style>\n<metadata><![CDATA[\n", licence, "\n]]></metadata>")
  svg <- sub("(<svg\\b[^>]*>)", paste0("\\1\n", css), svg, perl = TRUE)
  mark <- sprintf('<svg x="%.3f" y="%.3f" width="%.3f" height="%.3f" viewBox="%s">%s</svg>',
                  left * 72, (height - logo_y - logo_height / 2) * 72, logo_width * 72,
                  logo_height * 72, logo_view, logo_line)
  svg <- sub("</svg>", paste0(mark, "\n</svg>"), svg, fixed = TRUE)
  writeLines(svg, svg_temp, useBytes = TRUE)
  run_optimizer(c(shQuote(svg_temp), shQuote(svg_path), "--format", font_format))
  stopifnot(file.copy(png_temp, png_path, overwrite = TRUE))
  message(demo$key, "  ", round(file.info(svg_path)$size / 1024), " KiB SVG")
}
# With the second argument "compact", render just the two comparison views.
invisible(lapply(if (compact_only) Filter(function(d) endsWith(d$key, "-compact"), demos) else demos, export))
