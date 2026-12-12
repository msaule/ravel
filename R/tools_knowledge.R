#' Remember an explicitly supplied analysis decision
#'
#' @param key Short decision identifier.
#' @param text Decision text. No model-generated memory is stored automatically.
#' @param root Project root used to isolate memory.
#' @return Current project decisions. Stored in session memory only.
#' @export
ravel_remember <- function(key, text, root = NULL) {
  stopifnot(
    is.character(key), length(key) == 1L, nzchar(key),
    is.character(text), length(text) == 1L
  )
  root <- ravel_normalize_path(root %||% ravel_project_root())
  state <- ravel_runtime_state()
  id <- ravel_hash_text(root)
  state$project_memory[[id]][[key]] <- list(
    text = text,
    recorded_at = format(Sys.time(), tz = "UTC")
  )
  ravel_set_runtime_state(state)
  ravel_log_event("memory_decision", list(key = key, text_hash = ravel_hash_text(text)))
  ravel_project_memory(root)
}

#' Read or forget project decisions
#'
#' @param root Project root.
#' @param forget Optional decision keys to remove.
#' @return Explicitly recorded decisions for this project.
#' @export
ravel_project_memory <- function(root = NULL, forget = character()) {
  root <- ravel_normalize_path(root %||% ravel_project_root())
  id <- ravel_hash_text(root)
  state <- ravel_runtime_state()
  if (length(forget)) {
    state$project_memory[[id]][forget] <- NULL
    ravel_set_runtime_state(state)
  }
  state$project_memory[[id]] %||% list()
}

#' Retrieve cited passages from local project documentation
#'
#' @param query Space-separated search words, matched literally and without case.
#' @param root Project root.
#' @param limit Maximum passages to return.
#' @return A data frame of relative paths, line numbers, and bounded excerpts.
#'   Reads at most 100 text documents of 128 KB each; honors .ravelignore.
#' @export
ravel_search_docs <- function(query, root = NULL, limit = 5L) {
  root <- ravel_normalize_path(root %||% ravel_project_root())
  stopifnot(
    is.character(query), length(query) == 1L, is.numeric(limit),
    length(limit) == 1L, !is.na(limit), limit > 0, limit <= 100
  )
  terms <- unique(strsplit(tolower(trimws(query)), "\\s+")[[1]])
  terms <- terms[nzchar(terms)]
  if (!length(terms)) cli::cli_abort("Supply search words.")
  files <- ravel_list_project_files(root, 1000L)
  files <- utils::head(files[grepl("\\.(md|qmd|Rmd|txt|Rd)$", files)], 100L)
  rows <- list()
  for (file in files) {
    path <- file.path(root, file)
    if (!ravel_path_is_within(path, root) || file.info(path)$size > 131072) next
    lines <- readLines(path, warn = FALSE)
    scores <- vapply(tolower(lines), function(line) {
      sum(vapply(terms, grepl, logical(1), x = line, fixed = TRUE))
    }, integer(1))
    for (i in which(scores > 0L)) {
      rows[[length(rows) + 1L]] <- data.frame(
        path = file, line = i, score = scores[i],
        excerpt = ravel_redact_text(ravel_trim_text(lines[i], 600L)),
        stringsAsFactors = FALSE
      )
    }
  }
  if (!length(rows)) {
    return(data.frame(path = character(), line = integer(),
                      score = integer(), excerpt = character()))
  }
  result <- do.call(rbind, rows)
  utils::head(result[order(-result$score, result$path, result$line), ], limit)
}
