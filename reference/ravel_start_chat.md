# Start a cancellable background chat request

Start a cancellable background chat request

## Usage

``` r
ravel_start_chat(
  prompt,
  provider = NULL,
  model = NULL,
  context = ravel_collect_context(),
  history = list()
)
```

## Arguments

- prompt:

  User prompt.

- provider:

  Provider name.

- model:

  Model identifier.

- context:

  Reviewed outgoing context snapshot.

- history:

  Prior messages.

## Value

A session-scoped job. Use ravel_poll_chat or ravel_cancel_chat. Requires
the installed package in the child process. No code action is applied.
