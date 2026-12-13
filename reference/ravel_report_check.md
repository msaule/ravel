# Check recorded report results and Quarto execution settings

Check recorded report results and Quarto execution settings

## Usage

``` r
ravel_report_check(references = NULL, inputs = list(), path = NULL)
```

## Arguments

- references:

  List of result references, defaulting to current session records.

- inputs:

  Named list of current input objects used to detect changes.

- path:

  Optional Quarto file to inspect without rendering.

## Value

Stale or uncheckable evidence status and cache/freeze indicators.
