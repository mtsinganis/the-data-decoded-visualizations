# Run from the repository root. The plot uses the existing CSV and local flag files.
suppressPackageStartupMessages(library(grid))
project <- "visuals/2026-12-eu-population-change-2025"
source(file.path(project, "demographic-groups.R"))
demographics <- read_demographic_groups(project)
members <- demographics$members
country_groups <- lapply(demographics$groups, function(in_group) {
  countries <- members[in_group, ]
  countries[order(countries$total_pct, decreasing = TRUE), ]
})
group_counts <- demographics$group_counts
column_counts <- c(demographics$growing, demographics$shrinking)
stopifnot(identical(sort(unlist(lapply(country_groups, function(x) x$iso2), use.names = FALSE)),
                    sort(members$iso2)))

format_rate <- function(x) {
  result <- sub("-", "\u2212", sprintf("%+.2f%%", x))
  result[x != 0 & abs(x) < .005] <- "\u22480.00%"
  result
}
rates <- setNames(format_rate(members$total_pct), members$iso2)
italy_loss <- abs(members$GROW[members$iso2 == "IT"])

group_titles <- c("Natural decline offset", "Growth on both fronts",
                  "Natural decline not fully offset", "Decline on both fronts")
component_labels <- c("Natural change", "Net migration")
group_signs <- lapply(country_groups, function(rows) {
  signs <- lapply(rows[c("NATGROW", "CNMIGRAT")], function(x) unique(sign(x)))
  if (any(lengths(signs) != 1L)) stop("Each group must have a common sign for each component.")
  signs <- unlist(signs, use.names = FALSE)
  stopifnot(all(signs %in% c(-1, 1)))
  signs
})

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

flag_height <- .26
flag_width <- flag_height * 4 / 3
flag_column <- .57
flag_dir <- file.path(project, "data", "flags")
load_flag <- function(iso2) {
  path <- file.path(flag_dir, paste0(tolower(iso2), ".svg"))
  root <- xml2::xml_root(xml2::read_xml(path))
  box <- scan(text = xml2::xml_attr(root, "viewBox"), quiet = TRUE)
  stopifnot(length(box) == 4, all(is.finite(box)), all(box[3:4] > 0))
  stopifnot(abs(box[3] / box[4] - 4 / 3) < 1e-9, flag_width <= flag_column)
  png::readPNG(rsvg::rsvg_png(path, height = 120), native = TRUE)
}
flags <- setNames(lapply(members$iso2, load_flag), members$iso2)
logo <- "assets/brand/pterosaur-simplified.svg"
logo_image <- png::readPNG(rsvg::rsvg_png(logo, width = 360), native = TRUE)

ink <- "#182033"
blue <- "#2455FF"
muted <- "#666666"
region_color <- c("#626B7B", "#75685C")
region_fill <- c("#F7F7F7", "#EAE5E0")
rule_color <- "#D4D5D9"

# Reserve the same number of row slots for both upper groups.
width <- 12
left <- .4
right <- width - left
gutter <- .245
column_width <- (right - left - gutter) / 2
padding <- .22
bottom <- 2.36
header_depth <- 1.04
first_row_depth <- 1.46
row_step <- .43
group_gap <- .48
row_depth <- function(n) first_row_depth + (n - 1) * row_step
upper_depth <- row_depth(max(group_counts[c(1, 3)]))
lower_depth <- row_depth(max(group_counts[c(2, 4)]))
height <- bottom + header_depth + upper_depth + group_gap + lower_depth + .32 + 2.08
table_top <- height - 2.08
first_top <- table_top - header_depth
second_top <- first_top - upper_depth - group_gap

