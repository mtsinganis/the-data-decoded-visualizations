# Run from the repository root. Fetches only public full pages allowed by robots.txt.
library(xml2)
library(curl)
library(dplyr)
library(readr)

project <- "visuals/2026-12-google-year-in-search"
out <- file.path(Sys.getenv("TDD_LOCAL_DATA", file.path(project, "data", "local")), "raw")
host <- "https://trends.withgoogle.com"
release <- "/year-in-search/2026/"
methodology <- "/year-in-search/data-methodology/"
agent <- "TheDataDecoded-Research/1.0"
manifest <- list()

fetch <- function(path, robots = NULL) {
  if (!is.null(robots)) {
    # Fail closed if Google's current directives change. This collector only uses
    # the allowlisted public release and methodology paths, never partial/API routes.
    rules <- trimws(sub("#.*$", "", strsplit(robots, "\n", fixed = TRUE)[[1]]))
    rules <- grep("^(User-agent|Allow|Disallow):", rules, value = TRUE)
    expected <- c("User-agent: *", "Allow: /", "Disallow: /admin", "Disallow: /api",
                  "Disallow: /*/partial/", "Disallow: /*/partial-us/",
                  "Disallow: /*/share-modal/", "Disallow: /local-year-in-search*/compare/",
                  "Disallow: /*/local-year-in-search*/compare/")
    if (!setequal(rules, expected)) stop("Review the changed robots.txt before collecting pages.")
    stopifnot(path == methodology || grepl("^/year-in-search/2026/([a-z]{2}/)?$", path))
  }
  Sys.sleep(0.35)
  handle <- new_handle(useragent = agent, timeout = 35, followlocation = FALSE)
  response <- curl_fetch_memory(paste0(host, path), handle)
  if (response$status_code != 200L) stop("HTTP ", response$status_code, " for ", path)
  headers <- parse_headers_list(response$headers)
  manifest[[length(manifest) + 1L]] <<- tibble(
    url = response$url, status = response$status_code,
    retrieved_utc = format(Sys.time(), "%Y-%m-%dT%H:%M:%SZ", tz = "UTC"),
    server_date = if (is.null(headers$date)) NA_character_ else headers$date,
    etag = if (is.null(headers$etag)) NA_character_ else headers$etag,
    sha256 = digest::digest(response$content, algo = "sha256", serialize = FALSE),
    response_bytes = length(response$content)
  )
  message("Fetched ", path)
  response$content
}

read_page <- function(content) read_html(content, encoding = "UTF-8")
robots <- rawToChar(fetch("/robots.txt"))
index <- read_page(fetch(release, robots))
method <- read_page(fetch(methodology, robots))
stopifnot(any(grepl("November 23, 2026", xml_text(xml_find_all(method, "//p")), fixed = TRUE)))

options <- xml_find_all(index, "//li[@data-event='locale_select' and @data-region-code]")
roster <- tibble(
  release_code = xml_attr(options, "data-region-code"),
  google_name = xml_attr(options, "data-locale"),
  path = xml_attr(options, "data-value"),
  page_available = nzchar(path),
  source_url = if_else(page_available, paste0(host, sub("/?$", "/", path)), NA_character_)
) |>
  filter(release_code != "GLOBAL")
stopifnot(nrow(roster) > 50L, !anyDuplicated(roster$release_code),
          all(grepl("^[A-Z]{2}$", roster$release_code)))

extract_lists <- function(page, code, url) {
  lists <- xml_find_all(page, "//ol[@aria-label and contains(concat(' ', normalize-space(@class), ' '), ' list-container ')]")
  stopifnot(length(lists) > 0L)
  bind_rows(lapply(seq_along(lists), function(list_id) {
    items <- xml_find_all(lists[[list_id]], "./li[@value][@data-list-index]")
    pos <- as.integer(xml_attr(items, "value"))
    link <- xml_find_first(items, ".//a[@data-event='searchterms']")
    category <- xml_attr(link, "data-topic")
    terms <- xml_attr(link, "data-searchterms")
    visible <- xml_text(xml_find_first(link, ".//*[contains(@class, 'list-item__term-heading')]"), trim = TRUE)
    stopifnot(length(pos) > 0L, identical(pos, seq_along(items)),
              identical(pos, as.integer(xml_attr(items, "data-list-index"))),
              !anyNA(link), !anyNA(terms), !anyNA(visible),
              length(unique(category)) == 1L, all(xml_attr(link, "data-locale") == code))
    tibble(release_code = code, source_url = url, list_id, original_category = category,
           rank = pos, original_term = visible, google_term_attribute = terms,
           google_search_link = xml_attr(link, "href"))
  }))
}

global <- extract_lists(index, "GLOBAL", paste0(host, release))
available <- filter(roster, page_available)
rankings <- bind_rows(global, bind_rows(lapply(seq_len(nrow(available)), function(i) {
  path <- sub("/?$", "/", available$path[i])
  stopifnot(grepl("^/year-in-search/2026/[a-z]{2}/$", path))
  extract_lists(read_page(fetch(path, robots)), available$release_code[i], available$source_url[i])
})))
stopifnot(setequal(unique(rankings$release_code), c("GLOBAL", available$release_code)),
          !anyDuplicated(rankings[c("release_code", "list_id", "rank")]))

# Keep a compact snapshot of released data rather than copies of Google's page UI.
# No source file is overwritten when fetching or parsing any individual page fails.
dir.create(out, recursive = TRUE, showWarnings = FALSE)
write_csv(roster, file.path(out, "google-roster.csv"), na = "")
write_csv(rankings, file.path(out, "google-rankings.csv"), na = "")
write_csv(bind_rows(manifest), file.path(out, "retrieval-manifest.csv"), na = "")
writeBin(charToRaw(robots), file.path(out, "robots.txt"))
