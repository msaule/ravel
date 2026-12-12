#' Configure outgoing context controls
#'
#' @param schema_only Omit sample values from object summaries.
#' @param excluded_columns Column names omitted from collected data frames.
#' @param excluded_objects Workspace object names omitted from context.
#' @param ignore Additional project-relative glob patterns. Also reads .ravelignore.
#' @param redact Mask common credential formats in outgoing text.
#' @return The policy, invisibly. Settings remain session-scoped unless storage is configured.
#' @export
ravel_set_context_policy <- function(schema_only = TRUE, excluded_columns = character(),
                                     excluded_objects = character(), ignore = character(),
                                     redact = TRUE) {
  policy <- list(
    schema_only = isTRUE(schema_only), excluded_columns = excluded_columns,
    excluded_objects = excluded_objects, ignore = ignore, redact = isTRUE(redact)
  )
  ravel_set_setting("context_policy", policy)
  invisible(policy)
}

ravel_context_policy <- function() {
  utils::modifyList(
    list(
      schema_only = TRUE, excluded_columns = character(),
      excluded_objects = character(), ignore = character(), redact = TRUE
    ),
    ravel_get_setting("context_policy", list())
  )
}

ravel_ignore_patterns <- function(root = ravel_project_root()) {
  path <- file.path(root, ".ravelignore")
  patterns <- c(
    ".env", ".env.*", ".Renviron", "*.pem", "*.key",
    ravel_context_policy()$ignore,
    if (file.exists(path)) readLines(path, warn = FALSE, n = 1000L)
  )
  patterns <- trimws(patterns)
  patterns[nzchar(patterns) & !startsWith(patterns, "#")]
}

ravel_path_ignored <- function(path, root = ravel_project_root()) {
  relative <- ravel_relative_path(path, root) %||% basename(path)
  patterns <- ravel_ignore_patterns(root)
  any(vapply(patterns, function(pattern) {
    pattern <- sub("/$", "", pattern)
    grepl(utils::glob2rx(pattern), relative) ||
      grepl(utils::glob2rx(pattern), basename(relative)) ||
      startsWith(relative, paste0(pattern, "/"))
  }, logical(1)))
}

ravel_redact_text <- function(text) {
  text <- gsub("(sk-[A-Za-z0-9_-]{12,}|gh[pousr]_[A-Za-z0-9_]{12,}|AIza[A-Za-z0-9_-]{20,})",
    "[credential masked]", text,
    perl = TRUE
  )
  gsub("(?im)((?:api[_-]?key|access[_-]?token|password|authorization)\\s*[:=]\\s*)[^\\r\\n]+",
    "\\1[credential masked]", text,
    perl = TRUE
  )
}

ravel_prepare_context <- function(context) {
  policy <- ravel_context_policy()
  root <- context$project$root %||% ravel_project_root()
  if (length(context$document$path) && ravel_path_ignored(context$document$path, root)) {
    context$document <- list(excluded = TRUE)
  }
  if (length(context$project$files)) {
    files <- context$project$files
    context$project$files <- files[!vapply(file.path(root, files), ravel_path_ignored,
                                     logical(1),
                                     root = root
                                   )]
  }
  if (length(context$objects)) {
    context$objects <- Filter(function(x) !x$name %in% policy$excluded_objects, context$objects)
    context$objects <- lapply(context$objects, function(x) {
      if (length(policy$excluded_columns) && x$kind %in% c("model", "ggplot", "lazy_table")) {
        return(list(
          name = x$name, kind = x$kind,
          excluded = "Omitted because column exclusions are active."
        ))
      }
      if (isTRUE(policy$schema_only) || length(policy$excluded_columns)) x$preview <- NULL
      if (length(x$columns)) {
        keep <- !x$columns %in% policy$excluded_columns
        x$columns <- x$columns[keep]
        if (length(x$column_types) == length(keep)) x$column_types <- x$column_types[keep]
        x$cols <- length(x$columns)
      }
      x
    })
  }
  if (length(context$images)) {
    context$images <- Filter(function(x) !ravel_path_ignored(x$path, root), context$images)
    if (length(context$images) > 4L) cli::cli_abort("Attach at most four images per request.")
  }
  if (length(context$git)) {
    for (name in c("workspace", "editor")) {
      git <- context$git[[name]]
      if (is.null(git)) next
      ignored <- vapply(git$changed_files %||% list(), function(x) {
        ravel_path_ignored(file.path(git$repo_root %||% root, x$path), git$repo_root %||% root)
      }, logical(1))
      if (any(ignored)) {
        git$changed_files <- git$changed_files[!ignored]
        git$staged_diff_excerpt <- git$unstaged_diff_excerpt <- NULL
      }
      if (length(git$focused_file$path) &&
            ravel_path_ignored(git$focused_file$path, git$repo_root %||% root)) {
        git$focused_file <- NULL
      }
      context$git[[name]] <- git
    }
  }
  if (isTRUE(policy$redact)) {
    scrub <- function(x) {
      if (is.character(x)) {
        return(ravel_redact_text(x))
      }
      if (is.list(x)) {
        return(lapply(x, scrub))
      }
      x
    }
    context <- scrub(context)
  }
  context$privacy <- list(
    schema_only = policy$schema_only,
    masking = policy$redact,
    note = "Masking is best-effort; review outgoing context before sending."
  )
  context
}

#' Preview the exact serialized context used in a provider prompt
#'
#' @param context Collected or explicitly supplied context.
#' @return A character string. Does not contact any provider.
#' @export
ravel_context_preview <- function(context = ravel_collect_context()) {
  context <- ravel_prepare_context(context)
  text <- ravel_format_context(context)
  if (length(context$images)) {
    text <- paste(text, "\nSelected images:", paste(vapply(context$images, function(x) {
      paste(x$path, x$mime, x$bytes, "bytes")
    }, character(1)), collapse = "\n"))
  }
  text
}
