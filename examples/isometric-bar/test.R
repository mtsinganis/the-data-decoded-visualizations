# Run from the repository root: Rscript examples/isometric-bar/test.R
source("R/geom_isometric_bar.R")

near <- function(x, y, tolerance = 1e-10) {
  stopifnot(isTRUE(all.equal(x, y, tolerance = tolerance, check.attributes = FALSE)))
}

expect_error <- function(expr, pattern) {
  error <- tryCatch({
    force(expr)
    NULL
  }, error = identity)
  if (is.null(error) || !grepl(pattern, conditionMessage(error), fixed = TRUE)) {
    stop("Expected error containing: ", pattern, call. = FALSE)
  }
}

polygon_layer <- function(plot) {
  layer <- Filter(function(layer) inherits(layer$geom, "GeomPolygon"), plot$layers)
  if (length(layer)) layer[[1]]$data else NULL
}

d <- expand.grid(period = 2020:2022, month = factor(month.abb[1:3], levels = month.abb[1:3]))
d$value <- c(-9, 0, 12, 3, NA, -6, 15, 2, 4)
p <- isometric_bar_chart(d, period, month, value, height_scale = 2, shading = 0)
p_literal <- isometric_bar_chart(d, "period", "month", "value", height_scale = 2, shading = 0)
stopifnot(identical(polygon_layer(p), polygon_layer(p_literal)))

origin <- project_isometric(p, 2020, "Jan", 0)
step_x <- project_isometric(p, 2021, "Jan", 0) - origin
step_y <- project_isometric(p, 2020, "Feb", 0) - origin
step_z <- project_isometric(p, 2020, "Jan", .5) - origin
near(step_x, data.frame(x = 1 / sqrt(2), y = -1 / sqrt(6)))
near(step_y, data.frame(x = 1 / sqrt(2), y = 1 / sqrt(6)))
near(step_z, data.frame(x = 0, y = sqrt(2 / 3)))
near(sum(step_x^2), sum(step_z^2))
near(sum(step_y^2), sum(step_z^2))
near(project_isometric(p, 2021, "Feb", 0, x_offset = -.5), origin + .5 * step_x + step_y)
stopifnot(nrow(project_isometric(p + ggplot2::labs(title = "Test"), 2020:2022, "Jan", 1)) == 3L)

faces <- polygon_layer(p)
stopifnot(nrow(faces) == 4L * (7L * 3L + 1L), !anyNA(faces$value),
          identical(unique(faces$face[faces$zero]), "cap"),
          all(!is.na(faces$stroke[faces$zero])), all(is.na(faces$stroke[!faces$zero])),
          !is.null(polygon_layer(isometric_bar_chart(d[-5, ], period, month, value))),
          is.null(polygon_layer(isometric_bar_chart(transform(d, value = NA_real_), period, month, value))))
test_caps <- function(plot, row, base, scale) {
  polygons <- polygon_layer(plot)
  cap <- polygons[polygons$value == row$value & polygons$face == "cap", ]
  point <- project_isometric(plot, row$period, row$month, max(row$value, base))
  near(colMeans(cap[c("x", "y")]), unlist(point))
  near(unique(cap$height), (row$value - base) * scale)
}
test_caps(p, d[1, ], 0, 2)
test_caps(p, d[3, ], 0, 2)
test_caps(p, d[2, ], 0, 2)
shifted <- isometric_bar_chart(d, period, month, value, baseline = 3, height_scale = .75)
test_caps(shifted, d[2, ], 3, .75)
test_caps(shifted, d[4, ], 3, .75)
stopifnot(all(polygon_layer(shifted)$zero[polygon_layer(shifted)$value == 3]))
for (sign in c(-1, 1)) {
  single_sign <- isometric_bar_chart(transform(d, value = sign * (1 + abs(value))), period, month, value)
  stopifnot(all(sign * polygon_layer(single_sign)$height > 0))
}
flat <- isometric_bar_chart(transform(d, value = 0), period, month, value)
stopifnot(nrow(polygon_layer(flat)) == 4L * nrow(d))

dates <- seq(as.Date("2020-01-01"), by = "month", length.out = 4)
temporal <- data.frame(when = c(dates[4], dates[1]), band = c("B", "A"), value = c(2, 4))
ordered <- isometric_bar_chart(temporal, when, band, value, x_order = rev(dates),
                               y_order = c("B", "C", "A"), x_breaks = dates[c(1, 4)],
                               y_breaks = "C")
