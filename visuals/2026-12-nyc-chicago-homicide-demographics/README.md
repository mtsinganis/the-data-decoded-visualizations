# New York City shootings and Chicago homicides, 2025

The [Astro article](story.md) was published on December 10, 2026. It leads with police-recorded shooting victimizations per 100,000 residents, then compares separate demographic shares and checks the combined shares circulating online.

## Reproduce the analysis

Run from the repository root with R 4.5.2 or a compatible version. The scripts use `curl`, `digest`, `dplyr`, `ggplot2`, `jsonlite`, `png`, `ragg`, `readr`, `readxl`, `rsvg`, `svglite`, `systemfonts` and `tidyr`. SVG export calls the repository's existing [Lato subsetting utility](../2026-10-eu-youth-unemployment/optimize-svg-fonts.py). Install its Python dependencies from the [existing dependency list](../2026-10-eu-youth-unemployment/requirements-svg.txt), or use an available compatible version. These exports were validated with fonttools 4.65.0, uharfbuzz 0.56.4 and Brotli 1.2.1. Set `TDD_SVG_PYTHON` if the desired interpreter is outside the shell path.

```powershell
Rscript visuals/2026-12-nyc-chicago-homicide-demographics/analysis.R --verify-publication
```

The command uses the retained files in `data/raw/`. Add `--data-only` to validate the existing exports without rendering new files. The first run on a checkout without the local raw snapshots needs `--refresh`. A fresh source retrieval may change records and should be reviewed before updating the publication copy. The script checks the cached files against the retrieval log before processing. The public police sources can receive retrospective updates, so a future refresh can change the counts. The age-table CSV stores only the Chicago adult cells and their official source URLs. The Census API returned a key requirement. The script uses the Census Bureau's public Table-Based Summary File for the same 2025 ACS detailed table and retains published estimate and margin-of-error cells.

The raw cache is git-ignored. It holds only the columns needed for the analysis, plus two public Census and NYPD source files. The review log has timestamps, SHA-256 digests and endpoints; the exact queries for the linked NYC shooting records are in the local cache log. The acquisition script rebuilds those queries from the incident table.

Run `pnpm dev` from `website/` and open `/the-data-decoded-visualizations/projects/nyc-chicago-homicide-demographics/` under the development server's local address. Astro indexes the article from `story.md`.

## Scope and checks

- The 2024 NYC reconciliation compares the historic portal with the NYPD enforcement report. The murder-coded total differs by 1,201 and felony assault differs by negative 1,201. Rape and robbery match. The 2025 portal has 1,855 code 101 arrests, including 323 records for people under 18 and 157 without a usable age. The geographic and temporal filters do not resolve the completed-offense problem. Treat the tentative 2025 code 101 composition in the data as an audit series.
- For New York, the incident filter applies independently to each shooting child table, with uniqueness checks on incident ID and on each incident/person ID pair. The output counts NYPD-listed suspect records at the suspect–incident grain. The 688 incidents and 856 victims match the NYPD year-end release, and 442 incidents had a listed suspect. The all-weapon homicide workbook is a distinct supplemental series. Its 309 victim rows cover 298 incident IDs, so deduplicating by incident would drop victims.
- Chicago arrests use the central booking number. Illinois statute sections 9-1 and 9-2 qualify when a published charge description denotes completed murder. The any-slot definition is primary because it captures qualifying bookings even when murder was not ranked first. The 149 bookings include 145 Black or Hispanic records. The 148 leading-charge bookings include 144. The added record is Black. The OIG documentation describes charge/race and adult/juvenile demographics views. Direct access to the embedded dashboard for a joint extract could not be verified, so no cross-tabulation is inferred.
- The NYPD homicide workbook is at the victim-row grain. First-suspect demographic fields and case status are present. Of 309 victim rows, 246 have a recorded first-suspect race, 203 have arrested status and 298 distinct incident IDs are present. The workbook cannot reconstruct calendar-year arrest events. The NYPD enforcement-report index still ended in 2024 at review.
- Chicago victims use one victimization ID and, for the homicide analysis, FBI code 01A with index IUCR code 0110, 0130 or 01XX. The 427 records match the OIG annual report, compared with CPD's preliminary 416. Shooting victimizations use the gunshot injury flag and include 350 firearm homicides and 1,512 non-fatal victimizations, excluding 77 non-firearm homicides. Chicago's preliminary shooting victim total was 1,847. The published total does not resolve which cases account for the gap.
- The shooting outcome captures a victim struck by gunfire in each city's police file. Chicago excludes officer-involved and noncriminal cases and resolves homicide/non-fatal overlap by prioritizing homicide. NYC reports police firearm discharges separately. The NYC public files cannot verify edge-case classifications for accidental and self-inflicted injuries, suicide, justified shootings and police involvement. A citywide rate includes unknown classifications, while demographic-specific rates count classified events. Possible nonresidents and repeated events limit resident-risk interpretation.
- The independent recount compares separate composite-key tables, a second charge filter and literal demographic crosswalks against the processed counts. The ACS check reconstructs the B03002 partition and its margins, and the age sensitivity uses B01001, B01001H and B01001I. The latter supports separate Hispanic and non-Hispanic White adult comparisons. The other three adult categories cannot be reconstructed from those published age tables without mixing race and Hispanic origin.
- Census count margins for collapsed groups use the square root of the sum of the squared component margins, an approximation for aggregated ACS estimates. A published `-555555555` marker denotes a population-controlled cell and contributes zero sampling margin. The reported margins describe ACS sampling variability. They do not quantify differences in police measurement or coverage.
- Exploratory police record rates use all-age city populations and the source's race and ethnicity classifications. Chicago arrest numerators cover adults. They can include nonresidents, and a person can appear in more than one arrest record. The rates are crude record counts per 100,000 residents, with no age or sex adjustment. There is no NYC completed-homicide arrest rate.

