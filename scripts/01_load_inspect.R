# ---- File info ----
# 01_load_inspect.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Goal:    Load the raw data and inspect it. No changes here;
#          cleaning decisions are made in 02_clean.R.
# Input:   data/raw/data.csv (UCI Forest Fires, 517 recorded fires)
# Output:  printed summaries only

# ---- 1. Packages ----
library(tidyverse)  # data work and plots
library(here)       # file paths from the project root

# ---- 2. Load the raw data ----
# Goal: read the file the same way on every computer
ff_raw <- read_csv(here("data", "raw", "data.csv"), show_col_types = FALSE)

# ---- 3. Size and structure ----
# Goal: confirm the data loaded correctly
dim(ff_raw)      # rows, columns -> 517 x 13
glimpse(ff_raw)  # column names and types
head(ff_raw)     # first 6 rows

# ---- 4. Missing values and duplicates ----
# Goal: find problems we must fix or decide about
sum(is.na(ff_raw))      # total missing cells -> 0
colSums(is.na(ff_raw))  # missing cells per column
sum(duplicated(ff_raw)) # repeated rows -> 4

# ---- 5. Categorical variables ----
# Goal: see which months and days have the most fires
ff_raw |> count(month, sort = TRUE)  # Aug (184), Sep (172) lead
ff_raw |> count(day, sort = TRUE)

# ---- 6. The outcome: area (hectares burned) ----
# Goal: understand the skew and the zeros
summary(ff_raw$area)                    # mean >> median = right-skewed
sum(ff_raw$area == 0)                   # zero-area fires -> 247
round(100 * mean(ff_raw$area == 0), 1)  # as % -> 47.8
sum(ff_raw$area > 100)                  # fires over 100 ha -> 11

# Goal: how much of all burned area comes from the 5 largest fires?
top5 <- sort(ff_raw$area, decreasing = TRUE)[1:5]  # 5 biggest values
round(100 * sum(top5) / sum(ff_raw$area), 1)       # share in % -> about 38

# ---- 7. Predictors: temp, rh, wind, rain ----
# Goal: check the weather variables
ff_raw |> select(temp, rh, wind, rain) |> summary()
sum(ff_raw$rain > 0)  # rainy fires -> only 8

# ---- 8. Range checks ----
# Goal: catch impossible values (each line should print TRUE)
all(ff_raw$rh >= 0 & ff_raw$rh <= 100)  # humidity is 0-100%
all(ff_raw$wind >= 0)
all(ff_raw$rain >= 0)
all(ff_raw$area >= 0)

# Goal: min and max of every numeric column in one table
ff_raw |>
  summarise(across(where(is.numeric), list(min = min, max = max),
                   .names = "{.col}_{.fn}")) |>
  pivot_longer(everything(), names_to = c("variable", ".value"),
               names_pattern = "(.*)_(min|max)")

# ---- 9. The duplicate rows ----
# Goal: see both copies of each duplicate before removing them in 02
ff_raw |>
  filter(duplicated(ff_raw) | duplicated(ff_raw, fromLast = TRUE)) |>
  arrange(month, day, x, y)