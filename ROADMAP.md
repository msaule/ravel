# Ravel Roadmap

## 0.2.0 analysis workflow milestone

The 17 requested updates now have a focused first implementation. See
`vignettes/ravel-analysis.Rmd` for the function map and support
boundaries. The initial scope uses local data frames, lm/glm
diagnostics, explicit model prediction populations, reviewed actions,
optional analysis packages, and session-scoped memory and undo. Provider
integration stays within official APIs and CLIs. The phase list below
records the broader roadmap; it does not imply that every future
extension is implemented.

## Phase 1: Foundation

- Package scaffold, metadata, and addin registration
- Foundational docs and contribution guidance
- Provider interface and registry
- Auth abstraction and settings store
- Action history format

## Phase 2: Core experience

- RStudio chat gadget
- OpenAI API end-to-end provider
- Context gathering for scripts, selections, objects, and session info
- Basic action proposal flow for generated R code
- Initial tests and CI

## Phase 3: Analysis-native workflows

- Model-aware summarization for `lm`, `glm`, and formula-rich workflows
- Diagnostic suggestion helpers
- Quarto / R Markdown drafting helpers
- Safer execution previews and file-edit staging
- Better context compression for large workspaces

## Phase 4: More providers

- Gemini API completion support
- Anthropic API completion support
- GitHub Copilot CLI integration polish
- OpenAI Codex CLI bridge for login-first local workflows
- Curated provider-specific model selection (implemented); live provider
  model and capability discovery remains planned

## Phase 5: Posit-native polish

- Guided first-run setup assistant with live provider verification
- Better document insertion and patch previews in RStudio
- Settings UX for auth and provider defaults
- Conversation/session persistence across projects
- More plot-aware and console-aware tooling
- Easier release distribution through R-universe, then CRAN readiness
- Vignettes, examples, and contributor docs

## Phase 6: Agentic actions

- Structured file edit proposals
- Project-aware search and selective file reads
- Safer multi-step plans with approval checkpoints
- Reproducible reporting pipelines
- Model comparison workflows with explicit diagnostics

## Phase 7: MCP and tool ecosystems

- Optional R-native MCP server/client support through `mcptools`
  (planned)
- Remote MCP configuration and approval continuation for additional
  official providers beyond OpenAI
- Live provider capability discovery for hosted tools, MCP tools, and
  approval policies
- Ravel tool export surface for context summaries, model summaries,
  staged edits, and Quarto drafting
