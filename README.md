---

editor_options: 
  markdown: 
    wrap: 72
---

# Forest Fires: Weather and Burned Area

ANLY 3341 Computational Analytics, group project.

## Question

How are temperature, relative humidity and wind (and rain) associated with the burned area of **recorded** forest fires, and how do large fires influence those comparisons?

**Short answer:** the weather variables are only weakly associated with burned area (R² about 1.5%). Wind is the most consistent signal, and the association is strongest for the largest fires. These are associations in recorded fires, not causal effects. See the slides for the full analysis and limitations.

## Data

- **Source:** UCI Machine Learning Repository, *Forest Fires* data set (<https://archive.ics.uci.edu/dataset/162/forest+fires>).
- **Reference:** Cortez, P. and Morais, A. (2007). A Data Mining Approach to Predict Forest Fires using Meteorological Data.
- **License:** CC BY 4.0.
- **What it is:** 517 recorded fires in Montesinho Natural Park, northeast Portugal. Each row has the map location (x, y), month, day, the fire-weather indices (FFMC, DMC, DC, ISI), temperature, relative humidity, wind, rain and burned area in hectares.
- **Access:** the data are included in this repository in `data/raw/` (`data.csv`, `data_dictionary.csv`, `SOURCE.txt`, `dataset_README.txt`), so no download is needed.

## Folder guide

```         
forest-fires-burned-area-analysis/
├── data/
│   ├── raw/            original data, never edited
│   └── clean/          analysis-ready data created by 02_clean.R
├── scripts/            numbered R scripts, run in order (see below)
├── output/figures/     all figures (PNG) used in the slides
├── slides/             presentation (HTML, with a PDF backup)
├── docs/               written sections and references (optional)
├── README.md           this file
├── .gitignore
└── forest-fires-burned-area-analysis.Rproj
```

## How to run

1.  Install R and RStudio.
2.  Clone or download this repository.
3.  Double-click **`forest-fires-burned-area-analysis.Rproj`** to open the project in RStudio. (This matters: the scripts find files relative to the project folder using the `here` package.)
4.  Restart R (Session \> Restart R).
5.  Open **`scripts/00_run_all.R`** and run the whole file. It installs any missing packages, runs scripts 01 to 05 in order, and rebuilds the clean data and all figures.

To see the printed tables and model output, run scripts `01` to `05` one at a time instead (open each one and run it top to bottom).

## Scripts

| Script | What it does |
|------------------------------------|------------------------------------|
| `00_run_all.R` | Installs missing packages and runs 01 to 05 in order. |
| `01_load_inspect.R` | Loads the raw data and inspects size, missing values, duplicates, and the distribution of area. Makes no changes. |
| `02_clean.R` | Removes 4 duplicate rows, orders month and day, adds `log_area`, `burned`, `large_fire` and `rainy`, and saves `data/clean/ff_clean.rds` and `.csv`. |
| `03_explore.R` | Exploratory plots and tables: distributions, weather vs. burned area, large fires, correlations, month and rain. |
| `04_analysis.R` | Linear and logistic regression, assumption checks, and sensitivity checks (without large fires, with season, keeping duplicates). |
| `05_extension.R` | Extension beyond class: quantile regression with `quantreg::rq()`. |

## Packages

`tidyverse`, `here`, `broom`, `quantreg` (all from CRAN). `00_run_all.R` installs any that are missing. Developed with R [version] (run `sessionInfo()` to check yours).

## Notes for reproducing

- Scripts pass data to each other only through saved files (for example `data/clean/ff_clean.rds`), so run them in numeric order.
- Random steps (the bootstrap in `05_extension.R`) use `set.seed()`, so results are repeatable.
- Cleaning decisions (duplicates, `log(1 + area)`, keeping large fires) are explained in the comments of `02_clean.R`.

## Team contributions

| Member          | Contribution                                            |
|-----------------|---------------------------------------------------------|
| Bahadir Kocabas | [R scripts 00 to 05, analysis, repository setup]        |
| [Name]          | [e.g., slides: introduction and data]                   |
| [Name]          | [e.g., slides: analysis figures and formatting]         |
| [Name]          | [e.g., slides: conclusion, limitations, and references] |

## Presentation

Slides are in `slides/` ([file name]). A PDF copy is included as a backup.
