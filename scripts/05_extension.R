# =============================================================================
# 05_extension.R
# Project: ANLY 3341 group project - Forest Fires: weather and burned area
# Purpose: EXTENSION BEYOND CLASS - quantile regression with quantreg::rq().
#          Ordinary regression (lm) models the MEAN of log(1 + area). The mean
#          is pulled around by a few huge fires, so we instead ask: do
#          temp / rh / wind relate to burned area differently for TYPICAL
#          fires (median) than for LARGE fires (75th and 90th percentile)?
# Input:   data/clean/ff_clean.rds
# Output:  printed tables; output/figures/10_quantile_coefficients.png
# Author:  Bahadir Kocabas        Date: Nov 2026
# Source:  Koenker, R. (2005). Quantile Regression. Cambridge University Press.
#          quantreg package documentation: ?quantreg::rq
# =============================================================================

# ---- 1. Packages and data ---------------------------------------------------
library(tidyverse)
library(here)
library(quantreg)   # NEW (not covered in class): rq() fits quantile regression

ff <- readRDS(here("data", "clean", "ff_clean.rds"))

# ---- 2. What rq() does -------------------------------------------------------
# lm()  minimizes squared errors      -> estimates the conditional MEAN.
# rq()  minimizes tilted absolute errors -> estimates a conditional QUANTILE,
#       chosen with tau (tau = 0.5 is the median, 0.9 the 90th percentile).
# The formula and data arguments are the same as lm().
#
# Why not tau = 0.25? 48% of log_area values are exactly 0, so the 25th
# percentile sits on that spike and the fit is degenerate. We start at the
# median (just above the zero spike) and move up to the large fires.
taus <- c(0.5, 0.75, 0.9)

# ---- 3. One example fit (this is the code to show on the slide) ---------------
rq_90 <- rq(log_area ~ temp + rh + wind, tau = 0.9, data = ff)
rq_90   # printed output: coefficients at the 90th percentile

# ---- 4. Fit all quantiles with bootstrap standard errors ---------------------
# se = "boot" resamples the rows R times to get standard errors. Bootstrapping
# is used because the residuals are not normal. set.seed() makes it repeatable.
set.seed(3341)

fit_one <- function(tau) {
  model <- rq(log_area ~ temp + rh + wind, tau = tau, data = ff)
  s <- summary(model, se = "boot", R = 1000)
  as_tibble(s$coefficients, rownames = "term") |>
    rename(estimate = Value, std_error = `Std. Error`,
           t_value = `t value`, p_value = `Pr(>|t|)`) |>
    mutate(tau = tau,
           conf_low  = estimate - 1.96 * std_error,   # approx. 95% interval
           conf_high = estimate + 1.96 * std_error)
}

# map_dfr() runs fit_one() for each tau and stacks the results into one table.
rq_results <- map_dfr(taus, fit_one)

# ---- 5. Add the ordinary regression (mean) for comparison --------------------
ols <- lm(log_area ~ temp + rh + wind, data = ff)
ols_results <- broom::tidy(ols, conf.int = TRUE) |>
  transmute(term, estimate,
            std_error = std.error, p_value = p.value,
            conf_low = conf.low, conf_high = conf.high,
            tau = NA_real_)           # NA marks "mean (lm)", not a quantile

# ---- 6. Results table (predictors only, no intercept) ------------------------
results <- bind_rows(rq_results, ols_results) |>
  filter(term != "(Intercept)") |>
  mutate(model = if_else(is.na(tau), "Mean (lm)", paste0("tau = ", tau)))

results |>
  select(model, term, estimate, conf_low, conf_high, p_value) |>
  mutate(across(where(is.numeric), ~ round(.x, 4))) |>
  print(n = Inf)

# ---- 7. Plot: how does each effect change across the distribution? -----------
p_rq <- ggplot(results, aes(estimate, model)) +
  geom_vline(xintercept = 0, linetype = "dashed") +
  geom_pointrange(aes(xmin = conf_low, xmax = conf_high)) +
  facet_wrap(~ term, scales = "free_x") +
  labs(title = "Weather effects on burned area by quantile",
       subtitle = "Higher tau = larger fires; intervals crossing 0 = no clear association",
       x = "Change in log(1 + area) per 1-unit increase", y = NULL)
p_rq
ggsave(here("output", "figures", "10_quantile_coefficients.png"),
       p_rq, width = 9, height = 4, dpi = 200)