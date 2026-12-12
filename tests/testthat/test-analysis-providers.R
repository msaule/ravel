test_that("Ollama is explicit local configuration without implicit discovery", {
  reset_ravel_test_state()
  on.exit(reset_ravel_test_state(), add = TRUE)
  expect_false(ravel_auth_status("ollama")$configured)
  ravel_set_setting("ollama_model", "test-local:latest")
  expect_true(ravel_auth_status("ollama")$configured)
  expect_false(ravel_auth_status("ollama")$verified)
  expect_error(ravel:::ravel_ollama_model("test:cloud"), "cloud")
  ravel_set_setting("ollama_url", "https://external.invalid")
  expect_error(ravel:::ravel_ollama_url(), "loopback")
  ravel_logout("ollama")
  expect_false(ravel_auth_status("ollama")$configured)
})

test_that("token usage is reported honestly and budgets fail before contacting a provider", {
  reset_ravel_test_state()
  on.exit(reset_ravel_test_state(), add = TRUE)
  response <- list(raw = list(usage = list(input_tokens = 100, output_tokens = 50)))
  ravel_set_setting("model_prices", list("anthropic/test" = list(
    input_per_million = 2, output_per_million = 4, currency = "USD"
  )))
  usage <- ravel_usage_summary(response, "anthropic", "test")
  expect_equal(usage$estimated_cost, 0.0004)
  expect_equal(usage$source, "provider_reported")
  expect_equal(ravel_usage_summary(list(), "anthropic", "test")$source, "unavailable")
  settings <- ravel:::ravel_read_settings()
  settings$max_request_cost <- 0
  expect_error(ravel:::ravel_assert_budget(
    "anthropic", "test", "hello", list(),
    list(), settings
  ), "exceeds")
  expect_error(ravel:::ravel_assert_budget(
    "gemini", "unknown", "hello", list(),
    list(), settings
  ), "model_prices")
})

test_that("stream parser handles events split across callbacks and retains final usage", {
  events <- c(
    'data: {"type":"response.output_text.delta","delta":"Hello "}\n\n',
    'data: {"type":"response.output_text.delta","delta":"world"}\n\n',
    'data: {"type":"response.completed","response":{"output_text":"Hello world",',
    '"usage":{"input_tokens":3,"output_tokens":2}}}\n\n'
  )
  chunks <- character()
  old <- getOption("ravel.on_chunk")
  on.exit(options(ravel.on_chunk = old), add = TRUE)
  options(ravel.on_chunk = function(x) chunks <<- c(chunks, x))
  local_mocked_bindings(req_perform_stream = function(req, callback, ...) {
    for (event in events) callback(charToRaw(event))
    invisible(NULL)
  }, .package = "httr2")
  result <- ravel:::ravel_stream_request(
    httr2::request("https://example.invalid"),
    "openai_responses"
  )
  expect_equal(paste0(chunks, collapse = ""), "Hello world")
  expect_equal(result$usage$output_tokens, 2)
})

test_that("cancellation terminates a background worker", {
  job <- new.env(parent = emptyenv())
  job$process <- callr::r_bg(function() Sys.sleep(15), user_profile = FALSE)
  on.exit(job$process$kill(), add = TRUE)
  job$state <- "running"
  job$prompt <- "test"
  class(job) <- "ravel_chat_job"
  expect_equal(ravel_cancel_chat(job), "cancelled")
  job$process$wait(2000)
  expect_false(job$process$is_alive())
})

test_that("Markdown does not execute HTML or load external images", {
  html <- ravel:::ravel_markdown_html(
    "**bold** <script>alert(1)</script> [bad](javascript:alert) ![track](https://x.invalid/a.png)"
  )
  expect_false(grepl("<script", html, fixed = TRUE))
  expect_false(grepl('href="javascript:', html, fixed = TRUE))
  expect_false(grepl("<img", html, fixed = TRUE))
  if (requireNamespace("commonmark", quietly = TRUE)) expect_match(html, "<strong>bold</strong>")
})

test_that("tool previews quote unusual object names without executing", {
  code <- ravel:::ravel_tool_preview("health", 'name"); stop("bad") #')
  expect_length(parse(text = code), 1)
  expect_match(code, "ravel_data_health", fixed = TRUE)
})

test_that("completed polling preserves final text when a worker finishes between reads", {
  reset_ravel_test_state()
  job <- new.env(parent = emptyenv())
  job$state <- "running"
  job$text <- ""
  job$prompt <- "test"
  job$history <- list()
  job$process <- list(
    read_error_lines = function() character(), read_output_lines = function() character(),
    is_alive = function() FALSE,
    get_result = function() {
      list(
        message = list(role = "assistant", content = "complete",
                       provider = "ollama", model = "test"),
        actions = list()
      )
    }
  )
  class(job) <- "ravel_chat_job"
  expect_equal(ravel_poll_chat(job)$text, "complete")
  expect_equal(ravel_poll_chat(job)$state, "completed")
  expect_length(ravel:::ravel_runtime_state()$chat_history, 2)
})

test_that("real multiline provider code creates a runnable staged action", {
  text <- paste("```r", "1 + 1", "```", sep = "\n")
  actions <- ravel:::ravel_response_to_actions(text)
  expect_length(actions, 1)
  expect_true(ravel_run_code(actions[[1]], approve = TRUE)$success)
})

test_that("explicit CLI mode never advertises image or streaming transport support", {
  reset_ravel_test_state()
  on.exit(reset_ravel_test_state(), add = TRUE)
  ravel_set_api_key("openai", "test-key", persist = FALSE)
  on.exit(ravel_logout("openai"), add = TRUE)
  ravel_set_setting("provider_auth_modes", list(openai = "codex_cli"))
  expect_false(ravel_provider_capabilities("openai")$capabilities$images)
  expect_false(ravel_provider_capabilities("openai")$capabilities$streaming)
})
