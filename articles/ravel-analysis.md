# Analysis workflows and support boundaries

Ravel 0.2.0 adds focused analysis tools without running generated code
in the background. Read-only helpers compute the requested summaries.
Code execution, file changes, profiling, and fresh-session runs use the
existing staged-action workflow. A child R process is not an
operating-system sandbox.

## Data and models

``` r

before <- data.frame(id = 1:3, value = c(3, NA, 7))
after <- transform(before, value = c(3, 5, 7))
ravel_compare_data(before, after, keys = "id")$columns$value
#> $before
#> $before$class
#> [1] "numeric"
#> 
#> $before$missing
#> [1] 1
#> 
#> $before$distinct
#> [1] 3
#> 
#> $before$nonfinite
#> [1] 0
#> 
#> $before$range
#> [1] 3 7
#> 
#> $before$levels
#> NULL
#> 
#> 
#> $after
#> $after$class
#> [1] "numeric"
#> 
#> $after$missing
#> [1] 0
#> 
#> $after$distinct
#> [1] 3
#> 
#> $after$nonfinite
#> [1] 0
#> 
#> $after$range
#> [1] 3 7
#> 
#> $after$levels
#> NULL
ravel_data_health(before, keys = "id")$duplicate_keys
#> [1] 0
ravel_join_audit(before, data.frame(id = c(1, 1, 2)), by = "id")
#> $rows_x
#> [1] 3
#> 
#> $rows_y
#> [1] 3
#> 
#> $duplicate_keys_x
#> [1] 0
#> 
#> $duplicate_keys_y
#> [1] 1
#> 
#> $unmatched_x
#> [1] 1
#> 
#> $unmatched_y
#> [1] 0
#> 
#> $expected_left_rows
#> [1] 4
#> 
#> $na_matches
#> [1] "na"
```

Capture before and after objects around an approved transformation.
Comparisons report dimensions, schema, missingness, groups, and repeated
keys; they do not infer which rows should be deleted. Join audits
support equality joins on atomic columns, including explicit missing-key
matching, without materializing all matching pairs. Local helpers
inspect the complete supplied frames; select bounded inputs for very
large data.

``` r

ravel_validation_code(
  list(value = list(not_missing = TRUE, min = 0)),
  object = "after", keys = "id"
)
#> [1] "local({\n  x <- get(\"after\", inherits = TRUE)\n  stopifnot(\"value\" %in% names(x))\n  stopifnot(!anyNA(x[[\"value\"]]))\n  stopifnot(all(x[[\"value\"]] >= 0, na.rm = TRUE))\n  stopifnot(all(\"id\" %in% names(x)))\n  stopifnot(!anyDuplicated(x[\"id\"]))\n})"
```

Validation code reflects rules supplied by the user, not assumptions
inferred as facts. Missingness, observed ranges, and distinct counts
support that decision.

``` r

fit <- lm(mpg ~ wt + hp, data = mtcars)
ravel_diagnose_model(fit)$computed
#> $n
#> [1] 32
#> 
#> $rank
#> [1] 3
#> 
#> $residual_df
#> [1] 29
#> 
#> $aliased_terms
#> character(0)
#> 
#> $influential_count
#> [1] 4
#> 
#> $high_leverage_count
#> [1] 3
#> 
#> $thresholds
#> $thresholds$cooks
#> [1] 0.125
#> 
#> $thresholds$leverage
#> [1] 0.1875
```

Computed diagnostics initially support `lm` and `glm`. Influence
thresholds are screening heuristics, and extreme fitted probabilities do
not prove separation. `extended = TRUE` uses optional `performance`
checks. Recommended diagnostic plots remain explicitly marked as not
executed.

`ravel_model_effects(fit, newdata, variables = NULL)` uses optional
`marginaleffects`. Supply the prediction population explicitly. Results
are on the response scale, with confidence intervals and equal row
weights when averaging; model comparisons do not establish causation.

## Fresh sessions and reproducibility

``` r

action <- ravel_stage_reprex(
  "data$value + 'bad input'",
  data = list(data = before), synthetic = TRUE,
  error_pattern = "non-numeric argument", reduce = TRUE
)
action$payload$code
result <- ravel_apply_action(ravel_approve_action(action))
cat(result$report)
```

Example data is included only when explicitly supplied. Synthetic data
replaces values deterministically, may change the error, and is not an
anonymization guarantee. Reduction tries removing top-level expressions,
requires a literal expected error, and stops after 20 attempts or the
process timeout. Code can still affect files and network services;
reduction can execute it repeatedly.

