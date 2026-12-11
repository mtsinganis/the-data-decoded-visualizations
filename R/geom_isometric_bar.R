# Orthographic grid bars. Source this file, then call isometric_bar_chart().
# The public interface and examples are documented in the repository README.

iso_scalar <- function(value, name, valid, range) {
  if (!is.numeric(value) || is.complex(value) || length(value) != 1L ||
      !is.finite(value) || !valid(value)) {
    stop(name, " must be ", range, ".", call. = FALSE)
  }
}

iso_dimension <- function(values, explicit, name) {
  kind <- function(v) {
    if (is.factor(v) || is.character(v)) return("text")
    if (inherits(v, "Date")) return("date")
    if (inherits(v, "POSIXt")) return("time")
    if (is.numeric(v) && !is.complex(v)) return("number")
    "unsupported"
  }
  valid <- function(v, type) {
    type != "unsupported" && is.null(dim(v)) && !anyNA(v) &&
      (type == "text" || all(is.finite(v)))
  }
  type <- kind(values)
  if (!valid(values, type)) {
    stop(name, " must contain finite numbers, text, factors, Dates or date-times, ",
         "with no missing coordinates.", call. = FALSE)
  }
  if (!is.null(explicit)) {
    if (kind(explicit) != type || !length(explicit) || !valid(explicit, type) ||
        anyDuplicated(explicit) || anyNA(match(values, explicit))) {
      stop(name, "_order must list each observed coordinate once and may include ",
           "additional unused coordinates.", call. = FALSE)
    }
    return(explicit)
  }
  if (is.factor(values)) return(levels(values))
  if (is.character(values)) return(sort(unique(values), method = "radix"))
  sort(unique(values))
}

iso_breaks <- function(levels, breaks, name) {
  if (is.null(breaks)) {
    return(unique(round(seq(1, length(levels), length.out = min(7L, length(levels))))))
  }
  indices <- match(breaks, levels)
  if (anyNA(indices) || anyDuplicated(indices)) {
    stop(name, "_breaks must select distinct coordinates from the ", name,
         " dimension.", call. = FALSE)
  }
  indices
}

iso_camera <- function(angle, rotation) {
  iso_scalar(angle, "angle", function(v) v > 0 && v < 90, "between 0 and 90 degrees (exclusive)")
  iso_scalar(rotation, "rotation", function(v) v >= 0 && v < 360, "in [0, 360) degrees")
  radians <- c(rotation, angle) * pi / 180
  horizontal <- c(cos(radians[1]), sin(radians[1]))
  horizontal[abs(horizontal) < 1e-15] <- 0
  list(horizontal = horizontal, sine = sin(radians[2]), cosine = cos(radians[2]))
}

iso_project <- function(camera, x, y, z) {
  cx <- camera$horizontal[1]
  cy <- camera$horizontal[2]
  data.frame(x = cy * -x + cx * y,
             y = -camera$sine * (cx * x + cy * y) + camera$cosine * z)
}

# x/y identify original grid levels. Offsets are fractions of one grid interval.
# z uses the original value units. Arguments must have length one or a common length.
project_isometric <- function(plot, x, y, z, x_offset = 0, y_offset = 0) {
  spec <- attr(plot, "isometric_projection", exact = TRUE)
  if (is.null(spec)) stop("plot must come from isometric_bar_chart().", call. = FALSE)
  lengths <- lengths(list(x, y, z, x_offset, y_offset))
  if (any(lengths != 1L & lengths != max(lengths))) {
    stop("Projection inputs must have length one or a common length.", call. = FALSE)
  }
  ix <- match(x, spec$x)
  iy <- match(y, spec$y)
  if (anyNA(ix) || anyNA(iy)) stop("Projection x and y must match chart coordinates.", call. = FALSE)
  for (v in list(z, x_offset, y_offset)) {
    if (!is.numeric(v) || is.complex(v) || any(!is.finite(v))) {
      stop("Projection z and offsets must be finite numbers.", call. = FALSE)
    }
  }
  height <- (z - spec$baseline) * spec$height_scale
  if (any(!is.finite(height))) stop("Projected heights must be finite.", call. = FALSE)
  iso_project(spec$camera, ix + x_offset, iy + y_offset, height)
}

