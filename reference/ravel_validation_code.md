# Generate validation code from user-selected rules

Generate validation code from user-selected rules

## Usage

``` r
ravel_validation_code(rules, object = "data", keys = character())
```

## Arguments

- rules:

  Named list of column rules. Supported rules are not_missing, min, max,
  and allowed. Rules are supplied explicitly, never inferred as facts.

- object:

  Name of the data frame in the generated code.

- keys:

  Optional unique key columns.

## Value

R code as a character string; nothing is executed.
