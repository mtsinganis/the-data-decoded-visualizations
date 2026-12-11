# The Data Decoded

Data visualizations by Markos Tsinganis. Browse the [website](https://mtsinganis.github.io/the-data-decoded-visualizations/) or follow [The Data Decoded on X](https://x.com/TheDataDecoded).

R and ggplot2 prepare the analysis and finished charts. The Astro website reads each published project's `story.md` and the chart exports listed there; building the website does not run R. Pushing published work to `main` triggers the existing GitHub Actions build and GitHub Pages deployment. Posting to X is manual.

## Repository map

| Path | Purpose |
| --- | --- |
| `visuals/<topic>/` | One folder per topic. New topics normally have `data/`, `analysis.R`, `plots/`, `story.md`, and `post.md`. Older topics may also retain `index.qmd`. |
| `R/` | Shared R theme and functions, plus `new_story_project.R` for new Astro projects. `new_visual.R` remains for the older Quarto workflow. |
| `website/` | Astro source, package lockfile, build, verification, and local draft preview. |
| `assets/` | Shared assets. |
| `docs/`, `_quarto.yml`, `index.qmd` | Retained Quarto site output and configuration for legacy URLs and rollback. They do not drive the current homepage. |
| `.github/workflows/deploy-astro.yml` | Builds and verifies the site; publishes from `main` while `ASTRO_PAGES_ENABLED=true`. |

`story.md` is the website's source for title, stable slug, date, topics, description, publication status, ordered charts and alt text, introduction, sources, and methodology. Only `status: published` stories appear in the public gallery. The first chart in `charts` is the gallery preview. Drafts are visible only in the local development preview. Keep chart inputs in `data/` and finished exports in `plots/`; new Astro project pages use only designated exports. Legacy routes retain their required assets and one Somalia SVG compatibility link.

## Make the next post on Windows with RStudio

The commands below use `2026-10-my-next-topic` as an example folder and `my-next-topic` as its URL slug. Replace both consistently for your topic. Use a **PowerShell** terminal for shell commands and the **RStudio Console** for R commands. Run this workflow from `C:\Code\the-data-decoded-visualizations`, not the OneDrive copy. You need R, Node, and pnpm; the deployment workflow uses Node 24.19.0 and pnpm 11.19.0.

### 1. Open the project and start a topic branch

In PowerShell, open the repository's RStudio project:

```powershell
Set-Location 'C:\Code\the-data-decoded-visualizations'
Invoke-Item '.\the-data-decoded-visualizations.Rproj'
```

In the RStudio Console, confirm that the project root is the working directory:

```r
getwd()
stopifnot(file.exists("the-data-decoded-visualizations.Rproj"), dir.exists("visuals"), dir.exists("website"))
```

In an RStudio **PowerShell Terminal**, check for existing work, update `main`, and create a branch. If `git status` shows unrelated changes, pause and preserve them separately before the checkout; do not reset or stash them automatically.

```powershell
Set-Location 'C:\Code\the-data-decoded-visualizations'
git status --short --branch
git checkout main
git pull --ff-only origin main
git checkout -b codex/2026-10-my-next-topic
```

### 2. Create the draft and make the charts

For future charts, use bundled **Lato Black 900** titles, **Lato Regular 400** supporting text/annotations/footer content, and **Lato Bold 700** direct labels and Source:/Notes: field names. Exact files/license and current starting sizes are in [brand notes](brand-exploration/README.md) and [font notes](brand-exploration/fonts/lato/README.md). Load exact files and reject substitution. Keep mandatory Source, optional Notes, compact paragraphs with one space after each colon, and the established divider/pterosaur signature. Keep historical exports and comparison studies intact. Historical chart implementations should stay in their existing projects.


In the RStudio Console, source the initializer from the repository root. It refuses to reuse an existing project path and creates a draft `story.md`:

```r
source("R/new_story_project.R")
new_story_project("2026-10-my-next-topic", "Working title")
```

Put source files in `visuals/2026-10-my-next-topic/data/`. For example, after replacing the input path with your real file:

```r
file.copy("C:/path/to/input.csv", "visuals/2026-10-my-next-topic/data/input.csv")
file.edit("visuals/2026-10-my-next-topic/analysis.R")
```

Write data preparation, calculations, chart construction, and exports in `analysis.R`. Run it from the repository root in the RStudio Console:

```r
source("visuals/2026-10-my-next-topic/analysis.R")
```

Save finished charts to the project's `plots/` folder. For example, once your analysis has created a ggplot object named `p`, this line can go in `analysis.R`:

```r
ggplot2::ggsave("visuals/2026-10-my-next-topic/plots/main.png", plot = p, width = 8, height = 6, dpi = 300)
```

Do not put raw data or analysis files in the website folder.

### 3. Write and preview the draft

Open the two writing files in the RStudio Console:

```r
file.edit("visuals/2026-10-my-next-topic/story.md")
file.edit("visuals/2026-10-my-next-topic/post.md")
```

In `story.md`, replace the starter text with a reader-facing introduction and a **Sources and methodology** section. Complete its date, topics, description, and stable slug. Add the finished charts in reading order, with descriptive alt text, for example:

```yaml
status: draft
charts:
  - file: plots/main.png
    alt: "Describe what this chart shows."
```

Keep `status: draft` while reviewing. `post.md` holds proposed X copy and image notes; it is not published by Astro and does not post to X.

In an RStudio PowerShell Terminal, install the locked website dependencies when setting up the checkout, then start Astro:

```powershell
Set-Location 'C:\Code\the-data-decoded-visualizations\website'
node --version
pnpm --version
pnpm install --frozen-lockfile
pnpm dev
```

Leave that terminal running. Astro prints a **Local** URL, usually `http://localhost:4321/the-data-decoded-visualizations/`. If it prints a different port, use that port. In a second PowerShell Terminal, set `$previewPort` to the printed port and open the draft route:

```powershell
$previewPort = 4321
Start-Process "http://localhost:$previewPort/the-data-decoded-visualizations/draft/my-next-topic/"
```

Review the copy, chart order, proportions, alt text, sources, and every full-size chart link. The draft route exists only while `pnpm dev` is running.

### 4. Build, approve, and publish

In the second PowerShell Terminal, build and verify while the story is still a draft. These commands must run in `website/`:

```powershell
Set-Location 'C:\Code\the-data-decoded-visualizations\website'
pnpm build
pnpm verify
```

When the content is ready, change `status: draft` to `status: published` in `visuals/2026-10-my-next-topic/story.md`. Stop the development server with **Ctrl+C** in its terminal and restart it with `pnpm dev` so Astro picks up the new route. From the second `website/` terminal, rerun `pnpm build` and `pnpm verify`, then review the project in the local gallery and at its published route:

```powershell
pnpm build
pnpm verify
Start-Process "http://localhost:$previewPort/the-data-decoded-visualizations/"
Start-Process "http://localhost:$previewPort/the-data-decoded-visualizations/projects/my-next-topic/"
```

From the repository root, stage only this topic, inspect the staged changes, commit, and push its branch:

```powershell
Set-Location 'C:\Code\the-data-decoded-visualizations'
git status --short --branch
git add -- visuals/2026-10-my-next-topic/
git diff --cached --check
git diff --cached --stat
git commit -m "Publish my next topic"
git push -u origin codex/2026-10-my-next-topic
```

Open a pull request to `main` from that branch and wait for the **Astro site** build check. In PowerShell, open the compare page:

```powershell
Start-Process 'https://github.com/mtsinganis/the-data-decoded-visualizations/compare/main...codex/2026-10-my-next-topic?expand=1'
```

On GitHub, review the files and passing check, then merge the pull request into `main`. That push to `main` automatically updates GitHub Pages. Check the [Astro site workflow](https://github.com/mtsinganis/the-data-decoded-visualizations/actions/workflows/deploy-astro.yml), then open the public gallery and project page:

```powershell
Start-Process 'https://mtsinganis.github.io/the-data-decoded-visualizations/'
Start-Process 'https://mtsinganis.github.io/the-data-decoded-visualizations/projects/my-next-topic/'
```

Check the published chart and full-size link there. Post to [X](https://x.com/TheDataDecoded) manually after reviewing `post.md`.

For migration history and the Quarto rollback procedure, see [MIGRATION.md](MIGRATION.md).

## Isometric bar charts

[`R/geom_isometric_bar.R`](R/geom_isometric_bar.R) draws a rectangular grid of signed bars with an orthographic projection. It returns a ggplot object and uses vector faces in SVG. This library is an exception for a new chart type. Keep historical chart code in its existing projects.

Source the file from a project’s `analysis.R` when running from the repository root. If you run from `visuals/<topic>/`, use `source("../../R/geom_isometric_bar.R")`.

```r
source("R/geom_isometric_bar.R")

grid_data <- expand.grid(year = 2023:2025,
                         month = factor(c("Jan", "Feb"), levels = c("Jan", "Feb")))
grid_data$value <- c(-2, 0, 3, NA, -1, 4)

p <- isometric_bar_chart(grid_data, year, month, value,
                         palette = c("#28549A", "#F0F1EE", "#B64223"),
                         colour_limits = c(-3, 5), legend_title = "Change")
p

tip <- project_isometric(p, 2025, "Feb", 4)
p + ggplot2::annotate("text", x = tip$x, y = tip$y,
                      label = "Peak", vjust = -0.6)
```

For editorial and social media visualizations from The Data Decoded, generally use `axis_style = "compact"`. Use `"detached"` for complex geometries or when regular axis alignment matters, and `"none"` for layouts driven by custom annotations. The function defaults to `"detached"` for backward compatibility.

Pass bare column names or literal strings. Numeric, `Date` and `POSIXct` dimensions sort in ascending order, factors follow their levels, and strings use lexicographic order. Observed levels are spaced evenly. Use `x_order` and `y_order` to set a different order or include unused levels, supplying the same coordinate types as the columns. `x_breaks` and `y_breaks` select tick labels by their original values. `NULL` chooses up to seven evenly spaced ticks and an empty vector suppresses the corresponding labels.

| Options | Interpretation |
| --- | --- |
| `angle`, `rotation` | Elevation in degrees, strictly between 0 and 90, and azimuth in `[0, 360)`. Azimuth 0 views from +x, and 90 from +y. The default 35.264° elevation and 315° azimuth are isometric. Other cameras use the same orthographic projection. |
| `height_scale`, `baseline` | Height equals `(z - baseline) * height_scale`. One horizontal grid interval is one world unit. The default scale makes the largest absolute displacement `0.48 * max(3, sqrt(nx * ny))` grid units using the x and y level counts. Use the same explicit scale for comparable views. The baseline defaults to 0. |
| `bar_width`, `bar_depth` | Footprint fractions of one grid interval along x and y. Both are in `(0, 1]` and default to 0.88. |
| `palette`, `palette_type`, `colour_limits`, `colour_midpoint` | Supply two or more opaque R colours in ascending value order. `palette_type` can be `"sequential"`, `"diverging"` or `"auto"` (default). Auto uses a diverging scale when the colour range straddles the baseline or you provide a midpoint. Fixed limits clamp colours and preserve bar heights. Diverging limits must bracket the midpoint, which defaults to the baseline. |
| `shading`, `border_width`, `border_colour` | `shading` controls light and dark face tints on `[0, 1]`, default 0.22. Cuboid stroke width is in ggplot2 linewidth units, default 0. `border_colour` defaults to `"#435164"` and also outlines flat tiles. |
| `axis_style`, `show_axis_lines`, `show_baseline` | `"detached"` (default) puts tick axes at the minimum of the baseline and observed values. `"compact"` places labels near the lower projected silhouette and defaults to hiding axis lines and ticks. At cardinal rotations compact uses detached positioning. `"none"` suppresses horizontal axes, ticks, labels and titles. The baseline frame is independent and shown by default. |
| `x_title`, `y_title` | Optional titles for the first and second horizontal dimensions, placed below and to the left of the panel. |
| `show_legend`, `legend_title`, `legend_position` | The colourbar is shown by default and named after the value column. Set its position to `"bottom"` (default), `"top"`, `"left"` or `"right"`. |
| `legend_breaks`, `legend_labels`, `legend_accuracy`, `legend_reference` | Supply distinct numeric breaks within the colour limits, a formatter function or text labels matching explicit breaks, or a rounding increment such as `legend_accuracy = 0.01`. Automatic breaks include the in-range baseline or diverging midpoint for a varying scale. Set `legend_reference = FALSE` for ordinary automatic breaks. Explicit breaks take precedence. |
| `legend_width`, `legend_height` | Physical dimensions of the colour ramp in inches. Omitted dimensions use the default for its orientation. |
| `label_family`, `label_colour`, `axis_text_size` | Use these to style the projected tick labels. The text size is in ggplot2 millimetres, default 3.4. |

A value equal to the baseline draws an outlined flat tile. With a nonzero baseline, a numeric zero is a regular bar. `NA` and unobserved pairs leave open cells. Duplicate pairs produce an error, including pairs with missing values.

`project_isometric(plot, x, y, z, x_offset = 0, y_offset = 0)` returns projected `x` and `y` columns using the plot’s ordering, baseline and camera. Pass the original coordinates and value. Arguments can be scalar or share a common length. Offsets move coordinates by fractions of a horizontal grid interval, so `±bar_width / 2` and `±bar_depth / 2` locate footprint corners. Project each endpoint or corner for segments, outlines and reference planes. Additional ggplot layers draw in layer order, so an annotation added with `+` sits above the bars. Allow space for long labels with ggplot2::expand_limits(). Keep the fixed aspect ratio and linear projected axes.

For exact cell lookup, dense grids or values hidden by nearer bars, use a heatmap or small multiples alongside the isometric view. Viewed from above, a negative prism presents its top face at the baseline. The bottom of a negative bar and parts of neighbouring bars can be hidden by intervening bars. Compact labels follow the lower projected silhouette while preserving the prism geometry. For long labels or small output sizes, choose fewer breaks or reduce the label size. Large grids increase vector file size in proportion to the number of visible faces. At steep or near-cardinal views, choose fewer ticks to avoid crowding.

Run the synthetic examples and tests from the repository root. The library uses `ggplot2` (3.5.0 or later) and `scales`. The demo also uses `ragg`, `svglite`, `systemfonts`, `png` and `rsvg`, with the existing [SVG font requirements](visuals/2026-10-eu-youth-unemployment/requirements-svg.txt). Set `TDD_PYTHON` if those requirements are installed in a different Python environment.

```powershell
Rscript examples/isometric-bar/demo.R
Rscript examples/isometric-bar/test.R
```

The demo script produces 300 dpi PNGs and self-contained SVGs in [`examples/isometric-bar/exports/`](examples/isometric-bar/exports/). Pass an optional output directory to render elsewhere. A second argument of `compact` renders only the two compact comparisons for Demos A and D, with `-compact` filename suffixes. Use a separate output directory to keep a prior set of exports for comparison.

## Website design preview

The website uses locally hosted Lato Regular 400 and Bold 700, and the saved chart-style logo lockup. Public asset copies live in `website/public/`; keep fonts and logo copies identical to the permanent assets. `xPostUrl` in a story is optional and must identify an actual published X status; only then does a project show its discussion link. Gallery projects retain newest-first ordering.
