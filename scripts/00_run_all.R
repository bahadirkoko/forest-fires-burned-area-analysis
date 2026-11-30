# ---- File info ----
# 00_run_all.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Goal:    Run the whole analysis, raw data to figures, in order.
#          Open the .Rproj, restart R (Session > Restart R), run this file.
# Input:   data/raw/data.csv
# Output:  data/clean/ff_clean.rds and .csv, figures in output/figures/

# ---- 1. Packages ----
# Goal: install anything missing (does nothing if already installed)
needed <- c("tidyverse", "here", "broom", "quantreg")
missing_pkgs <- needed[!needed %in% rownames(installed.packages())]
if (length(missing_pkgs) > 0) install.packages(missing_pkgs)

library(here)  # finds the project folder from the .Rproj file

# ---- 2. Check the project is set up ----
# Goal: stop early with a clear message if R was not opened from the project
here()  # should print the project folder
if (!file.exists(here("data", "raw", "data.csv"))) {
  stop("data/raw/data.csv not found. Open the .Rproj file and try again.")
}

# ---- 3. Run the scripts in order ----
# Goal: each script runs in a fresh environment (new.env()), so nothing is
#       carried over by accident; scripts share data only through saved files
scripts <- c(
  "01_load_inspect.R",  # load and inspect the raw data
  "02_clean.R",         # clean data, save data/clean/ff_clean.rds
  "03_explore.R",       # exploratory plots and tables (figures 01-08)
  "04_analysis.R",      # regression models and sensitivity checks (09-11)
  "05_extension.R"      # extension: quantile regression (12)
)

for (s in scripts) {
  message("\n==== Running ", s, " ====")
  source(here("scripts", s), local = new.env(), echo = FALSE)
}

message("\nDone. Figures are in output/figures/.")

# ---- 4. Session info ----
# Goal: record R and package versions so others can reproduce the results
sessionInfo()