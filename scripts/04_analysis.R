# =============================================================================
# 04_analysis.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Purpose: Answer the question: how are temperature, humidity and wind (and
#          rain) associated with recorded burned area, and how do large fires
#          change that picture?
# Input:   data/clean/ff_clean.rds  (and data/raw/data.csv for one check)
# Output:  printed model tables; figures in output/figures/
# Author:  Bahadir Kocabas        Date: Nov 2026
#
# NOTE: these are ASSOCIATIONS in recorded fires, not causal effects.
# =============================================================================

# ---- 1. Packages and data ---------------------------------------------------
library(tidyverse)
library(here)
library(broom)   # tidy() / glance() turn model results into data frames

ff <- readRDS(here("data", "clean", "ff_clean.rds"))

# ---- 2. Model 1: linear regression on log(1 + area) -------------------------
# Outcome: log_area. Predictors: temp, rh, wind, rainy (rain yes/no, because
# 505 of 513 rows have rain = 0).
m1 <- lm(log_area ~ temp + rh + wind + rainy, data = ff)

summary(m1)                      # full output: coefficients, R-squared, F-test
tidy(m1, conf.int = TRUE)        # same coefficients as a tidy table with 95% CIs
glance(m1)                       # one-row summary: r.squared, p.value of F-test

# Reading the result: a coefficient is the change in log(1 + area) for a
# 1-unit increase in that predictor, holding the others fixed. Look at the
# p-values AND at how small R-squared is (how much variation is explained).

# ---- 3. Checking the regression assumptions (LINE) --------------------------
# Residuals vs fitted: should be a patternless cloud (linearity, equal variance).
# Zero-area fires create a visible band at the bottom, so expect imperfection.
diag_df <- augment(m1)

p_resid <- ggplot(diag_df, aes(.fitted, .resid)) +
  geom_point(alpha = 0.4) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  labs(title = "Residuals vs fitted (Model 1)",
       x = "Fitted log(1 + area)", y = "Residual")
p_resid
ggsave(here("output", "figures", "07_residuals_vs_fitted.png"),
       p_resid, width = 7, height = 4.5, dpi = 200)

# Q-Q plot: points should follow the line if residuals are roughly normal.
p_qq <- ggplot(diag_df, aes(sample = .std.resid)) +
  stat_qq(alpha = 0.4) +
  stat_qq_line(colour = "firebrick") +
  labs(title = "Normal Q-Q plot of residuals (Model 1)",
       x = "Theoretical quantiles", y = "Standardized residuals")
p_qq
ggsave(here("output", "figures", "08_qq_plot.png"),
       p_qq, width = 7, height = 4.5, dpi = 200)

# Multicollinearity: temp and rh are correlated (r about -0.5 in 03).
# VIF = 1 / (1 - R^2) from regressing one predictor on the others.
# Rule of thumb: VIF above 5 (or 10) is a concern.
vif_temp <- 1 / (1 - summary(lm(temp ~ rh + wind + rainy, data = ff))$r.squared)
vif_rh   <- 1 / (1 - summary(lm(rh   ~ temp + wind + rainy, data = ff))$r.squared)
c(temp = vif_temp, rh = vif_rh)

# ---- 4. Model 2: the same model WITHOUT the 11 large fires -------------------
# This is the "how do large fires influence the comparison" part.
ff_small <- ff |> filter(!large_fire)
m2 <- lm(log_area ~ temp + rh + wind + rainy, data = ff_small)
tidy(m2, conf.int = TRUE)
glance(m2)

# ---- 5. Model 3: control for season ------------------------------------------
# Fires cluster in Aug-Sep, and temperature is also high then. Adding a
# peak-season flag asks: does weather matter beyond "it's late summer"?
ff <- ff |>
  mutate(peak_season = month %in% c("aug", "sep"))

m3 <- lm(log_area ~ temp + rh + wind + rainy + peak_season, data = ff)
tidy(m3, conf.int = TRUE)

# ---- 6. Model 4: logistic regression for burned (area > 0) -------------------
# Every row is a recorded fire, so "burned" means "measurable burned area vs
# about zero", NOT "fire vs no fire". glm with family = binomial models the
# log-odds; exp(coefficient) is an odds ratio (above 1 = higher odds burned).
m4 <- glm(burned ~ temp + rh + wind + rainy, data = ff, family = binomial)

tidy(m4, conf.int = TRUE, exponentiate = TRUE)   # odds ratios with 95% CIs

# Simple accuracy check vs just guessing the majority class.
pred_class <- predict(m4, type = "response") > 0.5
mean(pred_class == ff$burned)                    # model accuracy (in-sample)
max(mean(ff$burned), 1 - mean(ff$burned))        # baseline: always guess majority

# ---- 7. Sensitivity check: keep the 4 duplicate rows -------------------------
# Rebuild the data from the raw file WITHOUT removing duplicates and refit
# Model 1. If the coefficients barely move, the duplicate decision didn't matter.
ff_dup <- read_csv(here("data", "raw", "data.csv"), show_col_types = FALSE) |>
  mutate(log_area = log1p(area), rainy = rain > 0)

m1_dup <- lm(log_area ~ temp + rh + wind + rainy, data = ff_dup)

# ---- 8. Side-by-side comparison of the key coefficients ----------------------
# Collect temp, rh, wind from each linear model into ONE table for the slides.
collect <- function(model, label) {
  tidy(model, conf.int = TRUE) |>
    filter(term %in% c("temp", "rh", "wind")) |>
    mutate(model = label)
}

comparison <- bind_rows(
  collect(m1,     "1. All fires"),
  collect(m2,     "2. Without large fires"),
  collect(m3,     "3. + peak season"),
  collect(m1_dup, "4. Duplicates kept")
) |>
  select(model, term, estimate, conf.low, conf.high, p.value) |>
  mutate(across(where(is.numeric), ~ round(.x, 4)))

print(comparison, n = Inf)

# Coefficient plot: if a confidence interval crosses 0, that predictor is not
# clearly different from "no association" in that model.
p_coef <- ggplot(comparison, aes(estimate, model)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_pointrange(aes(xmin = conf.low, xmax = conf.high)) +
  facet_wrap(~ term, scales = "free_x") +
  labs(title = "Weather coefficients (95% CI) across model versions",
       x = "Change in log(1 + area) per 1-unit increase", y = NULL)
p_coef
ggsave(here("output", "figures", "09_coefficients.png"),
       p_coef, width = 9, height = 4, dpi = 200)