[`ravel_reproducibility_check()`](https://msaule.dev/ravel/reference/ravel_reproducibility_check.md)
reads scripts and `renv.lock` without sourcing project files. It reports
version drift, absolute-path indicators, workspace loads,
environment-changing calls, and seed calls. Static checks cannot prove
reproducibility; use a staged clean-session example to verify a specific
script.

[`ravel_targets_context()`](https://msaule.dev/ravel/reference/ravel_targets_context.md)
reads an existing store through optional `targets`. To inspect current
dependencies and outdated targets, review the action from
[`ravel_stage_targets_inspection()`](https://msaule.dev/ravel/reference/ravel_stage_targets_inspection.md):
this operation sources the pipeline definition after approval. It does
not automatically rebuild or rewrite the pipeline.

`ravel_stage_profile(code, alternative)` profiles reviewed
self-contained code in a child process and compares final returned
values with [`all.equal()`](https://rdrr.io/r/base/all.equal.html).
Timings are single-run measurements, and equality does not cover
file/network effects.

## Results and plots

``` r

action <- ravel_preview_code("mean(c(3, 5, 7))")
result <- ravel_run_code(action, approve = TRUE)
ref <- ravel_result_reference(action$id, "Mean value", inputs = list(values = c(3, 5, 7)))
ref$inline
#> [1] "`r local({ mean(c(3, 5, 7)) })`"
ravel_report_check(list(ref), inputs = list(values = c(3, 5, 8)))$results[[1]]$status
#> [1] "stale"
```

`ravel_draft_quarto_section(references = list(ref))` includes recorded
references. Inline expressions rerun the reviewed code when the report
renders. Ensure its dependencies are reproducible and review side
effects before rendering. Stale checks cover explicitly fingerprinted
inputs only. Report checks identify cache/freeze settings and numerical
lines for review; they do not claim to verify arbitrary natural-language
assertions.

`ravel_summarize_plot(plot)` describes a selected `ggplot` using
optional `ggplot2`, without including raw plot data.
[`ravel_stage_plot_export()`](https://msaule.dev/ravel/reference/ravel_stage_plot_export.md)
stages a PNG/PDF export with explicit dimensions and file undo support.
`ravel_image_attachment(path)` selects an existing PNG/JPEG of at most 5
MB; put up to four attachments in `context$images` and inspect
`ravel_context_preview(context)` before sending. Attachments are
implemented for OpenAI API, Anthropic API, and vision-capable local
Ollama models. Selected model support is separate from adapter support.
CLI and Gemini attachments are rejected.

[`ravel_table_context()`](https://msaule.dev/ravel/reference/ravel_table_context.md)
uses optional `dbplyr` to render a lazy table’s SQL and column names
without collecting rows. Query execution and aggregates remain explicit
reviewed code. Ravel does not automatically migrate a data pipeline.

## Files and outgoing context

`ravel_stage_patch(path, edits, select)` previews selected line
replacements. File fingerprints reject changes made after preview. File
writes, patches, and plot exports record their original bytes in session
memory for `ravel_stage_undo(action_id)`. Undo also checks the current
fingerprint, requires approval, and restores only a tracked file change.
It cannot reverse arbitrary R code, database changes, or remote calls.
Patches write UTF-8 text lines and may normalize line endings; undo
restores original bytes.

Schema-only context is the default. Use
[`ravel_set_context_policy()`](https://msaule.dev/ravel/reference/ravel_set_context_policy.md)
to choose column/object exclusions and whether samples can be included.
`.ravelignore` supports positive glob patterns and directory prefixes;
negation rules are not implemented. Files with common secret extensions
are excluded by default. When column exclusions are active, model, plot,
and lazy-table summaries are omitted conservatively. Credential masking
is best-effort. It cannot guarantee that arbitrary console output, user
prompts, or prior chat messages contain no sensitive information. Review
outgoing context and conversations before sharing.

`ravel_remember(key, text)` records an explicit project decision in
session memory. `ravel_project_memory(forget = key)` removes it.
Decisions are scoped to the normalized project path and are never
inferred or saved automatically. `ravel_search_docs(query)` returns
local text passages with paths and line numbers. Set
`retrieve_project_docs = TRUE` only when those passages should be
included in requests. Retrieval honors ignore patterns and has file/size
limits; it uses literal text search without an embedding service.

## Chat and providers

Chat runs in a child process so the addin remains responsive. Streaming
is implemented for OpenAI API, Anthropic API, and Ollama. Other
transports return a complete reply. Cancellation terminates the worker
tree, and timeouts bound the local wait; a remote provider may already
have performed work or billed usage. Remote MCP continuation retains its
existing explicit approval flow.

Markdown rendering uses optional `commonmark`, neutralizes raw HTML,
removes image tags, and restricts links. Without `commonmark`, replies
remain plain text.

Ollama accepts only loopback HTTP endpoints and existing local model
names. Cloud identifiers and server-reported remote routes are rejected;
no model is downloaded and no cloud fallback occurs. For server-wide
offline behavior, disable Ollama cloud features as documented by Ollama.
Discovery contacts the server only when explicitly requested.

[`ravel_provider_capabilities()`](https://msaule.dev/ravel/reference/ravel_provider_capabilities.md)
distinguishes implemented transport features from model verification.
[`ravel_discover_local_model()`](https://msaule.dev/ravel/reference/ravel_discover_local_model.md)
returns server-reported local model capabilities. Other model
capabilities are not advertised as live-verified.

Usage comes from provider responses when available, otherwise it is
marked unavailable. Prices are never silently fetched or assumed:

``` r

ravel_set_setting("model_prices", list(
  "anthropic/your-model" = list(
    input_per_million = 3, output_per_million = 15, currency = "USD"
  )
))
ravel_set_setting("max_request_cost", 0.10)
ravel_set_setting("max_output_tokens", 1500L)
```

These example rates are illustrative, not current provider prices.
Preflight estimates use supplied rates and a conservative text-size
estimate. They are not billing guarantees. CLI budgets and image/MCP
charge estimation are rejected rather than assumed. OpenAI automatic CLI
fallback is disabled when a budget or image attachment is present.

## Feature map

| Requested update | Main entry points |
|----|----|
| 1\. Transformation explanations | [`ravel_compare_data()`](https://msaule.dev/ravel/reference/ravel_compare_data.md), [`ravel_join_audit()`](https://msaule.dev/ravel/reference/ravel_join_audit.md) |
| 2\. Data health and checks | [`ravel_data_health()`](https://msaule.dev/ravel/reference/ravel_data_health.md), [`ravel_validation_code()`](https://msaule.dev/ravel/reference/ravel_validation_code.md) |
| 3\. Error to reproducible example | [`ravel_stage_reprex()`](https://msaule.dev/ravel/reference/ravel_stage_reprex.md) |
| 4\. Computed diagnostics | [`ravel_diagnose_model()`](https://msaule.dev/ravel/reference/ravel_diagnose_model.md) |
| 5\. Predictions and contrasts | [`ravel_model_effects()`](https://msaule.dev/ravel/reference/ravel_model_effects.md) |
| 6\. Traceable report values | [`ravel_result_reference()`](https://msaule.dev/ravel/reference/ravel_result_reference.md), [`ravel_report_check()`](https://msaule.dev/ravel/reference/ravel_report_check.md) |
| 7\. Reproducibility checks | [`ravel_reproducibility_check()`](https://msaule.dev/ravel/reference/ravel_reproducibility_check.md) |
| 8\. Pipeline inspection | [`ravel_targets_context()`](https://msaule.dev/ravel/reference/ravel_targets_context.md), [`ravel_stage_targets_inspection()`](https://msaule.dev/ravel/reference/ravel_stage_targets_inspection.md) |
| 9\. Plot context and export | [`ravel_summarize_plot()`](https://msaule.dev/ravel/reference/ravel_summarize_plot.md), [`ravel_stage_plot_export()`](https://msaule.dev/ravel/reference/ravel_stage_plot_export.md) |
| 10\. Large-data context | [`ravel_table_context()`](https://msaule.dev/ravel/reference/ravel_table_context.md) |
| 11\. Measured profiling | [`ravel_stage_profile()`](https://msaule.dev/ravel/reference/ravel_stage_profile.md) |
| 12\. Responsive chat | [`ravel_start_chat()`](https://msaule.dev/ravel/reference/ravel_start_chat.md), [`ravel_poll_chat()`](https://msaule.dev/ravel/reference/ravel_poll_chat.md), [`ravel_cancel_chat()`](https://msaule.dev/ravel/reference/ravel_poll_chat.md) |
| 13\. Reviewable edits and undo | [`ravel_stage_patch()`](https://msaule.dev/ravel/reference/ravel_stage_patch.md), [`ravel_stage_undo()`](https://msaule.dev/ravel/reference/ravel_stage_undo.md) |
| 14\. Outgoing context controls | [`ravel_set_context_policy()`](https://msaule.dev/ravel/reference/ravel_set_context_policy.md), [`ravel_context_preview()`](https://msaule.dev/ravel/reference/ravel_context_preview.md) |
| 15\. Project decisions and citations | [`ravel_remember()`](https://msaule.dev/ravel/reference/ravel_remember.md), [`ravel_search_docs()`](https://msaule.dev/ravel/reference/ravel_search_docs.md) |
| 16\. Local models | Ollama adapter and [`ravel_discover_local_model()`](https://msaule.dev/ravel/reference/ravel_discover_local_model.md) |
| 17\. Capabilities and usage | [`ravel_provider_capabilities()`](https://msaule.dev/ravel/reference/ravel_provider_capabilities.md), [`ravel_usage_summary()`](https://msaule.dev/ravel/reference/ravel_usage_summary.md) |

Normal package tests and vignettes do not contact providers, require
credentials, download models, or require an IDE. Optional integrations
report missing packages clearly. Live service checks are separate,
explicitly initiated operations.