spec <- attr(ordered, "isometric_projection")
stopifnot(identical(spec$x, rev(dates)), identical(spec$y, c("B", "C", "A")))
labels <- Filter(function(layer) inherits(layer$geom, "GeomText"), ordered$layers)[[1]]$data$label
stopifnot(identical(labels, c("2020-01-01", "2020-04-01", "C")))
dates_time <- as.POSIXct(c("2025-02-01 00:00:00", "2025-01-01 00:00:00"), tz = "UTC")
hourly <- isometric_bar_chart(data.frame(when = dates_time, band = 1:2, value = 2:3), when, band, value)
stopifnot(identical(attr(hourly, "isometric_projection")$x, sort(dates_time)))

palette <- c("#244C88", "#EFEDE6", "#BA522D")
values <- c(-20, -3, 2, 12, 20, NA)
colours <- iso_colours(values, baseline = 2, palette, c(-3, 12), NULL, "auto")
near(colours$knots, c(0, 1 / 3, 1))
stopifnot(identical(colours$fill, c(palette[1], palette, palette[3], NA_character_)))
custom <- iso_colours(3, 0, palette, c(-12, 8), 3, "diverging")
stopifnot(custom$fill == palette[2])
heat <- iso_colours(values, 2, palette, c(-3, 12), NULL, "sequential")
near(heat$knots, c(0, .5, 1))
even <- iso_colours(0, 0, palette[c(1L, 3L)], c(-5, 20), NULL, "diverging")
stopifnot(even$fill == scales::gradient_n_pal(palette[c(1L, 3L)])(.5))
raw <- isometric_bar_chart(d, period, month, value, colour_limits = c(-10, 20),
                           palette = palette, shading = 0)
lit <- isometric_bar_chart(d, period, month, value, colour_limits = c(-10, 20),
                           palette = palette, shading = .25)
guide <- ggplot2::ggplot_build(lit)$plot$scales$get_scales("colour")
stopifnot(identical(guide$map(polygon_layer(raw)$value), polygon_layer(raw)$fill),
          all(polygon_layer(lit)$fill[!faces$zero] != polygon_layer(raw)$fill[!faces$zero]),
          identical(polygon_layer(lit)$fill[faces$zero], polygon_layer(raw)$fill[faces$zero]))

expect_error(isometric_bar_chart(d, nonexistent, month, value), "unique column")
expect_error(isometric_bar_chart(d[0, ], period, month, value), "at least one row")
expect_error(isometric_bar_chart(rbind(d, d[5, ]), period, month, value), "Duplicate grid coordinate")
expect_error(isometric_bar_chart(transform(d, value = Inf), period, month, value), "numeric column")
expect_error(isometric_bar_chart(transform(d, value = "1"), period, month, value), "numeric column")
expect_error(isometric_bar_chart(transform(d, period = NA), period, month, value), "missing coordinates")
expect_error(isometric_bar_chart(d, period, month, value, x_order = c(2020, 2022)), "x_order")
expect_error(isometric_bar_chart(d, period, month, value, x_breaks = 1990), "x_breaks")
expect_error(isometric_bar_chart(d, period, month, value, angle = 90), "angle")
expect_error(isometric_bar_chart(d, period, month, value, angle = 0), "angle")
expect_error(isometric_bar_chart(d, period, month, value, rotation = 360), "rotation")
expect_error(isometric_bar_chart(d, period, month, value, bar_width = 1.1), "bar_width")
expect_error(isometric_bar_chart(d, period, month, value, height_scale = 0), "height_scale")
expect_error(isometric_bar_chart(d, period, month, value, shading = 2), "shading")
expect_error(isometric_bar_chart(d, period, month, value, show_baseline = NA), "show_baseline")
expect_error(isometric_bar_chart(d, period, month, value, palette = c("red", "transparent")), "opaque")
expect_error(isometric_bar_chart(d, period, month, value, colour_limits = c(2, 1)), "colour_limits")
expect_error(isometric_bar_chart(d, period, month, value, colour_limits = c(1, 10),
                                 palette_type = "diverging"), "strictly bracket")
expect_error(project_isometric(p, 2099, "Jan", 0), "match chart coordinates")
expect_error(project_isometric(p, 2020:2022, c("Feb", "Mar"), 0), "common length")

# Compare the actual polygon order with independent ray/box intersections.
# Rays are sampled away from shared borders. Each sample recovers which prism
# the viewer should hit first, including when a tall prism sits behind a short one.
stress <- expand.grid(ix = 1:6, iy = 1:4)
stress$value <- c(1, 8, 18, -14, 0, 5, -21, 19, 2, -11, 3, -5,
                  20, 21, -17, NA, -2, 14, 28, 24, 6, -27, 9, -8)
