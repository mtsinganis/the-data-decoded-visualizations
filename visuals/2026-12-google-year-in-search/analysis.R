# Run from the repository root after acquisition and local harmonization review.
# --data-only skips plots while reviewing the mapping or coverage.
library(dplyr)
library(readr)
library(tidyr)

project <- "visuals/2026-12-google-year-in-search"
data_dir <- Sys.getenv("TDD_LOCAL_DATA", file.path(project, "data", "local"))
world_cup <- "FIFA World Cup"
study_year_cutoff <- "2026-11-23"
band_levels <- c("Rank 1", "Ranks 2–5", "Ranks 6–10")
rank_band <- function(rank) {
  factor(case_when(rank == 1L ~ band_levels[1], rank <= 5L ~ band_levels[2],
                   rank <= 10L ~ band_levels[3]), levels = band_levels)
}

roster <- read_csv(file.path(data_dir, "raw", "google-roster.csv"), show_col_types = FALSE)
raw <- read_csv(file.path(data_dir, "raw", "google-rankings.csv"),
                col_types = cols(rank = col_integer(), list_id = col_integer(), .default = col_character()))
lists <- read_csv(file.path(project, "data", "list-decisions.csv"), col_types = cols(.default = col_character()))
mapping_path <- file.path(data_dir, "harmonization.csv")
if (!file.exists(mapping_path)) stop("Add a locally reviewed harmonization.csv. See methodology.md.")
mapping <- read_csv(mapping_path,
                   col_types = cols(rank = col_integer(), world_cup_related = col_logical(),
                                    review_flag = col_logical(), .default = col_character()))

stopifnot(!anyDuplicated(roster$release_code), !anyDuplicated(lists$release_code),
          setequal(lists$release_code, roster$release_code[roster$page_available]),
          !anyDuplicated(raw[c("release_code", "list_id", "rank")]),
          all(raw$original_term == raw$google_term_attribute))
ordered_lists <- raw |> group_by(release_code, list_id) |>
  summarise(ordered = identical(rank, seq_along(rank)), .groups = "drop")
stopifnot(all(ordered_lists$ordered))

key <- c("release_code", "original_category", "rank", "original_term")

categories <- raw |> filter(release_code != "GLOBAL") |> distinct(release_code, list_id, original_category) |>
  group_by(release_code) |>
  summarise(n_lists = n(), published_categories = paste(original_category, collapse = " | "), .groups = "drop")
coverage <- roster |> left_join(lists, by = "release_code", relationship = "one-to-one") |>
  left_join(categories, by = "release_code", relationship = "one-to-one") |>
  mutate(iso2 = release_code, iso3 = countrycode::countrycode(iso2, "iso2c", "iso3c"),
         region = countrycode::countrycode(iso2, "iso2c", "continent"),
         country = sub("^[Tt]he ", "", google_name),
         country = recode(country, "Republic of Ireland" = "Ireland", "State of Palestine" = "Palestine",
                          "Czech Republic" = "Czechia",
                          "Turkey" = "Türkiye"),
         inclusion_status = case_when(!page_available ~ "unavailable_in_selector",
                                      !is.na(exclusion_status) ~ exclusion_status,
                                      TRUE ~ "comparable_general_top_10"),
         included = inclusion_status == "comparable_general_top_10",
         n_lists = coalesce(n_lists, 0L),
         reference_start = if_else(included, "2026-01-01", NA_character_),
         release_cutoff_used = if_else(included, coalesce(local_cutoff, study_year_cutoff), NA_character_),
         coverage_note = coalesce(coverage_note, if_else(included, "General across-topic list selected.",
                                                        "Google marked this location unavailable."))) |>
  select(country, google_name, iso2, iso3, region, page_available, inclusion_status, included,
         n_lists, general_category, published_categories, reference_start, release_cutoff_used,
         local_cutoff, coverage_note, source_url, coverage_source)
stopifnot(!anyNA(coverage$iso3), !anyNA(coverage$region), !anyDuplicated(coverage$iso3),
          identical(coverage$iso2, countrycode::countrycode(coverage$iso3, "iso3c", "iso2c")),
          all(!is.na(coverage$general_category[coverage$included])),
          all(is.na(coverage$general_category[!coverage$included])),
          all(coverage$n_lists[coverage$page_available] > 0L),
          all(coverage$n_lists[!coverage$page_available] == 0L))

sample <- filter(coverage, included)
denominator <- nrow(sample)
general <- raw |> inner_join(transmute(sample, release_code = iso2, original_category = general_category),
                             by = c("release_code", "original_category"), relationship = "many-to-one")
stopifnot(!anyDuplicated(general[c("release_code", "rank")]), !anyDuplicated(mapping[key]),
          nrow(general) == denominator * 10L,
          setequal(general$release_code, sample$iso2),
          all(table(general$release_code, general$rank) == 1L),
          nrow(anti_join(general, mapping, by = key)) == 0L,
          nrow(anti_join(mapping, general, by = key)) == 0L)

rankings <- general |>
  inner_join(mapping, by = key, relationship = "one-to-one") |>
  rename(iso2 = release_code) |>
  inner_join(select(sample, iso2, country, iso3, region, inclusion_status, coverage_note, release_cutoff_used),
             by = "iso2", relationship = "many-to-one") |>
  select(country, iso2, iso3, region, original_category, rank, original_term, english_translation,
         harmonized_topic, theme, world_cup_relationship, world_cup_related, source_url,
         inclusion_status, release_cutoff_used, classification_note, classification_source,
         review_flag, broader_topic, coverage_note) |>
  arrange(iso2, rank)