iso_colours <- function(values, baseline, palette, limits, midpoint, type) {
  if (!is.null(limits) &&
      (!is.numeric(limits) || is.complex(limits) || length(limits) != 2L ||
       any(!is.finite(limits)) || limits[1] >= limits[2])) {
    stop("colour_limits must be two finite numbers in increasing order.", call. = FALSE)
  }
  if (!is.null(midpoint)) iso_scalar(midpoint, "colour_midpoint", function(v) TRUE, "a finite number")
  if (type == "sequential" && !is.null(midpoint)) {
    stop("colour_midpoint applies to diverging palettes.", call. = FALSE)
  }
  centre <- if (is.null(midpoint)) baseline else midpoint
  observed <- values[!is.na(values)]
  extent <- if (!is.null(limits)) limits else range(c(observed, if (!length(observed)) centre))
  diverging <- type == "diverging" || type == "auto" &&
    (!is.null(midpoint) || extent[1] < centre && extent[2] > centre)
  constant <- is.null(limits) && !diverging && length(unique(observed)) == 1L

  if (diverging) {
    if (is.null(limits) && !(extent[1] < centre && centre < extent[2])) {
      radius <- max(abs(extent - centre))
      if (radius == 0) radius <- max(1, abs(centre) * .05)
      extent <- centre + c(-radius, radius)
    }
    if (!(extent[1] < centre && centre < extent[2])) {
      stop("Diverging colour limits must strictly bracket colour_midpoint (baseline by default).",
           call. = FALSE)
    }
  } else if (extent[1] == extent[2]) {
    radius <- max(1, abs(extent[1]) * .05)
    extent <- extent + c(-radius, radius)
  }
  if (any(!is.finite(extent)) || !is.finite(diff(extent))) {
    stop("Colour range is too large to scale. Rescale z or provide finite colour_limits.",
         call. = FALSE)
  }
  if (is.null(palette)) {
    palette <- if (diverging) c("#28549A", "#F0F1EE", "#B64223") else
      c("#E9F2FC", "#78A9D6", "#19477E")
  }
  if (!is.character(palette) || length(palette) < 2L || anyNA(palette)) {
    stop("palette must contain at least two R colour strings.", call. = FALSE)
  }
  rgba <- tryCatch(grDevices::col2rgb(palette, alpha = TRUE), error = function(e) NULL)
  if (is.null(rgba) || any(rgba[4, ] != 255L)) {
    stop("palette must contain valid opaque colours.", call. = FALSE)
  }

  # Warp the palette knots into the original value range. The colourbar still
  # has linear numeric spacing, including when the two halves differ in length.
  knots <- seq(0, 1, length.out = length(palette))
  if (diverging) {
    # Insert the exact half-colour for an even number of supplied colours.
    if (!.5 %in% knots) {
      middle <- scales::gradient_n_pal(palette)(.5)
      palette <- append(palette, middle, after = length(palette) / 2)
      knots <- sort(c(knots, .5))
    }
    neutral <- (centre - extent[1]) / diff(extent)
    knots <- ifelse(knots <= .5, 2 * knots * neutral,
                    neutral + (2 * knots - 1) * (1 - neutral))
  }
  mapper <- scales::gradient_n_pal(palette, values = knots)
  bounded <- pmin(pmax(values, extent[1]), extent[2])
  list(fill = mapper((bounded - extent[1]) / diff(extent)),
       palette = palette, knots = knots, limits = extent,
       breaks = if (constant) unique(observed) else ggplot2::waiver(), reference = centre)
}

iso_shade <- function(fill, amount) {
  rgb <- grDevices::col2rgb(fill) / 255
  rgb <- rgb * (1 - abs(amount)) + max(0, amount)
  grDevices::rgb(rgb[1, ], rgb[2, ], rgb[3, ])
}

