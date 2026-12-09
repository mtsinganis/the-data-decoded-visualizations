# From the repository root: Rscript visuals/2026-12-eu-population-change-2025/analysis.R
suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(grid)
})
source("R/theme_data_decoded.R")
project <- "visuals/2026-12-eu-population-change-2025"
input <- function(name) file.path(project, "data", name)
api <- "https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/demo_gind?lang=en&time=2025"
raw_file <- input("demo_gind.json")
if ("--refresh" %in% commandArgs(TRUE) || !file.exists(raw_file)) {
  tmp <- tempfile()
  download.file(api, tmp, mode = "wb", method = "libcurl")
  stopifnot(jsonlite::validate(paste(readLines(tmp, warn = FALSE), collapse = "")))
  stopifnot(file.copy(tmp, raw_file, overwrite = TRUE))
  writeLines(as.character(Sys.Date()), input("extracted.txt"))
}

# JSON-stat uses zero-based positions with the last dimension varying fastest.
j <- jsonlite::fromJSON(raw_file, simplifyVector = FALSE)
idx <- function(dim) unlist(j$dimension[[dim]]$category$index)
stopifnot(identical(unlist(j$id), c("freq", "indic_de", "geo", "time")),
          identical(names(idx("freq")), "A"), identical(names(idx("time")), "2025"))
geos <- strsplit("EU27_2020 AT BE BG HR CY CZ DK EE FI FR DE EL HU IE IT LV LT LU MT NL PL PT RO SK SI ES SE", " ")[[1]]
ind <- c("AVG","LBIRTH","DEATH","NATGROW","CNMIGRAT","GROW","NATGROWRT","CNMIGRATRT","GROWRT")
stopifnot(!anyDuplicated(idx("geo")), !anyDuplicated(idx("indic_de")))
cells <- expand.grid(geo = geos, indicator = ind, stringsAsFactors = FALSE)
key <- as.character(idx("indic_de")[cells$indicator] * length(idx("geo")) + idx("geo")[cells$geo])
cells$count <- as.numeric(unlist(j$value)[key])
cells$flag <- coalesce(as.character(unlist(j$status)[key]), "")
report <- file.path(project, "validation.md")
check <- function(test, ids, what) {
  bad <- is.na(test) | !test
  if (any(bad)) {
    msg <- paste("FAIL", what, paste(ids[bad], collapse = ", "))
    writeLines(msg, report)
    stop(msg)
  }
}
check(is.finite(cells$count) & !duplicated(key), paste(cells$geo, cells$indicator), "Missing or duplicate")
d <- tidyr::pivot_wider(cells, names_from = indicator, values_from = c(count, flag),
                        names_glue = "{indicator}_{.value}") |>
  rename_with(~sub("_count$", "", .x)) |>
  mutate(country = unname(unlist(j$dimension$geo$category$label)[geo]),
         country = case_when(geo == "EU27_2020" ~ "EU-27", geo == "DE" ~ "Germany",
                             geo == "FR" ~ "France", TRUE ~ country),
         iso2 = recode(geo, EL = "GR", EU27_2020 = NA_character_), year = 2025L,
         natural_rate = NATGROW / AVG * 1000, migration_rate = CNMIGRAT / AVG * 1000,
         total_rate = GROW / AVG * 1000,
         natural_pct = NATGROW / AVG * 100, migration_pct = CNMIGRAT / AVG * 100,
         total_pct = GROW / AVG * 100) |>
  relocate(country, iso2, geo, year) |>
  arrange(desc(geo == "EU27_2020"), desc(total_rate))
stopifnot(nrow(d) == 28, setequal(d$geo, geos), !anyDuplicated(d$iso2), !anyNA(d$country))
check(d$AVG > 0, d$geo, "Population denominator")
check(d$LBIRTH - d$DEATH == d$NATGROW, d$geo, "Natural change")
check(d$NATGROW + d$CNMIGRAT == d$GROW, d$geo, "Total change")
err <- with(d, abs(natural_rate + migration_rate - total_rate))
check(err < 1e-12, d$geo, "Rate identity")
pct_err <- with(d, abs(natural_pct + migration_pct - total_pct))
check(pct_err < 1e-12, d$geo, "Percentage identity")
members <- d[-1,]
stopifnot(identical(rank(-members$total_rate, ties.method = "min"),
                    rank(-members$total_pct, ties.method = "min")))
computed <- as.matrix(d[c("natural_rate","migration_rate","total_rate")])
delta <- abs(computed - as.matrix(d[ind[7:9]]))
for (i in 1:3) check(delta[,i] <= .05 + 1e-12, d$geo, ind[i+6])
readr::write_csv(d, input("population-change-2025.csv"), na = "")
stopifnot(all(diff(members$total_rate) <= 0))
flags <- unlist(j$extension$status$label)
writeLines(c("# Eurostat demo_gind | 2025", "", api,
  paste("Retrieved", readLines(input("extracted.txt")), "· Dataset updated", j$updated), "",
  "PASS — 27 distinct members and the separately published EU-27. All 252 observations present.",
  "Both count identities hold exactly. All 84 crude rates agree within 0.05 per 1,000.",
  sprintf("Largest absolute rate identity error %.3g. Largest rounding difference %.6f.", max(err), max(delta)),
  sprintf("Percentage contributions are additive (maximum error %.3g percentage points) and preserve the country ranking.", max(pct_err)),
  "", sprintf("%d countries grew and %d shrank. Deaths exceeded births in %d, including %d that grew.",
    sum(members$GROW > 0), sum(members$GROW < 0), sum(members$NATGROW < 0),
    sum(members$NATGROW < 0 & members$GROW > 0)),
  sprintf("Highest %s (%+.1f), lowest %s (%+.1f) per 1,000.", members$country[1], members$total_rate[1],
          members$country[27], members$total_rate[27]),
  sprintf("EU change %+d = %+d natural and %+d migration including adjustment.", d$GROW[1], d$NATGROW[1], d$CNMIGRAT[1]),
  "", "## Observation flags", "", "See the CSV for individual flags. Estimates and provisional figures may change.",
  "Migration includes the statistical residual. Rounded components may not sum to the displayed total.", "",
  vapply(names(flags), function(f) paste("-", f, flags[f], "—", paste(unique(cells$geo[cells$flag == f]), collapse = ", ")), ""),
  "", "## Source indicators", "", paste("-", ind, unlist(j$dimension$indic_de$category$label)[ind])), report)
source(file.path(project, "chart.R"), encoding = "UTF-8")
