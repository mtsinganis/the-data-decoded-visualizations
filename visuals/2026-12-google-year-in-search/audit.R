# Source through analysis.R to write the local supplementary tables.
ai_names <- c("Claude", "Google Gemini", "ChatGPT", "Grok")
ai <- filter(rankings, harmonized_topic %in% ai_names)
ai_best <- first_per_group(ai, iso2)
pair <- filter(ai, harmonized_topic %in% ai_names[1:2])
both <- pair |> distinct(iso2, harmonized_topic) |> count(iso2) |> filter(n == 2)
metrics <- bind_rows(
  ai |> group_by(harmonized_topic) |> summarise(locations = n_distinct(iso2),
    rank_1 = n_distinct(iso2[rank == 1L]), top_5 = n_distinct(iso2[rank <= 5L]), .groups = "drop"),
  tibble(harmonized_topic = "Claude or Gemini", locations = n_distinct(pair$iso2),
         rank_1 = n_distinct(pair$iso2[pair$rank == 1L]), top_5 = n_distinct(pair$iso2[pair$rank <= 5L])),
  tibble(harmonized_topic = "Both Claude and Gemini", locations = nrow(both),
         rank_1 = NA_integer_, top_5 = NA_integer_),
  tibble(harmonized_topic = "Any generative AI product", locations = nrow(ai_best),
         rank_1 = sum(ai_best$rank == 1L), top_5 = sum(ai_best$rank <= 5L))
)
stopifnot(nrow(rankings) == 570, nrow(sample) == 57, nrow(both) == 41L - n_distinct(pair$iso2),
          all(c("Claude", "Google Gemini", "ChatGPT", "Grok") %in% ai$harmonized_topic))
ai_regions <- sample |> count(region, name = "sample") |>
  left_join(ai |> group_by(region) |> summarise(any_ai = n_distinct(iso2),
    claude = n_distinct(iso2[harmonized_topic == "Claude"]),
    gemini = n_distinct(iso2[harmonized_topic == "Google Gemini"]),
    chatgpt = n_distinct(iso2[harmonized_topic == "ChatGPT"]),
    grok = n_distinct(iso2[harmonized_topic == "Grok"]), .groups = "drop"), by = "region")
groups <- list(
  "Iran / Iran War" = c("Iran", "Iran War"),
  "Iran including news" = c("Iran", "Iran War", "Iran news"),
  "Winter Olympics / ice hockey" = c("Winter Olympics", "Olympic ice hockey"),
  "Olympics including schedule and medals" = c("Winter Olympics", "Olympic ice hockey", "Olympic schedule", "Olympic medal table")
)
event_rows <- bind_rows(lapply(names(groups), function(group) {
  filter(rankings, harmonized_topic %in% groups[[group]]) |> mutate(scenario = group)
}), filter(rankings, world_cup_related) |> mutate(scenario = "World Cup including fixtures and qualifying"),
filter(rankings, harmonized_topic %in% c("Pension", "Old-age pension", "Heat wave", "Heat")) |>
  mutate(scenario = if_else(grepl("ension", harmonized_topic), "Pension (generic)", "Heat (generic)")))
event_best <- event_rows |> group_by(scenario, iso2, country) |>
  summarise(queries = paste(harmonized_topic, collapse = " | "), entries = n(),
            best_rank = min(rank), .groups = "drop")
event_summary <- event_best |> group_by(scenario) |> summarise(
  locations = n(), overlap = sum(entries > 1), rank_1 = sum(best_rank == 1),
  ranks_2_5 = sum(between(best_rank, 2, 5)), ranks_6_10 = sum(best_rank > 5), .groups = "drop")
stopifnot(all(event_summary$locations == with(event_summary, rank_1 + ranks_2_5 + ranks_6_10)),
          n_distinct(country_results$non_cup_topic) == 33, n_distinct(country_results$no1_topic) == 14,
          world$rank_1 == 41, world$countries == 52)
write_csv(metrics, file.path(data_dir, "ai-prevalence.csv"), na = "")
write_csv(ai_regions, file.path(data_dir, "ai-regions.csv"))
write_csv(select(ai, iso2, country, region, rank, original_term, harmonized_topic, source_url),
          file.path(data_dir, "ai-ranked-entries.csv"))
write_csv(event_summary, file.path(data_dir, "event-sensitivity.csv"))
write_csv(event_best, file.path(data_dir, "event-country-ranks.csv"))
print(metrics)
print(ai_regions)
print(event_summary)
