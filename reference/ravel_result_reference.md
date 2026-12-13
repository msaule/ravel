# Reference a value produced by an approved action

Reference a value produced by an approved action

## Usage

``` r
ravel_result_reference(action_id, label = "result", inputs = list())
```

## Arguments

- action_id:

  ID of a successful run_code action in the current session.

- label:

  Short result label used in the evidence record.

- inputs:

  Named list of input objects to fingerprint for later stale checks.

## Value

Recorded value, code, input hashes, and a reproducible Quarto inline
expression. The expression reruns the recorded code; review it before
rendering.
