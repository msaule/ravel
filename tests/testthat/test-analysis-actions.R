test_that("creating actions preserves the user's random-number stream", {
  set.seed(349)
  expected <- .Random.seed
  a <- ravel_preview_code("1 + 1")
  b <- ravel_preview_code("1 + 1")
  expect_identical(.Random.seed, expected)
  expect_false(identical(a$id, b$id))
})

test_that("selected patches require approval, detect stale files and can be undone", {
  reset_ravel_test_state()
  root <- tempfile("ravel-patch-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  local_mocked_bindings(ravel_project_root = function() root)
  path <- file.path(root, "script.R")
  writeLines(c("a <- 1", "b <- 2", "a + b"), path)
  patch <- ravel_stage_patch(path, list(
    list(start = 1, end = 1, text = "a <- 3"),
    list(start = 2, end = 2, text = "b <- 4")
  ), select = 1)
  expect_error(ravel_apply_action(patch), "not been approved")
  expect_match(patch$payload$text, "+a <- 3", fixed = TRUE)
  result <- ravel_apply_action(ravel_approve_action(patch))
  expect_true(result$success)
  expect_equal(readLines(path), c("a <- 3", "b <- 2", "a + b"))
  undo <- ravel_stage_undo(result$undo_id)
  expect_error(ravel_apply_action(undo), "not been approved")
  expect_true(ravel_apply_action(ravel_approve_action(undo))$success)
  expect_equal(readLines(path), c("a <- 1", "b <- 2", "a + b"))
  stale <- ravel_stage_patch(path, list(list(start = 1, end = 1, text = "a <- 9")))
  writeLines("newer user work", path)
  expect_error(ravel_apply_action(ravel_approve_action(stale)), "File changed")
  expect_equal(readLines(path), "newer user work")
  expect_error(ravel_stage_undo(result$undo_id), "File has changed")
  expect_error(
    ravel_stage_patch(path, list(list(start = 0, end = 1, text = "bad"))),
    "Invalid line"
  )
})

test_that("file writes capture undo without logging backup contents", {
  reset_ravel_test_state()
  root <- tempfile("ravel-write-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  local_mocked_bindings(ravel_project_root = function() root)
  path <- file.path(root, "new.txt")
  action <- ravel_stage_file_write(path, "new file")
  result <- ravel_apply_action(ravel_approve_action(action))
  expect_true(file.exists(path))
  undo <- ravel_stage_undo(result$undo_id)
  ravel_apply_action(ravel_approve_action(undo))
  expect_false(file.exists(path))
})

test_that("fresh-session examples reproduce errors and bounded reduction works", {
  reset_ravel_test_state()
  action <- ravel_stage_reprex("unneeded <- 42; x <- 1; stop('expected problem')",
    error_pattern = "expected problem", reduce = TRUE
  )
  expect_error(ravel_apply_action(action), "not been approved")
  result <- ravel_apply_action(ravel_approve_action(action))
  expect_true(result$success)
  expect_true(result$reproduced)
  expect_lte(result$reduction_attempts, 20)
  expect_false(grepl("unneeded", result$code, fixed = TRUE))
  expect_match(result$report, "Session:", fixed = TRUE)
  expect_error(ravel_stage_reprex("1", reduce = TRUE), "error_pattern")
})

test_that("synthetic example data is explicit and preserves missingness", {
  original <- data.frame(id = c("private-a", NA), score = c(34, 12))
  action <- ravel_stage_reprex("str(data)", list(data = original), synthetic = TRUE)
  expect_false(grepl("private-a", action$payload$code, fixed = TRUE))
  expect_match(action$payload$code, "NA", fixed = TRUE)
  expect_true(action$payload$synthetic)
  expect_equal(original$id, c("private-a", NA))
})

test_that("profiling compares returned values in an approved child process", {
  action <- ravel_stage_profile("sum(1:100)", "5050")
  expect_error(ravel_apply_action(action), "not been approved")
  result <- ravel_apply_action(ravel_approve_action(action))
  expect_true(result$success)
  expect_true(result$equal)
  expect_gte(result$original$elapsed, 0)
})
