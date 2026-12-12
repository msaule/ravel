ravel_transport_features <- function(provider) {
  preferred <- ravel_get_setting("provider_auth_modes", list())$openai %||% "auto"
  api <- provider != "openai" ||
    (!identical(preferred, "codex_cli") && !is.null(ravel_get_secret("openai", "api_key")))
  list(
    streaming = provider %in% c("ollama", "anthropic") || (provider == "openai" && api),
    images = provider %in% c("ollama", "anthropic") || (provider == "openai" && api),
    structured_output = FALSE,
    verification = "adapter support; selected model capabilities require verification"
  )
}

ravel_prepare_chat_context <- function(prompt, context) {
  if (isTRUE(attr(context, "ravel_prepared"))) return(ravel_prepare_context(context))
  context <- ravel_prepare_context(context)
  root <- context$project$root %||% ravel_project_root()
  memory <- ravel_project_memory(root)
  if (length(memory)) context$decisions <- memory
  if (isTRUE(ravel_get_setting("retrieve_project_docs", FALSE))) {
    context$documentation <- ravel_search_docs(prompt, root)
  }
  context <- ravel_prepare_context(context)
  attr(context, "ravel_prepared") <- TRUE
  context
}

ravel_usage <- function(response) {
  raw <- response$raw %||% list()
  if (!is.list(raw)) raw <- list()
  usage <- response$usage %||% raw$usage %||% raw$usageMetadata %||% list()
  input <- usage$input_tokens %||% usage$prompt_tokens %||% usage$promptTokenCount %||%
    usage$total_input_tokens
  output <- usage$output_tokens %||% usage$completion_tokens %||% usage$candidatesTokenCount %||%
    usage$total_output_tokens
  list(
    input_tokens = input, output_tokens = output,
    source = if (is.null(input) && is.null(output)) "unavailable" else "provider_reported"
  )
}

ravel_price <- function(provider, model, settings) {
  settings$model_prices[[paste(provider, model, sep = "/")]]
}

ravel_assert_budget <- function(provider, model, prompt, context, history, settings) {
  output_limit <- settings$max_output_tokens %||% 1500L
  if (!is.numeric(output_limit) || length(output_limit) != 1L ||
        !is.finite(output_limit) || output_limit < 1 || output_limit != as.integer(output_limit)) {
    cli::cli_abort("max_output_tokens must be a positive whole number.")
  }
  limit <- settings$max_request_cost
  if (is.null(limit)) {
    return(invisible(NULL))
  }
  if (!is.numeric(limit) || length(limit) != 1L || !is.finite(limit) || limit < 0) {
    cli::cli_abort("max_request_cost must be a finite nonnegative number.")
  }
  if (provider == "ollama") {
    return(invisible(NULL))
  }
  if (provider == "copilot" || (provider == "openai" &&
                                  !ravel_transport_features(provider)$streaming)) {
    cli::cli_abort("Cost budgets are unavailable for CLI transports; use an API transport.")
  }
  price <- ravel_price(provider, model, settings)
  if (is.null(price) || is.null(price$input_per_million) || is.null(price$output_per_million)) {
    cli::cli_abort("A cost budget requires explicit model_prices for this provider/model.")
  }
  rates <- c(price$input_per_million, price$output_per_million)
  if (!is.numeric(rates) || anyNA(rates) || any(!is.finite(rates)) || any(rates < 0)) {
    cli::cli_abort("Model prices must be finite nonnegative rates per million tokens.")
  }
  if (length(context$images)) {
    cli::cli_abort("Image cost estimation is not supported; review separately.")
  }
  if (length(settings$openai_mcp_tools) && provider == "openai") {
    cli::cli_abort("MCP charges cannot be bounded by this token cost estimate.")
  }
  # UTF-8 byte length is a conservative planning estimate, not provider token accounting.
  text <- ravel_normalize_messages(c(history, list(list(role = "user", content = prompt))), context)
  bytes <- sum(vapply(text, function(msg) nchar(msg$content, type = "bytes"), integer(1)))
  estimated <- (bytes * rates[1] + (settings$max_output_tokens %||% 1500) * rates[2]) / 1e6
  if (estimated > limit) cli::cli_abort("Estimated token cost exceeds max_request_cost.")
  invisible(list(
    estimated_cost = estimated, currency = price$currency %||% "USD",
    source = "user-supplied rates; estimate, not a billing guarantee"
  ))
}

#' Summarize reported token usage and estimated cost
#'
#' @param response Provider response returned in a chat turn's raw field.
#' @param provider Provider identifier.
#' @param model Model identifier.
#' @return Reported usage and cost computed from explicitly configured rates, or NULL cost.
#' @export
ravel_usage_summary <- function(response, provider, model) {
  usage <- ravel_usage(response)
  price <- ravel_price(provider, model, ravel_read_settings())
  cost <- NULL
  if (!is.null(price) && !is.null(usage$input_tokens) && !is.null(usage$output_tokens)) {
    cost <- (usage$input_tokens * price$input_per_million +
               usage$output_tokens * price$output_per_million) / 1e6
  }
  c(usage, list(
    estimated_cost = cost, currency = price$currency %||% NULL,
    price_source = "user-supplied; excludes unmodeled provider charges"
  ))
}
