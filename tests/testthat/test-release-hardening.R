test_that("reviewed actions cannot change or run twice without fresh approval", {
  reset_ravel_test_state()
  env <- new.env(parent = baseenv())
  env$count <- 0
  action <- ravel_approve_action(ravel_preview_code("count <- count + 1"))
  changed <- action
  changed$payload$code <- "count <- 999"
  expect_error(ravel_apply_action(changed, envir = env), "changed|review", ignore.case = TRUE)
  expect_equal(env$count, 0)
  expect_true(ravel_apply_action(action, envir = env)$success)
  expect_error(ravel_apply_action(action, envir = env), "resolved|review", ignore.case = TRUE)
  expect_equal(env$count, 1)
  expect_true(ravel_apply_action(ravel_approve_action(action), envir = env)$success)
  expect_equal(env$count, 2)
})

test_that("incomplete provider streams never become successful replies", {
  local_mocked_bindings(req_perform_stream = function(req, callback, ...) {
    callback(charToRaw('{"message":{"content":"partial code"},"done":false}\n'))
    invisible(NULL)
  }, .package = "httr2")
  expect_error(ravel:::ravel_stream_request(httr2::request("https://example.invalid"), "ollama"),
               "completed|incomplete", ignore.case = TRUE)
})

test_that("stream text can split inside a UTF-8 character", {
  text <- enc2utf8(paste0('{"message":{"content":"', intToUtf8(233),
                          '"},"done":true}\n'))
  bytes <- charToRaw(text)
  local_mocked_bindings(req_perform_stream = function(req, callback, ...) {
    for (i in seq_along(bytes)) callback(bytes[i])
    invisible(NULL)
  }, .package = "httr2")
  result <- ravel:::ravel_stream_request(httr2::request("https://example.invalid"), "ollama")
  expect_equal(result$message$content, intToUtf8(233))
})

test_that("new files resolve parent symlinks before enforcing the project boundary", {
  skip_on_os("windows") # R creates junctions whose unlink behavior varies by Windows build.
  root <- tempfile("ravel-symlink-root-")
  outside <- tempfile("ravel-symlink-outside-")
  dir.create(root)
  dir.create(outside)
  link <- file.path(root, "linked")
  linked <- suppressWarnings(file.symlink(outside, link))
  if (!isTRUE(linked)) {
    unlink(c(root, outside), recursive = TRUE)
    skip("Directory symlinks are unavailable on this host")
  }
  on.exit({
    unlink(link)
    unlink(c(root, outside), recursive = TRUE)
  }, add = TRUE)
  local_mocked_bindings(ravel_project_root = function() root)
  action <- ravel_stage_file_write(file.path(link, "new.txt"), "outside data")
  expect_false(action$payload$safety$within_project)
  expect_error(ravel_apply_action(ravel_approve_action(action)), "outside")
  expect_false(file.exists(file.path(outside, "new.txt")))
})

test_that("CLI replies without structured usage remain usable", {
  result <- ravel_usage_summary(list(raw = c("reply", "diagnostic")), "copilot", "copilot-cli")
  expect_identical(result$source, "unavailable")
  expect_null(result$input_tokens)
})

test_that("Git context handles spaces and stderr diagnostics without losing changes", {
  skip_if_not(nzchar(Sys.which("git")))
  previous_trace <- Sys.getenv("GIT_TRACE", unset = NA_character_)
  on.exit({
    if (is.na(previous_trace)) Sys.unsetenv("GIT_TRACE") else Sys.setenv(GIT_TRACE = previous_trace)
  }, add = TRUE)
  Sys.setenv(GIT_TRACE = "1")
  root <- tempfile("ravel git context ")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  run <- function(args) ravel:::ravel_git_run(args, root = root)
  expect_true(run("init")$ok)
  path <- file.path(root, "data file.txt")
  writeLines("before", path)
  expect_true(run(c("add", "."))$ok)
  expect_true(run(c("-c", "user.name=Ravel", "-c", "user.email=test@example.invalid",
                    "commit", "-m", "fixture"))$ok)
  writeLines("after", path)
  result <- run(c("rev-parse", "--show-toplevel"))
  expect_match(paste(result$stderr, collapse = "\n"), "trace:")
  expect_equal(ravel:::ravel_git_repo_root(root), normalizePath(root, winslash = "/"))
  context <- ravel:::ravel_git_context(root)
  expect_length(context$changed_files, 1L)
  expect_identical(context$changed_files[[1]]$state, "unstaged")
  expect_match(context$unstaged_diff_excerpt, "after", fixed = TRUE)
})

test_that("Git command failures retain diagnostics without emitting R warnings", {
  skip_if_not(nzchar(Sys.which("git")))
  result <- ravel:::ravel_git_run("ravel-not-a-command", root = tempdir())
  expect_false(result$ok)
  expect_length(result$output, 0L)
  expect_gt(length(result$stderr), 0L)
})

test_that("Copilot prompts are literal process arguments and tokens stay in the child", {
  reset_ravel_test_state()
  previous <- Sys.getenv("GH_TOKEN", unset = NA_character_)
  on.exit({
    if (is.na(previous)) Sys.unsetenv("GH_TOKEN") else Sys.setenv(GH_TOKEN = previous)
  }, add = TRUE)
  Sys.unsetenv("GH_TOKEN")
  captured <- new.env(parent = emptyenv())
  local_mocked_bindings(run = function(command, args, env, ...) {
    captured$args <- args
    captured$env <- env
    captured$options <- list(...)
    list(stdout = "reply", stderr = "", status = 0L)
  }, .package = "processx")
  prompt <- "Explain `x`; $(echo example) & more\nwith quotes: ' and \""
  result <- ravel:::ravel_copilot_run("copilot", prompt, token = "test-token")
  expect_identical(captured$args[[2]], prompt)
  expect_identical(captured$env[["GH_TOKEN"]], "test-token")
  expect_identical(Sys.getenv("GH_TOKEN", unset = ""), "")
  expect_false(any(grepl("test-token", captured$args, fixed = TRUE)))
  expect_true(is.finite(captured$options$timeout))
  expect_identical(attr(result, "status"), 0L)
})
