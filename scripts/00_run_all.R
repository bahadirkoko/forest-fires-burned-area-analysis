# =============================================================================
# 00_run_all.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Purpose: Run the whole analysis from raw data to figures, in order.
#          Open the .Rproj file, restart R, then run this script (or run
#          each numbered script by hand in the same order).
# Input:   data/raw/data.csv
# Output:  data/clean/ff_clean.rds / .csv, figures in output/figures/
# Author:  Bahadir Kocabas        Date: Nov 2026
# =============================================================================

# ---- 1. Packages ------------------------------------------------------------
# Install anything missing (does nothing if you already have them).
needed <- c("tidyverse", "here", "broom")
missing_pkgs <- needed[!needed %in% rownames(installed.packages())]
if (length(missing_pkgs) > 0) install.packages(missing_pkgs)

library(here)   # here() finds the project root from the .Rproj file
here()          # check: should print the project folder

# ---- 2. Run the scripts in order ----------------------------------------------
# Each script runs in its own fresh environment (new.env()), so nothing is
# secretly carried over from one script to the next. Scripts pass data to each
# other only through saved files (e.g. data/clean/ff_clean.rds).
scripts <- c(
  "01_load_inspect.R",   # load and inspect the raw data
  "02_clean.R",          # clean and save data/clean/ff_clean.rds
  "03_explore.R",        # exploratory plots and tables
  "04_analysis.R",        # regression models and sensitivity checks
  "05_extension.R"     # extension beyond class (add when finished)
)

for (s in scripts) {
  message("\n==== Running ", s, " ====")
  source(here("scripts", s), local = new.env(), echo = FALSE)
}

message("\nDone. Figures are in output/figures/.")

# ---- 3. Session info -----------------------------------------------------------
# Record R and package versions so others can reproduce the results.
sessionInfo()