## Render and site review

The chart order is shooting rates, grouped demographic bars, and the supplementary dumbbell. The shooting rate chart uses a separate citywide summary followed by the five demographic groups. The composition chart keeps stacked city panels and direct labels. Thinner bars and wider within-group offsets separate adjacent labels at phone width. The hybrid, side-by-side, and grouped-dot designs were retired after review.

The publication check compares chart filenames, order, labels, source counts and rates with the article. It checks that all three X images use the same ALT text as the website and that the fourth post links to the article. The ratio check uses unrounded rates, and the unknown-demographic sensitivity table uses each possible all-to-one-group assignment as a separate bound.

The frozen snapshots give a citywide rate ratio of 6.83608536. Using the preliminary Chicago count gives 6.78101486. All three PNGs use 300 dpi and the SVGs contain the three required Lato subsets. The rates chart uses a 4:5 canvas, the composition chart uses 3,440 × 5,580 pixels, and the dumbbell uses 6:5.

Browser checks at 320, 390, 450 and 1,280 pixels verified article and chart order, full-size links and responsive layout. The SVG checks also compared bar lengths and point positions with the unrounded analytical values. `pnpm build` and `pnpm verify` check the published routes and the chart asset allowlist.

## File inventory

| File | Purpose |
| --- | --- |
| `.gitignore` | Excludes the raw cache |
| `README.md` | Reproduction and review guide |
| `acquire.R`, `analysis.R`, `chart.R` | Public-source acquisition, harmonization and analysis, and ggplot2 export |
| `story.md`, `post.md` | Revised Astro article and draft X thread with synchronized image ALT |
| `data/acs-b03002-2025.csv` | Census population estimates and source margins of error for both city geographies |
| `data/race-ethnicity-mapping.csv`, `data/observed-race-values.csv` | Harmonization rules and observed source labels |
| `data/demographic-composition.csv`, `data/crude-record-rates.csv` | Counts, both denominators, shares, population gaps and exploratory rates |
| `data/benchmarks.csv`, `data/benchmark-comparison.csv` | Reference figures and measured differences |
| `data/charge-audit.csv`, `data/nyc-2024-arrest-reconciliation.csv`, `data/nyc-2025-arrest-candidate-age.csv` | Charge inclusion decisions and NYC classification checks |
| `data/record-validation.csv`, `data/share-sum-checks.csv`, `data/retrieval-log.csv` | Key and record checks, share checks and source provenance |
| `plots/shooting-victimization-rates.png`, `plots/shooting-victimization-rates.svg` | Chart 1 for X and the article, 3,000 × 3,750 PNG |
| `plots/demographic-breakdown.png`, `plots/demographic-breakdown.svg` | Chart 2 for X and the article, 3,440 × 5,580 PNG |
| `plots/population-and-police-records.png`, `plots/population-and-police-records.svg` | Chart 3 for X and the article, 3,240 × 2,700 PNG |

Chart 2’s approved export falls outside X's documented full-display range for single images and may be cropped in feed previews. Chart 3 uses a dedicated city-label column and one grey for its resident markers, connecting segments and resident legend marker.
