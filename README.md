# Forecasting Japan’s Gross National Income

**Kaung Thant** · R · Annual time series · 1960–2024

How much does an autoregressive term add to a long-horizon forecast of Japan’s nominal GNI? I compare a linear trend, exponential smoothing and ARIMA against a last-observation benchmark. The forecast origin is the end of 2024.

![Annual Japanese GNI and an eight-year forecast with widening 80% and 95% intervals](results/outlook.png)

## Two different model comparisons

**Forecast error.** I fit each model through 2005 and forecast the entire 2006–2024 period from that single origin. Simple exponential smoothing and the naïve forecast are nearly tied. Their RMSEs differ by less than US$0.2 billion.

| Model | RMSE, US$ bn | MAE, US$ bn | MAPE |
|---|---:|---:|---:|
| Simple exponential smoothing | 627.38 | 492.16 | 9.08% |
| Last observation | 627.56 | 492.32 | 9.09% |
| ARIMA(1,1,0) | 640.85 | 504.54 | 9.28% |
| Holt’s linear method | 1,249.50 | 1,023.02 | 20.81% |
| Linear trend | 1,789.19 | 1,469.05 | 30.19% |

**Full-sample fit.** Among the two no-drift ARIMA candidates, ARIMA(1,1,0) has the lower corrected Akaike information criterion (925.39 versus 927.47). I retain it for the 2025–2032 projections. The model produces a 2032 point forecast of US$4.22 trillion, with a 95% prediction interval of US$1.75–6.68 trillion.

The two comparisons answer different questions. The ARIMA order was explored on the full series in the original project, so its historical error is a retrospective check. A single forecast origin gives limited evidence about future performance. Current-dollar GNI also reflects exchange rates and price changes.

## Reproduce the analysis

Run both commands from this folder with base R. Tested on R 4.5.0. No external packages or online data requests are needed.

~~~bash
Rscript forecast.R
Rscript check.R
~~~

In RStudio, set this folder as the working directory and run `source("forecast.R")` followed by `main()`. The [checks](check.R) validate the holdout boundary and compare all eight point forecasts with the original write-up.

- [Model and chart code](forecast.R) uses a fixed smoothing parameter of 0.99 for the level, estimates the Holt trend parameter on the training set and fits both ARIMA candidates with base R. The adjusted innovation variance reproduces the original prediction interval convention.
- [Historical forecasts](results/holdout.csv) and [error measures](results/errors.csv) use the first 46 observations for fitting and the last 19 for comparison.
- [ARIMA diagnostics](results/models.csv) include a ten-lag Ljung–Box check. [Forecasts](results/forecast.csv) include 80% and 95% prediction intervals. The files use US$ billions and the figure uses US$ trillions.

## Data and attribution

[Annual series](data/japan_gni.csv) · [World Bank, World Development Indicators, GNI (current US$), Japan, NY.GNP.MKTP.CD](https://data.worldbank.org/indicator/NY.GNP.MKTP.CD?locations=JP) · [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/).

The original project extract has 65 observations. I added column labels and divided its values in millions by 1,000 to match the billions used in the analysis. Subsequent World Bank releases may revise earlier observations. The forecasting exercise preserves the original data vintage.

This repository is a refactored version of an undergraduate forecasting project. The reproducibility checks, naïve benchmark and ARIMA holdout comparison were added for this edition.
