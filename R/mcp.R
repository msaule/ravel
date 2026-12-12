#' Declare a remote MCP tool for OpenAI Responses API calls
#'
#' @param server_label Short label for the MCP server.
#' @param server_url HTTPS URL for the remote MCP server.
#' @param allowed_tools Optional character vector limiting exposed MCP tools.
#' @param require_approval Approval policy sent to providers that support it.
#'   Ravel defaults to `"always"` so every remote call is shown for review
#'   before data is shared with the MCP server. `"never"` is an explicit opt-out
#'   intended only for a server and data flow the user has already reviewed.
#' @param server_description Optional human-readable description shown to the
#'   model when it selects tools from this server.
#'
#' @return A provider-ready MCP tool definition.
#' @export
ravel_mcp_tool <- function(server_label,
                           server_url,
                           allowed_tools = NULL,
                           require_approval = c("always", "never"),
                           server_description = NULL) {
  require_approval <- match.arg(require_approval)
  stopifnot(is.character(server_label), length(server_label) == 1L, nzchar(server_label))
  stopifnot(is.character(server_url), length(server_url) == 1L, nzchar(server_url))

  if (!grepl("^https://[^[:space:]]+$", server_url, ignore.case = TRUE, perl = TRUE)) {
    cli::cli_abort("`server_url` must be an HTTPS URL for a remote MCP server.")
  }
  if (!is.null(server_description)) {
    stopifnot(
      is.character(server_description),
      length(server_description) == 1L,
      nzchar(server_description)
    )
  }
  if (!is.null(allowed_tools)) {
    stopifnot(
      is.character(allowed_tools),
      all(!is.na(allowed_tools)),
      all(nzchar(allowed_tools))
    )
    allowed_tools <- unique(allowed_tools)
  }

  tool <- list(
    type = "mcp",
    server_label = server_label,
    server_url = server_url,
    require_approval = require_approval
  )

  if (!is.null(allowed_tools)) {
    tool$allowed_tools <- allowed_tools
  }
  if (!is.null(server_description)) {
    tool$server_description <- server_description
  }

  tool
}

ravel_validate_mcp_tool <- function(tool) {
  if (!is.list(tool) || !identical(tool$type %||% NULL, "mcp")) {
    cli::cli_abort("MCP tools must be created with {.fun ravel_mcp_tool}.")
  }

  # Rebuild through the public constructor so settings loaded from JSON receive
  # the same HTTPS and field validation as programmatic declarations.
  ravel_mcp_tool(
    server_label = tool$server_label %||% "",
    server_url = tool$server_url %||% "",
    allowed_tools = tool$allowed_tools %||% NULL,
    require_approval = tool$require_approval %||% "always",
    server_description = tool$server_description %||% NULL
  )
}

#' Normalize MCP tool definitions for provider requests
#'
#' @param tools A list of MCP tool definitions created by `ravel_mcp_tool()`.
#'
#' @return A list suitable for provider payloads.
#' @export
ravel_mcp_tools <- function(tools = list()) {
  if (is.null(tools) || !length(tools)) {
    return(list())
  }

  if (is.list(tools) && identical(tools$type %||% NULL, "mcp")) {
    tools <- list(tools)
  }

  lapply(tools, ravel_validate_mcp_tool)
}

ravel_mcp_tools_from_json <- function(text) {
  text <- trimws(as.character(text %||% ""))
  if (!nzchar(text)) {
    return(list())
  }

  parsed <- tryCatch(
    jsonlite::fromJSON(text, simplifyVector = FALSE),
    error = function(e) e
  )
  if (inherits(parsed, "error")) {
    cli::cli_abort(c(
      "Remote MCP configuration must be valid JSON.",
      "x" = conditionMessage(parsed)
    ))
  }

  ravel_mcp_tools(parsed)
}

ravel_mcp_tools_to_json <- function(tools = list()) {
  jsonlite::toJSON(
    ravel_mcp_tools(tools),
    auto_unbox = TRUE,
    pretty = TRUE,
    null = "null"
  )
}

ravel_mcp_arguments_preview <- function(arguments, max_chars = 4000L) {
  arguments <- as.character(arguments %||% "")
  if (!nzchar(arguments)) {
    return("(no arguments supplied)")
  }

  parsed <- tryCatch(
    jsonlite::fromJSON(arguments, simplifyVector = FALSE),
    error = function(e) NULL
  )
  if (!is.null(parsed)) {
    arguments <- jsonlite::toJSON(parsed, auto_unbox = TRUE, pretty = TRUE, null = "null")
  }

  ravel_trim_text(arguments, max_chars)
}

ravel_openai_mcp_requests <- function(body) {
  output <- body$output %||% list()
  Filter(
    function(item) identical(item$type %||% "", "mcp_approval_request"),
    output
  )
}

ravel_mcp_approval_actions <- function(body, model, tools) {
  response_id <- body$id %||% ""
  requests <- ravel_openai_mcp_requests(body)
  if (!length(requests)) {
    return(list())
  }
  if (!nzchar(response_id) && length(requests)) {
    cli::cli_abort("OpenAI returned an MCP approval request without a response ID.")
  }

  approval_requests <- lapply(requests, function(request) {
    approval_request_id <- request$id %||% ""
    if (!nzchar(approval_request_id)) {
      cli::cli_abort("OpenAI returned an MCP approval request without an ID.")
    }

    arguments <- request$arguments %||% ""
    list(
      approval_request_id = approval_request_id,
      server_label = request$server_label %||% "unknown-server",
      tool_name = request$name %||% "unknown-tool",
      arguments = arguments,
      arguments_preview = ravel_mcp_arguments_preview(arguments)
    )
  })

  first <- approval_requests[[1]]
  label <- if (length(approval_requests) == 1L) {
    sprintf("MCP approval: %s / %s", first$server_label, first$tool_name)
  } else {
    sprintf("MCP approval: %d remote calls", length(approval_requests))
  }
  action <- ravel_new_action(
    type = "mcp_approval",
    label = label,
    payload = list(
      response_id = response_id,
      approval_requests = approval_requests,
      tools = tools
    ),
    provider = "openai",
    model = model
  )

  for (request in approval_requests) {
    ravel_log_event(
      "mcp_approval_requested",
      list(
        action_id = action$id,
        provider = "openai",
        model = model,
        response_id = response_id,
        approval_request_id = request$approval_request_id,
        server_label = request$server_label,
        tool_name = request$tool_name,
        arguments_hash = ravel_hash_text(request$arguments),
        arguments_preview = ravel_trim_text(request$arguments_preview, 500L)
      )
    )
  }

  list(action)
}

ravel_mcp_approval_message <- function(actions) {
  if (!length(actions)) {
    return("")
  }

  requests <- do.call(c, lapply(actions, function(action) {
    action$payload$approval_requests %||% list()
  }))
  entries <- vapply(requests, function(request) {
    paste(
      sprintf("Server: %s", request$server_label),
      sprintf("Tool: %s", request$tool_name),
      "Arguments:",
      request$arguments_preview,
      sep = "\n"
    )
  }, character(1))

  paste(
    paste(
      "MCP approval is required before Ravel shares the reviewed arguments with the remote server.",
      "Approving or rejecting this staged action applies to every call listed below."
    ),
    paste(entries, collapse = "\n\n"),
    sep = "\n\n"
  )
}
