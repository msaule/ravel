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
