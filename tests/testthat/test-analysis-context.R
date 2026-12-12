test_that("outgoing context masks credentials and omits excluded data", {
  reset_ravel_test_state()
  on.exit(reset_ravel_test_state(), add = TRUE)
  ravel_set_context_policy(excluded_columns = "secret", excluded_objects = "hidden")
  env <- new.env(parent = emptyenv())
  env$data <- data.frame(public = 1:2, secret = c("sensitive-a", "sensitive-b"))
  env$hidden <- "hidden object value"
  context <- ravel_collect_context(
    include_selection = FALSE, include_file = FALSE,
    include_console = FALSE, include_plot = FALSE,
    include_session = FALSE, include_project = FALSE,
    include_git = FALSE, envir = env
  )
  preview <- ravel_context_preview(context)
  expect_false(grepl("sensitive-a", preview, fixed = TRUE))
  expect_false(grepl("hidden object value", preview, fixed = TRUE))
  expect_equal(context$objects[[1]]$columns, "public")
  expect_null(context$objects[[1]]$preview)
  secret <- paste0("sk-", paste(rep("a", 30), collapse = ""))
  expect_false(grepl(secret, ravel_context_preview(list(console = secret)), fixed = TRUE))
})

test_that("project ignores apply to documentation and active documents", {
  reset_ravel_test_state()
  root <- tempfile("ravel-docs-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  writeLines(c("private.md", "private/"), file.path(root, ".ravelignore"))
  writeLines("outcome units: kilometers", file.path(root, "notes.md"))
  writeLines("outcome private data", file.path(root, "private.md"))
  passages <- ravel_search_docs("outcome units", root)
  expect_equal(passages$path, "notes.md")
  expect_equal(passages$line, 1)
  expect_equal(passages$score, 2)
  context <- ravel:::ravel_prepare_context(list(
    project = list(root = root),
    document = list(path = file.path(root, "private.md"), contents = "private data")
  ))
  expect_true(context$document$excluded)
})

test_that("project listing prunes build trees and honors limits before recursion", {
  root <- tempfile("ravel-list-")
  dir.create(file.path(root, "check", "nested"), recursive = TRUE)
  dir.create(file.path(root, "old.Rcheck"))
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  writeLines("private build content", file.path(root, "check", "nested", "hidden.R"))
  writeLines("private build content", file.path(root, "old.Rcheck", "hidden.R"))
  writeLines("analysis", file.path(root, "analysis.R"))
  expect_equal(ravel_list_project_files(root), "analysis.R")
  expect_length(ravel_list_project_files(root, limit = 0), 0)
})

test_that("project decisions remain isolated and can be forgotten", {
  reset_ravel_test_state()
  on.exit(reset_ravel_test_state(), add = TRUE)
  ravel_remember("outcome", "Distance in km", root = tempdir())
  expect_equal(ravel_project_memory(tempdir())$outcome$text, "Distance in km")
  expect_length(ravel_project_memory(file.path(tempdir(), "other")), 0)
  expect_length(ravel_project_memory(tempdir(), forget = "outcome"), 0)
})

test_that("static reproducibility checks do not execute project code", {
  root <- tempfile("ravel-repro-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  marker <- file.path(root, "executed.txt")
  writeLines(
    c(
      "read.csv('C:/private/data.csv')", "set.seed(42)",
      paste0("writeLines('bad', ", encodeString(marker, quote = '"'), ")")
    ),
    file.path(root, "analysis.R")
  )
  report <- ravel_reproducibility_check(root)
  expect_false(report$executed)
  expect_equal(report$files$analysis.R$absolute_path_lines[1], 1)
  expect_true(report$files$analysis.R$has_seed_call)
  expect_false(file.exists(marker))
})

test_that("targets metadata inspection does not source the pipeline definition", {
  skip_if_not_installed("targets")
  root <- tempfile("ravel-targets-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  callr::r(function(root) {
    setwd(root)
    writeLines("list(targets::tar_target(answer, 2L))", "_targets.R")
    targets::tar_make(callr_function = NULL, reporter = "silent")
  }, args = list(root = root), system_profile = FALSE, user_profile = FALSE)
  marker <- file.path(root, "sourced.txt")
  script <- file.path(root, "_targets.R")
  writeLines(paste0("writeLines('unexpected', ", encodeString(marker, quote = '"'), ")"), script)
  context <- ravel_targets_context(file.path(root, "_targets"))
  expect_true("answer" %in% context$metadata$name)
  expect_false(context$executed)
  expect_false(file.exists(marker))
  action <- ravel_stage_targets_inspection(script, file.path(root, "_targets"))
  expect_equal(action$status, "proposed")
  expect_match(action$payload$code, "tar_outdated", fixed = TRUE)
  expect_false(file.exists(marker))
})

test_that("result references require execution and detect changed inputs", {
  reset_ravel_test_state()
  on.exit(reset_ravel_test_state(), add = TRUE)
  expect_error(ravel_result_reference("missing"), "No successful recorded")
  action <- ravel_preview_code("x <- 2; x + 1")
  ravel_run_code(action, approve = TRUE)
  ref <- ravel_result_reference(action$id, "estimate", inputs = list(data = 1:3))
  expect_equal(ref$value, 3)
  expect_match(ref$inline, "local({", fixed = TRUE)
  check <- ravel_report_check(list(ref), inputs = list(data = 1:4))
  expect_equal(check$results[[1]]$status, "stale")
  expect_equal(ravel_report_check(list(ref))$results[[1]]$status, "unverified")
  expect_equal(
    ravel_report_check(list(ref), list(data = 1:3))$results[[1]]$status,
    "inputs_unchanged"
  )
})

test_that("plot context describes mappings and approved exports support undo", {
  skip_if_not_installed("ggplot2")
  reset_ravel_test_state()
  plot <- ggplot2::ggplot(mtcars, ggplot2::aes(wt, mpg)) +
    ggplot2::geom_point() +
    ggplot2::labs(x = "Weight", alt = "Fuel economy by weight")
  summary <- ravel_summarize_plot(plot)
  expect_equal(summary$layers[[1]]$geom, "GeomPoint")
  expect_equal(summary$labels$x, "Weight")
  expect_equal(summary$rows, nrow(mtcars))
  expect_false("data" %in% names(summary))
  root <- tempfile("ravel-plot-")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  local_mocked_bindings(ravel_project_root = function() root)
  path <- file.path(root, "plot.png")
  action <- ravel_stage_plot_export(plot, path, width = 3, height = 2)
  expect_error(ravel_apply_action(action), "not been approved")
  result <- ravel_apply_action(ravel_approve_action(action))
  expect_true(file.exists(path))
  image <- ravel_image_attachment(path)
  expect_equal(image$mime, "image/png")
  expect_true(nzchar(ravel:::ravel_image_data(image)))
  ravel_apply_action(ravel_approve_action(ravel_stage_undo(result$undo_id)))
  expect_false(file.exists(path))
})
