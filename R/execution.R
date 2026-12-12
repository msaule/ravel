ravel_capture_eval <- function(code, envir = NULL) {
  envir <- envir %||% ravel_execution_environment()
  warnings <- character()
  messages <- character()
  value <- NULL
  error_text <- NULL

  output <- utils::capture.output(
    tryCatch(
      withCallingHandlers(
        {
          exprs <- parse(text = code)
          for (expr in exprs) {
            result <- withVisible(eval(expr, envir = envir))
            value <- result$value
            if (result$visible) {
              print(result$value)
            }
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
      ),
      error = function(e) {
        error_text <<- conditionMessage(e)
        NULL
      }
    )
  )

  list(
    success = is.null(error_text),
    output = output,
    warnings = warnings,
    messages = messages,
    value = value,
    error = error_text
  )
}

#' Execute a staged action
#'
#' @param action A `ravel_action`.
#' @param approve Whether to override and treat the action as approved.
#' @param envir Evaluation environment for code execution. When `NULL`,
#'   Ravel uses a dedicated session-scoped environment that inherits from
#'   `globalenv()` for reads without writing into `.GlobalEnv` by default.
#' @param allow_outside_project Whether approved file actions may write outside
#'   the detected project root. The default is `FALSE`.
#'
#' @return A structured result list.
#' @export
ravel_apply_action <- function(action,
                               approve = FALSE,
                               envir = NULL,
                               allow_outside_project = FALSE) {
  if (!inherits(action, "ravel_action")) {
    cli::cli_abort("`action` must inherit from `ravel_action`.")
  }

  is_mcp_approval <- identical(action$type, "mcp_approval")
  approved_or_rejected <- if (is_mcp_approval) {
    action$status %in% c("approved", "rejected")
  } else {
    identical(action$status, "approved")
  }
  if (!approve && !approved_or_rejected) {
    cli::cli_abort(c(
      "Action has not been approved.",
      "i" = if (is_mcp_approval) {
        paste(
          "Use {.fun ravel_approve_action} or {.fun ravel_reject_action}",
          "before responding to the MCP server."
        )
      } else {
        "Use {.fun ravel_approve_action} or set `approve = TRUE`."
      }
    ))
  }
  if (!approve) {
    reviewed <- ravel_runtime_state()$pending_actions[[action$id]]
    if (is.null(reviewed) || !identical(reviewed$status, action$status) ||
          !identical(reviewed$review_hash, ravel_action_review_hash(action))) {
      cli::cli_abort("Action changed or was already resolved; review and approve it again.")
    }
  }

  mcp_approved <- is_mcp_approval && (isTRUE(approve) || identical(action$status, "approved"))
  action$status <- "running"
  ravel_stage_action(action)

  result <- tryCatch(switch(action$type,
    run_code = ravel_capture_eval(action$payload$code, envir = envir),
    write_file = ravel_apply_file_change(action, allow_outside_project),
    append_file = ravel_apply_file_change(action, allow_outside_project),
    patch_file = ravel_apply_file_change(action, allow_outside_project),
    undo_file = ravel_apply_file_change(action, allow_outside_project),
    export_plot = ravel_apply_file_change(action, allow_outside_project),
    clean_run = ravel_clean_run(action$payload),
    profile_code = ravel_profile_run(action$payload),
    draft_quarto = {
      list(success = TRUE, text = action$payload$text)
    },
    mcp_approval = ravel_openai_mcp_continue(
      action,
      approve = mcp_approved
    ),
    cli::cli_abort("Unsupported action type: {.val {action$type}}.")
  ), error = function(e) {
    action$status <- "failed"
    ravel_stage_action(action)
    ravel_log_action(action, list(success = FALSE, error = conditionMessage(e)))
    stop(e)
  })

  action$status <- if (isTRUE(result$success)) "completed" else "failed"
  ravel_stage_action(action)
  if (isTRUE(result$success) && identical(action$type, "run_code")) {
    state <- ravel_runtime_state()
    state$execution_results[[action$id]] <- list(
      value = result$value, code = action$payload$code,
      executed_at = format(Sys.time(), tz = "UTC", usetz = TRUE)
    )
    ravel_set_runtime_state(state)
  }

  if (!is.null(result$output)) {
    ravel_console_append(c(result$output, result$messages, result$warnings, result$error))
  }
  log_outcome <- result
  if (is_mcp_approval) {
    provider_response <- result$provider_response %||% list()
    log_outcome <- list(
      success = isTRUE(result$success),
      mcp = result$mcp %||% list(),
      response_hash = ravel_hash_text(provider_response$content %||% ""),
      response_preview = ravel_trim_text(provider_response$content %||% "", 500L),
      follow_up_approval_count = length(provider_response$actions %||% list())
    )
  }
  ravel_log_action(action, outcome = log_outcome)
  result
}

#' Run R code with explicit approval semantics
#'
#' @param action Either a `ravel_action` or a character string of R code.
#' @param approve Whether to approve and run immediately.
#' @param envir Evaluation environment. When `NULL`, code runs in Ravel's
#'   dedicated session-scoped execution environment instead of `.GlobalEnv`.
#' @param allow_outside_project Whether approved file actions may write outside
#'   the detected project root. Ignored for character R code.
#'
#' @return A structured result list.
#' @export
ravel_run_code <- function(action,
                           approve = FALSE,
                           envir = NULL,
                           allow_outside_project = FALSE) {
  if (is.character(action)) {
    action <- ravel_preview_code(action)
  }
  ravel_apply_action(
    action,
    approve = approve,
    envir = envir,
    allow_outside_project = allow_outside_project
  )
}