iso_faces <- function(cells, camera, width, depth, shading) {
  view_side <- ifelse(camera$horizontal < 0, -1, 1)
  order_cells <- order(view_side[1] * cells$x + view_side[2] * cells$y, cells$x, cells$y)
  cells <- cells[order_cells, , drop = FALSE]

  # Along every viewing ray, both horizontal cell indices move monotonically
  # toward the camera. Thus signed x + signed y is a back-to-front order for
  # any pair of overlapping projections, independent of the prisms' heights.
  # Two different cells tied on that sum cannot occlude one another.
  face <- list(
    x = cbind(c(1, 1, 1, 1), c(-1, 1, 1, -1), c(0, 0, 1, 1)),
    y = cbind(c(-1, 1, 1, -1), c(1, 1, 1, 1), c(0, 0, 1, 1)),
    cap = cbind(c(-1, 1, 1, -1), c(-1, -1, 1, 1), c(1, 1, 1, 1))
  )
  face$x[, 1] <- view_side[1]
  face$y[, 2] <- view_side[2]
  side_names <- names(face)[c(camera$horizontal != 0, FALSE)]
  light <- c(x = .34 * view_side[1], y = .66 * view_side[2], cap = .90)

  # Build all rows for each kind of face at once, then interleave by cell.
  build <- function(kind, rows) {
    cell <- rep(rows, each = 4L)
    vertex <- rep(seq_len(4L), length(rows))
    shape <- face[[kind]][vertex, , drop = FALSE]
    lo <- pmin(cells$height[cell], 0)
    hi <- pmax(cells$height[cell], 0)
    coords <- iso_project(camera, cells$x[cell] + shape[, 1] * width / 2,
                         cells$y[cell] + shape[, 2] * depth / 2,
                         ifelse(shape[, 3] == 0, lo, hi))
    shade <- if (kind == "cap") shading * light[kind] else shading * (light[kind] - .8)
    fill <- if (shading == 0) cells$fill[cell] else iso_shade(cells$fill[cell], shade)
    zero <- cells$height[cell] == 0
    fill[zero] <- cells$fill[cell[zero]]
    data.frame(coords, cell = cell, face = rep(kind, length(cell)), vertex = vertex, fill = fill,
               zero = zero, height = cells$height[cell], value = cells$value[cell])
  }
  surfaces <- lapply(c(side_names, "cap"), function(kind) {
    rows <- if (kind == "cap") seq_len(nrow(cells)) else which(cells$height != 0)
    build(kind, rows)
  })
  faces <- do.call(rbind, surfaces)
  faces$group <- (faces$cell - 1L) * 3L + match(faces$face, names(face))
  faces[order(faces$group, faces$vertex), , drop = FALSE]
}

# For each label's approximate horizontal footprint, find the lowest face edge
# crossing it. Moving the label below that envelope leaves the prisms untouched.
iso_label_floor <- function(faces, x, radius, floor) {
  if (!nrow(faces)) return(floor)
  next_vertex <- ifelse(faces$vertex == 4L, seq_len(nrow(faces)) - 3L,
                        seq_len(nrow(faces)) + 1L)
  x2 <- faces$x[next_vertex]
  y2 <- faces$y[next_vertex]
  dx <- x2 - faces$x
  within <- pmin(faces$x, x2) <= x + radius & pmax(faces$x, x2) >= x - radius
  edge_min <- pmin(faces$y, y2)
  sloped <- within & dx != 0
  if (any(sloped)) {
    a <- (x - radius - faces$x[sloped]) / dx[sloped]
    b <- (x + radius - faces$x[sloped]) / dx[sloped]
    enter <- pmax(0, pmin(a, b))
    leave <- pmin(1, pmax(a, b))
    dy <- y2[sloped] - faces$y[sloped]
    edge_min[sloped] <- faces$y[sloped] + pmin(enter * dy, leave * dy)
  }
  min(floor, edge_min[within])
}