stopifnot(!anyNA(rankings$english_translation), !anyNA(rankings$harmonized_topic),
          !anyNA(rankings$theme), !anyNA(rankings$world_cup_related),
          identical(rankings$world_cup_related,
                    rankings$world_cup_relationship %in% c("general_explicit", "general_contextual",
                                                           "related_confirmed", "qualifier_confirmed")),
          identical(rankings$harmonized_topic == world_cup,
                    rankings$world_cup_relationship %in% c("general_explicit", "general_contextual")))

first_per_group <- function(data, ...) {
  data |> arrange(rank) |> group_by(...) |> slice_head(n = 1L) |> ungroup()
}
prevalence <- function(data, topic_column, n_locations) {
  unique_topics <- data |> mutate(topic = .data[[topic_column]]) |> first_per_group(iso2, topic)
  stopifnot(!anyDuplicated(unique_topics[c("iso2", "topic")]))
  counts <- unique_topics |> group_by(topic) |>
    summarise(countries = n(), rank_1 = sum(rank == 1L), ranks_2_5 = sum(between(rank, 2L, 5L)),
              ranks_6_10 = sum(between(rank, 6L, 10L)), .groups = "drop") |>
    mutate(eligible = n_locations, pct = 100 * countries / eligible) |>
    arrange(desc(countries), topic)
  stopifnot(all(counts$countries <= n_locations),
            all(counts$countries == counts$rank_1 + counts$ranks_2_5 + counts$ranks_6_10))
  counts
}
topics <- prevalence(rankings, "harmonized_topic", denominator)
wider_topics <- prevalence(rankings, "broader_topic", denominator)
cup <- rankings |> filter(harmonized_topic == world_cup) |> first_per_group(iso2)
non_cup <- rankings |> filter(!world_cup_related) |> first_per_group(iso2)
non_cup_extended <- rankings |> filter(!world_cup_related, world_cup_relationship != "uncertain") |> first_per_group(iso2)
non_cup_finals_only <- rankings |> filter(!world_cup_related | world_cup_relationship == "qualifier_confirmed") |> first_per_group(iso2)
country_results <- sample |>
  select(iso2, iso3, country, region, source_url) |>
  left_join(transmute(filter(rankings, rank == 1L), iso2, no1_topic = harmonized_topic, no1_theme = theme),
            by = "iso2", relationship = "one-to-one") |>
  left_join(transmute(cup, iso2, cup_rank = rank, cup_term = original_term), by = "iso2", relationship = "one-to-one") |>
  left_join(transmute(non_cup, iso2, non_cup_rank = rank, non_cup_original = original_term,
                      non_cup_translation = english_translation, non_cup_topic = harmonized_topic,
                      non_cup_theme = theme),
            by = "iso2", relationship = "one-to-one") |>
  left_join(transmute(non_cup_extended, iso2, broad_exclusion_rank = rank,
                      broad_exclusion_topic = harmonized_topic), by = "iso2", relationship = "one-to-one") |>
  left_join(transmute(non_cup_finals_only, iso2, finals_only_exclusion_rank = rank,
                      finals_only_exclusion_topic = harmonized_topic), by = "iso2", relationship = "one-to-one") |>
  mutate(cup_band = coalesce(as.character(rank_band(cup_rank)), "Outside top 10"))
world <- topics |> filter(topic == world_cup)
stopifnot(nrow(country_results) == denominator, nrow(world) == 1L, world$countries == nrow(cup),
          world$rank_1 == sum(country_results$cup_rank == 1L, na.rm = TRUE),
          isTRUE(all.equal(world$pct, 100 * nrow(cup) / denominator)))

cup_scenario <- function(label, base, condition) {
  ranked <- base |> filter({{ condition }}) |> first_per_group(iso2)
  n_locations <- n_distinct(base$iso2)
  tibble(scenario = label, countries = n_locations, rank_1 = sum(ranked$rank == 1L),
         in_top_10 = nrow(ranked), rank_1_pct = 100 * rank_1 / countries,
         in_top_10_pct = 100 * in_top_10 / countries)
}
sensitivity <- bind_rows(
  cup_scenario("Primary harmonized topic", rankings, harmonized_topic == world_cup),
  cup_scenario("Common cutoff (omit Japan)", filter(rankings, release_cutoff_used == study_year_cutoff),
               harmonized_topic == world_cup),
  cup_scenario("Set aside unqualified Norwegian abbreviation", rankings,
               harmonized_topic == world_cup & !(iso2 == "NO" & original_term == "VM")),
  cup_scenario("Any confirmed tournament-related entry", rankings, world_cup_related),
  cup_scenario("Only forms that specify football or FIFA", rankings, world_cup_relationship == "general_explicit")
)
stopifnot(all(sensitivity$rank_1 <= sensitivity$in_top_10), all(sensitivity$in_top_10 <= sensitivity$countries))

outputs <- list("country-coverage" = coverage, rankings = rankings, "country-results" = country_results,
                "topic-prevalence" = topics, "topic-prevalence-broader" = wider_topics,
                "world-cup-sensitivity" = sensitivity)
for (name in names(outputs)) {
  write_csv(outputs[[name]], file.path(data_dir, paste0(name, ".csv")), na = "")
}
message(sprintf("Validated %s comparable top tens and %s ranked rows.", denominator, nrow(rankings)))
source(file.path(project, "audit.R"), encoding = "UTF-8")
if (!"--data-only" %in% commandArgs(trailingOnly = TRUE)) {
  source(file.path(project, "chart.R"), encoding = "UTF-8")
}
