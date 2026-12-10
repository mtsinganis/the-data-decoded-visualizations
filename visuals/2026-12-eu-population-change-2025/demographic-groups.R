# Shared data validation and demographic groups, in thread publication order.
read_demographic_groups <- function(project) {
  d <- readr::read_csv(file.path(project, "data/population-change-2025.csv"), show_col_types = FALSE)
  members <- subset(d, geo != "EU27_2020")
  benchmark <- subset(d, geo == "EU27_2020")
  eu_iso <- strsplit("AT BE BG HR CY CZ DK EE FI FR DE GR HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE", " ")[[1]]
  counts <- d[c("NATGROW", "CNMIGRAT", "GROW")]
  percent <- d[c("natural_pct", "migration_pct", "total_pct")]
  stopifnot(nrow(members) == 27, !anyDuplicated(members$iso2), setequal(members$iso2, eu_iso),
            nrow(benchmark) == 1, all(d$AVG > 0),
            all(abs(counts / d$AVG * 100 - percent) < 1e-12),
            all(abs(d$natural_pct + d$migration_pct - d$total_pct) < 1e-12),
            all(sign(d$natural_pct + d$migration_pct) == sign(d$total_pct)),
            d$total_pct[d$geo == "IT"] < 0)
  message(sprintf("Validated %d countries and the EU-27 benchmark. %d grew, %d declined.",
                  nrow(members), sum(members$total_pct > 0), sum(members$total_pct < 0)))

  natural_decline <- members$NATGROW < 0
  population_loss <- members$GROW < 0
  positive_migration <- members$CNMIGRAT > 0
  groups <- list(
    "offset-decline" = natural_decline & members$GROW > 0,
    "growth-both-directions" = members$NATGROW > 0 & positive_migration,
    "loss-despite-migration" = natural_decline & population_loss & positive_migration,
    "decline-both-directions" = natural_decline & members$CNMIGRAT < 0
  )
  group_counts <- vapply(groups, sum, integer(1))
  growing <- sum(members$GROW > 0)
  shrinking <- sum(population_loss)
  stopifnot(all(group_counts > 0), all(rowSums(do.call(cbind, groups)) == 1),
            sum(group_counts[1:2]) == growing, sum(group_counts[3:4]) == shrinking,
            growing + shrinking == nrow(members))
  if (!identical(unname(group_counts), c(10L, 6L, 9L, 2L))) {
    warning("Group counts differ from the expected 10, 6, 9 and 2: ", paste(group_counts, collapse = ", "))
  }
  list(data = d, members = members, benchmark = benchmark, groups = groups,
       group_counts = group_counts, growing = growing, shrinking = shrinking)
}
