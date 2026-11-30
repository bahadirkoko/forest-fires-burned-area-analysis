# ---- File info ----
# 03_explore.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Goal:    Look at the clean data with plots and tables BEFORE modeling.
# Input:   data/clean/ff_clean.rds
# Output: figures in output/figures/ (01-08) and printed tables

# ---- 1. Packages and data ----
library(tidyverse)
library(here)

ff <- readRDS(here("data", "clean", "ff_clean.rds"))
dir.create(here("output", "figures"), recursive = TRUE, showWarnings = FALSE)

# Helper: save every figure the same way (write once, reuse)
save_fig <- function(plot, name, w = 7, h = 4.5) {
  ggsave(here("output", "figures", name), plot, width = w, height = h, dpi = 200)
}

# ---- 2. The outcome: area vs log area ----
# Goal: show why we model log(1 + area), not raw area
p_area <- ggplot(ff, aes(area)) +
  geom_histogram(bins = 40, fill = "firebrick") +
  labs(title = "Burned area is extremely right-skewed",
       x = "Burned area (ha)", y = "Number of fires")
p_area
save_fig(p_area, "01_area_hist.png")

p_log <- ggplot(ff, aes(log_area)) +
  geom_histogram(bins = 40, fill = "darkorange") +
  labs(title = "log(1 + area): easier to read, zero-area fires remain",
       x = "log(1 + burned area)", y = "Number of fires")
p_log
save_fig(p_log, "02_log_area_hist.png")

# ---- 3. Weather variables ----
# Goal: see the shape of temp, rh, wind and rain
weather_long <- ff |>
  select(temp, rh, wind, rain) |>
  pivot_longer(everything(), names_to = "variable", values_to = "value")  # wide -> long

p_weather <- ggplot(weather_long, aes(value)) +
  geom_histogram(bins = 30, fill = "steelblue") +
  facet_wrap(~ variable, scales = "free") +  # one panel per variable
  labs(title = "Distributions of the weather variables",
       x = NULL, y = "Number of fires")
p_weather
save_fig(p_weather, "03_weather_hist.png")

# ---- 4. Weather vs burned area (Part 1 of the question) ----
# Goal: look for trends; rain is left out (505 of 513 values are 0)
scatter_long <- ff |>
  select(log_area, temp, rh, wind) |>
  pivot_longer(c(temp, rh, wind), names_to = "variable", values_to = "value")

p_scatter <- ggplot(scatter_long, aes(value, log_area)) +
  geom_point(alpha = 0.35) +
  geom_smooth(method = "loess", formula = y ~ x, colour = "firebrick") +  # flexible trend
  facet_wrap(~ variable, scales = "free_x") +
  labs(title = "Weather vs burned area: trends are weak",
       x = "Value (temp: C, rh: %, wind: km/h)", y = "log(1 + burned area)")
p_scatter
save_fig(p_scatter, "04_weather_vs_area.png", w = 9, h = 4)

# ---- 5. Do large fires look different? (Part 2 of the question) ----
# Goal: compare the weather of the 11 large fires with all other fires
box_long <- ff |>
  select(large_fire, temp, rh, wind) |>
  pivot_longer(-large_fire, names_to = "variable", values_to = "value")

p_box <- ggplot(box_long, aes(large_fire, value, fill = large_fire)) +
  geom_boxplot(show.legend = FALSE, outlier.shape = NA) +
  geom_jitter(width = 0.15, alpha = 0.3) +  # show every fire (only 11 are large)
  facet_wrap(~ variable, scales = "free_y") +
  labs(title = "Weather of large fires (>= 100 ha) vs other fires",
       x = "Large fire", y = "Value")
p_box
save_fig(p_box, "05_large_fire_boxplots.png", w = 9, h = 4)

# Same comparison as numbers (only 11 large fires: be cautious)
ff |>
  group_by(large_fire) |>
  summarise(n = n(), mean_temp = mean(temp), mean_rh = mean(rh),
            mean_wind = mean(wind), .groups = "drop")

