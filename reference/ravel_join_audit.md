# Audit equality join keys without performing a join

Audit equality join keys without performing a join

## Usage

``` r
ravel_join_audit(x, y, by, na_matches = c("na", "never"))
```

## Arguments

- x, y:

  Local data frames.

- by:

  Shared key names, or a named character vector mapping x keys to y
  keys.

- na_matches:

  Whether missing key values match.

## Value

Counts of unmatched rows, repeated keys, and expected left join rows.
