# Project-local layout using the repository’s pinned Lato faces, approved mark
# and existing font subset optimizer. Source via chart.R.
library(grid)
source("R/theme_data_decoded.R")

paper <- "#FFFFFF"
ink <- "#172033"
support <- "#666666"
blue <- "#2455FF"
line <- "#E0E4E9"
no_data <- "#E6EBF0"
left <- .33
chart_width <- 8.6
weights <- c(Regular = 400, Bold = 700, Black = 900)
fonts <- setNames(paste("TDD Lato", names(weights)), names(weights))
font_files <- file.path("assets/fonts/lato", paste0("Lato-", names(weights), ".ttf"))
stopifnot(all(file.exists(font_files)))
for (i in seq_along(fonts)) systemfonts::register_font(fonts[i], plain = font_files[i])
matched <- systemfonts::match_fonts(fonts)$path
stopifnot(identical(normalizePath(matched), normalizePath(font_files)))
svg_aliases <- setNames(lapply(seq_along(fonts), function(i) {
  list(plain = list(name = fonts[i], file = font_files[i]))
}), fonts)

logo <- "assets/brand/pterosaur-simplified.svg"
logo_path <- grep("<path ", readLines(logo, warn = FALSE), value = TRUE)
stopifnot(length(logo_path) == 1L)
mark <- png::readPNG(rsvg::rsvg_png(logo, width = 480), native = TRUE)
mark_width <- .43
mark_height <- mark_width * 900 / 1220
brand_y <- .29
inch <- function(x) unit(x, "in")

label <- function(s, x, y, size, face = "Regular", color = ink, align = "left", vjust = .5) {
  grid.text(s, inch(x), inch(y), hjust = match(align, c("left", "center", "right")) / 2 - .5,
            vjust = vjust, gp = gpar(fontfamily = fonts[[face]], fontsize = size, col = color))
}
label_width <- function(s, size, face = "Regular") {
  convertWidth(grobWidth(textGrob(s, gp = gpar(fontfamily = fonts[[face]], fontsize = size))),
               "in", valueOnly = TRUE)
}
wrap_text <- function(text, size, width, face = "Regular", first_width = width) {
  lines <- character()
  current <- ""
  for (word in strsplit(text, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(current)) paste(current, word) else word
    max_width <- if (length(lines)) width else first_width
    if (nzchar(current) && label_width(candidate, size, face) > max_width) {
      lines <- c(lines, current)
      current <- word
    } else {
      current <- candidate
    }
  }
  lines <- c(lines, current)
  widths <- c(first_width, rep(width, length(lines) - 1L))
  stopifnot(all(vapply(lines, label_width, numeric(1), size = size, face = face) <= widths))
  lines
}
header <- function(height, title, subtitle) {
  stopifnot(length(title) == 2L, length(subtitle) == 2L)
  for (i in seq_along(title)) {
    stopifnot(label_width(title[i], 34, "Black") <= chart_width - 2 * left)
    label(title[i], left, height - c(.65, 1.13)[i], 34, "Black", vjust = 0)
  }
  for (i in seq_along(subtitle)) {
    stopifnot(label_width(subtitle[i], 19) <= chart_width - 2 * left)
    label(subtitle[i], left, height - c(1.466, 1.766)[i], 19, color = support, vjust = 0)
  }
}
footer_field <- function(name, value, y) {
  size <- 15
  indent <- label_width(name, size, "Bold") + label_width(" ", size)
  lines <- wrap_text(value, size, chart_width - 2 * left, first_width = chart_width - 2 * left - indent)
  label(name, left, y, size, "Bold", support)
  for (i in seq_along(lines)) label(lines[i], left + if (i == 1L) indent else 0,
                                    y - (i - 1) * .25, size, color = support)
  y - (length(lines) - 1L) * .25
}
footer <- function(notes, svg, source_detail = "", y = 1.37) {
  y <- footer_field("Source:", paste0("Google Trends, Year in Search 2026", source_detail), y)
  if (nzchar(notes)) y <- footer_field("Notes:", notes, y - .25)
  stopifnot(y >= .79)
  grid.lines(inch(c(left, chart_width - left)), inch(.57), gp = gpar(col = line))
  if (!svg) grid.raster(mark, inch(left + mark_width / 2), inch(brand_y), inch(mark_width), inch(mark_height))
  label("THE DATA DECODED", left + mark_width + .12, brand_y, 14, color = support)
}
place_plot <- function(plot, x1, x2, y1, y2) {
  print(plot, vp = viewport(x = inch(mean(c(x1, x2))), y = inch(mean(c(y1, y2))),
                           width = inch(x2 - x1), height = inch(y2 - y1)))
}
swatch <- function(x, y, fill, s = .16) {
  grid.rect(inch(x + s / 2), inch(y), inch(s), inch(s),
            gp = gpar(fill = fill, col = if (fill == no_data) "#A8B0BD" else NA, lwd = .6))
}
legend_items <- function(fills, x, y, size = 14, gap = .25) {
  for (i in seq_along(fills)) {
    swatch(x, y, fills[[i]])
    label(names(fills)[i], x + .23, y, size, color = support)
    x <- x + .23 + label_width(names(fills)[i], size) + gap
  }
  stopifnot(x - gap <= chart_width - left + .05)
}
panel_theme <- theme_data_decoded() + theme_void(base_family = fonts[["Regular"]]) +
  theme(plot.margin = margin(0, 0, 0, 0),
        plot.background = element_rect(fill = paper, colour = NA),
        panel.background = element_rect(fill = paper, colour = NA))
