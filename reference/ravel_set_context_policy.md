# Configure outgoing context controls

Configure outgoing context controls

## Usage

``` r
ravel_set_context_policy(
  schema_only = TRUE,
  excluded_columns = character(),
  excluded_objects = character(),
  ignore = character(),
  redact = TRUE
)
```

## Arguments

- schema_only:

  Omit sample values from object summaries.

- excluded_columns:

  Column names omitted from collected data frames.

- excluded_objects:

  Workspace object names omitted from context.

- ignore:

  Additional project-relative glob patterns. Also reads .ravelignore.

- redact:

  Mask common credential formats in outgoing text.

## Value

The policy, invisibly. Settings remain session-scoped unless storage is
configured.
