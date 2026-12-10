# Recount from cached rows with base-R keys and an independent literal code crosswalk.
one_year <- function(dates) all(!is.na(dates) & substr(dates, 1, 4) == "2025")
shooting_keys <- unique(incident_raw$incident_key[substr(incident_raw$occur_date, 1, 4) == "2025"])
sus_audit <- suspect_raw[suspect_raw$incident_key %in% shooting_keys, ]
vic_audit <- ny_victim_raw[ny_victim_raw$incident_key %in% shooting_keys, ]
stopifnot(one_year(incident_raw$occur_date), one_year(chi_arrests_raw$arrest_date),
          one_year(chi_victim_raw$date), !anyDuplicated(shooting_keys),
          !anyDuplicated(sus_audit[c("incident_key", "perp_id")]),
          !anyDuplicated(vic_audit[c("incident_key", "victim_id")]))
nypd_audit_map <- c("BLACK"="Black", "BLACK HISPANIC"="Hispanic", "WHITE HISPANIC"="Hispanic",
  "WHITE"="White", "ASIAN / PACIFIC ISLANDER"="Asian/Pacific Islander",
  "AMERICAN INDIAN/ALASKAN NATIVE"="Other", "UNKNOWN"="Unknown", "[blank]"="Unknown")
cpd_audit_map <- c(nypd_audit_map, "AMER INDIAN / ALASKAN NATIVE"="Other", "UNKNOWN / REFUSED"="Unknown")
cpd_victim_audit_map <- c(BLK="Black", WBH="Hispanic", WWH="Hispanic", WHI="White",
  API="Asian/Pacific Islander", I="Other", UNKNOWN="Unknown", "[blank]"="Unknown")
recount <- function(city_name, series, codes, crosswalk) {
  observed <- unname(crosswalk[race_key(codes)])
  counts <- as.integer(table(factor(observed, levels = groups)))
  staged <- filter(composition, city == city_name, measure == series)
  stopifnot(!anyNA(observed))
  tibble(city = city_name, series, group = groups, recounted = counts,
         processed = staged$count[match(groups, staged$group)])
}
# CPD publishes the attempt status in the text even where the statute code matches murder.
charge_hits <- sapply(1:4, function(i) {
  statute <- chi_arrests_raw[[paste0("charge_", i, "_statute")]]
  description <- chi_arrests_raw[[paste0("charge_", i, "_description")]]
  grepl("^720 ILCS 5(\\.0)?/9-[12]($|[-( ])", statute) &
    grepl("^MURDER", description) & !grepl("ATTEMPT", description)
})
leading_rows <- !duplicated(chi_arrests_raw$cb_no) & charge_hits[, 1]
any_rows <- !duplicated(chi_arrests_raw$cb_no) & rowSums(charge_hits) > 0
stopifnot(!anyDuplicated(chi_arrests_raw$cb_no), !anyDuplicated(chi_victim_raw$unique_id))
audit <- bind_rows(
  recount(ny, "Listed shooting suspects", sus_audit$perp_race, nypd_audit_map),
  recount(ny, "Shooting victims", vic_audit$victim_race, nypd_audit_map),
  recount(chi, "Leading homicide arrests (18+)", chi_arrests_raw$race[leading_rows], cpd_audit_map),
  recount(chi, "Any listed homicide charge (18+)", chi_arrests_raw$race[any_rows], cpd_audit_map),
  recount(chi, "Shooting victims", chi_victim_raw$race[chi_victim_raw$gunshot_injury_i == "YES"], cpd_victim_audit_map))
stopifnot(all(audit$recounted == audit$processed))
snapshot_checks <- tibble(
  statistic = c("NYC incidents", "NYC incidents with listed suspect", "NYC suspect-incident pairs",
    "NYC victim-incident pairs", "NYC victim pairs with known demographics",
    "Chicago leading charge bookings", "Chicago any charge bookings", "Chicago gunshot victimization IDs"),
  recounted = c(length(shooting_keys), length(unique(sus_audit$incident_key)), nrow(sus_audit),
    nrow(vic_audit), sum(nypd_audit_map[race_key(vic_audit$victim_race)] != "Unknown"),
    sum(leading_rows), sum(any_rows), sum(chi_victim_raw$gunshot_injury_i == "YES")),
  original_snapshot = c(688,442,583,856,855,148,149,1862))
