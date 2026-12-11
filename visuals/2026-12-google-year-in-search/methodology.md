# Reproduction and reuse

## Publication scope

Google Trends Help permits reuse of its information with Google attribution, subject to Google’s Terms of Service. The released grid and both panels show a derived selection of one remaining search per location. The heatmap shows ranks for twelve analytically harmonized topics. It omits source list ordering, most source terms, thematic lists, and original wording where topics were translated or grouped. These figures are attributed original analyses of a limited selection of ranking facts. They contain no Google page layouts, images, logos or screenshots. The broad Trends reuse guidance supports those uses, while it gives no explicit Year in Search license for bulk redistribution of complete ranked lists or a row-level analytical mirror. [Google Trends reuse guidance](https://support.google.com/trends/answer/4365538) · [Google Terms of Service](https://policies.google.com/terms?hl=en&gl=DE)

Keep extracted rankings, response records and crawler snapshot, all derived row-level tables, and the full harmonization mapping in the ignored data/local directory or outside the checkout. This includes google-rankings.csv, google-roster.csv, retrieval-manifest.csv, robots.txt, harmonization.csv, rankings.csv, country-results.csv, ai-ranked-entries.csv, and event-country-ranks.csv. Only list-selection decisions, flag artwork and its license are tracked under data. Data-source and event checks run locally. Existing exploratory Git commits are local provenance and are outside this publication branch.

Natural Earth’s 1:50m map units use its default boundaries. Hong Kong, Taiwan, Palestine, Singapore, Luxembourg and Qatar have separate small-location markers. Western Sahara is a separate neutral area with no comparable list. Natural Earth data are public domain. Flag artwork is the MIT-licensed flag-icons 7.5.0 set. Its license is retained with the SVG sources and included in the optimized grid SVGs. The pinned Lato fonts use the SIL Open Font License, included in the optimized exports. [Natural Earth terms](https://www.naturalearthdata.com/about/terms-of-use/) · [Natural Earth map units](https://www.naturalearthdata.com/downloads/50m-cultural-vectors/) · [Flag license](data/flags/LICENSE)

## Reproduce from the repository root

Run with R 4.5.2 or compatible, the repository’s chart packages and the existing SVG optimizer at visuals/2026-10-eu-youth-unemployment/optimize-svg-fonts.py. Python 3.10 with FontTools 4.65.0, uharfbuzz 0.56.4 and Brotli 1.2.1 was used for these exports. R uses xml2, curl, digest, dplyr, readr, tidyr, countrycode, ggplot2, sf, rnaturalearth, rnaturalearthdata, systemfonts, png, rsvg, ragg and svglite.

### Acquire the public source

Run `Rscript visuals/2026-12-google-year-in-search/acquire.R`. The script checks the published crawler instructions and saves the roster, ranks and retrieval metadata in the ignored `data/local/raw` directory. Set `TDD_LOCAL_DATA` to use a different private directory. The public script can reacquire what Google serves at the time of the run. Google may revise the source after capture.

### Run processing and visualization

Put a reviewed `harmonization.csv` in `data/local` or the directory configured by `TDD_LOCAL_DATA`. Run `Rscript visuals/2026-12-google-year-in-search/analysis.R`. Add `--data-only` to check the inputs and calculations without rendering. Set `TDD_PLOT_DIR` to render into a separate directory. The default output is the six publication chart pairs in `plots`. The website build uses these exports.

### Reproduce the published classifications

Exact reproduction requires the reviewed local editorial mapping and the matching source capture. The public repository alone cannot recreate every published topic decision. The complete original mapping and capture are preserved in the local exploratory worktree. The publication worktree also holds an ignored copy of the mapping matched to the refreshed capture. On that refresh, Google displayed Japan’s MetaMask entry in Latin script instead of Japanese transliteration. The rank and topic were unchanged.

To build an independent mapping, select the included categories in `data/list-decisions.csv` and key the rows by `release_code`, `original_category`, `rank` and `original_term`. Add `english_translation`, `harmonized_topic`, `theme`, `world_cup_relationship`, `world_cup_related`, `broader_topic`, `review_flag`, `classification_note` and `classification_source`. Review ambiguous wording in context. For example, group “FIFA World Cup” and “Fußball-WM” under the general tournament topic. A named fixture with a verified tournament connection is an exclusion for the country grid and stays outside that general topic. Keep “Iran” and “Iran War” separate unless testing a broader event grouping. Count Gemini spellings together when they refer to Google’s product.

Use `general_explicit`, `general_contextual`, `related_confirmed`, `qualifier_confirmed`, `uncertain` or `none` for the relationship field. Only the first four count as confirmed exclusions. Keep wider analytic groupings in `broader_topic`, and retain the strongest rank when the same topic appears more than once in a place.

The pipeline checks all 57 general lists, source order, 570 rank keys, required ISO and map joins, exact mappings, best-rank country deduplication, stacked counts, World Cup exclusions and the heatmap. The separate audit reproduces the AI and event counts. The country rows and chart conditions can be explored locally without redistributing the input files.

## Analytical definitions

The main release covers January 1 to November 23, 2026 and uses a tenfold monthly increase versus the corresponding period in 2025 as an eligibility screen. Japan reports January 1 to November 20. Google describes breakout searches, with anonymization, regular query filters and consolidation. It does not publish a complete score or tie formula. Positions are ordinal. A valid blank in the heatmap means outside that published list’s top 10. Denominators count locations, giving each location equal weight. [Google’s definition](https://trends.withgoogle.com/year-in-search/data-methodology/) · [Google Japan](https://blog.google/intl/ja-jp/products/explore-get-answers/year-in-search-2026/)

As an event sensitivity, combining Iran and Iran War gives 27 distinct locations with best ranks 1, 2–5 and 6–10 in one, 13 and 13 places respectively. The broader Iran news wording would add Qatar. Grouping Olympic ice hockey with the Winter Olympics yields 23 places. Adding known match and qualifying searches to the general World Cup topic does not extend its top-ten reach. These results support retaining conservative topic labels in the published bars and matrix.
