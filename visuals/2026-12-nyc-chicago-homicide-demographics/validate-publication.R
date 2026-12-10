# Source after analysis.R has built the tables and final plots.
story <- readLines(file.path(project, "story.md"), encoding = "UTF-8", warn = FALSE)
post <- readLines(file.path(project, "post.md"), encoding = "UTF-8", warn = FALSE)
charts <- c("shooting-victimization-rates", "demographic-breakdown", "population-and-police-records")
measures <- list(c("Shooting victims", "Listed shooting suspects"),
                 c("Homicide victims", "Any listed homicide charge (18+)"))
pct1 <- function(x) sprintf("%.1f%%", x)
dec1 <- function(x) sprintf("%.1f", x)
commas <- function(n) format(n, big.mark = ",", scientific = FALSE, trim = TRUE)
has <- function(lines, terms) {
  joined <- paste(lines, collapse = "\n")
  absent <- terms[!vapply(terms, grepl, logical(1), x = joined, fixed = TRUE)]
  if (length(absent)) stop("Publication text missing calculated values: ", paste(absent, collapse = " | "))
}
svg_text <- function(name) {
  lines <- readLines(file.path(project, "plots", paste0(name, ".svg")), encoding = "UTF-8", warn = FALSE)
  sub("^.*?>", "", sub("</text>.*$", "", grep("<text ", lines, value = TRUE)), perl = TRUE)
}
check_labels <- function(expected, observed, pattern) {
  displayed <- grep(pattern, observed, value = TRUE)
  if (!identical(sort(expected), sort(displayed))) stop("Calculated and SVG labels differ: ", pattern)
}
chart_files <- sub("^  - file: plots/(.*)\\.svg$", "\\1", grep("^  - file:", story, value = TRUE))
chart_markers <- grep("^<!-- chart: ", story, value = TRUE)
stopifnot(identical(chart_files, charts),
          identical(chart_markers, paste0("<!-- chart: plots/", charts, ".svg -->")),
          "status: published" %in% story, any(grepl('^description: .*shooting victimization rates', story)),
          'slug: "nyc-chicago-homicide-demographics"' %in% story,
          identical(sort(list.files(file.path(project, "plots"))),
                    sort(c(paste0(charts, ".png"), paste0(charts, ".svg")))))
alts <- sub('^    alt: "(.*)"$', "\\1", grep("^    alt:", story, value = TRUE))
post_alts <- post[which(post == "ALT") + 2L]
stopifnot(length(alts) == 3L, all(nchar(alts) <= 1000L), identical(alts, post_alts),
          identical(grep("^Image ", post, value = TRUE), paste0("Image `plots/", charts, ".png`")),
          identical(grep("^## Post ", post, value = TRUE), paste("## Post", 1:4)))
post_text <- post[grep("^## Post [1-4]$", post) + 2L]
weighted <- gsub("https://[^[:space:]]+", strrep("x", 23), post_text)
stopifnot(all(nchar(weighted) <= 280L))


rate_svg <- svg_text(charts[1])
detail_svg <- svg_text(charts[2])
combined_svg <- svg_text(charts[3])
stopifnot(identical(paste(combined_svg[1:2], collapse = " "),
  "Combined Black and Hispanic shares exceed 97% in selected NYC and Chicago police records"))
valid_groups <- groups[1:5]
selected_rows <- bind_rows(
  filter(composition, city == ny, measure %in% c("Resident population", measures[[1]])),
  filter(composition, city == chi, measure %in% c("Resident population", measures[[2]])))
