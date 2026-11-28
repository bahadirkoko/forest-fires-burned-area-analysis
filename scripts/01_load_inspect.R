# ---- File info ----
# 01_load_inspect.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Purpose: Load the raw data and inspect it. We do NOT change the data here;
#          every decision about cleaning is made in 02_clean.R.
# Input:   data/raw/data.csv  (UCI Forest Fires, 517 recorded fires)
# Output:  printed summaries only (nothing is saved)
# Author:  Bahadir Kocabas        Date: Nov 2026


# ---- 1. Packages ------------------------------------------------------------
library(tidyverse)  # dplyr, readr, ggplot2, ... for data work
library(here)       # builds file paths from the project root

# ---- 2. Load the raw data ---------------------------------------------------
# here() starts at the folder containing the .Rproj file, so this path works
# on every teammate's computer (no setwd() and no typed-out C:/Users/... path).
ff_raw <- read_csv(here("data", "raw", "data.csv"))

# ---- 3. Size and structure --------------------------------------------------
dim(ff_raw)      # rows, columns -> expect 517 x 13
glimpse(ff_raw)  # column names, types, and first values
head(ff_raw)     # first 6 rows

# ---- 4. Missing values and duplicates ---------------------------------------
sum(is.na(ff_raw))      # total missing cells -> expect 0
colSums(is.na(ff_raw))  # missing cells in each column

# duplicated() marks the 2nd, 3rd... copy of a row that is identical to an
# earlier one; sum() counts those TRUEs. Expect 4.
sum(duplicated(ff_raw))

# ---- 5. Categorical variables -----------------------------------------------
# month and day are text. Sorting by n shows which months/days dominate.
ff_raw |> count(month, sort = TRUE)  # Aug (184) and Sep (172) lead
ff_raw |> count(day,   sort = TRUE)

# ---- 6. The outcome: area (hectares burned) ---------------------------------
summary(ff_raw$area)  # mean far above median -> strongly right-skewed

# mean() of a TRUE/FALSE vector gives the proportion of TRUEs
n_zero <- sum(ff_raw$area == 0)
n_zero                                  # fires recorded as 0 ha -> expect 247
round(100 * mean(ff_raw$area == 0), 1)  # as a percent -> about 47.8

sum(ff_raw$area > 100)           # very large fires (> 100 ha) -> expect 11

# What share of ALL burned area comes from just the 5 largest fires?
top5 <- sort(ff_raw$area, decreasing = TRUE)[1:5]
round(100 * sum(top5) / sum(ff_raw$area), 1)  # about 38

# ---- 7. Predictors: temp, rh, wind, rain ------------------------------------
ff_raw |>
  select(temp, rh, wind, rain) |>
  summary()

sum(ff_raw$rain > 0)  # rain is almost always 0 -> expect only 8 rows