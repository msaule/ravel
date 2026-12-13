## Resubmission

This is a resubmission of 0.2.0 after the Windows incoming check exposed
incompatible Git paths. The previous resubmission separated stderr but did not
fix absolute POSIX drive paths such as /d/temp/..., which native R cannot resolve
as D:/temp/.... Repository discovery now asks Git
for the relative path to the working-tree root and resolves it against R's
native input directory. It does not guess drive mappings or skip the test.

The failure was reproduced locally using a real MSYS2 Git binary: the previous
code returned a nonexistent root and no changed files; the fixed code returned
the native root, the unstaged file, and its diff. Regressions also inject the
POSIX path from the incoming log and check nested directories, the default
working directory, non-repositories, and bare repositories. The original
GIT_TRACE=1 test still runs. CI exercises both native and MSYS2 Git on Windows.

## Test environments

- Windows 11 x64, R 4.6.1: full `R CMD check --as-cran` on the submission tarball.
- Ubuntu 24.04 x64: R 4.2.3, R 4.5.3, R 4.6.2, and R-devel.
- macOS 15 Apple silicon and Intel: R 4.5.3 and R 4.6.2.
- Windows Server 2022 x64: R 4.6.2 and R-devel (2026-12-12 r91071).
- Official macOS builder, macOS 26.6 Apple M1, R 4.6.1: submission tarball.

CI runs `R CMD check --as-cran`, including PDF manuals, vignette rebuilds,
all suggested integrations, and package lint. The official macOS builder
reported no errors, warnings, or notes for the exact submission tarball.
That tarball also passed full local Windows checks with both Git for Windows
and MSYS2 Git, with no errors, warnings, or notes in either run.

## R CMD check results

0 errors | 0 warnings | 0 notes

The test suite passes 303 assertions on Linux and macOS. Windows passes
300 assertions and skips the directory-symlink test because R's junction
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