stopifnot(all(snapshot_checks$recounted > 0))
save_table(audit, "independent-demographic-recount")
save_table(snapshot_checks, "snapshot-reconciliation")
audit_pop <- bind_rows(lapply(c(ny, chi), function(city_name) {
  x <- filter(acs_cells, city == city_name)
  cells <- setNames(x$estimate, as.integer(x$line))
  reported <- setNames(x$moe_90_source, as.integer(x$line))
  stopifnot(all(reported >= 0 | reported == -555555555))
  reported[reported == -555555555] <- 0
  line_sets <- list(Black = 4, Hispanic = 12, White = 3, "Asian/Pacific Islander" = 6:7,
                    Other = c(5,8,9), Total = 1)
  totals <- vapply(line_sets, function(ids) sum(cells[as.character(ids)]), 0)
  margins <- vapply(line_sets, function(ids) sqrt(sum(reported[as.character(ids)]^2)), 0)
  staged <- filter(population, city == city_name)
  p <- match(names(totals), staged$group)
  stopifnot(sum(head(totals, -1)) == totals[["Total"]],
    all(totals == staged$count[p]), all(margins == staged$moe_90_count[p]))
  tibble(city = city_name, geo_id = unique(x$geo_id), group = names(totals),
    estimate = unname(totals), source_moe_90 = unname(margins))
}))
save_table(audit_pop, "population-reconciliation")
save_table(tibble(first_suspect_status = replace_na(ny_report[["PERP STATUS DESCRIPTION"]], "Missing"),
  race_recorded = !is.na(ny_report[["PERP RACE"]])) |>
    count(first_suspect_status, race_recorded, name = "victim_rows"), "nyc-homicide-workbook-status")

shooting_scope <- bind_rows(
  count(transmute(ny_victims, category = if_else(stat_murder_flg == "Y",
    "Flagged as statistical murder", "No statistical murder flag")), category, name = "records") |>
    mutate(city = ny, .before = 1),
  count(transmute(chi_victims, category = case_when(
    gunshot_injury_i == "YES" & unique_id %in% chi_homicide$unique_id ~ "Firearm homicide",
    gunshot_injury_i == "YES" ~ "Non-fatal shooting",
    gunshot_injury_i == "NO" & unique_id %in% chi_homicide$unique_id ~ "Homicide without gunshot injury",
    TRUE ~ "Other gunshot flag or classification")), category, name = "records") |>
    mutate(city = chi, .before = 1))
save_table(shooting_scope, "shooting-victimization-scope")

shooting_rates <- filter(composition, measure == "Shooting victims", group %in% groups) |>
  select(city, group, victimizations = count, known, total, share_known_pct, share_all_pct, population) |>
  bind_rows(filter(composition, measure == "Shooting victims", group == "Black") |>
    transmute(city, group = "Total", victimizations = total, known, total,
              share_known_pct = 100, share_all_pct = 100,
              population = vapply(city, function(x) get_value(x, "Resident population", "Total", "count"), 0))) |>
  mutate(population = if_else(group == "Unknown", NA_real_, population)) |>
  left_join(select(population, city, group, population_moe_90 = moe_90_count), by = c("city", "group")) |>
  mutate(population_moe_90 = if_else(group == "Unknown", NA_real_, population_moe_90),
         rate_per_100k = 100000 * victimizations / population)
save_table(shooting_rates, "shooting-victimization-rates")

# Derive the comparison independently from the recount and the B03002 cells.
victim_recount <- audit[audit$series == "Shooting victims", ]
ny_counts <- setNames(victim_recount$recounted[victim_recount$city == ny], groups)
chi_counts <- setNames(victim_recount$recounted[victim_recount$city == chi], groups)
ny_pops <- setNames(audit_pop$estimate[audit_pop$city == ny], audit_pop$group[audit_pop$city == ny])
chi_pops <- setNames(audit_pop$estimate[audit_pop$city == chi], audit_pop$group[audit_pop$city == chi])
stopifnot(identical(unique(audit_pop$geo_id), c("1600000US3651000", "1600000US1714000")),
          setequal(vic_audit$incident_key, shooting_keys),
          all(chi_victim_raw$gunshot_injury_i %in% c("YES", "NO")))
