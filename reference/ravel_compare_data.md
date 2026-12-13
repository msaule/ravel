# Compare a data frame before and after a transformation

Compare a data frame before and after a transformation

## Usage

``` r
ravel_compare_data(before, after, keys = character())
```

## Arguments

- before, after:

  Local data frames captured before and after an approved run.

- keys:

  Optional key column names present in both frames.

## Value

A list of dimension, schema, missingness, grouping, and key changes.