iso_frame <- function(camera, nx, ny, low, x_breaks, y_breaks, x_labels, y_labels,
                      style, faces, text_size) {
  edge_x <- if (camera$horizontal[1] < 0) c(.5, nx + .5) else c(nx + .5, .5)
  edge_y <- if (camera$horizontal[2] < 0) c(.5, ny + .5) else c(ny + .5, .5)
  corners <- expand.grid(x = edge_x, y = edge_y)
  frame <- function(z) iso_project(camera, corners$x, corners$y, z)
  edges <- function(corners, start, end) {
    data.frame(x = corners$x[start], y = corners$y[start],
               xend = corners$x[end], yend = corners$y[end])
  }
  ticks <- function(indices, labels, axis) {
    compact <- style == "compact" && all(camera$horizontal != 0)
    height <- if (compact) 0 else low
    if (axis == 1L) {
      start <- iso_project(camera, indices, rep(edge_y[1], length(indices)), height)
      direction <- iso_project(camera, 0, sign(diff(-edge_y)), 0)
    } else {
      start <- iso_project(camera, rep(edge_x[1], length(indices)), indices, height)
      direction <- iso_project(camera, sign(diff(-edge_x)), 0, 0)
    }
    # Projecting an outward step keeps ticks outside the viewing volume.
    end <- transform(start, x = x + .20 * direction$x, y = y + .20 * direction$y)
    text <- transform(start, x = x + .38 * direction$x, y = y + .38 * direction$y)
    hjust <- .5 - .5 * sign(direction$x)
    vjust <- if (direction$x == 0) 1 else .5
    if (compact) {
      text$x <- start$x + .58 * sign(direction$x)
      radius <- pmax(.45, .30 * nchar(labels[indices], type = "width") * text_size / 3.4)
      text$y <- vapply(seq_along(indices), function(i) {
        iso_label_floor(faces, text$x[i], radius[i], start$y[i]) - .31
      }, numeric(1))
      hjust <- .5
      vjust <- 1
      start <- data.frame(x = text$x, y = text$y + .26)
      end <- data.frame(x = text$x, y = text$y + .10)
    }
    list(lines = data.frame(start, xend = end$x, yend = end$y),
         text = data.frame(text, label = labels[indices], hjust = rep(hjust, length(indices)),
                           vjust = rep(vjust, length(indices))))
  }
  base <- frame(0)
  floor <- frame(low)
  xt <- ticks(x_breaks, x_labels, 1L)
  yt <- ticks(y_breaks, y_labels, 2L)
  detached <- style == "detached" || style == "compact" && any(camera$horizontal == 0)
  list(rear = edges(base, c(4, 4), c(2, 3)),
       front = edges(base, c(1, 1), c(2, 3)),
       axes = edges(if (detached) floor else base, c(1, 1), c(2, 3)),
       ticks = rbind(xt$lines, yt$lines), labels = rbind(xt$text, yt$text),
       bounds = if (detached) rbind(base, floor) else base)
}

iso_legend_breaks <- function(colour, breaks, reference) {
  if (!is.null(breaks)) {
    if (!is.numeric(breaks) || is.complex(breaks) || !is.null(dim(breaks)) ||
        any(!is.finite(breaks)) || anyDuplicated(breaks) ||
        any(breaks < colour$limits[1] | breaks > colour$limits[2])) {
      stop("legend_breaks must be distinct finite numbers within the colour limits.", call. = FALSE)
    }
    return(breaks)
  }
  ref <- colour$reference
  if (!reference || !inherits(colour$breaks, "waiver") ||
      ref < colour$limits[1] || ref > colour$limits[2]) return(colour$breaks)
  ticks <- scales::breaks_extended()(colour$limits)
  ticks <- ticks[ticks >= colour$limits[1] & ticks <= colour$limits[2]]
  # Give the added reference some room when it falls close to a default tick.
  gap <- if (length(ticks) > 1L) min(diff(ticks)) else diff(colour$limits)
  sort(c(ticks[abs(ticks - ref) >= .55 * gap], ref))
}

