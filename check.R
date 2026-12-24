# Regression checks against the eight-year forecast in the research write-up.
source("forecast.R")
y <- load_series()
stopifnot(length(y) == 65, abs(tail(y, 1) - 4293.544429) < 1e-6)
test <- holdout(y)
stopifnot(identical(test$paths$year, 2006:2024))
changed <- y
changed[47:65] <- changed[47:65] * 2
stopifnot(isTRUE(all.equal(test$paths[-2], holdout(changed)$paths[-2])))
model <- compare_arima(y)
fc <- forecast_intervals(model$fits$arima110)
stopifnot(all(abs(fc$forecast - c(4241.674, 4225.871, 4221.056, 4219.590,
                                  4219.143, 4219.007, 4218.965, 4218.953)) < .002),
          all(fc$lo95 < fc$lo80 & fc$lo80 < fc$forecast),
          all(fc$forecast < fc$hi80 & fc$hi80 < fc$hi95),
          abs(fc$lo95[8] - 1753.566) < .01,
          abs(model$diagnostics$AICc[1] - 925.3871) < .001)
cat("Series, holdout boundary, forecast and interval checks passed.\n")
