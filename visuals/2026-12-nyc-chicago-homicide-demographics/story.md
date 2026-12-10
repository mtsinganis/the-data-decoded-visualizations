---
title: "The Demographics of Shootings and Homicides in New York and Chicago"
slug: "nyc-chicago-homicide-demographics"
date: "2026-12-10"
topics:
  - Crime
  - Demographics
  - United States
description: "How 2025 shooting victimization rates compared in New York City and Chicago, and how residents, victims, listed suspects and adult murder arrest records differed by race and ethnicity."
status: published
featured: false
charts:
  - file: plots/shooting-victimization-rates.svg
    alt: "Chicago’s recorded shooting victimization rate was 6.8 times New York City’s in 2025. The citywide rates were 68.2 and 10.0 per 100,000 residents, based on 1,862 and 856 fatal and non-fatal victimizations. Chicago’s rate was higher in all five groups shown, though some rates use very small counts. Group rates use each group’s resident population. Citywide rates include unknown demographics, and police records can include nonresident victims."
  - file: plots/demographic-breakdown.svg
    alt: "Victim demographics broadly mirror listed shooting suspect demographics in NYC and adult murder arrest demographics in Chicago. The panels compare these group shares with resident shares. In both cities, the Black share was higher among victims and in the selected police records than among residents, and the Hispanic share was lower. The panels compare separate sets of records. NYC lists suspects in 64.2% of shootings. Chicago arrests may concern earlier incidents. Victim shares exclude unknown demographics."
  - file: plots/population-and-police-records.svg
    alt: "Combined Black and Hispanic shares exceeded 97% in selected NYC and Chicago police records in 2025. In NYC, the combined share was 97.9% of 583 listed shooting suspect records and 48.5% of residents. In Chicago, it was 97.3% of 149 adult arrest records with a completed-murder charge and 56.5% of residents. Two dumbbells show these comparisons. NYC lists suspects in 64.2% of shootings. Census Hispanic includes any race and Census Black means non-Hispanic Black alone."
---

In 2025, Chicago recorded more than twice as many shooting victimizations as New York City, despite having less than a third of its population. Per 100,000 residents, Chicago’s recorded rate was **6.8 times** New York City’s.

Police open data and the 2025 American Community Survey show how that comparison looks overall and across demographic groups. Separate police records put the victim figures in context. They cover listed shooting suspects in NYC and adult murder arrests in Chicago.

## Interpretation

<!-- chart: plots/shooting-victimization-rates.svg -->

## Shooting victimization in New York City and Chicago

New York City recorded **856 shooting victimizations** among a population of about 8.6 million. Chicago recorded **1,862** among about 2.7 million. The citywide rates were **10.0** and **68.2 victimizations per 100,000 residents**, respectively.

Chicago’s recorded shooting victimization rate was higher in all five demographic groups shown, though the smallest groups had very few recorded events. The fact that the difference appears within each group means the cities’ different racial and ethnic population shares alone cannot explain the pattern in this descriptive comparison. The figures are unadjusted for age and sex. The rates count victimization events relative to resident populations. A person can be recorded more than once, and victims may include nonresidents. The police definitions are broadly comparable, with some differences in coverage that the public records cannot resolve.

