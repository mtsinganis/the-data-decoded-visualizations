# Run from the repository root. --refresh retrieves sources; --data-only skips chart exports.
suppressPackageStartupMessages({
  library(dplyr)
  library(readr)
  library(tidyr)
})

project <- "visuals/2026-12-nyc-chicago-homicide-demographics"
data_dir <- file.path(project, "data")
raw <- file.path(data_dir, "raw")
args <- commandArgs(trailingOnly = TRUE)
source(file.path(project, "adult.R"))
if ("--refresh" %in% args) source(file.path(project, "acquire.R"))

retrievals <- read_csv(file.path(raw, "retrieval-log.csv"), col_types = cols(.default = col_character()))
stopifnot(!anyDuplicated(retrievals$file), nrow(retrievals) > 0L)
for (i in seq_len(nrow(retrievals))) {
  path <- file.path(raw, retrievals$file[i])
  if (!identical(digest::digest(file = path, algo = "sha256"), retrievals$sha256[i]))
    stop("Snapshot digest mismatch: ", path)
}
read_source <- function(name) {
  file <- paste0(name, ".json")
  stopifnot(file %in% retrievals$file)
  jsonlite::fromJSON(file.path(raw, file))
}
read_batches <- function(prefix) {
  files <- grep(paste0("^", prefix, "-[0-9]+\\.json$"), retrievals$file, value = TRUE)
  stopifnot(length(files) > 0L)
  bind_rows(lapply(sub("\\.json$", "", files), read_source))
}
save_table <- function(data, name) write_csv(data, file.path(data_dir, paste0(name, ".csv")), na = "")

ny <- "New York City"
chi <- "Chicago"
groups <- c("Black", "Hispanic", "White", "Asian/Pacific Islander", "Other", "Unknown")
combined <- "Black and Hispanic"
mapping <- read_csv(file.path(data_dir, "race-ethnicity-mapping.csv"),
                    col_types = cols(.default = col_character()))
stopifnot(!anyDuplicated(mapping[c("system", "original")]))
race_key <- function(x) {
  x <- toupper(trimws(x))
  x[is.na(x) | x %in% c("", "(NULL)")] <- "[blank]"
  x
}
race_profile <- function(dataset, system, source_race, weights = rep(1L, length(source_race))) {
  profile <- tibble(dataset, system, original = race_key(source_race), n = as.integer(weights)) |>
    count(dataset, system, original, wt = n, name = "records") |>
    left_join(mapping, by = c("system", "original"), relationship = "many-to-one")
  if (anyNA(profile$group)) stop("Unmapped labels in ", dataset, ": ",
                                 paste(profile$original[is.na(profile$group)], collapse = ", "))
  profile
}
keyed <- function(data, key) {
  stopifnot(all(complete.cases(data[key])), !any(unlist(data[key], use.names = FALSE) %in% c("", "(null)")))
  clean <- distinct(data)
  if (anyDuplicated(clean[key])) stop("Conflicting records for key: ", paste(key, collapse = ", "))
  clean
}
police_counts <- function(city, measure, system, source_race) {
  profile <- race_profile(measure, system, source_race)
  tibble(group = groups) |>
    left_join(count(profile, group, wt = records, name = "count"), by = "group") |>
    mutate(city = city, measure = measure, count = replace_na(count, 0L), .before = 1) |>
    select(city, measure, group, count)
}

# ACS mutually exclusive components. Negative MOE values are Census annotations.
acs <- read_delim(file.path(raw, "acs.dat"), delim = "|", show_col_types = FALSE,
                  col_types = cols(GEO_ID = col_character(), .default = col_double()))
