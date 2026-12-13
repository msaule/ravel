# Declare a remote MCP tool for OpenAI Responses API calls

Declare a remote MCP tool for OpenAI Responses API calls

## Usage

``` r
ravel_mcp_tool(
  server_label,
  server_url,
  allowed_tools = NULL,
  require_approval = c("always", "never"),
  server_description = NULL
)
```

## Arguments

- server_label:

  Short label for the MCP server.

- server_url:

  HTTPS URL for the remote MCP server.

- allowed_tools:

  Optional character vector limiting exposed MCP tools.

- require_approval:

  Approval policy sent to providers that support it. Ravel defaults to
  `"always"` so every remote call is shown for review before data is
  shared with the MCP server. `"never"` is an explicit opt-out intended
  only for a server and data flow the user has already reviewed.

- server_description:

  Optional human-readable description shown to the model when it selects
  tools from this server.

## Value

A provider-ready MCP tool definition.
