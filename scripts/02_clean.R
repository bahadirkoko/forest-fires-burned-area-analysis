# ---- File info ----
# 02_clean.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Goal:    Turn the raw data into an analysis-ready data set.
# Input:   data/raw/data.csv
# Output:  data/clean/ff_clean.rds (keeps factor types) and ff_clean.csv

# ---- 1. Packages and raw data ----
library(tidyverse)
library(here)

ff_raw <- read_csv(here("data", "raw", "data.csv"), show_col_types = FALSE)

# ---- 2. Drop duplicate rows ----
# Goal: remove the 4 rows repeated in every column (same cell, day and weather),
#       which look like repeated entries and would count a fire twice
ff <- ff_raw |> distinct()  # keeps the first copy of each row

nrow(ff_raw) - nrow(ff)  # rows removed -> 4
nrow(ff)                 # rows left -> 513

# ---- 3. Month and day as ordered factors ----
# Goal: show months and days in calendar order, not alphabetical
month_levels <- c("jan", "feb", "mar", "apr", "may", "jun",
                  "jul", "aug", "sep", "oct", "nov", "dec")
day_levels   <- c("mon", "tue", "wed", "thu", "fri", "sat", "sun")

ff <- ff |>
  mutate(month = factor(month, levels = month_levels, ordered = TRUE),
         day   = factor(day,   levels = day_levels,   ordered = TRUE))

# ---- 4. Outcome: log of area ----
# Goal: tame the skew; log(0) is undefined, so use log(1 + area).
#       The original area column is kept.
ff <- ff |> mutate(log_area = log1p(area))

# ---- 5. Flags: burned, large fire, rainy ----
# Goal: add yes/no columns for the groups we compare later
large_ha <- 100  # "large fire" cutoff in hectares (Portugal's official
# "grande incendio" definition: 100 ha or more, ICNF)

ff <- ff |>
  mutate(burned     = area > 0,         # measurable burned area (not "fire vs no fire")
         large_fire = area >= large_ha, # large fire
         rainy      = rain > 0)         # any rain (only 8 rows)

# ---- 6. Checks before saving ----
# Goal: confirm nothing broke
sum(is.na(ff))                   # missing values -> 0
levels(ff$month)                 # calendar order
ff |> count(month)               # counts by month
ff |> count(burned, large_fire)  # zero / positive / large -> 244 / 258 / 11
summary(ff$log_area)
glimpse(ff)

# ---- 7. Save ----
# Goal: store the clean data for scripts 03-05 (.rds keeps the factor order)
dir.create(here("data", "clean"), showWarnings = FALSE)
saveRDS(ff, here("data", "clean", "ff_clean.rds"))
write_csv(ff, here("data", "clean", "ff_clean.csv"))