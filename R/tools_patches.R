ravel_file_fingerprint <- function(path) {
  if (!file.exists(path)) {
    return(NULL)
  }
  digest::digest(file = path, algo = "sha256")
}

#' Stage selected line edits with stale-file detection
#'
#' @param path Existing UTF-8 text file within the project.
#' @param edits List of edits, each with one-based start and end lines and replacement text.
#'   An end value of start minus one inserts before start.
#' @param select Indices of edits to include in this action.
#' @return A staged action containing the original and proposed lines and a readable diff.
#' @export
ravel_stage_patch <- function(path, edits, select = seq_along(edits)) {
  path <- ravel_resolve_file_target(path)
  if (!file.exists(path) || dir.exists(path)) cli::cli_abort("Supply an existing text file.")
  old <- readLines(path, warn = FALSE, encoding = "UTF-8")
  if (!is.list(edits) || !length(select) || anyNA(select) ||
        any(select < 1L | select > length(edits)) || anyDuplicated(select)) {
    cli::cli_abort("Select valid edit indices.")
  }
  chosen <- edits[select]
  for (edit in chosen) {
    if (length(edit$start) != 1L || length(edit$end) != 1L ||
          !is.numeric(edit$start) || !is.numeric(edit$end) ||
          anyNA(c(edit$start, edit$end)) || any(!is.finite(c(edit$start, edit$end))) ||
          edit$start != as.integer(edit$start) || edit$end != as.integer(edit$end) ||
          edit$start < 1L || edit$start > length(old) + 1L ||
          edit$end < edit$start - 1L || edit$end > length(old) || !is.character(edit$text)) {
      cli::cli_abort("Invalid line edit.")
    }
  }
  chosen <- chosen[order(vapply(chosen, `[[`, numeric(1), "start"))]
  if (length(chosen) > 1L) {
    for (i in seq.int(2L, length(chosen))) {
      if (chosen[[i]]$start <= max(chosen[[i - 1L]]$end, chosen[[i - 1L]]$start)) {
        cli::cli_abort("Selected edits overlap.")
      }
    }
  }
  proposed <- old
  diff <- character()
  for (edit in rev(chosen)) {
    removed <- if (edit$end >= edit$start) old[seq.int(edit$start, edit$end)] else character()
    added <- if (length(edit$text)) {
      strsplit(paste(edit$text, collapse = "\n"), "\n",
        fixed = TRUE
      )[[1]]
    } else {
      character()
    }
    head <- if (edit$start > 1L) proposed[seq_len(edit$start - 1L)] else character()
    tail <- if (edit$end < length(proposed)) {
      proposed[seq.int(edit$end + 1L, length(proposed))]
    } else {
      character()
    }
    proposed <- c(head, added, tail)
    diff <- c(
      sprintf("@@ lines %d:%d @@", edit$start, edit$end),
      paste0("-", removed), paste0("+", added), diff
    )
  }
  ravel_new_action(
    "patch_file", paste("Patch", basename(path)),
    list(
      path = path, lines = proposed, text = paste(diff, collapse = "\n"),
      before_hash = ravel_file_fingerprint(path),
      safety = ravel_file_action_safety(path)
    )
  )
}

#' Stage undo of a Ravel-managed file change
#'
#' @param action_id ID of a completed file action in the current session.
#' @return An approval-gated undo action. Fails if the file has changed since that action.
#' @export
ravel_stage_undo <- function(action_id) {
  record <- ravel_runtime_state()$undo_records[[action_id]]
  if (is.null(record)) cli::cli_abort("No undo record for this action in the current session.")
  if (!identical(ravel_file_fingerprint(record$path), record$after_hash)) {
    cli::cli_abort("File has changed since this action; undo would overwrite newer work.")
  }
  ravel_new_action(
    "undo_file", paste("Undo", basename(record$path)),
    list(
      path = record$path, before_hash = record$after_hash,
      restore = record$before, existed = record$existed,
      text = paste("Restore file state preceding action", action_id),
      safety = ravel_file_action_safety(record$path)
    )
  )
}

ravel_apply_file_change <- function(action, allow_outside_project) {
  ravel_assert_file_allowed(action, allow_outside_project)
  path <- action$payload$path
  if (dir.exists(path)) cli::cli_abort("File actions cannot target a directory.")
  if ("before_hash" %in% names(action$payload) &&
        !identical(ravel_file_fingerprint(path), action$payload$before_hash)) {
    cli::cli_abort("File changed after preview; create and review a fresh action.")
  }
  existed <- file.exists(path)
  before <- if (existed) readBin(path, "raw", n = file.info(path)$size) else raw()
  if (action$type == "undo_file") {
    if (isTRUE(action$payload$existed)) {
      writeBin(action$payload$restore, path)
    } else if (file.exists(path)) {
      if (unlink(path) != 0L) cli::cli_abort("Could not remove the file during undo.")
    }
  } else if (action$type == "export_plot") {
    ravel_require_optional("ggplot2")
    dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
    ggplot2::ggsave(path,
      plot = action$payload$plot,
      width = action$payload$width, height = action$payload$height,
      units = "in", dpi = 150
    )
  } else if (action$type == "patch_file") {
    writeLines(action$payload$lines, path, useBytes = TRUE)
  } else {
    ravel_write_file_text(path, action$payload$text, append = action$type == "append_file")
  }
  state <- ravel_runtime_state()
  state$undo_records[[action$id]] <- list(
    path = path, before = before,
    existed = existed,
    after_hash = ravel_file_fingerprint(path)
  )
  ravel_set_runtime_state(state)
  list(success = TRUE, path = path, undo_id = action$id)
}
