# Source from analysis.R with --refresh. The raw cache is local-only.
dir.create(raw, recursive = TRUE, showWarnings = FALSE)
retrievals <- list()

retrieve <- function(name, url, query = NULL) {
  if (!is.null(query)) {
    args <- paste0(vapply(names(query), curl::curl_escape, ""), "=",
                   vapply(query, curl::curl_escape, ""))
    url <- paste0(url, "?", paste(args, collapse = "&"))
  }
  target <- file.path(raw, name)
  download <- tempfile(tmpdir = raw)
  on.exit(unlink(download))
  for (attempt in seq_len(3)) {
    response <- tryCatch(curl::curl_fetch_disk(url, download,
      handle = curl::new_handle(connecttimeout = 15, timeout = 45)), error = identity)
    if (!inherits(response, "error") && response$status_code == 200L) break
    if (attempt == 3L) {
      stop(name, ": ", if (inherits(response, "error")) conditionMessage(response)
           else paste("HTTP", response$status_code), call. = FALSE)
    }
    Sys.sleep(attempt)
  }
  if (!file.copy(download, target, overwrite = TRUE)) stop("Cannot save ", name)
  retrievals[[name]] <<- tibble(file = name, url = url,
    retrieved_utc = format(Sys.time(), tz = "UTC", usetz = TRUE),
    sha256 = digest::digest(file = target, algo = "sha256"))
  invisible(target)
}

nyc <- "https://data.cityofnewyork.us"
chi <- "https://data.cityofchicago.org"
year_filter <- function(field, year = 2025L) {
  sprintf("%s >= '%d-01-01T00:00:00' AND %s < '%d-01-01T00:00:00'",
          field, year, field, year + 1L)
}

soda <- function(name, host, id, select, where, group = NULL) {
  query <- c("$select" = select, "$where" = where, "$limit" = "10000")
  if (!is.null(group)) query <- c(query, "$group" = group)
  source <- retrieve(paste0(name, ".json"), paste0(host, "/resource/", id, ".json"), query)
  result <- jsonlite::fromJSON(source)
  if (is.data.frame(result)) {
    if (nrow(result) >= as.integer(query[["$limit"]])) stop("Truncated query: ", name)
  } else if (length(result)) stop("Unexpected API response: ", name)
  result
}

retrieve("acs.dat", paste0("https://www2.census.gov/programs-surveys/acs/summary_file/",
                          "2025/table-based-SF/data/1YRData/acsdt1y2025-b03002.dat"))
retrieve("nyc-homicide-report.xlsx", paste0("https://home4.nyc.gov/assets/nypd/downloads/excel/",
  "analysis_and_planning/supplementary-homicide/supplementary-homicide-report-cy2025.xlsx"))

arrest_year <- year_filter("arrest_date")
soda("nyc-arrest-candidates", nyc, "8h9b-rp9u",
     "arrest_key,arrest_date,ky_cd,ofns_desc,pd_cd,pd_desc,law_code,age_group,perp_race",
     paste(arrest_year, "AND (ky_cd = 101 OR ofns_desc like '%MURDER%' OR pd_desc like '%MANSLAUGHTER%')"))
soda("nyc-arrest-race-values", nyc, "8h9b-rp9u", "perp_race,count(*) as n", arrest_year, "perp_race")
soda("nyc-arrests-2024-audit", nyc, "8h9b-rp9u", "ky_cd,count(*) as n",
     paste(year_filter("arrest_date", 2024L), "AND ky_cd IN (101,104,105,106)"), "ky_cd")

incident <- soda("nyc-shooting-incidents", nyc, "5ucz-vwe8", "incident_key,occur_date",
                 year_filter("occur_date"))
stopifnot(nrow(incident) > 0L, !anyNA(incident$incident_key), !anyDuplicated(incident$incident_key))
# Split the incident key list to keep request URLs short. Query each child table separately.
batches <- split(incident$incident_key, ceiling(seq_len(nrow(incident)) / 200))
for (i in seq_along(batches)) {
  filter <- paste0("incident_key IN (", paste(batches[[i]], collapse = ","), ")")
  soda(sprintf("nyc-shooting-suspects-%02d", i), nyc, "gdk4-mbsv",
       "incident_key,perp_id,perp_race", filter)
  soda(sprintf("nyc-shooting-victims-%02d", i), nyc, "pztn-9bne",
       "incident_key,victim_id,victim_race,stat_murder_flg", filter)
}

charge_fields <- as.vector(outer(1:4, c("statute", "description"), function(i, x) paste0("charge_", i, "_", x)))
charge_candidates <- paste0("(starts_with(charges_statute,'720 ILCS 5.0/9-') OR ",
  "charges_statute like '%|720 ILCS 5.0/9-%' OR charges_description like '%MURDER%' OR ",
  "charges_description like '%MANSLAUGHTER%' OR charges_statute like '%/9-%')")
soda("chicago-arrest-candidates", chi, "dpt3-jri9", paste(c("cb_no", "arrest_date", "race", charge_fields), collapse = ","),
     paste(arrest_year, "AND", charge_candidates))
soda("chicago-arrest-race-values", chi, "dpt3-jri9", "race,count(*) as n", arrest_year, "race")
soda("chicago-violent-victims", chi, "gumc-mgzr",
     "unique_id,race,victimization_primary,victimization_fbi_cd,victimization_iucr_cd,gunshot_injury_i,date",
     year_filter("date"))
soda("chicago-iucr", chi, "c7ck-438e", "iucr,primary_description,secondary_description,index_code",
     "primary_description = 'HOMICIDE'")

age_paths <- vapply(names(age_urls), function(table) {
  retrieve(paste0(tolower(table), ".dat"), age_urls[[table]])
}, "")
write_csv(extract_adult_cells(age_paths), file.path(data_dir, "acs-chicago-age-cells.csv"))
write_csv(bind_rows(retrievals), file.path(raw, "retrieval-log.csv"))
