---
title: "Migration keeps the EU growing despite more deaths than births"
slug: "eu-population-change-2025"
date: "2026-12-09"
topics:
  - European Union
  - Population
  - Migration
description: "Deaths outnumbered births in 21 EU countries in 2025. Ten of them still grew."
status: published
featured: false
charts:
  - file: plots/eu-population-change-2025-percent.svg
    alt: "Horizontal bars show 2025 population change as a percentage of average population. The EU benchmark appears above all 27 countries, ranked by total change. Grey shows births minus deaths. Blue shows net migration and statistical adjustments. Negative values extend left and positive values right. The EU grew by 0.16% despite more deaths than births. Malta grew fastest (+2.41%). Italy lost 636 residents, shown as ≈0.00%. Both components were negative in Estonia (−0.68% total) and Latvia (−0.83% total)."
  - file: plots/eu-population-change-2025-scatterplot-thread-1-offset-decline.svg
    alt: "Scatterplot 1 of 4. Ten of the 16 growing EU countries had more deaths than births. Austria, Belgium, Croatia, Czechia, Finland, France, the Netherlands, Portugal, Slovenia and Spain appear in blue to the left of zero natural change and above the zero-growth diagonal. Net migration and adjustments more than covered their natural decline."
  - file: plots/eu-population-change-2025-scatterplot-thread-2-growth-both-directions.svg
    alt: "Scatterplot 2 of 4. Malta, Cyprus, Luxembourg, Ireland, Denmark and Sweden are the six growing EU countries where births exceeded deaths and net migration and adjustments were positive. All six blue points are in the upper right. Malta stands highest, with a migration contribution of 2.39% of its population."
  - file: plots/eu-population-change-2025-scatterplot-thread-3-loss-despite-migration.svg
    alt: "Scatterplot 3 of 4. Nine of the 11 shrinking EU countries had positive net migration and adjustments. Blue points below the zero-growth diagonal show Bulgaria, Germany, Greece, Hungary, Italy, Lithuania, Poland, Romania and Slovakia. Italy is almost on the line, with a loss of 636 residents."
  - file: plots/eu-population-change-2025-scatterplot-thread-4-decline-both-directions.svg
    alt: "Scatterplot 4 of 4. Estonia and Latvia are the only two of the 11 shrinking EU countries with both natural decline and negative net migration and adjustments. Estonia falls lower on the migration axis, but Latvia lies farther left on the natural change axis and had the larger overall decline."
  - file: plots/eu-population-change-2025-demographic-groups.svg
    alt: "Two columns group all 27 EU countries by population change in 2025. Of 16 that grew, ten overcame a natural decline and six gained from both components. Of 11 that shrank, nine had positive net migration and adjustments that only partly offset natural decline. Estonia and Latvia lost population from both components. Malta grew fastest (+2.41%) and Latvia shrank fastest (−0.83%). Italy’s ≈0.00% is a loss of 636 people."
---

The EU gained 705,756 residents in 2025, or 0.16% of its population. Deaths outnumbered births by 1,352,705. Net migration and statistical adjustments added 2,058,461, more than enough to cover that gap.

The same two figures explain why some countries grew while others shrank. Add **natural change** (births minus deaths) to **net migration and adjustments** to get the total change in population.

## Interpretation

<!-- chart: plots/eu-population-change-2025-percent.svg -->

## Population change across the EU

Sixteen countries grew and eleven shrank. Spain and Germany both recorded more deaths than births, but the balance was very different.

In Spain, net migration and adjustments added 582,896 against a natural decline of 121,094. Spain gained 461,802 residents (+0.94%). In Germany, the gain of 242,324 fell short of the natural decline of 352,347. Its population fell by 110,023 (−0.13%). Italy came closest to breaking even.

<!-- chart: plots/eu-population-change-2025-scatterplot-thread-1-offset-decline.svg -->

## Four demographic patterns across the EU

Each dot shows a country’s natural change on the horizontal axis and net migration and adjustments on the vertical axis. Both are percentages of its population. On the dashed diagonal the two contributions cancel out. Countries above it grew and those below it shrank. Blue marks the group in focus.

### Growth despite more deaths than births

In **10 of the 16** growing countries, net migration and adjustments outweighed a natural decline. Spain sits well above the diagonal. Croatia, where the two contributions came within 1,652 people of cancelling out, sits just above it.

<!-- chart: plots/eu-population-change-2025-scatterplot-thread-2-growth-both-directions.svg -->

### Growth from both components

The other **6 of 16** recorded more births than deaths as well as positive net migration and adjustments. They were Malta, Cyprus, Luxembourg, Ireland, Denmark and Sweden.

Malta grew fastest in the EU (+2.41%). Births exceeded deaths by just 98. Net migration and adjustments accounted for the other 13,906 residents, or 99.3% of its gain.

<!-- chart: plots/eu-population-change-2025-scatterplot-thread-3-loss-despite-migration.svg -->

### Decline despite positive net migration

In **9 of the 11** shrinking countries, net migration and adjustments offset only part of the natural decline. These nine shared the same pattern of births, deaths and migration as the ten growing countries in the first scatterplot. The size of the gap made the difference.

Italy sits almost exactly on the diagonal. There were 296,395 more deaths than births. Net migration and adjustments added 295,759, leaving a decline of just 636 residents.

<!-- chart: plots/eu-population-change-2025-scatterplot-thread-4-decline-both-directions.svg -->

### Decline from both components

In the remaining **2 of 11** countries, Estonia and Latvia, both components were negative. Estonia’s migration loss was larger relative to its population. Latvia had a wider gap between deaths and births, so its population fell more sharply (−0.83% versus −0.68%).

<!-- chart: plots/eu-population-change-2025-demographic-groups.svg -->

## The four demographic groups at a glance

Read across the top row to see the split among **19 of the 27 countries**. All had more deaths than births and positive net migration and adjustments. Ten gained population and nine lost population. The bottom row shows the eight countries where both components pointed in the same direction.

## Sources and methodology

[Eurostat’s demographic balance and crude rates (demo_gind)](https://ec.europa.eu/eurostat/databrowser/view/demo_gind/default/table?lang=en), retrieved 9 December 2026, covers 2025. The charts use all 27 member states and Eurostat’s separately published EU-27 benchmark. Eurostat flags some figures as estimated (e), provisional (p) or both (ep). They may be revised.

Natural change is live births minus deaths. Eurostat calculates net migration and adjustments as the **residual** after subtracting natural change from total population change. It includes statistical corrections and revisions, so it can differ from recorded immigration minus emigration.

Each percentage is the unrounded count divided by average annual population and multiplied by 100. On the diagonal, natural change and net migration and adjustments sum to zero (y = −x). The rankings and groups use unrounded values. Italy’s −0.00108% rounds to ≈0.00% and counts as a decline.

This accounting shows how the components add up. It cannot establish the economic, political or social reasons for the changes.

[Explore the data, validation checks and R scripts on GitHub](https://github.com/mtsinganis/the-data-decoded-visualizations/tree/main/visuals/2026-12-eu-population-change-2025).
