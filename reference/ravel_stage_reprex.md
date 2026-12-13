# Stage a reproducible example for a fresh R process

Stage a reproducible example for a fresh R process

## Usage

``` r
ravel_stage_reprex(
  code,
  data = list(),
  synthetic = FALSE,
  error_pattern = NULL,
  reduce = FALSE,
  timeout = 30
)
```

## Arguments

- code:

  R code, reviewed before execution.

- data:

  Named list of local data frames explicitly included in the example.

- synthetic:

  Replace supplied data values with deterministic example values. This
  can change the error; it is not an anonymization guarantee.

- error_pattern:

  Optional literal error text expected from the example.

- reduce:

  Try removing top-level expressions while preserving error_pattern.
  Limited to 20 attempts and requires a nonempty error_pattern.

- timeout:

  Maximum seconds for the entire child process.

## Value

A staged action. Apply it only after reviewing its full code.
