# Stage profiling and optional output comparison in a fresh R process

Stage profiling and optional output comparison in a fresh R process

## Usage

``` r
ravel_stage_profile(code, alternative = NULL, tolerance = 1e-08, timeout = 30)
```

## Arguments

- code:

  Self-contained R code to profile.

- alternative:

  Optional self-contained replacement code.

- tolerance:

  Numeric tolerance for all.equal on final returned values.

- timeout:

  Maximum seconds for the child process.

## Value

A staged action. Profiling executes code only after approval.
