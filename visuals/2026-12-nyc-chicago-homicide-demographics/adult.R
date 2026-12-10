# The age tables provide two exact categories from the five-category B03002 partition.
age_lines <- list(B01001 = c(7:25, 31:49),
                  B01001H = c(7:16, 22:31),
                  B01001I = c(7:16, 22:31))
age_urls <- setNames(paste0("https://www2.census.gov/programs-surveys/acs/summary_file/",
  "2025/table-based-SF/data/1YRData/acsdt1y2025-", tolower(names(age_lines)), ".dat"),
  names(age_lines))

extract_adult_cells <- function(paths) {
  bind_rows(lapply(names(age_lines), function(table) {
    lines <- age_lines[[table]]
    est <- sprintf("%s_E%03d", table, lines)
    moe <- sprintf("%s_M%03d", table, lines)
    data <- read_delim(paths[[table]], delim = "|", col_select = all_of(c("GEO_ID", est, moe)),
                       show_col_types = FALSE)
    row <- filter(data, GEO_ID == "1600000US1714000")
    stopifnot(nrow(row) == 1L)
    tibble(table, geo_id = row$GEO_ID, variable = est, source_url = age_urls[[.env$table]],
           retrieved = format(Sys.time(), "%Y-%m-%d", tz = "UTC"),
           estimate = unlist(row[est], use.names = FALSE),
           moe_90_source = unlist(row[moe], use.names = FALSE))
  }))
}

adult_sensitivity <- function(cells, composition) {
  stopifnot(all(cells$moe_90_source >= 0 | cells$moe_90_source == -555555555))
  adult <- cells |>
    group_by(table) |>
    summarise(adult_population = sum(estimate),
      moe_90_count = sqrt(sum(if_else(moe_90_source == -555555555, 0, moe_90_source)^2)), .groups = "drop")
  adults <- adult$adult_population[adult$table == "B01001"]
  arrests <- filter(composition, city == "Chicago", measure == "Any listed homicide charge (18+)") |>
    transmute(group, arrest_records = count, arrest_share_pct = share_known_pct, all_age_share_pct = population_share_pct)
  arrests <- bind_rows(arrests, tibble(group = "Total",
    arrest_records = sum(arrests$arrest_records[arrests$group %in% c("Black", "Hispanic", "White",
      "Asian/Pacific Islander", "Other", "Unknown")]), arrest_share_pct = 100, all_age_share_pct = 100))
  adult |>
    mutate(group = unname(c(B01001 = "Total", B01001H = "White", B01001I = "Hispanic")[table]),
      adult_share_pct = 100 * adult_population / adults) |>
    left_join(arrests, by = "group") |>
    mutate(difference_pp = arrest_share_pct - adult_share_pct)
}