places <- c("1600000US3651000", "1600000US1714000")
cells <- acs[match(places, acs$GEO_ID), ]
stopifnot(identical(cells$GEO_ID, places))
used <- c(1L, 3:9, 12L)
acs_cells <- bind_rows(lapply(seq_along(places), function(i) {
  tibble(city = c(ny, chi)[i], geo_id = places[i], line = sprintf("%03d", used),
         estimate = as.numeric(cells[i, sprintf("B03002_E%03d", used)]),
         moe_90_source = as.numeric(cells[i, sprintf("B03002_M%03d", used)]))
}))
pop_partition <- setNames(list(4, 12, 3, 6:7, c(5, 8, 9), integer()), groups)
population <- bind_rows(lapply(c(ny, chi), function(city_name) {
  local <- filter(acs_cells, city == city_name)
  acs_group <- function(lines) {
    x <- local[as.integer(local$line) %in% lines, ]
    # -555555555 denotes a controlled estimate, with no sampling MOE.
    margin <- ifelse(x$moe_90_source == -555555555, 0, x$moe_90_source)
    tibble(count = sum(x$estimate),
           moe_90_count = if (anyNA(margin) || any(margin < 0)) NA_real_ else sqrt(sum(margin^2)))
  }
  partition <- bind_rows(lapply(pop_partition, acs_group), .id = "group")
  stopifnot(sum(partition$count) == acs_group(1)$count)
  bind_rows(partition, mutate(acs_group(c(4, 12)), group = combined),
            mutate(acs_group(1), group = "Total")) |>
    mutate(city = city_name, measure = "Resident population", .before = 1)
}))

# NYC shooting roles are counted independently. The incident key only filters the two child tables.
incident_raw <- read_source("nyc-shooting-incidents")
suspect_raw <- read_batches("nyc-shooting-suspects")
ny_victim_raw <- read_batches("nyc-shooting-victims")
incident <- keyed(incident_raw, "incident_key")
suspects <- keyed(suspect_raw, c("incident_key", "perp_id"))
ny_victims <- keyed(ny_victim_raw, c("incident_key", "victim_id"))
stopifnot(all(suspects$incident_key %in% incident$incident_key),
          all(ny_victims$incident_key %in% incident$incident_key),
          setequal(ny_victims$incident_key, incident$incident_key),
          all(ny_victims$stat_murder_flg %in% c("Y", "N")))

# The 2025 supplementary workbook is a homicide victim report, with first-suspect attributes.
# Its published victim rows are the grain. A multi-victim incident may appear more than once.
ny_report <- readxl::read_excel(file.path(raw, "nyc-homicide-report.xlsx"),
                                sheet = "Non Justified First Subject", skip = 5, col_types = "text")
report_id <- "SHOOTING HOMICIDE INCIDENT ID-ANONY"
stopifnot(all(c(report_id, "Date", "VICTIM RACE", "VICTIM ETHNIC", "PERP RACE", "PERP ETHNIC",
                "PERP STATUS DESCRIPTION") %in% names(ny_report)))
ny_report <- filter(ny_report, !is.na(.data[[report_id]]))
stopifnot(all(format(as.Date(as.numeric(ny_report$Date), origin = "1899-12-30"), "%Y") == "2025"))
ny_homicide_race <- if_else(race_key(ny_report[["VICTIM ETHNIC"]]) == "HISPANIC",
                           "HISPANIC", ny_report[["VICTIM RACE"]])

# The NYC public offense code is deliberately kept as an audited candidate, never used
# as the completed-homicide arrest metric. It lacks a dependable attempt distinction.
ny_arrests_raw <- read_source("nyc-arrest-candidates")
ny_arrests <- keyed(ny_arrests_raw, "arrest_key")
ny_arrests_101 <- filter(ny_arrests, ky_cd == "101")
ny_arrest_values <- read_source("nyc-arrest-race-values")
ny_2024 <- read_source("nyc-arrests-2024-audit")
ny_2024_report <- tibble(ky_cd = c("101", "104", "105", "106"),
  offense = c("Murder and non-negligent manslaughter", "Rape", "Robbery", "Felony assault"),
  enforcement_report_2024 = c(400L, 792L, 12020L, 23807L))
ny_2024_reconciliation <- left_join(ny_2024_report, transmute(ny_2024, ky_cd, public_arrest_file = as.integer(n)),
                                    by = "ky_cd", relationship = "one-to-one") |>
  mutate(file_minus_report = public_arrest_file - enforcement_report_2024)
stopifnot(!anyNA(ny_2024_reconciliation$public_arrest_file))
ny_age <- count(ny_arrests_101, age_group, name = "records")
save_table(ny_2024_reconciliation, "nyc-2024-arrest-reconciliation")
save_table(ny_age, "nyc-2025-arrest-candidate-age")

