# Stage inspection of current targets dependencies and outdated targets

Stage inspection of current targets dependencies and outdated targets

## Usage

``` r
ravel_stage_targets_inspection(script = "_targets.R", store = "_targets")
```

## Arguments

- script:

  Path to a reviewed targets script.

- store:

  Existing targets store path.

## Value

A staged code action. Unlike metadata inspection, this sources the
pipeline definition after approval; arbitrary script side effects remain
possible.
