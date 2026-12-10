# EU population change in 2025

The [published article](https://mtsinganis.github.io/the-data-decoded-visualizations/projects/eu-population-change-2025/) uses [story.md](story.md) for its copy, chart order and alt text. The first of six figures is the gallery preview. The article serves the SVGs with full-size links. Matching PNGs are available in [plots](plots/).

## Reproduce the analysis and decomposition chart

Run from the repository root with R 4.5.2 and ggplot2, dplyr, tidyr, readr, jsonlite, systemfonts, ragg, svglite, png, showtext, sysfonts and rsvg. The scripts use the repository’s shared theme, Lato and Work Sans files (including SemiBold), and pterosaur mark.

```sh
Rscript visuals/2026-12-eu-population-change-2025/analysis.R
```

The default run uses the archived [Eurostat JSON-stat response](https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/demo_gind?lang=en&time=2025). The horizontal decomposition chart ranks all 27 countries by total change and compares the two components with the EU-27 benchmark. It is available as [PNG](plots/eu-population-change-2025-percent.png) and [SVG](plots/eu-population-change-2025-percent.svg). Append `--refresh` to replace the snapshot and extraction date. Then rerun both scripts below and recheck the article, ALT text and chart layout after revisions.

- `analysis.R` selects the 27 members and published EU aggregate, checks the count identities, rate additivity and published rounding, then writes `data/population-change-2025.csv` and `validation.md`. A failed identity stops export.
- `chart.R` runs from analysis.R and writes the PNG and SVG in `plots/`. The SVG outlines the headline and footer in Lato. Other text uses local Lato with fallbacks. The mark is a vector path.
- `story.md` is the website article. `post.md` contains draft social copy and ALT text.

The CSV uses Eurostat’s original codes, defined in the validation report, and an adjacent set of flag columns with the suffix `_flag`. Blank flags mean no flag supplied. Greece uses EL in Eurostat and GR in ISO. The EU aggregate has no country ISO code. The three calculated rate columns divide NATGROW, CNMIGRAT and GROW respectively by AVG and multiply by 1,000 before rounding for display. Migration includes statistical discrepancies, as explained in [Eurostat’s methodology](https://ec.europa.eu/eurostat/statistics-explained/index.php?title=Population_and_population_change_statistics).

The `natural_pct`, `migration_pct` and `total_pct` columns divide the same counts by AVG and multiply by 100. Each percentage uses average annual population as its denominator.

[Validation results](validation.md) cover the archived snapshot. Eurostat flags some observations as estimated (`e`), provisional (`p`) or both (`ep`). Net migration and adjustments equal total change minus natural change and can include revisions to population figures. These accounts cannot establish the causes of change.

## Four-chart scatterplot series

Both plotting scripts below call [demographic-groups.R](demographic-groups.R). It checks percentage calculations against unrounded counts, separates the EU benchmark and assigns each country to exactly one of the four groups below. In all four groups, net migration includes statistical adjustments.

Run the scatterplot script from the repository root using the same R dependencies. It reads the existing CSV and writes four PNG and SVG pairs in `plots/`.

```sh
Rscript visuals/2026-12-eu-population-change-2025/scatterplot.R
```

The dashed diagonal marks zero total change. Both axes are linear with different physical scales to give the country cluster more room. The chart uses Work Sans and retains the decomposition chart's Lato footer. The horizontal axis shows natural change and the vertical axis shows net migration and adjustments. Above the diagonal the population grew and below it the population shrank.

The four charts share a 10.12-inch square panel on a 12 × 14.64-inch canvas, with a sequence number in the upper-right corner. The script uses unrounded counts and validates that each of the 27 member states belongs to exactly one group. Larger blue markers and bold blue codes emphasize the featured countries. Slate-grey markers, regular grey codes, and an outlined EU-27 benchmark provide context.

| Chart | Files |
|---|---|
| 1. **10 of 16** EU countries that gained population did so despite more deaths than births. | [PNG](plots/eu-population-change-2025-scatterplot-thread-1-offset-decline.png) · [SVG](plots/eu-population-change-2025-scatterplot-thread-1-offset-decline.svg) |
| 2. **6 of 16** EU countries that gained population had both more births than deaths and positive net migration. | [PNG](plots/eu-population-change-2025-scatterplot-thread-2-growth-both-directions.png) · [SVG](plots/eu-population-change-2025-scatterplot-thread-2-growth-both-directions.svg) |
| 3. **9 of 11** EU countries that lost population still had positive net migration. | [PNG](plots/eu-population-change-2025-scatterplot-thread-3-loss-despite-migration.png) · [SVG](plots/eu-population-change-2025-scatterplot-thread-3-loss-despite-migration.svg) |
| 4. **2 of 11** Shrinking EU countries, Estonia and Latvia, had both more deaths than births and negative net migration. | [PNG](plots/eu-population-change-2025-scatterplot-thread-4-decline-both-directions.png) · [SVG](plots/eu-population-change-2025-scatterplot-thread-4-decline-both-directions.svg) |

## Demographic groups summary

Run the summary script from the repository root with the packages above and `xml2`. It uses R's `grid` package for layout and the same `demographic-groups.R` validator as the scatterplot series. It reads the existing CSV and local flag files.

```sh
Rscript visuals/2026-12-eu-population-change-2025/demographic-summary.R
```

**Why some EU populations grew and others shrank** is available as a [PNG](plots/eu-population-change-2025-demographic-groups.png) and [self-contained SVG](plots/eu-population-change-2025-demographic-groups.svg). Inline plus and minus signs show the direction of natural change and net migration. The upper and lower groups align across columns with a shared row height. Countries are sorted by unrounded total change within each group. Italy appears in the decline column because its population fell by 636 residents, displayed as ≈0.00%. The SVG outlines the type, embeds the flag images and includes a text description of the country rows.

The 27 ISO-coded national flag SVGs in `data/flags/` come from the [flag-icons 4:3 set at commit 58955e2](https://github.com/lipis/flag-icons/tree/58955e211767407623f4efd1a71cb9c3dc2c4f68/flags/4x3), also used by the repository's flag helper. The upstream MIT license is in `data/flags/LICENSE`. The infographic draws the supplied 4:3 artwork in uniform slots, and both exports render offline.