inch <- function(x) unit(x, "in")
text_style <- function(size, face, color = ink) gpar(fontfamily = face, fontsize = size, col = color)
label <- function(text, x, y, size, face = "WorkRegular", color = ink, align = "left") {
  grid.text(text, inch(x), inch(y), just = align, gp = text_style(size, face, color))
}
text_width <- function(text, gp) {
  convertWidth(grobWidth(textGrob(text, gp = gp)), "in", valueOnly = TRUE)
}
baseline_label <- function(text, x, y, gp) {
  grid.text(text, inch(x), inch(y), just = c("left", "bottom"), gp = gp)
}
rule <- function(a, b, y, color = rule_color, line_width = .75) {
  grid.segments(inch(a), inch(y), inch(b), inch(y), gp = gpar(col = color, lwd = line_width))
}
wrap <- function(text, first_width, continuation_width, gp) {
  lines <- character()
  line <- ""
  available <- first_width
  for (word in strsplit(text, " ", fixed = TRUE)[[1]]) {
    candidate <- if (nzchar(line)) paste(line, word) else word
    if (nzchar(line) && text_width(candidate, gp) > available) {
      lines <- c(lines, line)
      available <- continuation_width
      line <- word
    } else {
      line <- candidate
    }
  }
  c(lines, line)
}
field <- function(name, body, y) {
  gp <- text_style(16.5, "LatoRegular", muted)
  offset <- text_width(name, text_style(16.5, "LatoBold")) + text_width(" ", gp)
  lines <- wrap(body, right - left - offset, right - left, gp)
  label(name, left, y, 16.5, "LatoBold", muted)
  for (i in seq_along(lines)) {
    label(lines[i], left + ifelse(i == 1, offset, 0), y - (i - 1) * .27, 16.5, "LatoRegular", muted)
  }
  stopifnot(y - (length(lines) - 1) * .27 >= 1.15)
}

# Fixed digit slots align decimals across the PNG and the outlined SVG.
rate_size <- 20
draw_rate <- function(value, right_edge, y) {
  chars <- strsplit(value, "", fixed = TRUE)[[1]]
  gp <- text_style(rate_size, "WorkRegular")
  digit_width <- max(vapply(as.character(0:9), text_width, numeric(1), gp = gp))
  slots <- vapply(chars, function(x) {
    if (x %in% as.character(0:9)) digit_width else text_width(x, gp)
  }, numeric(1))
  centers <- right_edge - sum(slots) + cumsum(slots) - slots / 2
  label(chars, centers, y, rate_size, "WorkRegular", align = "centre")
}

draw_components <- function(i, x, edge, top) {
  size <- 16
  widths <- vapply(component_labels, text_width, numeric(1), gp = text_style(size, "WorkRegular"))
  step <- (edge - x) / length(component_labels)
  starts <- x + step * (seq_along(component_labels) - 1L)
  sign_slot <- .29
  stopifnot(all(widths + sign_slot < step))
  label(ifelse(group_signs[[i]] > 0, "+", "\u2212"), starts, top - .96, 24, "WorkBold")
  label(component_labels, starts + sign_slot, top - .96, size, color = muted)
}

draw_group <- function(i, x, edge, top, show_header) {
  rows <- country_groups[[i]]
  column <- if (i <= 2) 1L else 2L
  flag_x <- x + flag_width / 2
  name_x <- flag_x + flag_column / 2 + .13
  count <- sprintf("%d of %d", group_counts[i], column_counts[column])
  label(count, x, top - .17, 26, "WorkBold", blue)
  if (show_header) label("Population change", edge, top - .17, 14.4, "WorkMedium", muted, "right")
  stopifnot(text_width(group_titles[i], text_style(21, "WorkSemibold")) <= edge - x)
  label(group_titles[i], x, top - .58, 21, "WorkSemibold")
  draw_components(i, x, edge, top)
  for (j in seq_len(nrow(rows))) {
    iso <- rows$iso2[j]
    y <- top - first_row_depth - (j - 1) * row_step
    grid.raster(flags[[iso]], inch(flag_x), inch(y), width = inch(flag_width), height = inch(flag_height))
    grid.rect(inch(flag_x), inch(y), width = inch(flag_width), height = inch(flag_height),
              gp = gpar(fill = NA, col = "#BBBFC6", lwd = .45))
    stopifnot(text_width(rows$country[j], text_style(20.5, "WorkRegular")) <= edge - name_x - 1.12)
    label(rows$country[j], name_x, y, 20.5)
    draw_rate(rates[[iso]], edge, y)
  }
}

