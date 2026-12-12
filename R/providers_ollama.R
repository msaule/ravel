ravel_ollama_url <- function() {
  url <- sub("/$", "", ravel_get_setting("ollama_url", "http://127.0.0.1:11434"))
  # First version accepts only loopback HTTP; remote and cloud routes are explicit exclusions.
  if (!grepl("^http://(127\\.0\\.0\\.1|localhost|\\[::1\\])(:[0-9]+)?$", url)) {
    cli::cli_abort("Ollama URL must be a loopback HTTP address.")
  }
  url
}

ravel_ollama_model <- function(model) {
  if (!is.character(model) || length(model) != 1L || !nzchar(model) ||
        grepl("cloud|https?://", model, ignore.case = TRUE)) {
    cli::cli_abort("Select a local Ollama model; cloud model identifiers are blocked.")
  }
  model
}

ravel_ollama_request <- function(endpoint) {
  httr2::request(paste0(ravel_ollama_url(), endpoint)) |>
    httr2::req_timeout(120)
}

ravel_ollama_chat <- function(messages, context, model, settings) {
  model <- ravel_ollama_model(model)
  # Refuse models whose server metadata indicates a remote route.
  metadata <- ravel_perform_request(
    ravel_ollama_request("/api/show") |>
      httr2::req_body_json(list(model = model)), "Ollama"
  )
  info <- httr2::resp_body_json(metadata, simplifyVector = FALSE)
  if (length(info$remote_host) || length(info$remote_model)) {
    cli::cli_abort("This Ollama model routes to a remote service; select a local model.")
  }
  normalized <- ravel_normalize_messages(messages, context)
  if (length(context$images)) {
    if (!"vision" %in% unlist(info$capabilities)) {
      cli::cli_abort("This local model does not report vision support.")
    }
    normalized[[length(normalized)]]$images <- lapply(context$images, ravel_image_data)
  }
  stream <- is.function(getOption("ravel.on_chunk"))
  body <- list(model = model, messages = normalized, stream = stream)
  body$options <- list(num_predict = settings$max_output_tokens %||% 1500L)
  req <- ravel_ollama_request("/api/chat") |> httr2::req_body_json(body)
  parsed <- if (stream) {
    ravel_stream_request(req, "ollama")
  } else {
    httr2::resp_body_json(ravel_perform_request(req, "Ollama"), simplifyVector = FALSE)
  }
  list(
    provider = "ollama", model = parsed$model %||% model,
    content = parsed$message$content %||% "", raw = parsed,
    usage = list(
      input_tokens = parsed$prompt_eval_count,
      output_tokens = parsed$eval_count
    )
  )
}

ravel_provider_ollama <- function() {
  model <- ravel_get_setting("ollama_model", "")
  ravel_new_provider(
    name = "ollama", label = "Ollama (local)", auth_modes = "local",
    default_model = model, models = model,
    capabilities = list(
      code_generation = TRUE, stats_reasoning = TRUE,
      local = TRUE, streaming = TRUE, remote_mcp = FALSE
    ),
    is_available = function() nzchar(ravel_get_setting("ollama_model", "")),
    auth_status = function() ravel_auth_status("ollama"), chat = ravel_ollama_chat
  )
}

#' Discover a local Ollama model's capabilities
#'
#' @param model Local model name. Defaults to the ollama_model setting.
#' @return Server-reported model capabilities, endpoint, and verification timestamp.
#'   Contacts the configured loopback server only when called explicitly.
#' @export
ravel_discover_local_model <- function(model = NULL) {
  model <- ravel_ollama_model(model %||% ravel_get_setting("ollama_model", ""))
  req <- ravel_ollama_request("/api/show") |>
    httr2::req_body_json(list(model = model)) |>
    httr2::req_timeout(5)
  parsed <- httr2::resp_body_json(ravel_perform_request(req, "Ollama"), simplifyVector = FALSE)
  if (length(parsed$remote_host) || length(parsed$remote_model)) {
    cli::cli_abort("This model reports remote routing and cannot be used as a local model.")
  }
  list(
    model = model, capabilities = unlist(parsed$capabilities),
    endpoint = ravel_ollama_url(), verified_at = format(Sys.time(), tz = "UTC"),
    note = "For server-wide offline operation, also disable Ollama cloud features."
  )
}