# Goal: same idea for burned (area > 0) vs zero-area fires
ff |>
  group_by(burned) |>
  summarise(n = n(), mean_temp = mean(temp), mean_rh = mean(rh),
            mean_wind = mean(wind), .groups = "drop")

# ---- 6. Correlations ----
# Goal: measure the strength of each weather-area link.
#       Pearson = straight-line, affected by giant fires.
#       Spearman = ranks, much less affected. If they disagree, big fires drive it.
weather_vars <- ff |> select(temp, rh, wind, rain)

cor_table <- tibble(
  variable         = names(weather_vars),
  pearson_area     = map_dbl(weather_vars, ~ cor(.x, ff$area)),
  pearson_log_area = map_dbl(weather_vars, ~ cor(.x, ff$log_area)),
  spearman_area    = map_dbl(weather_vars, ~ cor(.x, ff$area, method = "spearman"))
)
cor_table |> mutate(across(where(is.numeric), ~ round(.x, 3)))

# Goal: are the weather variables redundant with each other?
round(cor(weather_vars), 2)

# Goal: do the fire-weather indices (built from days of weather) do better?
#       Supports the "single-day weather is a limited proxy" limitation.
index_vars <- ff |> select(ffmc, dmc, dc, isi)
tibble(variable = names(index_vars),
       spearman_area = map_dbl(index_vars, ~ cor(.x, ff$area, method = "spearman"))) |>
  mutate(spearman_area = round(spearman_area, 3))

# ---- 7. Season: when do fires happen? ----
# Goal: see the Aug-Sep peak and how temperature and size change by month
month_summary <- ff |>
  group_by(month) |>
  summarise(n = n(), mean_temp = round(mean(temp), 1),
            median_area = median(area), max_area = max(area), .groups = "drop")
month_summary

p_month <- ggplot(month_summary, aes(month, n)) +
  geom_col(fill = "firebrick") +
  labs(title = "Recorded fires by month: Aug-Sep dominate",
       x = "Month", y = "Number of recorded fires")
p_month
save_fig(p_month, "06_fires_by_month.png")

# Goal: when do large fires occur? Area by month (log scale, n in labels)
p_month_area <- ff |>
  add_count(month) |>                                    # n fires per month
  mutate(month_lab = fct_reorder(paste0(month, "\n(n=", n, ")"),
                                 as.integer(month))) |>  # keep calendar order
  ggplot(aes(month_lab, log_area)) +
  geom_boxplot(outlier.shape = NA, fill = "grey90") +
  geom_jitter(aes(colour = large_fire), width = 0.15, alpha = 0.5) +
  scale_colour_manual(values = c("grey40", "firebrick"),
                      labels = c("Other", "Large (>= 100 ha)"), name = NULL) +
  labs(title = "Burned area by month: large fires occur Jul-Sep",
       x = "Month", y = "log(1 + burned area)")
p_month_area
save_fig(p_month_area, "07_area_by_month.png", w = 9, h = 4.5)

# ---- 8. Where are the fires? ----
# Goal: map fires on the x/y park grid; darker cell = more fires, red dot = large fire
cell_counts <- ff |> count(x, y)  # fires per grid cell

p_map <- ggplot(cell_counts, aes(x, y)) +
  geom_tile(aes(fill = n), colour = "white") +
  geom_point(data = filter(ff, large_fire), colour = "firebrick", size = 3,
             position = position_jitter(width = 0.15, height = 0.15, seed = 1)) +
  scale_fill_gradient(low = "grey95", high = "grey30", name = "Fires per cell") +
  scale_y_continuous(breaks = 2:9) +
  scale_x_continuous(breaks = 1:9) +
  coord_equal() +
  labs(title = "Recorded fires on the park grid (red = large fires)",
       x = "x (grid column)", y = "y (grid row)")
p_map
save_fig(p_map, "08_fire_map.png", w = 7, h = 5)

# ---- 9. Rain ----
# Goal: compare rainy and dry fires (only 8 rainy: descriptive only)
ff |>
  group_by(rainy) |>
  summarise(n = n(), mean_area = mean(area), median_area = median(area),
            .groups = "drop")