selected_rows <- filter(selected_rows, group %in% valid_groups)
stopifnot(all(filter(shooting_comparison, group %in% valid_groups)$chicago_to_nyc_rate_ratio > 1))
for (partition in split(selected_rows, list(selected_rows$city, selected_rows$measure), drop = TRUE)) {
  stopifnot(nrow(partition) == length(valid_groups), length(unique(partition$known)) == 1L,
            sum(partition$count) == unique(partition$known),
            isTRUE(all.equal(partition$share_known_pct, 100 * partition$count / sum(partition$count))),
            isTRUE(all.equal(partition$difference_pp,
              100 * partition$count / sum(partition$count) - partition$population_share_pct)))
}
detail_shares <- dec1(selected_rows$share_known_pct)
check_labels(paste0(detail_shares, "%"), detail_svg, "^[0-9]+\\.[0-9]%$")
check_labels(dec1(shooting_rates$rate_per_100k[shooting_rates$group %in% c("Total", valid_groups)]),
             rate_svg, "^[0-9]+\\.[0-9]$")
for (i in 1:2) {
  city_name <- c(ny, chi)[i]
  police <- measures[[i]][2]
  victims <- measures[[i]][1]
  get <- function(measure, group, col) get_value(city_name, measure, group, col)
  has(detail_svg, c(paste(get(victims, combined, "known"), c("shooting", "homicide")[i], "victims"),
                    paste(get(police, combined, "known"), c("listed suspect records", "adult murder arrest records")[i])))
  has(combined_svg, c(pct1(get("Resident population", combined, "share_known_pct")),
                     pct1(get(police, combined, "share_known_pct")),
    sprintf("records (n = %d)", get(police, combined, "known")),
    sprintf("%s Black \u00b7 %s Hispanic", pct1(get(police, "Black", "share_known_pct")),
            pct1(get(police, "Hispanic", "share_known_pct")))))
  has(story, c(
    paste("**", get(police, combined, "count"), " of ", get(police, combined, "known"), sep = ""),
    pct1(get(victims, "Black", "share_known_pct")),
    pct1(get(police, "Black", "share_known_pct")),
    pct1(get("Resident population", "Black", "share_known_pct")),
    dec1(get(police, "Black", "difference_pp")),
    dec1(abs(get(police, "Hispanic", "difference_pp"))),
    dec1(abs(get(victims, "Hispanic", "difference_pp")))
  ))
}
ratio_display <- dec1(citywide_checks$chicago_to_nyc_rate_ratio)
coverage_display <- pct1(scope$value[scope$check == "NYC incidents with a listed suspect (%)"])
has(rate_svg, c(paste("was", ratio_display, "times New York City's"),
                dec1(c(citywide$nyc_rate, citywide$chicago_rate)),
                paste(commas(c(citywide$nyc_victimizations, citywide$chicago_victimizations)),
                      "recorded victimizations")))
has(detail_svg, coverage_display)
has(story, c(paste(ratio_display, "times"), sprintf("%.2f", c(citywide_checks$chicago_to_nyc_rate_ratio,
  citywide_checks$chicago_preliminary_rate_ratio)), commas(citywide_checks$chicago_preliminary_count),
  pct1(c(citywide_checks$nyc_unknown_pct, citywide_checks$chicago_unknown_pct)),
  pct1(shooting_comparison$nyc_known_share_pct[shooting_comparison$group %in% c("Black","Hispanic")]),
  pct1(shooting_comparison$chicago_known_share_pct[shooting_comparison$group %in% c("Black","Hispanic")])))
has(alts[1], c(ratio_display, dec1(c(citywide$nyc_rate, citywide$chicago_rate)),
                commas(c(citywide$nyc_victimizations, citywide$chicago_victimizations))))
has(c(alts[2], alts[3]), coverage_display)
has(post_text[1], paste(ratio_display, "times"))
has(post_text[2], coverage_display)
has(post_text[3], c("97.9%", "97.3%"))
has(post_text[4], "https://mtsinganis.github.io/the-data-decoded-visualizations/projects/nyc-chicago-homicide-demographics/")
message("Publication checks passed. ALT lengths: ", paste(nchar(alts), collapse = ", "),
        ". X text lengths: ", paste(nchar(weighted), collapse = ", "), ".")
