# Stage selected line edits with stale-file detection

Stage selected line edits with stale-file detection

## Usage

``` r
ravel_stage_patch(path, edits, select = seq_along(edits))
```

## Arguments

- path:

  Existing UTF-8 text file within the project.

- edits:

  List of edits, each with one-based start and end lines and replacement
  text. An end value of start minus one inserts before start.

- select:

  Indices of edits to include in this action.

## Value

A staged action containing the original and proposed lines and a
readable diff.