export_chart <- function(filename, height, draw) {
  plot_dir <- Sys.getenv("TDD_PLOT_DIR", file.path(project, "plots"))
  dir.create(plot_dir, recursive = TRUE, showWarnings = FALSE)
  dst <- file.path(plot_dir, filename)
  png_temp <- tempfile("tdd-", tmpdir = dirname(dst), fileext = ".png")
  svg_temp <- tempfile("tdd-", fileext = ".svg")
  optimized <- tempfile("tdd-", tmpdir = dirname(dst), fileext = ".svg")
  on.exit(unlink(c(png_temp, svg_temp, optimized)))

  ragg::agg_png(png_temp, chart_width, height, units = "in", res = 300, background = paper)
  tryCatch(draw(FALSE), finally = invisible(dev.off()))
  svglite::svglite(svg_temp, chart_width, height, bg = paper, user_fonts = svg_aliases)
  tryCatch(draw(TRUE), finally = invisible(dev.off()))

  svg <- paste(readLines(svg_temp, encoding = "UTF-8", warn = FALSE), collapse = "\n")
  svg <- gsub("font-weight: (bold|900);", "", svg)
  for (face in names(weights)) {
    alias <- paste0('font-family: "', fonts[[face]], '";')
    stopifnot(grepl(alias, svg, fixed = TRUE))
    svg <- gsub(alias, sprintf('font-family: "Lato"; font-weight: %d;', weights[[face]]), svg, fixed = TRUE)
  }
  # Use the vector pterosaur in the SVG at the same position and aspect ratio.
  brand <- sprintf('<svg x="%.3f" y="%.3f" width="%.3f" height="%.3f" viewBox="20 180 1220 900">%s</svg>',
                   left * 72, (height - brand_y - mark_height / 2) * 72,
                   mark_width * 72, mark_height * 72, trimws(logo_path))
  license <- paste(trimws(readLines("assets/fonts/lato/Lato-OFL.txt", warn = FALSE), "right"), collapse = "\n")
  if (grepl("^beyond-world-cup-grid-", filename)) {
    flag_license <- trimws(readLines(file.path(project, "data/flags/LICENSE"), warn = FALSE), "right")
    license <- paste(c(license, "", "Flag artwork license (flag-icons 7.5.0)", flag_license), collapse = "\n")
  }
  svg <- sub("</svg>", paste0(brand, "\n<metadata><![CDATA[\n", license, "\n]]></metadata>\n</svg>"),
             svg, fixed = TRUE)
  svg <- sub("(<svg\\b[^>]*>)", '\\1\n<style type="text/css"><![CDATA[]]></style>', svg, perl = TRUE)
  writeLines(svg, svg_temp, useBytes = TRUE)
  optimizer <- "visuals/2026-10-eu-youth-unemployment/optimize-svg-fonts.py"
  status <- system2(Sys.getenv("TDD_SVG_PYTHON", "python"), shQuote(c(optimizer, svg_temp, optimized)),
                    stdout = TRUE, stderr = TRUE)
  if (!is.null(attr(status, "status"))) stop(paste(status, collapse = "\n"))
  stopifnot(file.copy(png_temp, paste0(dst, ".png"), overwrite = TRUE),
            file.copy(optimized, paste0(dst, ".svg"), overwrite = TRUE))
  message("Exported ", filename)
}
