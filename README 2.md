# Marcelo Baute: Portfolio

Quarto website of applied economics and data analysis projects.
Live at: `https://mar-baute.github.io/portfolio`

## Structure

```
├── _quarto.yml              site configuration
├── index.qmd                landing page
├── projects.qmd             project listing (auto-populated)
├── styles.scss              custom styling
└── projects/
    └── remote-work/
        ├── index.qmd        project write-up + R figure code
        └── data/            aggregated CSVs the figures read
```

## Requirements

- [Quarto](https://quarto.org/docs/get-started/) (v1.4 or later)
- R, with: `ggplot2`, `dplyr`, `readr`, `scales`, `ggiraph`

```r
install.packages(c("ggplot2", "dplyr", "readr", "scales", "ggiraph"))
```

`ggiraph` powers the interactive hover tooltips on the occupation scatterplot.

## Local preview

```bash
quarto preview
```

Opens in your browser and live-reloads as you edit.

## Publishing to GitHub Pages

One-time setup. Create an empty repo named `portfolio` on GitHub, then:

```bash
git init
git add .
git commit -m "Initial portfolio site"
git branch -M main
git remote add origin https://github.com/mar-baute/portfolio.git
git push -u origin main

quarto publish gh-pages
```

`quarto publish gh-pages` renders locally and pushes the built site to a
`gh-pages` branch. GitHub Pages serves it automatically. On subsequent updates,
commit your source changes and run `quarto publish gh-pages` again.

## Before first publish

Add two files to `projects/remote-work/` if they are not already there:

- `paper.pdf`: the final paper, exported to PDF
- `full_pipeline.do`: the Stata script that reproduces every number

## Data

The raw IPUMS-CPS extract is **not** included: IPUMS terms prohibit
redistribution. The `data/` folder contains only aggregated summaries,
occupation-level rates and regression coefficients, with no individual records.
The full pipeline from raw extract to results is documented in the Stata
do-file.
