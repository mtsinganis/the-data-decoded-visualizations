# Recheck the archived December snapshots without changing either chart.
project <- "visuals/2026-12-gold-and-silver"
data_dir <- file.path(project, "data")
local_data <- file.path(data_dir, "local")
snapshot <- file.path(local_data, "bcrp")
baseline <- as.Date("2025-12-31")
cutoff <- as.Date("2026-12-11")
metals <- c("Gold", "Silver")

# The XML returns silver first even when gold is first in the URL.
months <- c("Ene", "Feb", "Mar", "Abr", "May", "Jun", "Jul", "Ago", "Set", "Oct", "Nov", "Dic")
bcrp_dates <- function(s) {
  pieces <- do.call(rbind, strsplit(s, ".", fixed = TRUE))
  stopifnot(ncol(pieces) == 3)
  as.Date(sprintf("20%s-%02d-%s", pieces[, 3], match(pieces[, 2], months), pieces[, 1]))
}
quotes <- function(x) {
  result <- suppressWarnings(as.numeric(x))
  stopifnot(all(is.na(result) == (x == "n.d.")), all(result[!is.na(result)] > 0))
  result
}
xml <- xml2::read_xml(file.path(snapshot, "bcrp-metals.xml"))
cols <- xml2::xml_attr(xml2::xml_find_all(xml, "/chart/config/serie"), "name")
stopifnot(length(cols) == 2L, grepl("Plata.*H.Harman", cols[1]), grepl("Oro.*Londres", cols[2]))
records <- xml2::xml_find_all(xml, "/chart/periods/period")
bcrp <- data.frame(
  date = bcrp_dates(xml2::xml_attr(records, "name")),
  Gold = quotes(xml2::xml_text(xml2::xml_find_all(xml, "/chart/periods/period/v[2]"))),
  Silver = quotes(xml2::xml_text(xml2::xml_find_all(xml, "/chart/periods/period/v[1]")))
)
stopifnot(!anyNA(bcrp$date), all(diff(bcrp$date) > 0), min(bcrp$date) == as.Date("2025-12-01"),
          max(bcrp$date) == cutoff)
for (metal in metals) {
  j <- jsonlite::fromJSON(file.path(snapshot, paste0("bcrp-", tolower(metal), ".json")))
  checked <- quotes(vapply(j$periods$values, function(v) v[[1]], character(1)))
  stopifnot(identical(bcrp$date, bcrp_dates(j$periods$name)), identical(bcrp[[metal]], checked))
}

calendar <- seq(min(bcrp$date), cutoff, by = "day")
weekdays <- calendar[as.POSIXlt(calendar)$wday %in% 1:5]
stopifnot(length(bcrp$date) == length(weekdays), all(bcrp$date == weekdays))
repeat_both <- c(FALSE, diff(bcrp$Gold) == 0 & diff(bcrp$Silver) == 0)
market_holidays <- as.Date(c("2025-12-25", "2026-01-01", "2026-04-03"))
carried <- !is.na(repeat_both) & repeat_both & bcrp$date %in% market_holidays
if (any(repeat_both & !carried, na.rm = TRUE)) {
  warning("Identical adjacent BCRP prices outside the verified holiday repeats")
}
bcrp$is_carried_quote <- carried
bcrp_input <- bcrp

nbu_price <- function(code) {
  a <- jsonlite::fromJSON(file.path(local_data, paste0("nbu-", tolower(code), ".json")))
  stopifnot(all(a$cc == code), all(a$units == 1), all(a$rate_per_unit > 0))
  d <- data.frame(
    date = as.Date(a$calcdate, "%d.%m.%Y"), effective = as.Date(a$exchangedate, "%d.%m.%Y"),
    value = a$rate_per_unit
  )
  stopifnot(!anyNA(d), !anyDuplicated(d[c("date", "effective")]))
  names(d)[3] <- code
  d
}
keys <- c("date", "effective")
nbu <- Reduce(function(x, y) merge(x, y, by = keys, all = TRUE),
              lapply(c("XAU", "XAG", "USD"), nbu_price))
stopifnot(!anyNA(nbu))
nbu <- unique(data.frame(date = nbu$date, Gold = nbu$XAU / nbu$USD, Silver = nbu$XAG / nbu$USD))
stopifnot(!anyDuplicated(nbu$date))

