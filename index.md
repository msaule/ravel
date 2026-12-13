# Ravel

![Abstract woven banner for Ravel](reference/figures/ravel-banner.svg)

**RStudio-native AI copilot for serious R analysis.**  
It sees your code, models, objects, git changes, and reporting workflow,
then helps like an analyst instead of a generic chatbot.

[![CRAN
version](https://www.r-pkg.org/badges/version/ravel)](https://cran.r-project.org/package=ravel)
[![R-CMD-check](https://github.com/msaule/ravel/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/msaule/ravel/actions/workflows/R-CMD-check.yaml)
[![Install from
CRAN](https://img.shields.io/badge/install-CRAN-276DC3)](https://cran.r-project.org/package=ravel)
[![License:
MIT](https://img.shields.io/badge/license-MIT-green.svg)](https://github.com/msaule/ravel/blob/main/LICENSE.txt)
[![Lifecycle:
experimental](https://img.shields.io/badge/lifecycle-experimental-orange.svg)](https://github.com/msaule/ravel)
[![Docs](https://img.shields.io/badge/docs-pkgdown-2c5f5d.svg)](https://msaule.dev/ravel/)

[Install from CRAN](https://cran.r-project.org/package=ravel) [Package
website](https://msaule.dev/ravel/)
[Reference](https://msaule.dev/ravel/reference/)
[Issues](https://github.com/msaule/ravel/issues)

Ravel is not just chat inside an IDE. It is designed to behave like an
analysis copilot for R users: it understands the active script, selected
code, loaded objects, model outputs, git changes, and reproducible
reporting workflows so it can help with real RStudio work instead of
acting like a generic web chatbot.

### Sees real R context

Understands the active editor, selected code, loaded objects, session
state, plots, project files, and recent git changes.

### Built for statistical work

Explains lm() and glm() results, coefficients, interactions,
diagnostics, model tradeoffs, and Quarto-ready reporting.

### Acts safely

Stages code and file changes, requires approval by default, blocks
outside-project file writes by default, and keeps an auditable action
history.

Active editor Selected code Loaded models Data frames Console state Git
diffs Quarto drafting Safe execution

## Install

The **0.2.0 update** adds data health and join checks, computed model
diagnostics, fresh-session examples, reviewed patches with undo, and
cancellable background chat. Context starts with schema-only summaries,
with explicit column and object exclusions. See the [analysis
guide](https://msaule.dev/ravel/articles/ravel-analysis.html) for
examples, optional integrations, and supported classes.

The GitHub source includes 0.2.0. The CRAN badge above reports the
version currently available through
[`install.packages()`](https://rdrr.io/r/utils/install.packages.html).

**Stable release from CRAN**

``` r

install.packages("ravel")
library(ravel)
ravel::ravel_setup_addin()
```

**Development version from GitHub**

``` r

if (!requireNamespace("pak", quietly = TRUE)) install.packages("pak")
pak::pak("msaule/ravel")
library(ravel)
ravel::ravel_setup_addin()
```

## Start in 60 seconds

1.  Install `ravel` from CRAN.
2.  Run
    [`ravel::ravel_setup_addin()`](https://msaule.dev/ravel/reference/ravel_setup_addin.md)
    to connect at least one provider.
3.  Run
    [`ravel::ravel_chat_addin()`](https://msaule.dev/ravel/reference/ravel_chat_addin.md)
    in RStudio to open the chat UI.

## Why it feels different

- **Context-aware by default.** Ravel gathers the active editor,
  selected code, workspace objects, console state captured through Ravel
  actions, project files, and recent git diffs before it responds.
- **Built for statistical work.** It explains
  [`lm()`](https://rdrr.io/r/stats/lm.html) and
  [`glm()`](https://rdrr.io/r/stats/glm.html) results, coefficients,
  interactions, fit diagnostics, and common modeling pitfalls in plain
  English.
- **Safe when it acts.** Generated code is previewed, file edits are
  staged, and actions are logged instead of silently executed.
- **Remote MCP with visible approvals.** OpenAI API-key mode can use
  configured HTTPS remote MCP servers. Ravel shows the server, tool, and
  arguments before it sends them; R-native MCP support is planned, not
  currently implemented.
- **Designed for RStudio.** The setup flow, chat UI, and action workflow
  live inside RStudio addins rather than treating R as a thin wrapper
  around a generic chat window.
- **Multi-provider without pretending.** Ravel supports official APIs
  and official CLIs only, with clear messaging when a provider or auth
  path is unavailable.

## Showcase workflows

These are the kinds of prompts where Ravel starts feeling very different
from a normal chat window.

Statistical debugging

### Diagnose a weird glm() before you trust it

Ravel sees the selected model code, the fitted object in memory, and the
latest console output.

    Why do these logistic coefficients explode?
    Check whether separation is plausible,
    tell me what diagnostics to run next,
    and draft a Quarto diagnostics subsection.

Useful when a model technically runs but the analysis feels wrong.

Refactoring with context

### Rewrite a gnarly tidyverse pipeline into base R

Ravel can use the active selection, nearby script context, and project
files so the rewrite matches how the rest of the analysis is written.

    Convert this dplyr pipeline to base R,
    keep the same output shape,
    and explain each transformation step.

Good for teaching, package work, and mixed-style codebases.

Results writing

### Turn a fitted model into a report section

With a model object in memory, Ravel can help draft prose,
interpretation, and chunk scaffolding that matches the current analysis.

    Write a results section from this model,
    explain the interaction in plain English,
    and include a Quarto chunk for follow-up plots.

Especially strong when you already have lm() or glm() objects loaded.

Code review for analysts

### Use git-aware context to review an analysis diff

Ravel reads the workspace git state and recent diffs, then helps reason
about whether a change is cosmetic, risky, or statistically meaningful.

    Summarize what changed in this analysis,
    tell me which edits could change results,
    and suggest a validation checklist before merge.

Helpful when you want a reviewer that understands both code and analysis
intent.

Interpretation help

### Explain factor levels and interactions without hand-waving

Ravel can inspect model summaries and object structure, then translate
coefficient tables into plain language that is actually usable.

    Explain these coefficients like I have to present them.
    What is the reference group?
    How does the interaction change the main-effect interpretation?

Ideal for teaching, presentations, and cleaning up methods/results
language.

Analysis rescue

### Recover from an ugly error with the real workspace in view

Instead of pasting fragments into a browser tab, you can keep the active
script, objects, and recent output attached to the same conversation.

    Why is this join failing right now?
    Use the selected code and loaded objects,
    then propose the smallest safe fix.

This is where the RStudio-native workflow matters most.

## What Ravel sees right away

- Active editor contents and selected code
- Loaded objects, including data frames, formulas, and fitted models
- Ravel-managed console output and current session details
- Project files, working directory, and package context
- Workspace and editor git state, including recent diffs

## What it helps with

- Explain selected R code and debugging errors
- Interpret model summaries, coefficients, interactions, and diagnostics
- Compare modeling choices and suggest next checks
- Refactor tidyverse and base R code in either direction
- Draft Quarto methods, results, and diagnostics sections
- Preview code and file actions before applying them

## Built for people doing real R work

- Analysts working in RStudio on scripts, reports, and iterative
  modeling
- Students learning how code, model output, and interpretation connect
- Researchers writing Quarto or R Markdown from live analysis objects
- Data science teams reviewing analytical changes, not just syntax
- Anyone who wants safer execution than copy-pasting from a browser
  chatbot

## Analysis tools in 0.2.0

The chat addin includes an **Analysis tool** menu. Choose a tool and
object names, then prepare and review its code before running it.
Clean-session examples and profiling create a second staged action so
their full code remains reviewable. The **Stop request** button
terminates the chat worker; requests already received by a provider can
still incur charges.

``` r

ravel::ravel_data_health(mtcars, keys = character())
ravel::ravel_diagnose_model(lm(mpg ~ wt + hp, data = mtcars))
ravel::ravel_reproducibility_check()

# Stage only: inspect the diff, approve, then apply.
patch <- ravel::ravel_stage_patch("analysis.R", list(
  list(start = 1, end = 1, text = "# Reviewed analysis")
))
patch$payload$text
# result <- ravel::ravel_apply_action(ravel::ravel_approve_action(patch))
# undo <- ravel::ravel_stage_undo(result$undo_id)
```

Schemas are shared without sample values by default. Use the
outgoing-context review and
[`ravel_set_context_policy()`](https://msaule.dev/ravel/reference/ravel_set_context_policy.md)
to control sample values and exclusions. Put project-relative glob
patterns in `.ravelignore`. Credential masking is best-effort; it is not
a substitute for reviewing data before sharing it.

Ollama uses an already-installed local model, with no download or cloud
fallback:

``` r

ravel::ravel_set_setting("ollama_model", "your-installed-local-model")
ravel::ravel_set_setting("default_provider", "ollama")
# Explicitly contact the loopback server:
# ravel::ravel_discover_local_model()
```

See
[`vignette("ravel-analysis", package = "ravel")`](https://msaule.dev/ravel/articles/ravel-analysis.md)
for the full feature map, optional dependencies, supported boundaries,
and examples.

## Provider support

Ravel is explicit about what is supported today and what is still
constrained by official provider boundaries.

| Provider | Status | Auth paths in Ravel | Notes |
|----|----|----|----|
| OpenAI API | Implemented | API key | Uses the Responses API by default. HTTPS remote MCP servers can be configured in Setup; every default MCP call is staged for explicit approval. |
| OpenAI Codex / ChatGPT | Working | Codex CLI sign-in, API key fallback | Ravel can use the official Codex CLI as a login-first OpenAI path, and can fall back to it automatically when the API path is rate-limited in `auto` mode. |
| GitHub Copilot | Working | Copilot CLI OAuth/device flow, GitHub CLI OAuth token | Ravel uses the official standalone Copilot CLI. Its noninteractive prompt mode is limited to local read-only `view`, `grep`, and `glob` tools; writes, shell commands, web access, and built-in MCP tools are unavailable. |
| Gemini | Implemented | API key, externally managed OAuth access token | The stable v1 Interactions API is used. Ravel does not run or refresh a Google OAuth flow; an OAuth access token also requires a Google Cloud user project. |
| Anthropic | Implemented | API key | Official API-key auth only. No consumer-login mode is claimed. |
| Ollama | Implemented | Local server | Loopback HTTP only; select an already-installed local model. Cloud identifiers and remote model metadata are rejected. |

OpenAI API-key mode uses the Responses API by default so Ravel can
attach official remote MCP tool declarations when configured. The older
chat completions path remains available as a compatibility mode through
settings.

### Gemini API-key migration

Google now creates Gemini authorization (auth) keys by default and will
reject standard Gemini API keys in September 2026. Create or migrate to
an auth key in Google AI Studio (or use an appropriately restricted key
while migrating), then store it with `ravel_set_api_key("gemini", ...)`
or `GEMINI_API_KEY`. Ravel sends API keys in the `x-goog-api-key`
header, never in the request URL.

### Remote MCP setup

Use the OpenAI section of
[`ravel_settings_addin()`](https://msaule.dev/ravel/reference/ravel_settings_addin.md)
to add HTTPS remote MCP server declarations, or configure them in R:

``` r

ravel::ravel_set_setting("openai_mcp_tools", list(
  ravel::ravel_mcp_tool(
    server_label = "analysis",
    server_url = "https://example.com/mcp",
    allowed_tools = c("summarize_model"),
    server_description = "Read-only analysis summaries"
  )
))
```

Ravel displays each requested MCP tool call and its arguments. Approving
or rejecting the staged action sends the corresponding response to
OpenAI; no remote MCP call runs by default without that review.
`require_approval = "never"` is an explicit opt-out for a server and
data flow you have already reviewed.

## Safety defaults

- No silent code execution by default
- No silent file edits by default
- Explicit previews and approvals
- Approved file writes outside the detected project root are blocked by
  default
- Structured history for actions and conversations, stored in session
  memory by default
- Remote MCP tool arguments are shown and approval decisions are logged
  before data is shared
- Copilot prompt mode has only a read-only local tool allowlist
- Honest provider and auth messaging
- Statistical caveats when assumptions or limitations are visible

Ravel’s current sandboxing is deliberately honest: it provides
approval-gated execution, a dedicated session-scoped R environment, path
checks for file actions, and logs. It is not an operating-system or
container sandbox.

Non-sensitive settings and history stay in session memory by default, so
Ravel does not write into a user’s home filespace unless storage paths
are configured explicitly through
`options(ravel.user_dirs = list(config = "<path>", data = "<path>"))`.
Keyring access is enabled only in interactive sessions by default;
scheduled or non-interactive use should provide provider credentials
through environment variables rather than opening an operating-system
keyring.

## Learn more

- CRAN package page: <https://cran.r-project.org/package=ravel>
- Package website: <https://msaule.dev/ravel/>
- Showcase article:
  <https://msaule.dev/ravel/articles/ravel-showcase.html>
- [ARCHITECTURE.md](https://msaule.dev/ravel/ARCHITECTURE.md) explains
  the layers and execution model.
- [ROADMAP.md](https://msaule.dev/ravel/ROADMAP.md) lays out the planned
  phases beyond the MVP.
- [CONTRIBUTING.md](https://msaule.dev/ravel/CONTRIBUTING.md) explains
  the developer workflow and release checks.
- [RELEASING.md](https://msaule.dev/ravel/RELEASING.md) captures the
  CRAN and R-universe release path.
- [CODE_OF_CONDUCT.md](https://msaule.dev/ravel/CODE_OF_CONDUCT.md)
  describes community expectations.
- [AGENTS.md](https://msaule.dev/ravel/AGENTS.md) describes
  collaboration conventions for contributors and coding agents.

## For contributors

If you are developing on the repository locally, prefer:

``` r

devtools::load_all(".")
```

Use `devtools::install(".")` only when you specifically need the
installed package. Full release and submission details live in
[RELEASING.md](https://msaule.dev/ravel/RELEASING.md).

Background chat loads the installed package in its child process.
Reinstall with `devtools::install(".")` when testing changes to chat or
provider adapters; source loading alone does not update that child
process.

## References

The auth and provider boundaries in this project follow official
documentation:

- OpenAI Codex CLI: <https://developers.openai.com/codex/cli>
- OpenAI API auth:
  <https://developers.openai.com/api/reference/overview>
- OpenAI Responses API MCP and connectors:
  <https://developers.openai.com/api/docs/guides/tools-connectors-mcp>
- GitHub Copilot CLI:
  <https://docs.github.com/copilot/how-tos/copilot-cli>
- Gemini Interactions API:
  <https://aistudio.google.com/api-reference/interactions-api?api-version=v1>
- Gemini API-key guidance: <https://aistudio.google.com/docs/api-key>
- Anthropic API docs: <https://platform.claude.com/docs/en/api>
