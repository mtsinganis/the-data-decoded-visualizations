# Claude and Gemini by region

Gemini made the top 10 in **17 of 21** included places in Asia (81.0%) and **3 of 36** elsewhere (8.3%). Claude appeared in more lists overall (21 versus 20), with appearances in all five regions. These are Google search surges.

The chart uses the same 57 comparable countries and territories and continent assignments as the published project. Each place counts once per product, and can count for both. Each percentage divides by the number of included places in that region. Africa has four included places and Oceania has two. A zero indicates no top-10 appearances in the included lists. The data do not measure usage or market share. [Published analysis](https://mtsinganis.github.io/the-data-decoded-visualizations/projects/google-year-in-search-2026/) · [Google’s methodology](https://trends.withgoogle.com/year-in-search/data-methodology/)

Grouped bars emphasize the common zero baseline, give the Asia gap visual weight, and keep the two equal Africa shares separate. Direct counts keep the small samples visible.

## ALT text

Grouped bars compare Google Gemini and Claude appearances in Google’s general top 10 trending searches in 2026. In Asia, Gemini appeared in 17 of 21 lists and Claude in 8. Gemini and Claude appeared in 0 and 5 of 22 European lists, 1 and 5 of 8 in the Americas, 2 and 2 of 4 in Africa, and 0 and 1 of 2 in Oceania. The 57 lists measure surges in search interest.

## Reproduce

Run `Rscript visuals/2026-12-google-year-in-search/follow-up/analysis.R` from the repository root. The CSV is limited to five aggregate rows. Its counts were checked against the retained regional audit and independently recomputed from distinct region, place and product keys in the project’s private rankings.
