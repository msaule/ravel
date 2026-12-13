# Predict outcomes or compute contrasts with uncertainty

Predict outcomes or compute contrasts with uncertainty

## Usage

``` r
ravel_model_effects(
  model,
  newdata,
  variables = NULL,
  average = FALSE,
  conf_level = 0.95
)
```

## Arguments

- model:

  A fitted model supported by marginaleffects.

- newdata:

  Explicit data frame defining the prediction population.

- variables:

  Optional contrasts specification for marginaleffects.

- average:

  Average over rows of newdata rather than return row-level results.

- conf_level:

  Confidence level.

## Value

Predictions or comparisons plus the scale and population definition.
