ravel_emit_chunk <- function(text) {
  callback <- getOption("ravel.on_chunk")
  if (is.function(callback) && nzchar(text)) callback(text)
  invisible(NULL)
}

ravel_stream_request <- function(req, format) {
  buffer <- raw()
  content <- ""
  final <- list()
  consume <- function(line) {
    line <- trimws(line)
    if (startsWith(line, "data:")) line <- trimws(substring(line, 6L))
    if (!nzchar(line) || line == "[DONE]" || !startsWith(line, "{")) {
      return(invisible(NULL))
    }
    event <- jsonlite::fromJSON(line, simplifyVector = FALSE)
    chunk <- ""
    if (format == "ollama") {
      chunk <- event$message$content %||% ""
      if (isTRUE(event$done)) final <<- event
    } else if (format == "anthropic") {
      chunk <- event$delta$text %||% ""
      if (identical(event$type, "message_start")) final <<- event$message
      if (identical(event$type, "message_delta")) {
        final$usage <<- utils::modifyList(final$usage %||% list(), event$usage %||% list())
      }
    } else if (format == "openai_responses") {
      if (identical(event$type, "response.output_text.delta")) chunk <- event$delta %||% ""
      if (identical(event$type, "response.completed")) final <<- event$response
      if (identical(event$type, "response.failed")) {
        detail <- event$response$error$message %||% "unknown error"
        cli::cli_abort("Provider stream failed: {detail}")
      }
    } else if (format == "openai_chat") {
      if (length(event$choices)) chunk <- event$choices[[1]]$delta$content %||% ""
      if (length(event$usage)) final$usage <<- event$usage
      if (length(event$model)) final$model <<- event$model
    }
    if (length(event$error)) cli::cli_abort("Provider stream returned an error.")
    content <<- paste0(content, chunk)
    ravel_emit_chunk(chunk)
    invisible(NULL)
  }
  callback <- function(raw) {
    buffer <<- c(buffer, raw)
    while (any(buffer == as.raw(10L))) {
      position <- which(buffer == as.raw(10L))[1L]
      consume(rawToChar(buffer[seq_len(position - 1L)]))
      buffer <<- if (position < length(buffer)) {
        buffer[seq.int(position + 1L, length(buffer))]
      } else {
        raw()
      }
    }
    if (length(buffer) > 1024^2) cli::cli_abort("Provider stream event exceeds 1 MB.")
    TRUE
  }
  httr2::req_perform_stream(req, callback,
    timeout_sec = ravel_get_setting("request_timeout", 120)
  )
  if (length(buffer)) consume(rawToChar(buffer))
  if (format == "ollama") final$message <- list(content = content)
  if (format == "anthropic") final$content <- list(list(type = "text", text = content))
  if (format == "openai_chat") final$choices <- list(list(message = list(content = content)))
  if (format == "openai_responses" && !length(final)) {
    cli::cli_abort("Provider stream ended without a completed response.")
  }
  final
}

#' Start a cancellable background chat request
#'
#' @param prompt User prompt.
#' @param provider Provider name.
#' @param model Model identifier.
#' @param context Reviewed outgoing context snapshot.
#' @param history Prior messages.
#' @return A session-scoped job. Use ravel_poll_chat or ravel_cancel_chat.
#'   Requires the installed package in the child process. No code action is applied.
#' @export
ravel_start_chat <- function(prompt, provider = NULL, model = NULL,
                             context = ravel_collect_context(), history = list()) {
  provider <- provider %||% ravel_get_setting("default_provider", "openai")
  model <- model %||% ravel_get_provider(provider)$default_model
  settings <- ravel_read_settings()
  context <- ravel_prepare_chat_context(prompt, context)
  ravel_assert_budget(provider, model, prompt, context, history, settings)
  secrets <- if (provider %in% c("openai", "anthropic", "gemini")) {
    list(
      api_key = ravel_get_secret(provider, "api_key"),
      token = ravel_get_secret(provider, "token")
    )
  } else {
    list()
  }
  job <- new.env(parent = emptyenv())
  job$text <- ""
  job$state <- "running"
  job$started_at <- Sys.time()
  job$timeout <- ravel_get_setting("request_timeout", 120)
  job$history <- history
  job$prompt <- prompt
  job$process <- callr::r_bg(
    ravel_chat_worker,
    args = list(
      prompt = prompt, provider = provider, model = model, context = context,
      history = history, settings = settings, secrets = secrets
    ),
    libpath = .libPaths(), system_profile = FALSE, user_profile = FALSE,
    supervise = TRUE, stdout = "|", stderr = "|"
  )
  class(job) <- "ravel_chat_job"
  job
}

ravel_chat_worker <- function(prompt, provider, model, context, history, settings, secrets) {
  loadNamespace("ravel")
  options(
    ravel.keyring_enabled = FALSE,
    ravel.on_chunk = function(text) {
      cat("RAVEL_CHUNK:", jsonlite::toJSON(text, auto_unbox = TRUE), "\n", sep = "")
      utils::flush.console()
    }
  )
  for (key in names(settings)) ravel::ravel_set_setting(key, settings[[key]])
  if (length(secrets$api_key)) {
    ravel::ravel_set_api_key(provider, secrets$api_key, persist = FALSE)
  }
  if (provider == "gemini" && length(secrets$token)) {
    ravel::ravel_set_bearer_token(provider, secrets$token, persist = FALSE)
  }
  ravel::ravel_chat_turn(prompt, provider, model, context, history)
}

#' Read progress or cancel a background chat
#'
#' @param job A job returned by ravel_start_chat.
#' @return Poll returns state, partial text, and a final result or error.
#'   Cancellation terminates the local worker and its children; provider billing may already occur.
#' @export
ravel_poll_chat <- function(job) {
  if (!inherits(job, "ravel_chat_job")) cli::cli_abort("Supply a Ravel chat job.")
  if (job$state == "running" && !is.null(job$started_at) &&
        as.numeric(difftime(Sys.time(), job$started_at, units = "secs")) > job$timeout) {
    ravel_cancel_chat(job)
    job$state <- "failed"
    job$error <- "Request timed out; local worker terminated."
  }
  job$process$read_error_lines()
  lines <- job$process$read_output_lines()
  chunks <- lines[startsWith(lines, "RAVEL_CHUNK:")]
  for (chunk in chunks) {
    value <- jsonlite::fromJSON(substring(chunk, nchar("RAVEL_CHUNK:") + 1L))
    job$text <- paste0(job$text, value)
  }
  if (job$state == "running" && !job$process$is_alive()) {
    result <- tryCatch(job$process$get_result(), error = function(e) e)
    if (inherits(result, "error")) {
      job$state <- "failed"
      job$error <- conditionMessage(result)
    } else {
      job$state <- "completed"
      job$result <- result
      job$text <- result$message$content %||% job$text
      ravel_append_chat_history(job$history, list(
        list(role = "user", content = job$prompt),
        result$message
      ))
      for (action in result$actions) ravel_stage_action(action)
      ravel_log_chat_turn(
        result$message$provider, result$message$model,
        job$prompt, result$message$content
      )
    }
  }
  list(state = job$state, text = job$text, result = job$result, error = job$error)
}

#' @rdname ravel_poll_chat
#' @export
ravel_cancel_chat <- function(job) {
  if (!inherits(job, "ravel_chat_job")) cli::cli_abort("Supply a Ravel chat job.")
  if (job$state == "running") {
    job$process$kill_tree()
    job$state <- "cancelled"
    ravel_log_event("chat_cancelled", list(prompt_hash = ravel_hash_text(job$prompt)))
  }
  invisible(job$state)
}
