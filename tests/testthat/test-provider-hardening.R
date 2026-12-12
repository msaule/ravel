test_that("Copilot prompt mode is constrained to read-only local tools", {
  options <- ravel:::ravel_copilot_safe_options()

  expect_true("--allow-all-tools" %in% options)
  available_index <- match("--available-tools", options)
  expect_equal(options[[available_index + 1L]], "view,grep,glob")
  expect_true(all(c(
    "--disable-builtin-mcps",
    "--disallow-temp-dir",
    "--no-custom-instructions",
    "--no-ask-user"
  ) %in% options))
  expect_false(any(options %in% c("write", "shell", "bash", "web", "edit")))

  args <- ravel:::ravel_copilot_cli_args("summarize this model")
  expect_equal(args[[1]], "-p")
  expect_equal(args[[2]], "summarize this model")
})

test_that("stored Copilot OAuth is selectable and explicitly unverified", {
  local_mocked_bindings(
    ravel_copilot_binary = function() "copilot",
    ravel_copilot_token = function() NULL,
    ravel_copilot_login_command = function() "copilot login"
  )

  status <- ravel:::ravel_copilot_auth_status()
  expect_true(status$configured)
  expect_true(status$available)
  expect_false(status$verified)
  expect_equal(status$mode, "oauth_device_flow")
})

test_that("current provider model defaults stay on supported production lanes", {
  defaults <- ravel:::ravel_default_settings()$default_models

  expect_equal(defaults$openai, "gpt-5.6-sol")
  expect_equal(defaults$gemini, "gemini-3.6-flash")
  expect_equal(defaults$anthropic, "claude-sonnet-5")
  expect_false("gemini-3.1-flash-lite" %in% ravel:::ravel_gemini_models())
  expect_true(all(
    c("gpt-5.6-sol", "gpt-5.6-terra", "gpt-5.6-luna") %in%
      ravel:::ravel_openai_models()
  ))
  expect_true(all(
    c("claude-sonnet-5", "claude-opus-5") %in%
      ravel:::ravel_anthropic_models()
  ))
})

test_that("Gemini Interactions helpers preserve the conversation and text output", {
  input <- ravel:::ravel_gemini_input(list(
    list(role = "user", content = "hello"),
    list(role = "assistant", content = "hi")
  ))
  expect_equal(input, "USER: hello\n\nASSISTANT: hi")

  text <- ravel:::ravel_gemini_interaction_text(list(
    steps = list(
      list(type = "model_output", content = list(list(type = "text", text = "first"))),
      list(type = "tool_call", content = list(list(type = "text", text = "ignore"))),
      list(type = "model_output", content = list(list(type = "text", text = "second")))
    )
  ))
  expect_equal(text, "first\nsecond")
})

test_that("remote MCP declarations validate HTTPS and stage a reviewable approval batch", {
  reset_ravel_test_state()
  expect_error(
    ravel_mcp_tool("analysis", "http://example.com/mcp"),
    "HTTPS"
  )

  tool <- ravel_mcp_tool(
    "analysis",
    "https://example.com/mcp",
    allowed_tools = "summarize",
    server_description = "Read-only model summaries"
  )
  expect_equal(ravel:::ravel_mcp_tools_from_json(ravel:::ravel_mcp_tools_to_json(tool)), list(tool))

  response <- list(
    id = "resp_123",
    model = "gpt-5.6-sol",
    output = list(
      list(
        id = "mcpr_1",
        type = "mcp_approval_request",
        server_label = "analysis",
        name = "summarize",
        arguments = '{"dataset":"sales"}'
      ),
      list(
        id = "mcpr_2",
        type = "mcp_approval_request",
        server_label = "analysis",
        name = "describe",
        arguments = '{"column":"revenue"}'
      )
    )
  )
  actions <- ravel:::ravel_mcp_approval_actions(response, "gpt-5.6-sol", list(tool))

  expect_length(actions, 1L)
  action <- actions[[1]]
  expect_equal(action$type, "mcp_approval")
  expect_equal(length(action$payload$approval_requests), 2L)
  expect_match(ravel:::ravel_mcp_approval_message(actions), "dataset")

  continuation <- ravel:::ravel_openai_mcp_approval_body(action, approve = TRUE)
  expect_equal(continuation$previous_response_id, "resp_123")
  expect_equal(continuation$input[[1]]$type, "mcp_approval_response")
  expect_true(all(vapply(continuation$input, `[[`, logical(1), "approve")))
})

test_that("rejected MCP approvals send an explicit denial rather than a hidden approval", {
  reset_ravel_test_state()
  action <- ravel:::ravel_new_action(
    type = "mcp_approval",
    label = "MCP approval: test / lookup",
    payload = list(
      response_id = "resp_test",
      approval_requests = list(list(
        approval_request_id = "mcpr_test",
        server_label = "test",
        tool_name = "lookup",
        arguments = "{}",
        arguments_preview = "{}"
      )),
      tools = list(ravel_mcp_tool("test", "https://example.com/mcp"))
    ),
    provider = "openai",
    model = "gpt-5.6-sol"
  )
  action <- ravel_reject_action(action)
  observed_approval <- NULL
  local_mocked_bindings(
    ravel_openai_mcp_continue = function(action, approve) {
      observed_approval <<- approve
      list(
        success = TRUE,
        provider_response = list(content = "Call declined.", actions = list()),
        mcp = list(approved = approve)
      )
    }
  )

  result <- ravel_apply_action(action)
  expect_false(observed_approval)
  expect_false(result$mcp$approved)
})