title <- "Why some EU populations grew and others shrank"
subtitle <- "How births, deaths and net migration shaped population change in 2025"
draw <- function(svg = FALSE) {
  grid.newpage()
  # Outline type in the SVG to keep the table alignment independent of installed fonts.
  if (svg) showtext::showtext_begin()
  label("Why some EU populations", left, height - .48, 39, "WorkBold")
  label("grew and others shrank", left, height - 1.030, 39, "WorkBold")
  label(subtitle, left, height - 1.48, 19, color = muted)
  for (column in 1:2) {
    column_left <- left + (column - 1) * (column_width + gutter)
    x <- column_left + padding
    edge <- column_left + column_width - padding
    grid.rect(inch(column_left), inch(bottom), width = inch(column_width),
              height = inch(table_top - bottom), just = c("left", "bottom"),
              gp = gpar(fill = region_fill[column], col = NA))
    count <- as.character(column_counts[column])
    count_style <- text_style(34, "WorkBold")
    heading_baseline <- table_top - .51
    baseline_label(count, x, heading_baseline, count_style)
    baseline_label(c("countries grew", "countries shrank")[column],
                   x + text_width(count, count_style) + .13, heading_baseline,
                   text_style(23, "WorkMedium", region_color[column]))
    rule(x, edge, table_top - .76, "#B7BBC3", 1.20)
    first <- 2 * column - 1
    draw_group(first, x, edge, first_top, show_header = TRUE)
    rule(x, edge, second_top + .20)
    draw_group(first + 1, x, edge, second_top, show_header = FALSE)
  }
  field("Source:", "Eurostat, demo_gind (2025).", 1.95)
  field("Notes:", paste(
    "Figures show total population change as a percentage of average annual population.",
    "Natural change = births \u2212 deaths.",
    "Net migration is calculated as population change not explained by births and deaths and includes corrections and revisions to population figures.",
    if (rates[["IT"]] == "\u22480.00%") sprintf("Italy's %s represents a decline of %s residents.",
                                               rates[["IT"]], format(italy_loss, big.mark = ","))
  ), 1.70)
  rule(left, right, .88, "#D7DAE1")
  if (!svg) grid.raster(logo_image, inch(left + .36), inch(.46),
                       width = inch(.72), height = inch(.72 * 900 / 1220))
  label("THE DATA DECODED", left + .86, .46, 17, "LatoRegular")
  if (svg) showtext::showtext_end()
}

out <- file.path(project, "plots", "eu-population-change-2025-demographic-groups")
png_tmp <- tempfile(fileext = ".png")
ragg::agg_png(png_tmp, width, height, units = "in", res = 300, background = "white")
draw()
dev.off()
png_out <- paste0(out, ".png")
if (!suppressWarnings(file.copy(png_tmp, png_out, overwrite = TRUE))) {
  stopifnot(file.copy(png_tmp, png_out, overwrite = TRUE))
}
unlink(png_tmp)

svg_out <- paste0(out, ".svg")
svglite::svglite(svg_out, width, height, bg = "white")
showtext::showtext_opts(nseg = 3)
draw(svg = TRUE)
dev.off()
svg <- readLines(svg_out, encoding = "UTF-8", warn = FALSE)
mark <- grep("<path ", readLines(logo, warn = FALSE), value = TRUE)
stopifnot(length(mark) == 1)
svg <- sub("</svg>", sprintf(
  '<svg x="%.4f" y="%.4f" width="51.84" height="%.4f" viewBox="20 180 1220 900">%s</svg></svg>',
  72 * left, 72 * (height - .46 - .36 * 900 / 1220), 51.84 * 900 / 1220, mark
), svg, fixed = TRUE)
# Provide a text equivalent for the outlined country rows and counts.
xml_text <- function(x) gsub("<", "&lt;", gsub("&", "&amp;", x, fixed = TRUE), fixed = TRUE)
descriptions <- vapply(seq_along(country_groups), function(i) {
  rows <- country_groups[[i]]
  paste0(group_titles[i], " (", nrow(rows), " countries). ",
         paste(component_labels, ifelse(group_signs[[i]] > 0, "positive", "negative"), collapse = ", "), ". ",
         paste(rows$country, rates[rows$iso2], collapse = ", "), ".")
}, "")
root <- grep("^<svg ", svg)[1]
svg <- append(svg, c(paste0("<title>", xml_text(title), "</title>"),
                     paste0("<desc>", xml_text(paste(subtitle, paste(descriptions, collapse = " "))), "</desc>")),
              after = root)
writeLines(svg, svg_out, useBytes = TRUE)
