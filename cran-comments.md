## Resubmission

This is a resubmission of 0.2.0 after the Windows incoming check reported a Git
context test error. Git stderr diagnostics were mixed with stdout and could be
interpreted as the repository path. Git commands now use literal process
arguments with separate stdout and stderr. Diagnostics remain available without
contaminating repository paths, status, or diffs.

The regression enables GIT_TRACE=1 in a real temporary repository whose path
contains spaces. It verifies the repository root, diagnostics, unstaged change,
and diff. It is not skipped on CRAN or Windows.

## Test environments

- Windows 11 x64, R 4.6.1: full `R CMD check --as-cran` on the submission tarball.
- Ubuntu 24.04 x64: R 4.2.3, R 4.5.3, R 4.6.2, and R-devel.
- macOS 15 Apple silicon and Intel: R 4.5.3 and R 4.6.2.
- Windows Server 2022 x64: R 4.6.2 and R-devel (2026-12-10 r91053).
- Official macOS builder, macOS 26.6 Apple M1, R 4.6.1: submission tarball.

CI runs `R CMD check --as-cran`, including PDF manuals, vignette rebuilds,
all suggested integrations, and package lint. The official macOS builder
reported no errors, warnings, or notes for the exact submission tarball.

## R CMD check results

0 errors | 0 warnings | 0 notes

The test suite passes 290 assertions on Linux and macOS. Windows passes
287 assertions and skips the directory-symlink test because R's junction
cleanup behavior differs across Windows builds; the same boundary test
runs on Linux and macOS.

## Reverse dependencies

No reverse dependencies were listed in the CRAN package database at release
verification time.

## Update notes

- Version 0.2.0 adds bounded data, model, plot, database, reproducibility,
  profiling, and Quarto helpers; reviewed file patches and session undo;
  context controls, project decisions, local documentation retrieval;
  a loopback-only Ollama adapter; and cancellable background chat.
- Approvals bind to reviewed action contents. Changed actions and repeated
  execution require fresh approval. Incomplete provider streams are errors.
- Tests and vignettes use synthetic data and mocked provider responses.
  Examples and automated checks do not contact provider services. Optional
  analysis packages are used conditionally.
- Separate installed-package fixture checks verified background streaming,
  usage reporting, and staged code actions. Live verification succeeded for
  the official Codex and Copilot CLIs. OpenAI API verification was limited by
  account quota; Anthropic and Gemini were not live-tested without credentials.
- Provider integrations use official APIs or CLIs. CLI prompts are passed as
  literal arguments and credentials remain in child-process environments.
- Settings and history stay in session memory unless storage is explicitly
  configured. Automated and non-interactive sessions do not open the OS keyring.
- The analysis vignette documents supported classes and other feature limits.
