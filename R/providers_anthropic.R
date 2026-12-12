ravel_anthropic_models <- function() {
  c(
    "claude-sonnet-5",
    "claude-opus-5",
    "claude-fable-5",
    "claude-haiku-4-5-20251001",
    "claude-opus-4-8"
  )
}

ravel_anthropic_chat <- function(messages, context, model, settings) {
  api_key <- ravel_get_secret("anthropic", "api_key")
  if (is.null(api_key)) {
    cli::cli_abort(c(
      "Anthropic API key not configured.",
      "i" = "Use {.fun ravel_set_api_key} or set {.envvar ANTHROPIC_API_KEY}."
    ))
  }

  normalized <- ravel_normalize_messages(messages, context)
  system_prompt <- normalized[[1]]$content
  content_messages <- normalized[-1]
  if (length(context$images)) {
    last <- length(content_messages)
    content_messages[[last]]$images <- lapply(context$images, function(image) {
      list(type = "image", source = list(
        type = "base64", media_type = image$mime,
        data = ravel_image_data(image)
      ))
    })
  }
  streaming <- is.function(getOption("ravel.on_chunk"))

  req <- httr2::request("https://api.anthropic.com/v1/messages") |>
    httr2::req_headers(
      `x-api-key` = api_key,
      `anthropic-version` = "2023-06-01",
      `content-type` = "application/json"
    ) |>
    httr2::req_body_json(list(
      model = model,
      max_tokens = settings$max_output_tokens %||% 1500L,
      stream = streaming,
      system = system_prompt,
      messages = lapply(content_messages, function(msg) {
        list(
          role = msg$role,
          content = c(list(list(type = "text", text = msg$content)), msg$images %||% list())
        )
      })
    ))

  parsed <- if (streaming) {
    ravel_stream_request(req, "anthropic")
  } else {
    httr2::resp_body_json(ravel_perform_request(req, "Anthropic"), simplifyVector = FALSE)
  }
  content <- parsed$content %||% list()
  text <- paste(vapply(content, function(part) part$text %||% "", character(1)), collapse = "\n")

  list(
    provider = "anthropic",
    model = parsed$model %||% model,
    content = text,
    raw = parsed
  )
}

ravel_provider_anthropic <- function() {
  ravel_new_provider(
    name = "anthropic",
    label = "Anthropic",
    auth_modes = c("api_key"),
    default_model = ravel_read_settings()$default_models$anthropic %||% "claude-sonnet-5",
    models = ravel_anthropic_models(),
    capabilities = list(
      code_generation = TRUE,
      stats_reasoning = TRUE,
      quarto_drafting = TRUE,
      consumer_login_supported = FALSE
    ),
    is_available = function() {
      isTRUE(ravel_auth_status("anthropic")$configured)
    },
    auth_status = function() ravel_auth_status("anthropic"),
    chat = ravel_anthropic_chat
  )
}
