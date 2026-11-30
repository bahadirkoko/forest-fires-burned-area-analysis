# ---- File info ----
# 04_analysis.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Goal:    Answer the question: how are temp, rh and wind associated with
#          burned area, and how do large fires change that?
# Input:   data/clean/ff_clean.rds (and data/raw/data.csv for one check)
# Output:  printed model tables; figures 09-11 in output/figures/
# Note:    results are ASSOCIATIONS in recorded fires, not causal effects

# ---- 1. Packages and data ----
library(tidyverse)
library(here)
library(broom)  # tidy() and glance() turn model results into tables

ff <- readRDS(here("data", "clean", "ff_clean.rds"))

# ---- 2. Model 1: linear regression, all fires ----
# Goal: test Part 1 - weather vs log(1 + area). rainy = rain yes/no
#       (505 of 513 fires have no rain)
m1 <- lm(log_area ~ temp + rh + wind + rainy, data = ff)

summary(m1)                # coefficients, R-squared, F-test
tidy(m1, conf.int = TRUE)  # coefficients as a table with 95% CIs
glance(m1)                 # r.squared and overall F-test p-value
# A coefficient = change in log(1 + area) per 1-unit increase, others fixed.
# Also check how small R-squared is: how much variation the model explains.

# ---- 3. Check the regression assumptions ----
# Goal: see whether the linear model is reasonable
diag_df <- augment(m1)  # fitted values and residuals

# Residuals vs fitted: want a patternless cloud (zero-area fires make a band)
p_resid <- ggplot(diag_df, aes(.fitted, .resid)) +
  geom_point(alpha = 0.4) +
  geom_hline(yintercept = 0, linetype = "dashed") +
  labs(title = "Residuals vs fitted (Model 1)",
       x = "Fitted log(1 + area)", y = "Residual")
p_resid
ggsave(here("output", "figures", "09_residuals_vs_fitted.png"),
       p_resid, width = 7, height = 4.5, dpi = 200)

# Q-Q plot: want points on the line if residuals are roughly normal
p_qq <- ggplot(diag_df, aes(sample = .std.resid)) +
  stat_qq(alpha = 0.4) +
  stat_qq_line(colour = "firebrick") +
  labs(title = "Normal Q-Q plot of residuals (Model 1)",
       x = "Theoretical quantiles", y = "Standardized residuals")
p_qq
ggsave(here("output", "figures", "10_qq_plot.png"),
       p_qq, width = 7, height = 4.5, dpi = 200)

# VIF = 1 / (1 - R^2) of one predictor on the others; above 5 is a concern
vif_temp <- 1 / (1 - summary(lm(temp ~ rh + wind + rainy, data = ff))$r.squared)
vif_rh   <- 1 / (1 - summary(lm(rh   ~ temp + wind + rainy, data = ff))$r.squared)
c(temp = vif_temp, rh = vif_rh)  # about 1.5 -> no problem

# ---- 4. Model 2: without the large fires ----
# Goal: Part 2 - does the result depend on the 11 large fires?
ff_small <- ff |> filter(!large_fire)
m2 <- lm(log_area ~ temp + rh + wind + rainy, data = ff_small)
tidy(m2, conf.int = TRUE)
glance(m2)

# ---- 5. Model 3: control for season ----
# Goal: does weather matter beyond "it is Aug-Sep"?
ff <- ff |> mutate(peak_season = month %in% c("aug", "sep"))

m3 <- lm(log_area ~ temp + rh + wind + rainy + peak_season, data = ff)
tidy(m3, conf.int = TRUE)

# ---- 6. Model 4: logistic regression for burned ----
# Goal: model burned (area > 0) vs zero-area fires. Every row is a recorded
#       fire, so this is NOT "fire vs no fire".
m4 <- glm(burned ~ temp + rh + wind + rainy, data = ff, family = binomial)
tidy(m4, conf.int = TRUE, exponentiate = TRUE)  # odds ratios (above 1 = higher odds)

# Goal: compare accuracy with always guessing the majority class
pred_class <- predict(m4, type = "response") > 0.5
mean(pred_class == ff$burned)              # model accuracy
max(mean(ff$burned), 1 - mean(ff$burned))  # baseline accuracy

# ---- 7. Sensitivity check: keep the 4 duplicates ----
# Goal: show the duplicate decision does not change the results
ff_dup <- read_csv(here("data", "raw", "data.csv"), show_col_types = FALSE) |>
  mutate(log_area = log1p(area), rainy = rain > 0)

m1_dup <- lm(log_area ~ temp + rh + wind + rainy, data = ff_dup)

# ---- 8. Sensitivity check: the large-fire cutoff ----
# Goal: show the result does not depend on the 100 ha choice.
#       Refit Model 1 without fires at or above each cutoff.
cutoffs <- c(20, 50, 100, 200)  # hectares

cutoff_table <- map_dfr(cutoffs, function(cut) {
  keep <- ff |> filter(area < cut)  # drop fires >= cutoff
  fit  <- lm(log_area ~ temp + rh + wind + rainy, data = keep)
  tidy(fit) |>
    filter(term %in% c("temp", "wind")) |>
    transmute(cutoff_ha = cut, fires_removed = nrow(ff) - nrow(keep),
              term, estimate = round(estimate, 3), p_value = round(p.value, 3))
})
print(cutoff_table, n = Inf)

# ---- 9. Compare the key coefficients ----
# Goal: one table and one plot of temp, rh, wind across the linear models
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

# A confidence interval that crosses 0 = no clear association in that model
p_coef <- ggplot(comparison, aes(estimate, model)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_pointrange(aes(xmin = conf.low, xmax = conf.high)) +
  facet_wrap(~ term, scales = "free_x") +
  labs(title = "Weather coefficients (95% CI) across model versions",
       x = "Change in log(1 + area) per 1-unit increase", y = NULL)
p_coef
ggsave(here("output", "figures", "11_coefficients.png"),
       p_coef, width = 9, height = 4, dpi = 200)