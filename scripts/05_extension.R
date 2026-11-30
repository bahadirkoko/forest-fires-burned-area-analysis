# ---- File info ----
# 05_extension.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Goal:    EXTENSION BEYOND CLASS - quantile regression with quantreg::rq().
#          lm() models the MEAN of log(1 + area), which a few huge fires pull
#          around. Here we ask: do temp, rh and wind relate to burned area
#          differently for typical fires (median) than for large fires (90th)?
# Input:   data/clean/ff_clean.rds
# Output:  printed tables; figure 12 in output/figures/
# Source:  Koenker, R. (2005). Quantile Regression. Cambridge University Press.
#          quantreg package documentation: ?quantreg::rq

# ---- 1. Packages and data ----
library(tidyverse)
library(here)
library(quantreg)  # NEW (not in class): rq() fits quantile regression

ff <- readRDS(here("data", "clean", "ff_clean.rds"))

# ---- 2. What rq() does ----
# lm() estimates the conditional MEAN; rq() estimates a conditional QUANTILE.
# tau picks the quantile (0.5 = median, 0.9 = 90th percentile = larger fires).
# The formula and data arguments work the same as in lm().
# tau = 0.25 is skipped: 48% of log_area values are exactly 0, so that
# quantile sits on the zero spike and every coefficient comes out as 0.
taus <- c(0.5, 0.75, 0.9)

# ---- 3. One example fit (the code to show on the slide) ----
# Goal: show the function, its arguments and its raw output
rq_90 <- rq(log_area ~ temp + rh + wind + rainy, tau = 0.9, data = ff)
rq_90  # coefficients at the 90th percentile

# ---- 4. Fit every quantile ----
# Goal: get coefficients and 95% intervals. se = "boot" resamples the rows
#       R times for the standard errors (no normal-residuals assumption).
set.seed(3341)  # makes the bootstrap repeatable

fit_one <- function(tau) {
  model <- rq(log_area ~ temp + rh + wind + rainy, tau = tau, data = ff)
  s <- summary(model, se = "boot", R = 2000)
  as_tibble(s$coefficients, rownames = "term") |>
    rename(estimate = Value, std_error = `Std. Error`, p_value = `Pr(>|t|)`) |>
    mutate(tau = tau,
           conf_low  = estimate - 1.96 * std_error,
           conf_high = estimate + 1.96 * std_error)
}

rq_results <- map_dfr(taus, fit_one)  # run for each tau, stack the results

# ---- 5. Add the ordinary regression (the mean) ----
# Goal: compare with Model 1 from 04_analysis.R (same predictors)
ols_results <- lm(log_area ~ temp + rh + wind + rainy, data = ff) |>
  broom::tidy(conf.int = TRUE) |>
  transmute(term, estimate, std_error = std.error, p_value = p.value,
            conf_low = conf.low, conf_high = conf.high,
            tau = NA_real_)  # NA marks "mean (lm)"

# ---- 6. Results table ----
# Goal: one table for the slides (weather predictors only)
results <- bind_rows(rq_results, ols_results) |>
  filter(term %in% c("temp", "rh", "wind")) |>
  mutate(model = if_else(is.na(tau), "Mean (lm)", paste0("tau = ", tau)))

results |>
  select(model, term, estimate, conf_low, conf_high, p_value) |>
  mutate(across(where(is.numeric), ~ round(.x, 4))) |>
  print(n = Inf)

# ---- 7. Plot ----
# Goal: show how each weather effect changes from the mean to large fires
p_rq <- ggplot(results, aes(estimate, model)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_pointrange(aes(xmin = conf_low, xmax = conf_high)) +
  facet_wrap(~ term, scales = "free_x") +
  labs(title = "Weather effects on burned area by quantile",
       subtitle = "Higher tau = larger fires; interval crossing 0 = no clear association",
       x = "Change in log(1 + area) per 1-unit increase", y = NULL)
p_rq
ggsave(here("output", "figures", "12_quantile_coefficients.png"),
       p_rq, width = 9, height = 4, dpi = 200)