## Test environments

- Windows 11 x64, R 4.6.1: verified for 0.2.0 with
  `R CMD check --as-cran --no-manual`, including vignette rebuilds.
- CI is configured for Ubuntu (release/devel), macOS (release), and Windows
  (release). Those jobs have not been rerun for 0.2.0 in this local session.

## R CMD check results

0 errors | 0 warnings | 0 notes

## Notes

- Version 0.2.0 adds bounded analysis helpers, optional model/plot/database
  integrations, approved clean-session examples and profiling, execution-backed
  Quarto references, selected file patches with session-scoped undo, context
  controls, explicit project decisions, local document retrieval, a local Ollama
  adapter, and background chat with implemented streaming transports.
- The test suite is offline and uses synthetic data and mocked provider events.
  Missing optional packages skip their integration tests; missing live services
  produce informative runtime errors rather than check failures.
- Separate local fixture checks verified installed-package background streaming,
  usage reporting and proposed actions, plus the browser chat and tool-preview
  workflow. Live cloud-provider requests were not made for this update.
- Source and installed code checks, examples, tests, vignette rebuilds, and
  package lint pass locally. The feature vignette documents support boundaries.

- This release hardens the GitHub Copilot CLI prompt invocation with a closed,
  read-only tool allowlist.
- OpenAI remote MCP calls are now staged with full server, tool, and arguments
  review, and send the official explicit approval or rejection continuation.
- Gemini uses the stable v1 Interactions API. API-key authentication is the
  recommended path; OAuth access tokens are externally managed and require a
  Google Cloud user project.
- Provider integrations use official APIs or official CLIs only. Network-backed
  providers are not contacted in examples or tests.
- Settings and history remain in session memory unless the user explicitly
  configures storage, and R code uses a session-scoped execution environment by
  default.
- Automated checks and other non-interactive sessions no longer open the
  operating-system keyring by default, preventing D-Bus and keyring-cache files
  outside the check directory. Interactive RStudio sessions retain optional
  persistent keyring storage.
