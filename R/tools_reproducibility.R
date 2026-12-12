#' Inspect reproducibility risks without executing project files
#'
#' @param root Project root.
#' @param files Optional relative R or Quarto files. At most 100 files of 128 KB each.
#' @return Static findings and installed-versus-lockfile package versions.
#' @export
ravel_reproducibility_check <- function(root = NULL, files = NULL) {
  root <- ravel_normalize_path(root %||% ravel_project_root())
  files <- files %||% ravel_list_project_files(root, limit = 1000L)
  files <- utils::head(files[grepl("\\.(R|r|qmd|Rmd)$", files)], 100L)
  findings <- list()
  for (file in files) {
    path <- file.path(root, file)
    if (!ravel_path_is_within(path, root) || !file.exists(path) ||
          is.na(file.info(path)$size) || file.info(path)$size > 131072) {
      next
    }
    lines <- readLines(path, warn = FALSE)
    absolute <- grep("([A-Za-z]:[/\\\\]|['\"]/Users/|['\"]/home/)", lines)
    installs <- grep("(install.packages|pak::pak|renv::restore)\\s*\\(", lines)
    findings[[file]] <- list(
      absolute_path_lines = absolute, environment_change_lines = installs,
      has_seed_call = any(grepl("set.seed\\s*\\(", lines)),
      has_workspace_load = any(grepl("load\\s*\\(|readRDS\\s*\\(", lines))
    )
  }
  lock_path <- file.path(root, "renv.lock")
  packages <- list()
  if (file.exists(lock_path)) {
    lock <- tryCatch(jsonlite::read_json(lock_path), error = function(e) {
      cli::cli_abort("Cannot read renv.lock: {conditionMessage(e)}")
    })
    packages <- lapply(names(lock$Packages), function(name) {
      installed <- tryCatch(as.character(utils::packageVersion(name)), error = function(e) NA)
      expected <- lock$Packages[[name]]$Version
      list(
        package = name, locked = expected, installed = installed,
        matches = !is.na(installed) && identical(installed, expected)
      )
    })
  }
  list(
    root = root, has_lockfile = file.exists(lock_path), packages = packages,
    files = findings, executed = FALSE,
    limitations = paste(
      "Static indicators cannot prove reproducibility or detect all",
      "undeclared inputs. Verify with an approved clean-session run."
    )
  )
}

ravel_synthetic_frame <- function(x) {
  ravel_check_frame(x)
  x <- as.data.frame(x, optional = TRUE)
  for (name in names(x)) {
    col <- x[[name]]
    missing <- is.na(col)
    if (is.factor(col)) {
      values <- paste0("level_", as.integer(col))
      col <- factor(values,
        levels = paste0("level_", seq_len(nlevels(col))),
        ordered = is.ordered(col)
      )
    } else if (inherits(col, "Date")) {
      col <- as.Date("2000-01-01") + seq_along(col)
    } else if (is.logical(col)) {
      col <- rep(c(TRUE, FALSE), length.out = length(col))
    } else if (is.numeric(col)) {
      col <- seq_along(col)
    } else if (is.character(col)) {
      col <- paste0("value_", match(col, unique(col)))
    } else {
      cli::cli_abort("Synthetic examples support atomic columns, factors, and dates only.")
    }
    col[missing] <- NA
    x[[name]] <- col
  }
  x
}

#' Stage a reproducible example for a fresh R process
#'
#' @param code R code, reviewed before execution.
#' @param data Named list of local data frames explicitly included in the example.
#' @param synthetic Replace supplied data values with deterministic example values.
#'   This can change the error; it is not an anonymization guarantee.
#' @param error_pattern Optional literal error text expected from the example.
#' @param reduce Try removing top-level expressions while preserving error_pattern.
#'   Limited to 20 attempts and requires a nonempty error_pattern.
#' @param timeout Maximum seconds for the entire child process.
#' @return A staged action. Apply it only after reviewing its full code.
#' @export
ravel_stage_reprex <- function(code, data = list(), synthetic = FALSE,
                               error_pattern = NULL, reduce = FALSE, timeout = 30) {
  stopifnot(is.character(code), length(code) == 1L, is.list(data))
  if (length(data) && (is.null(names(data)) || any(!nzchar(names(data))) ||
                         anyDuplicated(names(data)))) {
    cli::cli_abort("Name all example data.")
  }
  if (reduce && (is.null(error_pattern) || !nzchar(error_pattern))) {
    cli::cli_abort("Reduction requires a nonempty expected error_pattern.")
  }
  prefix <- vapply(seq_along(data), function(i) {
    x <- if (synthetic) ravel_synthetic_frame(data[[i]]) else data[[i]]
    ravel_check_frame(x)
    paste0(
      "assign(", encodeString(names(data)[i], quote = '"'), ", ",
      paste(utils::capture.output(dput(x)), collapse = "\n"), ")"
    )
  }, character(1))
  full_code <- paste(c(prefix, code), collapse = "\n")
  parse(text = full_code)
  ravel_new_action(
    "clean_run", "Run example in a fresh R process",
    list(
      code = full_code, error_pattern = error_pattern,
      reduce = reduce, timeout = timeout, synthetic = synthetic,
      warning = "R code can access files and network; this is not an OS sandbox."
    )
  )
}