isometric_bar_chart <- function(
    data, x, y, z, angle = atan(1 / sqrt(2)) * 180 / pi, rotation = 315,
    height_scale = NULL, bar_width = .88, bar_depth = .88, baseline = 0,
    palette = NULL, colour_limits = NULL, colour_midpoint = NULL,
    shading = .22, border_width = 0, border_colour = "#435164",
    show_baseline = TRUE, show_legend = TRUE, x_breaks = NULL, y_breaks = NULL,
    x_order = NULL, y_order = NULL, palette_type = c("auto", "sequential", "diverging"),
    legend_title = NULL, label_family = "", label_colour = "#505866",
    axis_text_size = 3.4, axis_style = c("detached", "compact", "none"),
    x_title = NULL, y_title = NULL, show_axis_lines = NULL,
    legend_breaks = NULL, legend_labels = NULL, legend_accuracy = NULL,
    legend_width = NULL, legend_height = NULL,
    legend_position = c("bottom", "top", "left", "right"), legend_reference = TRUE) {
  if (!is.data.frame(data) || nrow(data) == 0L) {
    stop("data must be a data frame with at least one row.", call. = FALSE)
  }
  column <- function(expr, name) {
    if (is.symbol(expr)) expr <- as.character(expr)
    if (!is.character(expr) || length(expr) != 1L || is.na(expr) ||
        sum(names(data) == expr, na.rm = TRUE) != 1L) {
      stop(name, " must name one unique column in data.", call. = FALSE)
    }
    expr
  }
  x_name <- column(substitute(x), "x")
  y_name <- column(substitute(y), "y")
  z_name <- column(substitute(z), "z")
  values <- data[[z_name]]
  if (is.logical(values) && all(is.na(values))) values <- as.numeric(values)
  if (!is.numeric(values) || is.complex(values) || !is.null(dim(values)) || any(is.infinite(values))) {
    stop("z must be a numeric column of finite values or NA.", call. = FALSE)
  }
  palette_type <- match.arg(palette_type)
  camera <- iso_camera(angle, rotation)
  iso_scalar(baseline, "baseline", function(v) TRUE, "a finite number")
  iso_scalar(bar_width, "bar_width", function(v) v > 0 && v <= 1, "in (0, 1]")
  iso_scalar(bar_depth, "bar_depth", function(v) v > 0 && v <= 1, "in (0, 1]")
  iso_scalar(shading, "shading", function(v) v >= 0 && v <= 1, "in [0, 1]")
  iso_scalar(border_width, "border_width", function(v) v >= 0, "nonnegative")
  iso_scalar(axis_text_size, "axis_text_size", function(v) v > 0, "positive")
  axis_style <- match.arg(axis_style)
  legend_position <- match.arg(legend_position)
  if (is.null(show_axis_lines)) show_axis_lines <- axis_style == "detached"
  for (title in c("x_title", "y_title")) {
    option <- get(title)
    if (!is.null(option) && (!is.character(option) || length(option) != 1L || is.na(option))) {
      stop(title, " must be a single text label or NULL.", call. = FALSE)
    }
  }
  for (option_name in c("legend_width", "legend_height", "legend_accuracy")) {
    option <- get(option_name)
    if (!is.null(option)) iso_scalar(option, option_name, function(v) v > 0, "positive")
  }
  if (!is.null(legend_accuracy) && !is.null(legend_labels)) {
    stop("Supply legend_accuracy or legend_labels.", call. = FALSE)
  }
  if (!is.null(legend_labels) && !is.function(legend_labels) &&
      (!is.character(legend_labels) || is.null(legend_breaks) ||
       length(legend_labels) != length(legend_breaks) || anyNA(legend_labels))) {
    stop("legend_labels must be a formatter function or one string per explicit legend break.",
         call. = FALSE)
  }
  for (flag in c("show_baseline", "show_legend", "show_axis_lines", "legend_reference")) {
    option <- get(flag)
    if (!is.logical(option) || length(option) != 1L || is.na(option)) {
      stop(flag, " must be TRUE or FALSE.", call. = FALSE)
    }
  }
  xs <- iso_dimension(data[[x_name]], x_order, "x")
  ys <- iso_dimension(data[[y_name]], y_order, "y")
  ix <- match(data[[x_name]], xs)
  iy <- match(data[[y_name]], ys)
  duplicate <- which(duplicated(data.frame(ix, iy)))
  if (length(duplicate)) {
    i <- duplicate[1]
    stop("Duplicate grid coordinate (x = ", as.character(xs[ix[i]]), ", y = ",
         as.character(ys[iy[i]]), ") at row ", i, ".", call. = FALSE)
  }
  xb <- iso_breaks(xs, x_breaks, "x")
  yb <- iso_breaks(ys, y_breaks, "y")
  distance <- values - baseline
  if (any(is.infinite(distance))) stop("z minus baseline must be finite.", call. = FALSE)
  if (is.null(height_scale)) {
    span <- max(abs(distance), 0, na.rm = TRUE)
    height_scale <- if (span == 0) 1 else .48 * max(3, sqrt(length(xs) * length(ys))) / span
  }
  iso_scalar(height_scale, "height_scale", function(v) v > 0, "positive")
  heights <- distance * height_scale
  if (any(is.infinite(heights))) stop("Scaled heights must be finite.", call. = FALSE)
  colour <- iso_colours(values, baseline, palette, colour_limits, colour_midpoint, palette_type)
  guide_breaks <- iso_legend_breaks(colour, legend_breaks, legend_reference)
  guide_labels <- if (!is.null(legend_accuracy)) scales::label_number(accuracy = legend_accuracy) else
    if (is.null(legend_labels)) ggplot2::waiver() else legend_labels
  observed <- !is.na(values)
  cells <- data.frame(x = ix[observed], y = iy[observed], value = values[observed],
                      height = heights[observed], fill = colour$fill[observed])
  faces <- iso_faces(cells, camera, bar_width, bar_depth, shading)
  low <- min(heights, 0, na.rm = TRUE)
  frame <- iso_frame(camera, length(xs), length(ys), low, xb, yb,
                     as.character(xs), as.character(ys), axis_style, faces, axis_text_size)
  segments <- function(data, colour, width) {
    ggplot2::geom_segment(data = data, ggplot2::aes(x = x, y = y, xend = xend, yend = yend),
                          colour = colour, linewidth = width)
  }

  p <- ggplot2::ggplot() +
    ggplot2::geom_blank(data = frame$bounds, ggplot2::aes(x, y))
  if (show_baseline) p <- p + segments(frame$rear, "#D4D8DF", .27)
  if (nrow(faces)) {
    if (is.null(border_colour)) border_colour <- "#435164"
    faces$stroke <- ifelse(faces$zero | border_width > 0, border_colour, NA_character_)
    faces$stroke_width <- ifelse(faces$zero, max(.22, border_width), border_width)
    p <- p + ggplot2::geom_polygon(
      data = faces, ggplot2::aes(x, y, group = group, fill = I(fill),
                                colour = I(stroke), linewidth = I(stroke_width)),
      linejoin = "round", show.legend = FALSE)
  }
  if (show_baseline) p <- p + segments(frame$front, "#929BA7", .28)
  if (axis_style != "none") {
    if (show_axis_lines) {
      same_frame <- if (axis_style == "compact" && all(camera$horizontal != 0)) TRUE else low == 0
      if (!show_baseline || !same_frame) p <- p + segments(frame$axes, "#929BA7", .28)
      p <- p + segments(frame$ticks, "#929BA7", .25)
    }
    p <- p + ggplot2::geom_text(
      data = frame$labels, ggplot2::aes(x, y, label = label, hjust = hjust, vjust = vjust),
      colour = label_colour, family = label_family, size = axis_text_size,
      check_overlap = axis_style == "compact")
  }

  if (show_legend && any(observed)) {
    # Invisible points train the continuous guide. The polygon layer uses direct
    # (already shaded) face colours and is excluded from the guide.
    legend <- data.frame(x = frame$bounds$x[1], y = frame$bounds$y[1], value = sort(unique(cells$value)))
    p <- p + ggplot2::geom_point(data = legend, ggplot2::aes(x, y, colour = value), alpha = 0) +
      ggplot2::scale_colour_gradientn(
        name = if (is.null(legend_title)) z_name else legend_title,
        colours = colour$palette, values = colour$knots, limits = colour$limits,
        breaks = guide_breaks, labels = guide_labels, oob = scales::squish,
        guide = ggplot2::guide_colourbar(display = "rectangles", nbin = 96))
  }
  p <- p + ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = .06, add = .35)) +
    ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = .06, add = .30)) +
    ggplot2::coord_fixed() +
    ggplot2::theme_void(base_family = label_family) +
    ggplot2::theme(legend.position = legend_position,
                   legend.title = ggplot2::element_text(colour = label_colour, size = 10),
                   legend.text = ggplot2::element_text(colour = label_colour, size = 9))
  if (legend_position %in% c("bottom", "top")) {
    p <- p + ggplot2::theme(legend.key.width = grid::unit(.32, "in"),
                           legend.key.height = grid::unit(.12, "in"))
  }
  # The colourbar spans five theme keys along its long dimension.
  horizontal <- legend_position %in% c("bottom", "top")
  if (!is.null(legend_width)) {
    p <- p + ggplot2::theme(legend.key.width = grid::unit(legend_width / if (horizontal) 5 else 1, "in"))
  }
  if (!is.null(legend_height)) {
    p <- p + ggplot2::theme(legend.key.height = grid::unit(legend_height / if (horizontal) 1 else 5, "in"))
  }
  if (axis_style != "none" && (!is.null(x_title) || !is.null(y_title))) {
    p <- p + ggplot2::labs(x = x_title, y = y_title) +
      ggplot2::theme(
        plot.title.position = "plot",
        axis.title.x = ggplot2::element_text(colour = label_colour, margin = ggplot2::margin(t = 4)),
        axis.title.y = ggplot2::element_text(colour = label_colour, angle = 0, hjust = 0,
                                             margin = ggplot2::margin(r = 6)))
  }
  attr(p, "isometric_projection") <- list(
    x = xs, y = ys, baseline = baseline, height_scale = height_scale, camera = camera)
  p
}
