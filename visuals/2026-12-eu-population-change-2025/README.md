# EU population change in 2025

Run from the repository root with R 4.5.2 and ggplot2, dplyr, tidyr, readr, jsonlite, systemfonts, ragg, svglite, png, showtext, sysfonts and rsvg. The scripts use the repository’s shared theme, Lato files and pterosaur mark.

```sh
Rscript visuals/2026-12-eu-population-change-2025/analysis.R
```

The default run uses the archived [Eurostat JSON-stat response](https://ec.europa.eu/eurostat/api/dissemination/statistics/1.0/data/demo_gind?lang=en&time=2025). It exports the percentage chart as `plots/eu-population-change-2025-percent.png` and `plots/eu-population-change-2025-percent.svg`. Append `--refresh` to replace the snapshot and extraction date. Recheck the draft prose, ALT text and chart layout after revisions.

- `analysis.R` selects the 27 members and published EU aggregate, checks the count identities, rate additivity and published rounding, then writes `data/population-change-2025.csv` and `validation.md`. A failed identity stops export.
- `chart.R` runs from analysis.R and writes the PNG and SVG in `plots/`. The SVG outlines the headline and footer in Lato. Other text uses local Lato with fallbacks. The mark is a vector path.
- `story.md` is the website article. `post.md` contains draft social copy and ALT text.

The CSV uses Eurostat’s original codes, defined in the validation report, and an adjacent set of flag columns with the suffix `_flag`. Blank flags mean no flag supplied. Greece uses EL in Eurostat and GR in ISO. The EU aggregate has no country ISO code. The three calculated rate columns divide NATGROW, CNMIGRAT and GROW respectively by AVG and multiply by 1,000 before rounding for display. Migration includes statistical discrepancies, as explained in [Eurostat’s methodology](https://ec.europa.eu/eurostat/statistics-explained/index.php?title=Population_and_population_change_statistics).

The `natural_pct`, `migration_pct` and `total_pct` columns divide the same counts by AVG and multiply by 100. Each percentage uses average annual population as its denominator.
