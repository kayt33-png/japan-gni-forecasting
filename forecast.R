# Japan's nominal GNI in current USD billions. Run from the repository root.
# Base R only. All model estimates come from the included historical vintage.

load_series <- function(path = "data/japan_gni.csv") {
  d <- read.csv(path)
  stopifnot(identical(d$year, 1960:2024), all(is.finite(d$gni_usd_billions)),
            all(d$gni_usd_billions > 0))
  ts(d$gni_usd_billions, start = 1960, frequency = 1)
}

# The original smoothing comparison fixed alpha at 0.99. Initialise the
# level and slope with the first two observations, then fit Holt's beta.
smooth_path <- function(y, h, trend = FALSE, alpha = 0.99) {
  filter_path <- function(beta) {
    level <- y[1]
    slope <- if (trend) y[2] - y[1] else 0
    sse <- 0
    for (i in 2:length(y)) {
      err <- y[i] - (level + slope)
      sse <- sse + err^2
      level <- level + slope + alpha * err
      slope <- slope + beta * err
    }
    list(sse = sse, mean = as.numeric(level + slope * seq_len(h)))
  }
  beta <- if (trend) {
    optimize(function(b) filter_path(b)$sse, c(0, alpha))$minimum
  } else 0
  filter_path(beta)$mean
}

# Forecast from a single fixed origin. No refitting inside the test period.
holdout <- function(y) {
  k <- round(0.7 * length(y))
  train <- as.numeric(y[seq_len(k)])
  actual <- as.numeric(y[-seq_len(k)])
  h <- length(actual)
  index <- seq_len(k)
  trend <- lm(train ~ index)
  out <- data.frame(
    year = as.integer(time(y)[-seq_len(k)]), actual = actual,
    linear = predict(trend, newdata = data.frame(index = k + seq_len(h))),
    ses = smooth_path(train, h), holt = smooth_path(train, h, TRUE),
    naive = rep(tail(train, 1), h),
    arima110 = as.numeric(predict(arima(train, order = c(1, 1, 0)), n.ahead = h)$pred)
  )
  metrics <- t(vapply(out[-(1:2)], function(prediction) {
    e <- actual - prediction
    c(RMSE = sqrt(mean(e^2)), MAE = mean(abs(e)), MAPE_pct = mean(abs(e / actual)) * 100)
  }, numeric(3)))
  list(paths = out, errors = data.frame(model = rownames(metrics), metrics, row.names = NULL))
}

compare_arima <- function(y) {
  # Candidate orders from the original full-sample comparison, both without drift.
  fits <- list(arima110 = arima(y, order = c(1, 1, 0)),
               arima111 = arima(y, order = c(1, 1, 1)))
  tab <- do.call(rbind, lapply(names(fits), function(label) {
    fit <- fits[[label]]
    stopifnot(fit$code == 0)
    k <- length(coef(fit)) + 1
    n <- length(y) - 1
    lb <- Box.test(residuals(fit), lag = 10, type = "Ljung-Box", fitdf = k - 1)
    data.frame(model = label, AIC = AIC(fit), BIC = BIC(fit),
               AICc = AIC(fit) + 2 * k * (k + 1) / (n - k - 1),
               Ljung_Box_p = lb$p.value)
  }))
  list(fits = fits, diagnostics = tab)
}

forecast_intervals <- function(fit, h = 8) {
  # Use the residual degrees-of-freedom adjustment of the original forecast::Arima fit.
  fit$sigma2 <- sum(residuals(fit)^2) / (fit$nobs - length(coef(fit)))
  fc <- predict(fit, n.ahead = h)
  point <- as.numeric(fc$pred)
  se <- as.numeric(fc$se)
  data.frame(year = as.integer(time(fc$pred)), forecast = point,
             lo80 = point - qnorm(.90) * se, hi80 = point + qnorm(.90) * se,
             lo95 = point - qnorm(.975) * se, hi95 = point + qnorm(.975) * se)
}

draw <- function(y, fc, file) {
  png(file, width = 1920, height = 940, res = 180, bg = "white")
  on.exit(dev.off())
  ink <- "#17334c"
  teal <- "#00766f"
  par(mar = c(3.1, 4.4, 5.5, 1.9), family = "sans", fg = ink, col.axis = ink,
      mgp = c(2, .6, 0), las = 1, xaxs = "i", yaxs = "i")
  plot(NA, xlim = c(1960, 2033), ylim = c(0, 7000), axes = FALSE, xlab = "", ylab = "")
  abline(h = seq(0, 7000, 1000), col = "#e1e8ee")
  axis(2, at = seq(0, 7000, 1000), labels = 0:7, tick = FALSE, cex.axis = .85)
  axis(1, at = c(seq(1960, 2020, 10), 2032), tick = FALSE, cex.axis = .85)
  yr <- c(2024, fc$year)
  last <- as.numeric(tail(y, 1))
  band <- function(lo, hi, color) {
    polygon(c(yr, rev(yr)), c(last, lo, rev(c(last, hi))), col = color, border = NA)
  }
  band(fc$lo95, fc$hi95, "#dcece9")
  band(fc$lo80, fc$hi80, "#9bd4cc")
  lines(as.numeric(time(y)), as.numeric(y), lwd = 2.4, col = ink)
  lines(yr, c(last, fc$forecast), col = teal, lwd = 2.6)
  abline(v = 2024, col = "#647b8f", lty = 3)
  points(2024, last, col = ink, pch = 16)
  mtext("Japan’s gross national income", side = 3, line = 3.1, adj = 0,
        cex = 1.5, font = 2, col = ink)
  mtext("Current US$ trillions    /    Observed to 2024    /    ARIMA(1,1,0) projection to 2032",
        side = 3, line = 1.5, adj = 0, cex = .9, col = "#425970")
  legend("topleft", c("Observed", "Point forecast", "80% interval", "95% interval"),
         col = c(ink, teal, "#9bd4cc", "#dcece9"), text.col = ink, bty = "n",
         lwd = c(2.5, 2.5, 8, 8), cex = .8, inset = c(.01, .02))
}

main <- function() {
  y <- load_series()
  test <- holdout(y)
  comp <- compare_arima(y)
  fc <- forecast_intervals(comp$fits$arima110)
  dir.create("results", showWarnings = FALSE)
  write.csv(test$paths, "results/holdout.csv", row.names = FALSE)
  write.csv(test$errors, "results/errors.csv", row.names = FALSE)
  write.csv(comp$diagnostics, "results/models.csv", row.names = FALSE)
  write.csv(fc, "results/forecast.csv", row.names = FALSE)
  draw(y, fc, "results/outlook.png")
  print(test$errors)
  print(comp$diagnostics)
  print(fc)
}

if (sys.nframe() == 0) main()