# CPD's published charge order gives a leading-charge measure and a four-charge sensitivity.
chi_arrests_raw <- read_source("chicago-arrest-candidates")
chi_arrests <- keyed(chi_arrests_raw, "cb_no")
chi_charges <- pivot_longer(chi_arrests, matches("^charge_[1-4]_"),
  names_pattern = "charge_([1-4])_(.*)", names_to = c("slot", ".value")) |>
  filter(!is.na(statute) | !is.na(description)) |>
  mutate(statute_section = sub("^720 ILCS 5(?:\\.0)?/([0-9]+-[0-9]+(?:\\.[0-9]+)?).*", "\\1", statute, perl = TRUE),
         decision = case_when(
           statute_section %in% c("9-1", "9-2") & grepl("ATTEMPT", description) ~ "Excluded attempt",
           statute_section %in% c("9-1", "9-2") & grepl("^MURDER", description) ~ "Included completed murder",
           statute_section %in% c("9-1", "9-2") ~ "Review ambiguous murder statute",
           grepl("^9-", statute_section) | grepl("MURDER|MANSLAUGHTER|HOMICIDE", description) ~ "Excluded other charge",
           TRUE ~ "Unrelated charge"
         ))
stopifnot(!any(chi_charges$decision == "Review ambiguous murder statute"))
chi_first <- filter(chi_charges, slot == "1", decision == "Included completed murder")
chi_any <- filter(chi_charges, decision == "Included completed murder") |> distinct(cb_no, .keep_all = TRUE)
chi_arrest_values <- read_source("chicago-arrest-race-values")
chi_victim_raw <- read_source("chicago-violent-victims")
chi_victims <- keyed(chi_victim_raw, "unique_id")
chi_codes <- read_source("chicago-iucr")
stopifnot(setequal(chi_codes$iucr[chi_codes$index_code == "I"], c("0110", "0130")))
chi_homicide <- filter(chi_victims, victimization_primary == "HOMICIDE", victimization_fbi_cd == "01A",
                       victimization_iucr_cd %in% c(chi_codes$iucr[chi_codes$index_code == "I"], "01XX"))
stopifnot(nrow(chi_homicide) == sum(chi_victims$victimization_fbi_cd == "01A", na.rm = TRUE))
chi_shooting <- filter(chi_victims, gunshot_injury_i == "YES")

police <- bind_rows(
  police_counts(ny, "Listed shooting suspects", "NYPD", suspects$perp_race),
  police_counts(ny, "Shooting victims", "NYPD", ny_victims$victim_race),
  police_counts(ny, "Firearm homicide victims", "NYPD", ny_victims$victim_race[ny_victims$stat_murder_flg == "Y"]),
  police_counts(ny, "Homicide victims", "NYPD", ny_homicide_race),
  police_counts(ny, "Arrests carrying NYPD code 101 (audit only)", "NYPD", ny_arrests_101$perp_race),
  police_counts(chi, "Leading homicide arrests (18+)", "CPD arrests", chi_first$race),
  police_counts(chi, "Any listed homicide charge (18+)", "CPD arrests", chi_any$race),
  police_counts(chi, "Homicide victims", "CPD victims", chi_homicide$race),
  police_counts(chi, "Shooting victims", "CPD victims", chi_shooting$race)
)
stopifnot(all(police$group %in% groups))
race_values <- bind_rows(
  race_profile("NYC historical arrests, all recorded 2025 categories", "NYPD",
               ny_arrest_values$perp_race, ny_arrest_values$n),
  race_profile("NYC 2025 shooting suspects", "NYPD", suspects$perp_race),
  race_profile("NYC 2025 shooting victims", "NYPD", ny_victims$victim_race),
  race_profile("NYC 2025 supplementary homicide victims, race field", "NYPD", ny_report[["VICTIM RACE"]]),
  race_profile("Chicago arrests, all recorded 2025 categories", "CPD arrests", chi_arrest_values$race, chi_arrest_values$n),
  race_profile("Chicago violence reduction victims, all recorded 2025 categories", "CPD victims", chi_victims$race)
)
stopifnot(all(race_key(ny_report[["VICTIM ETHNIC"]]) %in% c("HISPANIC", "[blank]")))
ny_ethnicity <- tibble(original = race_key(ny_report[["VICTIM ETHNIC"]])) |>
  count(original, name = "records") |>
  mutate(dataset = "NYC 2025 supplementary homicide victims, ethnicity field", system = "NYPD",
         group = if_else(original == "HISPANIC", "Hispanic", "Use victim race"),
         rationale = "Explicit Hispanic ethnicity takes precedence; otherwise use the combined victim race field.")