test_order <- function(angle, rotation) {
  args <- list(angle = angle, rotation = rotation, height_scale = .31,
               bar_width = .92, bar_depth = .87, baseline = 1, show_legend = FALSE)
  plot <- do.call(isometric_bar_chart, c(list(stress, "ix", "iy", "value"), args))
  permuted <- do.call(isometric_bar_chart, c(list(stress[c(seq(2, 24, 2), seq(23, 1, -2)), ],
                                                      "ix", "iy", "value"), args))
  polys <- polygon_layer(plot)
  stopifnot(identical(polys, polygon_layer(permuted)))
  sx <- seq(min(polys$x), max(polys$x), length.out = 62)[-c(1, 62)] + .00011
  sy <- seq(min(polys$y), max(polys$y), length.out = 66)[-c(1, 66)] + .00013
  points <- as.matrix(expand.grid(x = sx, y = sy))
  painted <- rep(NA_real_, nrow(points))
  for (face in split(polys, polys$group)) {
    cross <- vapply(1:4, function(i) {
      next_i <- i %% 4 + 1L
      (face$x[next_i] - face$x[i]) * (points[, 2] - face$y[i]) -
        (face$y[next_i] - face$y[i]) * (points[, 1] - face$x[i])
    }, numeric(nrow(points)))
    inside <- rowSums(cross > 0) == 4L | rowSums(cross < 0) == 4L
    painted[inside] <- face$value[1]
  }

  az <- rotation * pi / 180
  el <- angle * pi / 180
  direction <- c(cos(az) * cos(el), sin(az) * cos(el), sin(el))
  origin <- points %*% rbind(c(-sin(az), cos(az), 0),
                             c(-cos(az) * sin(el), -sin(az) * sin(el), cos(el)))
  oracle <- rep(NA_real_, nrow(points))
  closest <- rep(-Inf, nrow(points))
  for (i in which(!is.na(stress$value))) {
    centre <- unlist(stress[i, c("ix", "iy")])
    height <- (stress$value[i] - 1) * .31
    lower <- c(centre - c(.92, .87) / 2, min(0, height))
    upper <- c(centre + c(.92, .87) / 2, max(0, height))
    ray_min <- rep(-Inf, nrow(points))
    ray_max <- rep(Inf, nrow(points))
    for (j in 1:3) {
      if (abs(direction[j]) < 1e-14) {
        ray_max[origin[, j] < lower[j] | origin[, j] > upper[j]] <- -Inf
      } else {
        intersections <- (outer(c(lower[j], upper[j]), origin[, j], "-")) / direction[j]
        ray_min <- pmax(ray_min, pmin(intersections[1, ], intersections[2, ]))
        ray_max <- pmin(ray_max, pmax(intersections[1, ], intersections[2, ]))
      }
    }
    hits <- ray_min <= ray_max & ray_max > closest
    oracle[hits] <- stress$value[i]
    closest[hits] <- ray_max[hits]
  }
  stopifnot(identical(painted, oracle))
  invisible(plot)
}
for (rotation in c(0, 18, 45, 89.8, 90, 137, 180, 222, 270, 315, 359.9)) {
  for (angle in c(18, 35.26439, 63)) test_order(angle, rotation)
}


# Layout and guide options preserve the original prisms and projection.
layer_of <- function(plot, geom) Filter(function(layer) inherits(layer$geom, geom), plot$layers)
compact <- isometric_bar_chart(d, period, month, value, height_scale = 2, shading = 0,
                               axis_style = "compact")
hidden <- isometric_bar_chart(d, period, month, value, height_scale = 2, shading = 0,
                              axis_style = "none", x_title = "Year", show_axis_lines = TRUE)
stopifnot(identical(polygon_layer(compact), faces), identical(polygon_layer(hidden), faces),
          length(layer_of(p, "GeomSegment")) == 4L, length(layer_of(compact, "GeomSegment")) == 2L,
          length(layer_of(hidden, "GeomSegment")) == 2L,
          !length(layer_of(hidden, "GeomText")), is.null(hidden$labels$x))
tick_data <- layer_of(compact, "GeomText")[[1]]$data
stopifnot(nrow(tick_data) == 6L, all(tick_data$vjust == 1))
for (i in seq_len(nrow(tick_data))) {
  tick <- tick_data[i, ]
  radius <- max(.45, .30 * nchar(tick$label, type = "width"))
  stopifnot(tick$y <= iso_label_floor(faces, tick$x, radius, Inf) - .30)
}
titles <- isometric_bar_chart(d, period, month, value, axis_style = "compact",
                              x_title = "Year", y_title = "Month", show_axis_lines = TRUE,
                              show_baseline = FALSE)
