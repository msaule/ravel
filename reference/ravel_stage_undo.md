# Stage undo of a Ravel-managed file change

Stage undo of a Ravel-managed file change

## Usage

``` r
ravel_stage_undo(action_id)
```

## Arguments

- action_id:

  ID of a completed file action in the current session.

## Value

An approval-gated undo action. Fails if the file has changed since that
action.