save_table(bind_rows(race_values, ny_ethnicity), "observed-race-values")

composition <- bind_rows(police, population) |>
  group_by(city, measure) |>
  mutate(total = sum(count[group %in% groups]),
         unknown = count[group == "Unknown"], known = total - unknown,
         unknown_pct = 100 * unknown / total) |>
  ungroup()
police_combined <- composition |>
  filter(measure != "Resident population", group %in% c("Black", "Hispanic")) |>
  group_by(city, measure, total, known, unknown, unknown_pct) |>
  summarise(count = sum(count), .groups = "drop") |>
  mutate(group = combined)
composition <- bind_rows(composition, police_combined) |>
  mutate(share_all_pct = 100 * count / total,
         share_known_pct = if_else(group == "Unknown", NA_real_, 100 * count / known))
shares <- composition |>
  filter(group %in% groups) |>
  group_by(city, measure) |>
  summarise(all_sum = sum(share_all_pct), known_sum = sum(share_known_pct, na.rm = TRUE), .groups = "drop")
stopifnot(all(abs(shares$all_sum - 100) < 1e-9), all(abs(shares$known_sum - 100) < 1e-9))
save_table(shares, "share-sum-checks")

pop_share <- filter(composition, measure == "Resident population") |>
  transmute(city, group, population = count, population_share_pct = if_else(group == "Unknown", NA_real_, share_all_pct))
composition <- composition |>
  left_join(pop_share, by = c("city", "group"), relationship = "many-to-one") |>
  mutate(difference_pp = share_known_pct - population_share_pct,
         difference_all_pp = if_else(group == "Unknown", NA_real_, share_all_pct - population_share_pct))
save_table(composition, "demographic-composition")
save_table(acs_cells, "acs-b03002-2025")

rates <- composition |>
  filter(measure %in% c("Homicide victims", "Shooting victims", "Leading homicide arrests (18+)",
                       "Any listed homicide charge (18+)"), group != "Unknown") |>
  transmute(city, measure, group, records = count, all_age_residents = population,
            records_per_100k_all_age_residents = 100000 * count / population)
save_table(rates, "crude-record-rates")

get_value <- function(city_name, measure_name, group_name, field) {
  x <- composition |> filter(city == city_name, measure == measure_name, group == group_name)
  stopifnot(nrow(x) == 1L)
  x[[field]]
}
sus <- function(group, field) get_value(ny, "Listed shooting suspects", group, field)
with_suspect <- n_distinct(suspects$incident_key)
checks <- tibble(metric = c(
  "NYC shooting incidents", "NYC shooting victims", "NYC homicide victims", "Chicago homicide victims",
  "NYC shooting suspects Black and Hispanic", "NYC shooting suspects Black", "NYC shooting suspects Hispanic",
  "NYC shooting suspects Black and Hispanic count", "NYC shooting suspects known demographics",
  "NYC shooting incidents with a listed suspect", "NYC shooting victims Black and Hispanic",
  "Chicago leading homicide arrests Black and Hispanic", "Chicago any-slot murder arrests Black and Hispanic",
  "Chicago shooting victimizations"),
  calculated = c(nrow(incident), nrow(ny_victims), nrow(ny_report), nrow(chi_homicide),
    sus(combined, "share_known_pct"), sus("Black", "share_known_pct"), sus("Hispanic", "share_known_pct"),
    sus(combined, "count"), sus(combined, "known"), 100 * with_suspect / nrow(incident),
    get_value(ny, "Shooting victims", combined, "share_known_pct"),
    get_value(chi, "Leading homicide arrests (18+)", combined, "share_known_pct"),
    get_value(chi, "Any listed homicide charge (18+)", combined, "share_known_pct"), nrow(chi_shooting)))
