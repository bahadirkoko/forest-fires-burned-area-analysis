# =============================================================================
# 03_explore.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Purpose: Look at the cleaned data with plots and simple tables BEFORE any
#          modeling: distributions, weather vs burned area, large fires.
# Input:   data/clean/ff_clean.rds
# Output:  PNG figures in output/figures/ ; printed tables
# Author:  Bahadir Kocabas        Date: Nov 2026
# =============================================================================

# ---- 1. Packages and data ---------------------------------------------------
library(tidyverse)
library(here)

ff <- readRDS(here("data", "clean", "ff_clean.rds"))
dir.create(here("output", "figures"), recursive = TRUE, showWarnings = FALSE)

# Small helper so every figure is saved the same way (DRY: write once, reuse).
save_fig <- function(plot, name, w = 7, h = 4.5) {
  ggsave(here("output", "figures", name), plot, width = w, height = h, dpi = 200)
}

# ---- 2. The outcome: raw area vs log area -----------------------------------
# Raw area: almost everything piled at 0 with a few giant fires.
p_area <- ggplot(ff, aes(area)) +
  geom_histogram(bins = 40, fill = "firebrick") +
  labs(title = "Burned area is extremely right-skewed",
       x = "Burned area (ha)", y = "Number of fires")
p_area
save_fig(p_area, "01_area_hist.png")

# log1p(area): the tail is compressed, the spike at 0 remains (zero-area fires).
p_log <- ggplot(ff, aes(log_area)) +
  geom_histogram(bins = 40, fill = "darkorange") +
  labs(title = "log(1 + area) is easier to read, but 0 is still the largest bar",
       x = "log(1 + burned area)", y = "Number of fires")
p_log
save_fig(p_log, "02_log_area_hist.png")

# ---- 3. Weather variables on their own --------------------------------------
# Reshape to long format so ONE ggplot call draws all four histograms.
weather_long <- ff |>
  select(temp, rh, wind, rain) |>
  pivot_longer(everything(), names_to = "variable", values_to = "value")

p_weather <- ggplot(weather_long, aes(value)) +
  geom_histogram(bins = 30, fill = "steelblue") +
  facet_wrap(~ variable, scales = "free") +   # each variable gets its own axes
  labs(title = "Distributions of the weather variables",
       x = NULL, y = "Number of fires")
p_weather
save_fig(p_weather, "03_weather_hist.png")

# ---- 4. Weather vs burned area ----------------------------------------------
# One scatterplot per weather variable against log_area, with a smooth trend.
# Rain is left out here: 505 of 513 values are 0, so a trend line is meaningless.
scatter_long <- ff |>
  select(log_area, temp, rh, wind) |>
  pivot_longer(c(temp, rh, wind), names_to = "variable", values_to = "value")

p_scatter <- ggplot(scatter_long, aes(value, log_area)) +
  geom_point(alpha = 0.35) +
  geom_smooth(method = "loess", formula = y ~ x, se = TRUE, colour = "firebrick") +
  facet_wrap(~ variable, scales = "free_x") +
  labs(title = "Weather vs burned area: any trend is weak",
       x = "Weather value (temp: C, rh: %, wind: km/h)",
       y = "log(1 + burned area)")
p_scatter
save_fig(p_scatter, "04_weather_vs_area.png", w = 9, h = 4)

# ---- 5. Do large fires look different? --------------------------------------
# Compare the weather of the 11 large fires with all the others.
box_long <- ff |>
  select(large_fire, temp, rh, wind) |>
  pivot_longer(-large_fire, names_to = "variable", values_to = "value")

p_box <- ggplot(box_long, aes(large_fire, value, fill = large_fire)) +
  geom_boxplot(show.legend = FALSE) +
  facet_wrap(~ variable, scales = "free_y") +
  labs(title = "Weather of large fires (> 100 ha) vs other fires",
       x = "Large fire (> 100 ha)", y = "Value")
p_box
save_fig(p_box, "05_large_fire_boxplots.png", w = 9, h = 4)

# Same comparison as numbers (only 11 large fires, so be cautious).
ff |>
  group_by(large_fire) |>
  summarise(n = n(),
            mean_temp = mean(temp), mean_rh = mean(rh), mean_wind = mean(wind),
            .groups = "drop")

# ---- 6. Correlations ----------------------------------------------------------
# Pearson = straight-line relationship, sensitive to extreme values.
# Spearman = based on ranks, much less affected by the giant fires.
# If the two disagree, the extreme fires are driving the result.
weather_vars <- ff |> select(temp, rh, wind, rain)

cor_table <- tibble(
  variable = names(weather_vars),
  pearson_area       = map_dbl(weather_vars, ~ cor(.x, ff$area)),
  pearson_log_area   = map_dbl(weather_vars, ~ cor(.x, ff$log_area)),
  spearman_area      = map_dbl(weather_vars, ~ cor(.x, ff$area, method = "spearman"))
)
cor_table |> mutate(across(where(is.numeric), ~ round(.x, 3)))

# Weather variables against each other (are they redundant?).
round(cor(weather_vars), 2)

# ---- 7. Season: when do fires happen and how big are they? --------------------
month_summary <- ff |>
  group_by(month) |>
  summarise(n = n(),
            mean_temp = round(mean(temp), 1),
            median_area = median(area),
            max_area = max(area),
            .groups = "drop")
month_summary

p_month <- ggplot(month_summary, aes(month, n)) +
  geom_col(fill = "firebrick") +
  labs(title = "Recorded fires by month (Aug-Sep dominate)",
       x = "Month", y = "Number of recorded fires")
p_month
save_fig(p_month, "06_fires_by_month.png")

# ---- 8. Rain ------------------------------------------------------------------
ff |>
  group_by(rainy) |>
  summarise(n = n(), mean_area = mean(area), median_area = median(area),
            .groups = "drop")