shooting_comparison <- tibble(group = c("Total", groups),
  nyc_victimizations = c(sum(ny_counts), unname(ny_counts)),
  chicago_victimizations = c(sum(chi_counts), unname(chi_counts)),
  nyc_population = unname(ny_pops[group]), chicago_population = unname(chi_pops[group]),
  nyc_rate = 100000 * nyc_victimizations / nyc_population,
  chicago_rate = 100000 * chicago_victimizations / chicago_population,
  chicago_to_nyc_rate_ratio = chicago_rate / nyc_rate,
  nyc_known_share_pct = if_else(group == "Unknown", NA_real_,
    100 * nyc_victimizations / sum(ny_counts[groups[1:5]])),
  chicago_known_share_pct = if_else(group == "Unknown", NA_real_,
    100 * chicago_victimizations / sum(chi_counts[groups[1:5]]))) |>
  mutate(across(ends_with("_known_share_pct"), ~ if_else(group == "Total", 100, .x)))
for (city_name in c(ny, chi)) {
  row <- shooting_rates[shooting_rates$city == city_name, ]
  idx <- match(row$group, shooting_comparison$group)
  expected <- if (city_name == ny) shooting_comparison$nyc_rate else shooting_comparison$chicago_rate
  expected_share <- if (city_name == ny) shooting_comparison$nyc_known_share_pct else shooting_comparison$chicago_known_share_pct
  stopifnot(isTRUE(all.equal(unname(row$rate_per_100k), expected[idx])),
            isTRUE(all.equal(row$share_known_pct, expected_share[idx])))
}
save_table(shooting_comparison, "shooting-victimization-comparison")

citywide <- filter(shooting_comparison, group == "Total")
preliminary <- benchmarks$reference[benchmarks$metric == "Chicago shooting victimizations"]
stopifnot(length(preliminary) == 1L)
citywide_checks <- tibble(
  chicago_to_nyc_population_ratio = citywide$chicago_population / citywide$nyc_population,
  chicago_to_nyc_count_ratio = citywide$chicago_victimizations / citywide$nyc_victimizations,
  chicago_to_nyc_rate_ratio = citywide$chicago_to_nyc_rate_ratio,
  chicago_preliminary_count = preliminary,
  chicago_preliminary_rate = 100000 * preliminary / citywide$chicago_population,
  chicago_preliminary_rate_ratio = chicago_preliminary_rate / citywide$nyc_rate,
  nyc_unknown_pct = 100 * ny_counts[["Unknown"]] / citywide$nyc_victimizations,
  chicago_unknown_pct = 100 * chi_counts[["Unknown"]] / citywide$chicago_victimizations)
save_table(citywide_checks, "shooting-citywide-validation")
save_table(filter(shooting_rates, group %in% groups[1:5]) |>
  mutate(rate_if_all_unknown_assigned = 100000 * (victimizations + total - known) / population) |>
  select(city, group, rate_per_100k, rate_if_all_unknown_assigned), "shooting-unknown-sensitivity")

# Keep identifiers private. Report only the qualifying charge in any-slot-only bookings.
extra_charges <- which(charge_hits & any_rows & !leading_rows, arr.ind = TRUE)
additional_charges <- lapply(seq_len(nrow(extra_charges)), function(n) {
  i <- extra_charges[n, 1L]
  slot <- extra_charges[n, 2L]
  tibble(slot, statute = chi_arrests_raw[[paste0("charge_", slot, "_statute")]][i],
    description = chi_arrests_raw[[paste0("charge_", slot, "_description")]][i],
    race = chi_arrests_raw$race[i])
})
audit_schema <- tibble(slot = integer(), statute = character(), description = character(), race = character())
save_table(bind_rows(audit_schema, bind_rows(additional_charges)), "chicago-any-slot-only-audit")
