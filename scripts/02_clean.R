# =============================================================================
# 02_clean.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Purpose: Turn the raw data into an analysis-ready data set. Every cleaning
#          decision is made here, with a reason, so it can be defended.
# Input:   data/raw/data.csv
# Output:  data/clean/ff_clean.rds  (keeps factor types; used by 03-05)
#          data/clean/ff_clean.csv  (readable copy)
# Author:  Bahadir Kocabas        Date: Nov 2026
# =============================================================================

# ---- 1. Packages and raw data -----------------------------------------------
library(tidyverse)
library(here)

ff_raw <- read_csv(here("data", "raw", "data.csv"), show_col_types = FALSE)

# ---- 2. Decision 1: remove exact duplicate rows ------------------------------
# 01 found 4 rows identical in all 13 columns (same cell, date, weather AND
# area). Identical area to 2 decimals plus identical weather is much more
# likely a repeated entry than a separate fire, and duplicates would count
# the same fire twice. distinct() keeps the first copy of each row.
# (Sensitivity check later: results should not change if we keep them.)
ff <- ff_raw |>
  distinct()

nrow(ff_raw) - nrow(ff)   # rows removed -> expect 4
nrow(ff)                  # rows left    -> expect 513

# ---- 3. Decision 2: month and day as ordered factors -------------------------
# As plain text, R sorts months alphabetically (apr, aug, dec...). A factor
# with explicit levels puts them in calendar order in tables and plots.
# Levels are the full 12 months / 7 days so empty months are not hidden.
month_levels <- c("jan", "feb", "mar", "apr", "may", "jun",
                  "jul", "aug", "sep", "oct", "nov", "dec")
day_levels   <- c("mon", "tue", "wed", "thu", "fri", "sat", "sun")

ff <- ff |>
  mutate(
    month = factor(month, levels = month_levels, ordered = TRUE),
    day   = factor(day,   levels = day_levels,   ordered = TRUE)
  )

# ---- 4. Decision 3: handle the skewed outcome (area) -------------------------
# area is hugely right-skewed and 48% zeros, and log(0) is undefined.
# log1p(x) = log(1 + x) is defined at 0, keeps 0 as 0, and compresses the
# huge fires. We KEEP the original area column and ADD log_area next to it.
#
# We also add two flags so the question can be answered three ways:
#   burned     : did the fire burn a measurable area? (area > 0)
#                NOTE: every row is a recorded fire, so this is "measurable
#                burned area vs ~0", NOT "fire vs no fire".
#   large_fire : fires over 100 ha (the extreme tail, ~2% of rows)
ff <- ff |>
  mutate(
    log_area   = log1p(area),
    burned     = area > 0,
    large_fire = area > 100
  )

# ---- 5. Decision 4: rain is almost always 0 -----------------------------------
# Only 8 rows have rain > 0, too few to estimate a rain effect reliably.
# We keep rain but add a yes/no flag; in the analysis we will describe it
# and treat any rain result as tentative rather than drop it silently.
ff <- ff |>
  mutate(rainy = rain > 0)

# ---- 6. Decision 5: keep the extreme fires ------------------------------------
# The biggest fires are real records, not errors, and they are part of our
# question (how do large fires influence the comparisons?). We do NOT delete
# them; large_fire lets us run every analysis with and without them.

# ---- 7. Checks before saving ---------------------------------------------------
sum(is.na(ff))                      # expect 0 (a typo in a level would give NA)
levels(ff$month)                    # calendar order
ff |> count(month)                  # counts in calendar order
ff |> count(burned, large_fire)     # how many zero / positive / large
summary(ff$log_area)
glimpse(ff)

# ---- 8. Save --------------------------------------------------------------------
# .rds keeps the factor order exactly; .csv is a plain copy anyone can open.
dir.create(here("data", "clean"), showWarnings = FALSE)
saveRDS(ff, here("data", "clean", "ff_clean.rds"))
write_csv(ff, here("data", "clean", "ff_clean.csv"))