stopifnot(titles$labels$x == "Year", titles$labels$y == "Month",
          length(layer_of(titles, "GeomSegment")) == 2L)
cardinal <- isometric_bar_chart(d, period, month, value, rotation = 90, axis_style = "compact")
stopifnot(nrow(layer_of(cardinal, "GeomText")[[1]]$data) == 6L)
expect_error(isometric_bar_chart(d, period, month, value, axis_style = "floating"), "'arg'")
expect_error(isometric_bar_chart(d, period, month, value, show_axis_lines = NA), "show_axis_lines")
expect_error(isometric_bar_chart(d, period, month, value, x_title = c("a", "b")), "x_title")

legend_scale <- function(plot) ggplot2::ggplot_build(plot)$plot$scales$get_scales("colour")
stopifnot(3 %in% legend_scale(shifted)$get_breaks())
mid <- isometric_bar_chart(d, period, month, value, baseline = 3, colour_midpoint = 4,
                           colour_limits = c(-10, 20))
stopifnot(4 %in% legend_scale(mid)$get_breaks())
seq_legend <- isometric_bar_chart(d, period, month, value, baseline = 3, palette_type = "sequential")
stopifnot(3 %in% legend_scale(seq_legend)$get_breaks())
no_ref <- isometric_bar_chart(d, period, month, value, baseline = 3, legend_reference = FALSE)
stopifnot(!3 %in% legend_scale(no_ref)$get_breaks())
legend_plot <- isometric_bar_chart(
  d, period, month, value, baseline = 3, colour_limits = c(-10, 20),
  legend_breaks = c(-7, 3, 15), legend_labels = c("low", "reference", "high"),
  legend_position = "right", legend_width = .2, legend_height = 1.75)
stopifnot(identical(legend_scale(legend_plot)$get_breaks(), c(-7, 3, 15)),
          identical(legend_scale(legend_plot)$get_labels(), c("low", "reference", "high")),
          legend_plot$theme$legend.position == "right")
local({
  grDevices::pdf(NULL)
  on.exit(grDevices::dev.off())
  g <- ggplot2::ggplotGrob(legend_plot)
  box <- g$grobs[[match("guide-box-right", g$layout$name)]]$grobs[[1]]
  bar <- box$layout[box$layout$name == "bar", ]
  near(grid::convertWidth(sum(box$widths[bar$l:bar$r]), "in", valueOnly = TRUE), .2)
  near(grid::convertHeight(sum(box$heights[bar$t:bar$b]), "in", valueOnly = TRUE), 1.75)
})
formatted <- isometric_bar_chart(d, period, month, value, legend_breaks = c(0, 3),
                                 legend_accuracy = .01, legend_position = "top")
stopifnot(identical(legend_scale(formatted)$get_labels(), c("0.00", "3.00")))
custom <- isometric_bar_chart(d, period, month, value, legend_breaks = 3,
                              legend_labels = function(x) paste0(x, "%"))
stopifnot(identical(legend_scale(custom)$get_labels(), "3%"))
expect_error(isometric_bar_chart(d, period, month, value, legend_breaks = 100), "legend_breaks")
expect_error(isometric_bar_chart(d, period, month, value, legend_labels = "zero"), "legend_labels")
expect_error(isometric_bar_chart(d, period, month, value, legend_height = 0), "legend_height")

# Verify exports through the public API, including an overlay and a vector guide.
local({
  png_path <- tempfile(fileext = ".png")
  svg_path <- tempfile(fileext = ".svg")
  on.exit(unlink(c(png_path, svg_path)))
  point <- project_isometric(lit, 2021, "Jan", 0)
  plot <- lit + ggplot2::annotate("text", x = point$x, y = point$y - .25, label = "Baseline")
  ggplot2::ggsave(png_path, plot, device = ragg::agg_png, width = 6, height = 4, dpi = 160)
  ggplot2::ggsave(svg_path, plot, device = svglite::svglite, width = 6, height = 4)
  svg <- paste(readLines(svg_path, warn = FALSE), collapse = "\n")
  stopifnot(file.info(png_path)$size > 1000, file.info(svg_path)$size > 1000,
            grepl("<polygon ", svg, fixed = TRUE), grepl("Baseline</text>", svg, fixed = TRUE),
            !grepl("<image ", svg, fixed = TRUE))
})
cat("Isometric bar tests passed (including 33 ray/box occlusion comparisons).\n")