ravel_clean_run <- function(payload) {
  ravel_require_optional("callr")
  result <- callr::r(
    function(code, expected, reduce) {
      run <- function(text) {
        env <- new.env(parent = globalenv())
        warnings <- messages <- character()
        error <- NULL
        output <- utils::capture.output(tryCatch(withCallingHandlers(
          {
            for (expr in parse(text = text)) {
              value <- withVisible(eval(expr, envir = env))
              if (value$visible) print(value$value)
            }
          },
          warning = function(w) {
            warnings <<- c(warnings, conditionMessage(w))
            invokeRestart("muffleWarning")
          },
          message = function(m) {
            messages <<- c(messages, conditionMessage(m))
            invokeRestart("muffleMessage")
          }
        ), error = function(e) error <<- conditionMessage(e)))
        list(
          output = output, error = error, warnings = warnings, messages = messages,
          reproduced = !is.null(expected) && !is.null(error) &&
            grepl(expected, error, fixed = TRUE)
        )
      }
      result <- run(code)
      attempts <- 0L
      if (reduce && isTRUE(result$reproduced)) {
        expressions <- vapply(as.list(parse(text = code)), function(x) {
          paste(deparse(x), collapse = "\n")
        }, character(1))
        i <- 1L
        while (length(expressions) > 1L && i <= length(expressions) && attempts < 20L) {
          candidate <- paste(expressions[-i], collapse = "\n")
          trial <- run(candidate)
          attempts <- attempts + 1L
          if (isTRUE(trial$reproduced)) {
            expressions <- expressions[-i]
            result <- trial
          } else {
            i <- i + 1L
          }
        }
        code <- paste(expressions, collapse = "\n")
      }
      result$code <- code
      result$reduction_attempts <- attempts
      result$session <- utils::capture.output(utils::sessionInfo())
      result
    },
    args = list(
      code = payload$code, expected = payload$error_pattern,
      reduce = isTRUE(payload$reduce)
    ), timeout = payload$timeout,
    system_profile = FALSE, user_profile = FALSE
  )
  result$success <- if (is.null(payload$error_pattern)) is.null(result$error) else result$reproduced
  result$report <- paste(c(
    "```r", result$code, "```", "", result$output,
    if (!is.null(result$error)) paste("Error:", result$error),
    "", "Session:", result$session
  ), collapse = "\n")
  result
}

#' Read targets error and dependency metadata
#'
#' @param store Path to an existing targets store.
#' @return Recorded target errors, warnings, and progress metadata. Does not source _targets.R.
#' @export
ravel_targets_context <- function(store = "_targets") {
  ravel_require_optional("targets")
  if (!dir.exists(store)) cli::cli_abort("No targets store exists at {.path {store}}.")
  metadata <- targets::tar_meta(store = store, complete_only = FALSE)
  keep <- intersect(
    c("name", "type", "error", "warnings", "seconds", "bytes", "depend"),
    names(metadata)
  )
  list(
    metadata = as.data.frame(metadata[keep]), executed = FALSE,
    note = paste(
      "Recorded metadata only. Current outdated status requires evaluating",
      "the pipeline definition; review tar_outdated() before running it."
    )
  )
}

#' Stage inspection of current targets dependencies and outdated targets
#'
#' @param script Path to a reviewed targets script.
#' @param store Existing targets store path.
#' @return A staged code action. Unlike metadata inspection, this sources the pipeline
#'   definition after approval; arbitrary script side effects remain possible.
#' @export
ravel_stage_targets_inspection <- function(script = "_targets.R", store = "_targets") {
  quote <- function(x) encodeString(ravel_normalize_path(x), quote = '"')
  code <- paste0(
    "list(manifest = targets::tar_manifest(script = ", quote(script), "),\n",
    "     outdated = targets::tar_outdated(script = ", quote(script),
    ", store = ", quote(store), "))"
  )
  ravel_preview_code(code, label = "Inspect reviewed targets pipeline definition")
}

#' Stage profiling and optional output comparison in a fresh R process
#'
#' @param code Self-contained R code to profile.
#' @param alternative Optional self-contained replacement code.
#' @param tolerance Numeric tolerance for all.equal on final returned values.
#' @param timeout Maximum seconds for the child process.
#' @return A staged action. Profiling executes code only after approval.
#' @export
ravel_stage_profile <- function(code, alternative = NULL, tolerance = 1e-8, timeout = 30) {
  parse(text = code)
  if (!is.null(alternative)) parse(text = alternative)
  ravel_new_action(
    "profile_code", "Profile reviewed code in a fresh R process",
    list(
      code = code, alternative = alternative,
      tolerance = tolerance, timeout = timeout
    )
  )
}

ravel_profile_run <- function(payload) {
  ravel_require_optional("callr")
  callr::r(
    function(payload) {
      run <- function(code) {
        path <- tempfile(fileext = ".out")
        on.exit(unlink(path), add = TRUE)
        utils::Rprof(path, interval = 0.01)
        on.exit(utils::Rprof(NULL), add = TRUE)
        elapsed <- system.time(value <- eval(parse(text = code), new.env(parent = globalenv())))
        utils::Rprof(NULL)
        profile <- tryCatch(utils::summaryRprof(path)$by.total, error = function(e) NULL)
        list(
          value = value, elapsed = unname(elapsed[["elapsed"]]),
          profile = utils::head(profile, 20L)
        )
      }
      original <- run(payload$code)
      replacement <- if (!is.null(payload$alternative)) run(payload$alternative)
      equal <- if (!is.null(replacement)) {
        all.equal(original$value, replacement$value, tolerance = payload$tolerance)
      }
      original$value <- NULL
      if (!is.null(replacement)) replacement$value <- NULL
      list(
        success = TRUE, original = original, alternative = replacement,
        equal = equal, tolerance = payload$tolerance,
        note = "Single-run timings; equality checks final values, not file or network effects."
      )
    },
    args = list(payload = payload), timeout = payload$timeout,
    system_profile = FALSE, user_profile = FALSE
  )
}
