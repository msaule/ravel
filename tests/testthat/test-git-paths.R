test_that("Git context keeps native paths when Git reports a POSIX drive path", {
  skip_if_not(nzchar(Sys.which("git")))
  root <- tempfile("ravel git paths ")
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
  nested <- file.path(root, "nested folder", "analysis")
  dir.create(nested, recursive = TRUE)

  native_run <- processx::run
  local_mocked_bindings(run = function(command, args, ...) {
    result <- native_run(command, args, ...)
    if (identical(command, "git") && "--show-toplevel" %in% args && result$status == 0L) {
      # Reproduce the incompatible absolute path seen in CRAN's Windows check.
      result$stdout <- paste0("/d/temp/2026_12_13_09_30_16_21719/RtmpOYpJh6/",
                              "ravel git context 114e585d4418d5\n")
    }
    result
  }, .package = "processx")

  expected_root <- normalizePath(root, winslash = "/")
  expect_identical(ravel:::ravel_git_repo_root(root), expected_root)
  expect_identical(ravel:::ravel_git_repo_root(nested), expected_root)
  previous <- setwd(nested)
  on.exit(setwd(previous), add = TRUE, after = FALSE)
  expect_identical(ravel:::ravel_git_repo_root(), expected_root)
  context <- ravel:::ravel_git_context(nested, focus_path = path)
  expect_identical(context$repo_root, expected_root)
  expect_identical(vapply(context$changed_files, `[[`, character(1), "state"), "unstaged")
  expect_identical(context$focused_file$relative_path, "data file.txt")
  expect_match(context$unstaged_diff_excerpt, "after", fixed = TRUE)
})

test_that("Git roots are absent outside working trees", {
  skip_if_not(nzchar(Sys.which("git")))
  root <- tempfile("ravel no working tree ")
  dir.create(root)
  on.exit(unlink(root, recursive = TRUE), add = TRUE)
  expect_null(ravel:::ravel_git_repo_root(root))
  expect_true(ravel:::ravel_git_run(c("init", "--bare"), root = root)$ok)
  expect_null(ravel:::ravel_git_repo_root(root))
})