Both cities recorded substantial declines from 2024. The NYPD’s year-end release reported 856 shooting victims, down 22% from 1,103, and called it a record low. Its public shooting-victim series begins in 2006. In Chicago, preliminary CPD year-end figures reported by CBS Chicago showed a 34% decline, from 2,797 to 1,847 shooting victims. The cross-city chart uses the retained Chicago open-data count of 1,862. [NYPD year-end release](https://home4.nyc.gov/site/nypd/news/PR001/nypd-safest-year-ever-gun-violence-fewest-shooting-incidents-shooting) · [NYPD public shooting-victim series](https://data.cityofnewyork.us/d/pztn-9bne) · [Preliminary CPD comparison reported by CBS Chicago](https://www.cbsnews.com/chicago/news/chicago-murders-violent-crime-drops-2025/)

### Similar composition, different prevalence

Among shooting victimizations with known demographics, **70.8% in New York City and 75.0% in Chicago** were recorded as Black. The Hispanic shares were **24.9% and 21.8%**. So the two cities had broadly similar victim compositions even though Chicago recorded far more victimizations relative to its population. The “Other” group had only one recorded victimization in NYC and two in Chicago. The small counts and records with unknown demographics warrant caution when interpreting those smaller-group rates.

<!-- chart: plots/demographic-breakdown.svg -->

## Residents, victims and police records

Chart 2 compares New York City shooting victims with listed shooting suspects, and Chicago homicide victims with adult murder arrest records. Chicago’s homicide-victim series includes victims of fatal violence by any means. The Chicago shooting-victim series discussed above includes fatal and non-fatal gunshot victimizations.

In New York City, Black people made up 18.9% of residents, 70.8% of shooting victims with known demographics and 69.8% of listed shooting suspects. The suspect share was 50.9 percentage points above the population share. The Hispanic suspect share was 1.5 points below its population share, and the Hispanic victim share was 4.7 points below.

In Chicago, Black people made up 26.2% of residents, 75.5% of homicide victims with known demographics and 71.8% of adult murder arrest records. The arrest share was 45.7 points above the population share. The Hispanic arrest share was 4.8 points below its population share, and the Hispanic victim share was 11.0 points below.

Within each city, the demographic distribution of victims broadly resembled that of the selected suspect or arrest records, with differences such as the smaller Hispanic share among victims. White, Asian and Pacific Islander, and other groups had smaller shares of the selected police records than of residents in both cities. The victim and suspect or arrest percentages describe separate sets of records. Establishing who harmed whom would require linked records.

Using only Chicago’s adult population narrows the Hispanic gap from 4.8 to 2.9 percentage points. The arrest share remains below the Hispanic share of adult residents.

<!-- chart: plots/population-and-police-records.svg -->

## Checking the figures circulating online

NYC’s public files reproduced **571 of 583 listed shooting-suspect records (97.9%)** as Black or Hispanic, the 69.8% Black and 28.1% Hispanic shares, approximately 64% incident coverage, and a 95.7% combined share among shooting victims with known demographics. Secondary coverage identified a December 7 post carrying the NYC claim. The original post could not be opened directly. [Coverage of the NYC claim](https://www.567politics.com/news/nypd-data-98-percent-shooting-suspects-black-hispanic-2025-victims-listed-suspect-64-percent-december-2026#where-the-claim-came-from)

In Chicago, **145 of 149 adult murder arrest records (97.3%)** were Black or Hispanic, about 1.3 points above the reported 96%. The leading-charge sensitivity returned **144 of 148**, also 97.3%. The original Chicago query could not be located. Both combined shares chiefly reflect the large Black shares in the selected records. In both cities, Black people made up a larger share of these records than of residents, while Hispanic people made up a smaller share. Adding the two hides that difference. The selected police datasets also use different counting units.

## Conclusion

Chicago’s recorded shooting victimization rate was 6.8 times New York City’s even though the cities’ shooting-victim demographics were broadly similar. Within each city, victim demographics also broadly resembled those in the selected suspect or arrest records. The combined Black and Hispanic share conceals how differently the two groups were represented relative to their shares of residents.

## Sources and methodology

### Crime definitions and comparability

We first tried to compare arrests for completed murder or non-negligent manslaughter in both cities. New York’s historic arrests file has an arrest ID, date, one published offense classification and one statute field. In 2025, 1,855 records carried offense code 101 for murder and non-negligent manslaughter. Neither the available statute nor the accompanying codes provide a reliable way to remove attempts. A check against NYPD’s 2024 enforcement report revealed a classification or reporting discrepancy. The public arrest file had 1,601 murder-coded arrests versus 400 in the report and 22,606 felony-assault arrests versus 23,807 in the report. The combined total was identical. NYPD documents how it classifies attempted murder in complaint statistics. The exact cause of the arrest-classification difference remains unconfirmed, and the NYPD index still listed 2024 as its latest enforcement report on December 10, 2026. [NYPD historic arrests](https://data.cityofnewyork.us/d/8h9b-rp9u) · [2024 enforcement report, pp. 1–5](https://home4.nyc.gov/assets/nypd/downloads/pdf/analysis_and_planning/year-end-2024-enforcement-report.pdf) · [Historical crime statistics and footnotes](https://home4.nyc.gov/site/nypd/stats/crime-statistics/historical.page)

### New York City shooting records

For New York, we therefore used the three current NYPD shooting tables. We selected incidents by occurrence date, then used the incident ID to filter each child table separately. Suspects were counted once per suspect ID and incident ID, and victims once per victim ID and incident ID. This counts records, with no assumption that a person appears only once across incidents. A listed suspect appeared in **442 of 688 incidents (64.2%)**. The remaining **246 incidents** had no suspect listed in the release. This is incident-level listing coverage. It cannot establish the clearance rate or how many people were unlisted. Missing listings may be selective, and the demographics of the listed suspect records are not shares of incidents. Separately, every listed suspect record had known demographics. The 856 shooting victims included one record with unknown demographics. NYPD’s year-end release independently reported 688 incidents and 856 victims. [Shootings](https://data.cityofnewyork.us/d/5ucz-vwe8) · [Shooting offenders](https://data.cityofnewyork.us/d/gdk4-mbsv) · [Shooting victims](https://data.cityofnewyork.us/d/pztn-9bne) · [NYPD year-end release](https://home4.nyc.gov/site/nypd/news/PR001/nypd-safest-year-ever-gun-violence-fewest-shooting-incidents-shooting)

### Chicago arrest records

Chicago’s public arrest file covers people aged 18 or older and excludes expunged records. An arrest made in 2025 can relate to an earlier incident. The public file identifies the arresting agency and omits arrest location and residence. We selected one booking if any of the four published charge slots contained completed first- or second-degree murder under Illinois law. The same statute codes can appear on attempt records, so we checked the charge descriptions. We excluded attempts, involuntary manslaughter, reckless homicide, justifiable homicide and unrelated charges, then counted each central booking number once. Any-slot selection captures the one qualifying booking that a leading-charge restriction omits. The OIG portal documents a charge-and-race view and a demographics view covering adult and juvenile arrests. We could not verify a joint 2025 breakdown by completed murder charge, age class and race or obtain a booking-level export with those fields. [Chicago arrests](https://data.cityofchicago.org/d/dpt3-jri9) · [Illinois first-degree murder statute](https://ilga.gov/Documents/legislation/ilcs/documents/072000050K9-1.htm) · [Illinois second-degree murder statute](https://www.ilga.gov/legislation/ilcs/fulltext?DocName=072000050K9-2) · [OIG charges dashboard](https://igchicago.org/information-portal/data-dashboards/cpd-arrests-charges/) · [OIG demographics dashboard](https://igchicago.org/information-portal/data-dashboards/cpd-arrests-demographics/)

### Comparable shooting victimizations

Chicago’s homicide-victim count uses date of victimization and one row per victimization ID. It covers all ages and includes 422 first-degree murders and five classified as murder without a specified degree. The 427 records match the Chicago OIG’s 2025 annual report. A preliminary CPD year-end count was 416. The available aggregate sources cannot explain the 11-record difference case by case. The separate NYPD supplementary homicide workbook contains 309 victim rows across 298 incidents. The workbook records victim race and ethnicity, first-suspect race and ethnicity, and first-suspect case status. Of the victim rows, 246 had a recorded first-suspect race and 203 were marked arrested. The status field has no arrest event identifier or arrest date and cannot yield a calendar-year arrest count or a distribution of all suspects. [Chicago victimizations](https://data.cityofchicago.org/d/gumc-mgzr) · [Chicago IUCR codes](https://data.cityofchicago.org/d/c7ck-438e) · [Chicago OIG annual report, p. 27](https://igchicago.org/wp-content/uploads/2026/06/OIGs-Public-Safety-Section-Annual-Report-2025.pdf#page=27) · [CPD preliminary figures reported by CBS Chicago](https://www.cbsnews.com/chicago/news/chicago-murders-violent-crime-drops-2025/) · [NYPD supplementary homicide report workbook](https://home4.nyc.gov/assets/nypd/downloads/excel/analysis_and_planning/supplementary-homicide/supplementary-homicide-report-cy2025.xlsx)

NYPD’s statistical definition requires a bullet to strike a victim of a recorded violent crime. The 2025 release has 146 victim rows flagged as statistical murder and 710 without that flag. Chicago flags whether the person was shot. Its homicide table takes precedence over its non-fatal shooting table, making the two groups disjoint within the release. There were 350 gunshot homicide victimizations and 1,512 non-fatal shooting victimizations, with no repeated victimization IDs. The 77 homicides without gunshot injury are outside the shooting series. The resulting total was 15 above CPD’s preliminary 1,847. The public totals cannot trace this difference to individual cases. Using the preliminary Chicago count gives a Chicago-to-NYC rate ratio of 6.78 instead of 6.84. Both round to 6.8 times. [NYPD statistical definition](https://home4.nyc.gov/assets/nypd/downloads/pdf/analysis_and_planning/year-end-2024-enforcement-report.pdf#page=6) · [Chicago victimization documentation](https://data.cityofchicago.org/d/gumc-mgzr) · [Preliminary CPD shooting total reported by ABC7](https://abc7chicago.com/amp/post/2025-chicago-had-fewest-murders-recorded-1960s-violent-crime-down-preliminary-cpd-data/18338816/)

The common measure is one police-recorded gunshot victimization per person per event during 2025. Incidents can have several victims, and a person can appear in more than one event. Chicago explicitly excludes noncriminal and officer-involved shootings and excludes justifiable homicides from the homicide category. NYPD describes violent-crime complaints and reports police firearm discharges separately. The public NYC rows lack fields to verify all exclusions for accidental or self-inflicted injuries, suicides, police involvement and justifiable shootings case by case. Chicago’s noncriminal exclusion also leaves room for differences in how borderline cases are classified. Later investigations can change classifications. The comparison covers police-recorded firearm victimization under similar operational definitions, with some differences in coverage unresolved. Neither file establishes victim residence. [NYPD Use of Force reports](https://home4.nyc.gov/site/nypd/stats/reports-analysis/use-of-force.page) · [Chicago victimization documentation](https://data.cityofchicago.org/d/gumc-mgzr)

The historical Chicago comparison uses the two counts reported together at the preliminary 2025 year-end briefing. CPD’s standalone 2024 annual report lists 2,761 shooting victims, a different figure from the briefing’s 2,797. [CPD 2024 annual report, p. 116](https://www.chicagopolice.org/wp-content/uploads/2024-CPD-Annual-Report-Final-For-Publishing.pdf#page=124)

Citywide rates include all qualifying victimizations. Demographic rates use recorded classifications and leave unknowns separate. Demographics were unknown for one of 856 records in NYC (0.1%) and 28 of 1,862 in Chicago (1.5%). Citywide rates use the full ACS city population. Rates by demographic group use that group’s ACS population within the city. For small groups, one additional event or a different allocation of unknown records could change the rate materially. One decimal place is a display convention.

### Population, race and ethnicity

We used 2025 ACS 1-year estimates for the city proper in both places. The Census totals were 8,584,629 for New York City and 2,731,618 for Chicago. Hispanic or Latino includes every race. The Census Black group is non-Hispanic Black alone, so it can be added to the Hispanic group without overlap. The other Census groups are also non-Hispanic. “Other” includes Indigenous people, people of another race and people of two or more races. The two ACS place identifiers are `1600000US3651000` and `1600000US1714000`. The project retains the published 90% margins of error and uses the Census square-root-of-summed-squares approximation for grouped estimates. These margins describe uncertainty in the population denominator. [Census guidance on derived margins of error](https://www.census.gov/content/dam/Census/library/publications/2020/acs/acs_general_handbook_2020.pdf#page=65) [2025 ACS table B03002](https://api.census.gov/data/2025/acs/acs1/groups/B03002.html) · [Census Bureau estimates and margins of error](https://www2.census.gov/programs-surveys/acs/summary_file/2025/table-based-SF/data/1YRData/acsdt1y2025-b03002.dat)

Police records use different classifications from the Census. We grouped explicitly Hispanic codes together and used each agency’s separate Black and White codes as the closest available matches to non-Hispanic Black and White. Police categories do not capture multiracial identities in the same way as the ACS. The charts use police records with known demographics. Keeping unknown records in the denominator leaves the suspect and arrest shares unchanged. It lowers the combined victim shares from 95.7% to 95.6% in New York and from 94.8% to 94.4% in Chicago. [Chicago police race-code documentation](https://data.cityofchicago.org/d/4aki-r3np) · [NYPD 2024 enforcement report](https://home4.nyc.gov/assets/nypd/downloads/pdf/analysis_and_planning/year-end-2024-enforcement-report.pdf)

Chicago’s adult population estimates support a partial check. Hispanic people made up 28.4% of residents aged 18 or older, compared with 30.3% of all residents and 25.5% of adult murder arrest records. The White non-Hispanic shares were 33.5%, 31.1%, and 2.0%, respectively. The published age tables do not provide the equivalent non-Hispanic Black, Asian/Pacific Islander and other adult categories used in B03002. The charts use all-age populations throughout. [ACS B01001](https://api.census.gov/data/2025/acs/acs1/groups/B01001.html) · [White non-Hispanic age table](https://api.census.gov/data/2025/acs/acs1/groups/B01001H.html) · [Hispanic age table](https://api.census.gov/data/2025/acs/acs1/groups/B01001I.html)

### Interpretation limits

Police files reflect whom investigators identify or arrest, and practices can differ across agencies and cases. A listed suspect or arrest does not establish guilt, and a case can be cleared without an arrest. The city population includes residents of all ages, while the Chicago arrest file covers adults and both cities’ police series can include nonresidents. The comparisons also leave differences in age and sex composition unadjusted. These records describe group shares. They cannot establish an individual’s likelihood of committing a crime or explain why the shares differ.

Data retrieved December 10, 2026.