long <- function(d, source) {
  d <- d[d$date >= baseline & d$date <= cutoff, ]
  do.call(rbind, lapply(metals, function(metal) {
    observed <- d[!is.na(d[[metal]]), ]
    price <- observed[[metal]]
    stopifnot(observed$date[1] == baseline)
    data.frame(source = source, metal = metal, date = observed$date, usd = price,
               pct = 100 * (price / price[1] - 1))
  }))
}
source_quotes <- rbind(long(nbu[!nbu$date %in% market_holidays, ], "NBU"),
                       long(bcrp[!carried, ], "BCRP"))
source_stats <- do.call(rbind, lapply(split(source_quotes, list(source_quotes$metal, source_quotes$source)),
                                      function(d) {
  last <- tail(d, 1)
  peak <- d[d$usd == max(d$usd), ]
  at_cutoff <- match(cutoff, d$date)
  data.frame(source = d$source[1], metal = d$metal[1], observations = nrow(d),
             baseline_date = baseline, baseline_usd = d$usd[1], peak_dates = paste(peak$date, collapse = " | "),
             peak_usd = peak$usd[1], baseline_to_peak_pct = peak$pct[1], latest_date = last$date,
             latest_usd = last$usd, baseline_to_latest_pct = last$pct,
             peak_to_latest_pct = 100 * (last$usd / peak$usd[1] - 1),
             dec_11_usd = d$usd[at_cutoff], baseline_to_dec_11_pct = d$pct[at_cutoff],
             peak_to_dec_11_pct = 100 * (d$usd[at_cutoff] / peak$usd[1] - 1))
}))
source_stats <- source_stats[order(source_stats$source, source_stats$metal), ]
write.csv(source_stats, file.path(data_dir, "source-comparison-statistics.csv"), row.names = FALSE)

# Pair daily returns only when the previous observation date also agrees.
with_returns <- function(d) {
  d$previous <- c(as.Date(NA), head(d$date, -1))
  d$return <- c(NA_real_, d$usd[-1] / head(d$usd, -1) - 1)
  d[c("date", "previous", "usd", "return")]
}
pairs <- lapply(metals, function(m) {
  x <- subset(source_quotes, metal == m)
  z <- merge(with_returns(x[x$source == "BCRP", ]),
             with_returns(x[x$source == "NBU", ]), by = "date", suffixes = c("_bcrp", "_nbu"))
  z$metal <- m
  z$pct_gap_vs_nbu <- 100 * (z$usd_bcrp / z$usd_nbu - 1)
  z$abs_pct_gap <- abs(z$pct_gap_vs_nbu)
  z
})
agreement <- do.call(rbind, lapply(pairs, function(d) {
  both <- subset(d, !is.na(previous_bcrp) & previous_bcrp == previous_nbu)
  # Lag/lead are shifts on the common trading-date sequence.
  changes <- lapply(d[c("usd_bcrp", "usd_nbu")], function(x) x[-1] / head(x, -1) - 1)
  b <- changes$usd_bcrp
  n <- changes$usd_nbu
  worst <- which.max(d$abs_pct_gap)
  data.frame(metal = d$metal[1], common_prices = nrow(d), matched_return_intervals = nrow(both),
             return_cor_same_date = cor(both$return_bcrp, both$return_nbu),
             return_cor_bcrp_vs_prior_nbu_session = cor(b[-1], head(n, -1)),
             return_cor_bcrp_vs_next_nbu_session = cor(head(b, -1), n[-1]),
             median_abs_pct_gap = median(d$abs_pct_gap), max_abs_pct_gap = d$abs_pct_gap[worst],
             max_gap_date = d$date[worst])
}))
write.csv(agreement, file.path(data_dir, "source-comparison-agreement.csv"), row.names = FALSE)
write.csv(do.call(rbind, pairs), file.path(snapshot, "daily-comparison.csv"), row.names = FALSE)
write.csv(bcrp_input, file.path(snapshot, "raw-date-audit.csv"), row.names = FALSE)
print(source_stats, row.names = FALSE)
print(agreement, row.names = FALSE)
