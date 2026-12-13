# Read progress or cancel a background chat

Read progress or cancel a background chat

## Usage

``` r
ravel_poll_chat(job)

ravel_cancel_chat(job)
```

## Arguments

- job:

  A job returned by ravel_start_chat.

## Value

Poll returns state, partial text, and a final result or error.
Cancellation terminates the local worker and its children; provider
billing may already occur.
