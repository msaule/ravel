# Changelog

## ravel 0.2.0

- Resolved Git roots relative to R’s native working directory,
  preserving context when Windows Git reports POSIX drive paths such as
  `/d/temp/...`.

- Kept Git stderr diagnostics separate from repository paths, status,
  and diffs, fixing context collection on hosts where Git emits tracing
  or configuration notices.

- Added local data health reports, before/after comparisons,
  equality-join audits, and reusable validation code from explicitly
  selected rules.

- Added computed lm/glm diagnostics, optional model predictions and
  contrasts, structured ggplot summaries, and approved plot exports and
  image attachments.

- Added fresh-process reproducible examples with optional synthetic data
  and bounded reduction, static reproducibility checks, targets
  inspection, and profiling.

- Added execution-backed Quarto result references and input-fingerprint
  checks.

- Added selected line patches, stale-file checks, and session-scoped
  undo for Ravel-managed file writes and exports.

- Added schema-only context by default, column and object exclusions,
  .ravelignore support, best-effort credential masking, and
  outgoing-context review.

- Added explicit project decisions and cited local documentation
  retrieval.

- Added a loopback-only Ollama adapter, local model capability
  discovery, provider-reported token usage, and estimates using
  user-supplied prices.

- Added background chat with cancellation, streaming on implemented API
  transports, safe Markdown rendering, and an analysis-tool preview menu
  in the chat addin.

- Fixed GLM diagnostic dispatch and stopped action IDs from consuming R
  random numbers.

- Bound approvals to reviewed action contents and required fresh
  approval before replay.

- Rejected interrupted streams and preserved UTF-8 text across stream
  chunks.

- Passed CLI prompts as literal process arguments and kept tokens out of
  command lines.

- Kept analysis integrations optional and provider tests independent of
  live services.

## ravel 0.1.4

CRAN release: 2026-08-03

- Prevented automated checks and non-interactive sessions from opening
  the operating-system keyring by default. Interactive RStudio use
  retains optional persistent keyring storage; automated use should
  supply environment variables.

## ravel 0.1.3

- Hardened GitHub Copilot CLI prompt mode with a closed read-only tool
  allowlist; writes, shell commands, web access, built-in MCP tools,
  custom instructions, and temporary-directory access are unavailable to
  Ravel’s invocation.
- Added the full OpenAI Responses API remote MCP approval continuation
  flow, including staged review of server/tool/arguments, explicit
  approve or reject responses, Setup UI configuration, HTTPS validation,
  and structured logs.
- Updated provider defaults to GPT-5.6 Sol, Gemini 3.6 Flash through the
  stable v1 Interactions API, and Claude Sonnet 5.
- Replaced Gemini API-key query parameters with the `x-goog-api-key`
  header and documented the externally managed OAuth access-token
  boundary and required Google Cloud user project.
- Corrected provider and roadmap documentation to distinguish
  implemented adapter metadata from planned live capability discovery
  and R-native MCP work.

## ravel 0.1.2

CRAN release: 2026-06-28

- Modernized provider defaults for the current OpenAI, Gemini, and
  Anthropic model lanes while keeping older model IDs selectable for
  compatibility.
- Added OpenAI Responses API support as the default API-key path, with
  chat-completions retained as an explicit compatibility mode.
- Added optional remote MCP tool declarations for providers that support
  MCP, beginning with OpenAI Responses API payloads.
- Tightened file-action safety: approved file writes outside the
  detected project root are blocked by default unless explicitly
  allowed.
- Documented the current sandbox boundary more clearly: Ravel provides
  approval-gated execution and a session-scoped R environment, not an
  operating-system sandbox.

## ravel 0.1.1

CRAN release: 2026-04-03

- Published on CRAN, so `install.packages("ravel")` now works for the
  stable release.
- Tightened install guidance with a resilient `pak`-first quick start.
- Added a release-assets GitHub Actions workflow so tagged releases
  upload source tarballs automatically.
- Simplified the root license files so the repository presents a
  canonical MIT license.

## ravel 0.1.0

- Initial public MVP for an RStudio-native analytics copilot for R.
- Added multi-provider support for OpenAI, GitHub Copilot CLI, Gemini,
  and Anthropic.
- Added guided setup, auth helpers, and live provider verification.
- Added active-editor, workspace, object, console, plot, activity, and
  git-aware context collection.
- Added safe staged execution, action logging, model interpretation
  helpers, and Quarto drafting tools.