benchmarks <- read_csv(file.path(data_dir, "benchmarks.csv"), show_col_types = FALSE) |>
  left_join(checks, by = "metric", relationship = "many-to-one") |>
  mutate(difference = calculated - reference)
stopifnot(!anyNA(benchmarks$calculated))
save_table(benchmarks, "benchmark-comparison")
scope <- tibble(
  check = c("NYC shooting incidents", "NYC incidents with a listed suspect", "NYC incidents without a listed suspect",
    "NYC incidents with a listed suspect (%)", "NYC suspect-incident records", "NYC suspects with known demographics",
    "NYC suspects with unknown demographics", "NYC distinct suspect IDs", "NYC shooting-victim records",
    "NYC shooting victims with unknown demographics", "NYC qualifying code 101 arrest records (audit only)",
    "NYC supplementary homicide victim rows", "NYC supplementary homicide distinct incident IDs",
    "NYC supplementary homicide victim rows with first suspect marked arrested", "Chicago leading homicide arrests",
    "Chicago arrests with qualifying homicide charge in any of four slots", "Chicago homicide victims",
    "Chicago homicide victimizations with unspecified murder degree (01XX)", "NYC incident duplicate rows removed",
    "NYC suspect duplicate rows removed", "NYC shooting victim duplicate rows removed",
    "NYC arrest candidate duplicate rows removed", "Chicago arrest candidate duplicate rows removed",
    "Chicago violence victim duplicate rows removed"),
  value = c(nrow(incident), with_suspect, nrow(incident) - with_suspect, 100 * with_suspect / nrow(incident),
    nrow(suspects), sus(combined, "known"), sus(combined, "unknown"), n_distinct(suspects$perp_id),
    nrow(ny_victims), sum(race_key(ny_victims$victim_race) %in% c("[blank]", "UNKNOWN")),
    nrow(ny_arrests_101), nrow(ny_report), n_distinct(ny_report[[report_id]]),
    sum(ny_report[["PERP STATUS DESCRIPTION"]] == "ARRESTED", na.rm = TRUE),
    nrow(chi_first), nrow(chi_any), nrow(chi_homicide), sum(chi_homicide$victimization_iucr_cd == "01XX"),
    nrow(incident_raw) - nrow(incident), nrow(suspect_raw) - nrow(suspects),
    nrow(ny_victim_raw) - nrow(ny_victims), nrow(ny_arrests_raw) - nrow(ny_arrests),
    nrow(chi_arrests_raw) - nrow(chi_arrests), nrow(chi_victim_raw) - nrow(chi_victims)))
save_table(scope, "record-validation")
charge_audit <- bind_rows(
  count(ny_arrests, ky_cd, ofns_desc, pd_cd, pd_desc, law_code, name = "records") |>
    transmute(city = ny, slot = "Published offense",
      statute = law_code, description = paste(ky_cd, ofns_desc, pd_cd, pd_desc, sep = " | "),
      decision = "Audit only: completion not verifiable", records),
  count(filter(chi_charges, decision != "Unrelated charge"), slot, statute, description, decision, name = "records") |>
    mutate(city = chi, .before = 1)
)
save_table(charge_audit, "charge-audit")
# Keep the exact URLs in the local cache. The review copy contains no incident keys.
review_log <- retrievals |>
  mutate(url = if_else(grepl("^nyc-shooting-(suspects|victims)-", file),
                       paste0(sub("\\?.*", "", url), " [filtered by 2025 incident-key batch]"), url))
save_table(review_log, "retrieval-log")
source(file.path(project, "audit.R"))
adult_cells <- read_csv(file.path(data_dir, "acs-chicago-age-cells.csv"), show_col_types = FALSE)
save_table(adult_sensitivity(adult_cells, composition), "chicago-adult-population-sensitivity")
if (!"--data-only" %in% args) source(file.path(project, "chart.R"))
if ("--verify-publication" %in% args) source(file.path(project, "validate-publication.R"), encoding = "UTF-8")
