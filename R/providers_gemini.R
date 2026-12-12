ravel_gemini_models <- function() {
  c(
    "gemini-3.6-flash",
    "gemini-3.5-flash-lite",
    "gemini-3.5-flash",
    "gemini-2.5-flash"
  )
}

ravel_gemini_user_project <- function(settings = ravel_read_settings()) {
  configured <- settings$gemini_user_project %||% ""
  configured <- trimws(as.character(configured))
  if (nzchar(configured)) {
    return(configured)
  }

  ravel_lookup_env_secret(c("GEMINI_USER_PROJECT", "GOOGLE_CLOUD_PROJECT"))
}

ravel_gemini_input <- function(messages) {
  paste(
    vapply(messages, function(msg) {
      role <- msg$role %||% "user"
      sprintf("%s: %s", toupper(role), as.character(msg$content %||% ""))
    }, character(1)),
    collapse = "\n\n"
  )
}

ravel_gemini_interaction_text <- function(body) {
  steps <- body$steps %||% list()
  parts <- unlist(lapply(steps, function(step) {
    if (!identical(step$type %||% "", "model_output")) {
      return(character())
    }

    content <- step$content %||% list()
    vapply(content, function(part) {
      if (identical(part$type %||% "", "text")) part$text %||% "" else ""
    }, character(1))
  }), use.names = FALSE)

  paste(parts[nzchar(parts)], collapse = "\n")
}

ravel_gemini_request <- function(api_key, bearer, body, settings) {
  req <- httr2::request("https://generativelanguage.googleapis.com/v1/interactions") |>
    httr2::req_headers(`Content-Type` = "application/json") |>
    httr2::req_body_json(body)

  if (!is.null(api_key)) {
    req <- httr2::req_headers(req, `x-goog-api-key` = api_key)
  }

  if (!is.null(bearer)) {
    user_project <- ravel_gemini_user_project(settings)
    if (is.null(user_project) || !nzchar(user_project)) {
      cli::cli_abort(c(
        "Gemini bearer-token authentication requires a Google Cloud user project.",
        "i" = "Set {.envvar GEMINI_USER_PROJECT} or the {.code gemini_user_project} Ravel setting."
      ))
    }
    req <- httr2::req_headers(
      req,
      Authorization = paste("Bearer", bearer),
      `x-goog-user-project` = user_project
    )
  }

  req
}

ravel_gemini_chat <- function(messages, context, model, settings) {
  api_key <- ravel_get_secret("gemini", "api_key")
  bearer <- ravel_get_secret("gemini", "token")
  if (is.null(api_key) && is.null(bearer)) {
    cli::cli_abort(c(
      "Gemini credentials are not configured.",
      "i" = "Use {.fun ravel_set_api_key} or an externally managed OAuth access token."
    ))
  }

  normalized <- ravel_normalize_messages(messages, context)
  system_prompt <- normalized[[1]]$content
  input_messages <- normalized[-1]
  body <- list(
    model = model,
    system_instruction = system_prompt,
    input = ravel_gemini_input(input_messages),
    generation_config = list(max_output_tokens = settings$max_output_tokens %||% 1500L),
    # Ravel retains the local conversation history itself and does not ask
    # Gemini to store this interaction server-side.
    store = FALSE
  )

  req <- ravel_gemini_request(api_key, bearer, body, settings)
  resp <- ravel_perform_request(req, "Gemini")
  parsed <- httr2::resp_body_json(resp, simplifyVector = FALSE)
  text <- ravel_gemini_interaction_text(parsed)

  list(
    provider = "gemini",
    auth_mode = if (!is.null(api_key)) "api_key" else "oauth_access_token_external",
    api_mode = "interactions_v1",
    model = parsed$model %||% model,
    content = text,
    raw = parsed
  )
}

ravel_provider_gemini <- function() {
  ravel_new_provider(
    name = "gemini",
    label = "Gemini",
    auth_modes = c("api_key", "oauth_access_token_external"),
    default_model = ravel_read_settings()$default_models$gemini %||% "gemini-3.6-flash",
    models = ravel_gemini_models(),
    capabilities = list(
      code_generation = TRUE,
      stats_reasoning = TRUE,
      quarto_drafting = TRUE,
      interactions_api_v1 = TRUE,
      oauth_flow_managed_externally = TRUE
    ),
    is_available = function() {
      isTRUE(ravel_auth_status("gemini")$configured)
    },
    auth_status = function() ravel_auth_status("gemini"),
    chat = ravel_gemini_chat
  )
}
