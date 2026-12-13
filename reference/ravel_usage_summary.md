# Summarize reported token usage and estimated cost

Summarize reported token usage and estimated cost

## Usage

``` r
ravel_usage_summary(response, provider, model)
```

## Arguments

- response:

  Provider response returned in a chat turn's raw field.

- provider:

  Provider identifier.

- model:

  Model identifier.

## Value

Reported usage and cost computed from explicitly configured rates, or
NULL cost.
