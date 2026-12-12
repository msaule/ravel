ravel_escape_html <- function(text) {
  text <- text %||% ""
  text <- gsub("&", "&amp;", text, fixed = TRUE)
  text <- gsub("<", "&lt;", text, fixed = TRUE)
  text <- gsub(">", "&gt;", text, fixed = TRUE)
  text <- gsub("\"", "&quot;", text, fixed = TRUE)
  gsub("'", "&#39;", text, fixed = TRUE)
}

ravel_message_role_class <- function(role) {
  switch(role %||% "assistant",
    user = "ravel-message-user",
    assistant = "ravel-message-assistant",
    system = "ravel-message-system",
    "ravel-message-system"
  )
}

ravel_message_heading <- function(message) {
  role <- message$role %||% "assistant"
  role_label <- switch(role,
    user = "You",
    assistant = "Ravel",
    system = "System",
    "Ravel"
  )

  extras <- c(message$provider %||% NULL, message$model %||% NULL)
  extras <- extras[nzchar(extras)]
  if (!length(extras)) {
    return(role_label)
  }

  paste(role_label, paste(extras, collapse = " | "), sep = " | ")
}

ravel_render_message_html <- function(message) {
  sprintf(
    paste0(
      "<div class='ravel-message %s'>",
      "<div class='ravel-message-head'>%s</div>",
      "<div class='ravel-message-body'>%s</div>",
      "</div>"
    ),
    ravel_message_role_class(message$role),
    ravel_escape_html(ravel_message_heading(message)),
    if (identical(message$role, "system")) {
      paste0("<pre>", ravel_escape_html(message$content %||% ""), "</pre>")
    } else {
      ravel_markdown_html(message$content %||% "")
    }
  )
}

ravel_markdown_html <- function(text) {
  if (!requireNamespace("commonmark", quietly = TRUE)) {
    return(ravel_escape_html(text))
  }
  html <- commonmark::markdown_html(gsub("<", "&lt;", text, fixed = TRUE), extensions = TRUE)
  html <- gsub("&amp;lt;", "&lt;", html, fixed = TRUE)
  html <- gsub("<img[^>]*>", "[image omitted]", html, perl = TRUE)
  gsub('href="(?!https?://|mailto:|#)[^"]*"', 'href="#"', html, perl = TRUE)
}

ravel_render_messages_ui <- function(messages, waiting = FALSE) {
  if (!length(messages) && !isTRUE(waiting)) {
    return(shiny::HTML(paste(
      "<div class='ravel-empty-state'>",
      "<div class='ravel-empty-title'>Ravel is ready.</div>",
      "<div class='ravel-empty-body'>",
      "Ask about selected code, loaded objects, model output, diagnostics,",
      "or Quarto drafting.",
      "</div>",
      "</div>",
      sep = "\n"
    )))
  }

  blocks <- vapply(messages, ravel_render_message_html, character(1))

  if (isTRUE(waiting)) {
    blocks <- c(
      blocks,
      paste(
        "<div class='ravel-message ravel-message-assistant ravel-message-waiting'>",
        "<div class='ravel-message-head'>Ravel</div>",
        "<div class='ravel-message-body'>",
        "<span class='ravel-spinner' aria-hidden='true'></span>",
        "Waiting for a response...",
        "</div>",
        "</div>",
        sep = "\n"
      )
    )
  }

  shiny::HTML(paste(blocks, collapse = "\n"))
}

# nolint start: object_usage_linter
ravel_collect_context_from_ui <- function(selected, envir = NULL) {
  ravel_collect_context(
    include_selection = "selection" %in% selected,
    include_file = "file" %in% selected,
    include_objects = "objects" %in% selected,
    include_console = "console" %in% selected,
    include_plot = "plot" %in% selected,
    include_session = "session" %in% selected,
    include_project = "project" %in% selected,
    include_git = "git" %in% selected,
    envir = envir
  )
}
# nolint end

ravel_context_with_preview <- function(context, pending_action = NULL, preview_text = NULL) {
  preview_text <- trimws(preview_text %||% "")
  if (!nzchar(preview_text) && is.null(pending_action)) {
    return(context)
  }

  context$preview <- list(
    has_staged_preview = TRUE,
    action_type = pending_action$type %||% "preview",
    label = pending_action$label %||% "Staged preview",
    text = if (nzchar(preview_text)) ravel_trim_text(preview_text, 4000L) else NULL
  )
  context
}

ravel_action_preview_text <- function(action) {
  if (is.null(action)) {
    return("")
  }
  if (identical(action$type, "mcp_approval")) {
    return(ravel_mcp_approval_message(list(action)))
  }

  action$payload$code %||% action$payload$text %||% ""
}

ravel_context_basis_html <- function(context) {
  document <- context$document %||% list()
  project <- context$project %||% list()

  doc_path <- document$path %||% ""
  doc_name <- document$name %||% if (nzchar(doc_path)) basename(doc_path) else "Untitled editor"
  workspace_root <- project$root %||% context$session$workspace_root %||% ""
  working_directory <- project$working_directory %||% context$session$working_directory %||% ""
  within_workspace <- document$within_workspace_root

  lines <- character()

  if (nzchar(doc_path)) {
    lines <- c(
      lines,
      sprintf(
        "<strong>Active editor:</strong> %s",
        ravel_escape_html(doc_name)
      ),
      sprintf(
        "<span class='ravel-context-path'>%s</span>",
        ravel_escape_html(doc_path)
      )
    )
  } else {
    lines <- c(lines, "<strong>Active editor:</strong> Unsaved or unavailable")
  }

  if (nzchar(workspace_root)) {
    lines <- c(
      lines,
      sprintf(
        "<strong>Workspace root:</strong> <span class='ravel-context-path'>%s</span>",
        ravel_escape_html(workspace_root)
      )
    )
  }

  if (nzchar(working_directory) && !identical(working_directory, workspace_root)) {
    lines <- c(
      lines,
      sprintf(
        "<strong>Working directory:</strong> <span class='ravel-context-path'>%s</span>",
        ravel_escape_html(working_directory)
      )
    )
  }

  if (isTRUE(within_workspace)) {
    lines <- c(lines, "Ravel is using the active editor and the workspace context together.")
  } else if (identical(within_workspace, FALSE)) {
    lines <- c(
      lines,
      paste(
        "Ravel is using the active editor even though it is outside the workspace root,",
        "and it is keeping the workspace context alongside it."
      )
    )
    if (length(document$sibling_files %||% character())) {
      lines <- c(
        lines,
        sprintf(
          "Nearby files from the active editor folder are also included (%d tracked).",
          length(document$sibling_files)
        )
      )
    }
  } else {
    lines <- c(lines, "Ravel is using the editor context alongside the current workspace context.")
  }

  if (isTRUE(context$preview$has_staged_preview %||% FALSE)) {
    lines <- c(lines, "The current action preview is also included in context.")
  }

  if (length(context$activity$recent_actions %||% list())) {
    lines <- c(
      lines,
      sprintf(
        "Recent Ravel actions in memory: %d.",
        length(context$activity$recent_actions)
      )
    )
  }

  workspace_git <- context$git$workspace %||% NULL
  if (!is.null(workspace_git)) {
    lines <- c(
      lines,
      sprintf(
        "Workspace git context: branch %s, %d changed files.",
        ravel_escape_html(workspace_git$branch %||% "detached"),
        workspace_git$changed_file_count %||% 0L
      )
    )
  }

  editor_git <- context$git$editor %||% NULL
  if (!is.null(editor_git)) {
    lines <- c(
      lines,
      sprintf(
        "Active editor repo is also tracked separately on branch %s.",
        ravel_escape_html(editor_git$branch %||% "detached")
      )
    )
  }

  shiny::HTML(paste(lines, collapse = "<br/>"))
}

ravel_insert_active_doc <- function(text) {
  if (!rstudioapi::isAvailable()) {
    cli::cli_abort("RStudio is not available; cannot insert text into the active document.")
  }

  context <- rstudioapi::getActiveDocumentContext()
  rstudioapi::insertText(location = context$selection[[1]]$range, text = text, id = context$id)
  invisible(TRUE)
}

ravel_launch_chat_gadget <- function() {
  settings <- ravel_read_settings()
  providers <- ravel_list_providers()
  default_context <- names(Filter(base::isTRUE, settings$context_defaults))
  policy <- ravel_context_policy()

  ui <- miniUI::miniPage(
    shiny::tags$head(
      shiny::tags$style(shiny::HTML(ravel_chat_css())),
      shiny::tags$script(shiny::HTML("
        Shiny.addCustomMessageHandler('ravel-scroll-chat', function(message) {
          var el = document.getElementById(message.id);
          if (!el) {
            return;
          }
          window.setTimeout(function() {
            el.scrollTop = el.scrollHeight;
          }, 0);
        });

        $(document).on('shiny:connected', function() {
          $('#prompt').attr(
            'placeholder',
            'Ask about code, data frames, model output, errors, diagnostics, or Quarto sections...'
          );
        });
      "))
    ),
    miniUI::gadgetTitleBar("Ravel"),
    miniUI::miniContentPanel(
      shiny::div(
        class = "ravel-shell",
        shiny::fluidRow(
          shiny::column(
            width = 4,
            shiny::div(
              class = "ravel-panel",
              shiny::selectInput(
                "provider",
                "Provider",
                choices = stats::setNames(providers$provider, providers$label),
                selected = settings$default_provider
              ),
              shiny::uiOutput("model_ui"),
              shiny::tags$details(
                shiny::tags$summary("Connection"),
                shiny::verbatimTextOutput("auth_status")
              ),
              shiny::actionButton("inspect_context", "Review outgoing context"),
              shiny::tags$details(
                shiny::tags$summary("Context controls"),
                shiny::checkboxGroupInput(
                  "context_sources",
                  "Context",
                  choices = c(
                    selection = "selection",
                    file = "file",
                    objects = "objects",
                    console = "console",
                    plot = "plot",
                    session = "session",
                    project = "project",
                    git = "git"
                  ),
                  selected = default_context
                ),
                shiny::actionButton("refresh_context", "Refresh Context"),
                shiny::checkboxInput("schema_only", "Share schemas without sample values",
                                     isTRUE(policy$schema_only)),
                shiny::textInput("excluded_columns", "Exclude columns (comma separated)",
                                 paste(policy$excluded_columns, collapse = ", ")),
                shiny::actionButton("save_privacy", "Apply context controls")
              ),
              shiny::tags$details(
                shiny::tags$summary("Analysis tools"),
                shiny::selectInput("analysis_tool", "Analysis tool", choices = c(
                  "Data health" = "health", "Compare data" = "compare", "Audit join" = "join",
                  "Model diagnostics" = "diagnostics", "Predictions" = "effects",
                  "Plot summary" = "plot", "Lazy table SQL" = "table",
                  "Reproducibility" = "repro", "Targets metadata" = "targets",
                  "Check report evidence" = "report", "Clean-session example" = "reprex",
                  "Profile preview" = "profile"
                )),
                shiny::textInput("tool_object", "Object name", ""),
                shiny::textInput("tool_other", "Second object / prediction data", ""),
                shiny::textInput("tool_keys", "Join / unique key columns (comma separated)", ""),
                shiny::actionButton("prepare_tool", "Prepare tool preview")
              ),
              shiny::tags$details(
                shiny::tags$summary("Project decisions"),
                shiny::textInput("memory_key", "Decision name", ""),
                shiny::textAreaInput("memory_text", "Project decision", rows = 2),
                shiny::actionButton("remember_decision", "Remember decision")
              ),
              shiny::tags$details(
                shiny::tags$summary("Undo a file change"),
                shiny::textInput("undo_id", "File action ID to undo", ""),
                shiny::actionButton("prepare_undo", "Preview undo")
              ),
              shiny::tags$details(
                shiny::tags$summary("Request usage"),
                shiny::verbatimTextOutput("usage_summary")
              ),
              shiny::actionButton("clear_history", "Clear Chat")
            )
          ),
          shiny::column(
            width = 8,
            shiny::div(
              class = "ravel-chat-shell",
              shiny::div(
                class = "ravel-chat-topline",
                shiny::div(
                  shiny::div(class = "ravel-chat-title", "Conversation")
                ),
                shiny::uiOutput("chat_status")
              ),
              shiny::div(
                class = "ravel-context-shell",
                shiny::tags$details(
                  shiny::tags$summary("Current context"),
                  shiny::uiOutput("context_basis")
                )
              ),
              shiny::div(
                id = "ravel-chat-scroll",
                class = "ravel-chat-log",
                shiny::uiOutput("conversation_ui")
              )
            ),
            shiny::div(
              class = "ravel-compose-shell",
              shiny::div(class = "ravel-chat-title", "Message"),
              shiny::textAreaInput("prompt", NULL, rows = 3, width = "100%")
            ),
            shiny::div(
              class = "ravel-actions",
              shiny::actionButton(
                "send",
                "Send To Ravel",
                class = "btn-primary"
              ),
              shiny::actionButton("stop_request", "Stop request"),
              shiny::actionButton("run_code", "Run Preview"),
              shiny::actionButton("insert_code", "Insert Preview"),
              shiny::uiOutput("mcp_buttons", inline = TRUE)
            ),
            shiny::div(
              class = "ravel-preview-shell",
              shiny::div(class = "ravel-preview-label", "Action Preview"),
              shiny::div(
                class = "ravel-preview-note",
                "Review before running or applying."
              ),
              shiny::textAreaInput(
                "code_preview",
                NULL,
                value = "",
                rows = 6,
                width = "100%"
              )
            )
          )
        )
      )
    )
  )

  server <- function(input, output, session) {
    rv <- shiny::reactiveValues(
      messages = list(),
      pending_action = NULL,
      pending_actions = list(),
      last_context = NULL,
      is_waiting = FALSE,
      job = NULL,
      partial = "",
      usage = NULL
    )
    set_pending_actions <- function(actions = list()) {
      rv$pending_actions <- actions
      rv$pending_action <- if (length(actions)) actions[[1]] else NULL
      shiny::updateTextAreaInput(
        session,
        "code_preview",
        value = ravel_action_preview_text(rv$pending_action)
      )
    }
    advance_pending_action <- function(new_actions = list()) {
      remaining <- if (length(rv$pending_actions) > 1L) rv$pending_actions[-1] else list()
      set_pending_actions(c(new_actions, remaining))
    }
    context_refresh_nonce <- shiny::reactiveVal(0L)
    live_context <- shiny::reactive({
      input$context_sources
      input$code_preview
      rv$pending_action
      context_refresh_nonce()

      context <- ravel_collect_context_from_ui(input$context_sources)
      ravel_context_with_preview(
        context,
        pending_action = rv$pending_action,
        preview_text = input$code_preview
      )
    })

    output$model_ui <- shiny::renderUI({
      provider <- ravel_get_provider(input$provider)
      shiny::selectizeInput(
        "model",
        "Model",
        choices = provider$models,
        selected = provider$default_model,
        options = list(create = TRUE)
      )
    })

    output$auth_status <- shiny::renderText({
      status <- ravel_auth_status(input$provider)
      sprintf(
        "Auth mode: %s\nConfigured: %s\n%s",
        status$mode,
        if (isTRUE(status$configured)) "yes" else "no",
        status$detail
      )
    })

    output$conversation_ui <- shiny::renderUI({
      messages <- rv$messages
      if (nzchar(rv$partial)) {
        messages <- c(messages, list(list(role = "assistant", content = rv$partial)))
      }
      ravel_render_messages_ui(messages, waiting = rv$is_waiting && !nzchar(rv$partial))
    })
    output$mcp_buttons <- shiny::renderUI({
      if (!identical(rv$pending_action$type %||% "", "mcp_approval")) {
        return(NULL)
      }
      shiny::tagList(
        shiny::actionButton("approve_mcp", "Approve MCP", class = "btn-primary"),
        shiny::actionButton("reject_mcp", "Reject MCP")
      )
    })

    output$chat_status <- shiny::renderUI({
      if (isTRUE(rv$is_waiting)) {
        return(shiny::HTML(paste(
          "<div class='ravel-status-chip ravel-status-chip-waiting'>",
          "<span class='ravel-spinner' aria-hidden='true'></span>",
          "Working...",
          "</div>"
        )))
      }

      if (!length(rv$messages)) {
        return(shiny::HTML(
          "<div class='ravel-status-chip'>Ready</div>"
        ))
      }

      if (!is.null(rv$pending_action)) {
        return(shiny::HTML(
          "<div class='ravel-status-chip'>Review pending action</div>"
        ))
      }

      shiny::HTML("<div class='ravel-status-chip'>Ready</div>")
    })

    output$context_basis <- shiny::renderUI({
      ravel_context_basis_html(live_context())
    })

    shiny::observe({
      rv$messages
      rv$is_waiting
      session$sendCustomMessage("ravel-scroll-chat", list(id = "ravel-chat-scroll"))
      shiny::updateActionButton(
        session,
        "send",
        label = if (isTRUE(rv$is_waiting)) "Waiting..." else "Send To Ravel"
      )
    })

    shiny::observe({
      rv$last_context <- live_context()
    })

    shiny::observeEvent(input$refresh_context, {
      context_refresh_nonce(context_refresh_nonce() + 1L)
      shiny::showNotification("Context refreshed.", type = "message")
    })

    shiny::observeEvent(input$clear_history, {
      if (!is.null(rv$job)) ravel_cancel_chat(rv$job)
      rv$job <- NULL
      rv$partial <- ""
      rv$messages <- list()
      set_pending_actions()
      rv$is_waiting <- FALSE
      state <- ravel_runtime_state()
      state$chat_history <- list()
      ravel_set_runtime_state(state)
      shiny::updateTextAreaInput(session, "code_preview", value = "")
    })

    shiny::observeEvent(input$send, {
      if (isTRUE(rv$is_waiting)) {
        shiny::showNotification("Ravel is still working on the previous request.", type = "warning")
        return()
      }

      req_prompt <- trimws(input$prompt %||% "")
      if (!nzchar(req_prompt)) {
        shiny::showNotification("Enter a prompt first.", type = "warning")
        return()
      }

      history <- rv$messages
      user_message <- list(role = "user", content = req_prompt)
      provider_label <- ravel_get_provider(input$provider)$label
      thinking_id <- "ravel-thinking"

      rv$messages <- c(rv$messages, list(user_message))
      rv$is_waiting <- TRUE
      shiny::updateTextAreaInput(session, "prompt", value = "")
      shiny::showNotification(
        sprintf("Waiting for %s...", provider_label),
        id = thinking_id,
        duration = NULL,
        closeButton = FALSE,
        type = "message"
      )

      context_refresh_nonce(context_refresh_nonce() + 1L)
      context <- live_context()
      rv$last_context <- context
      rv$partial <- ""
      job <- tryCatch(ravel_start_chat(
        req_prompt, input$provider, input$model,
        context, history
      ), error = function(e) e)
      if (inherits(job, "error")) {
        rv$is_waiting <- FALSE
        shiny::removeNotification(thinking_id)
        shiny::showNotification(conditionMessage(job), type = "error", duration = NULL)
      } else {
        rv$job <- job
      }
    })

    shiny::observe({
      if (is.null(rv$job) || !isTRUE(rv$is_waiting)) {
        return()
      }
      shiny::invalidateLater(100, session)
      progress <- ravel_poll_chat(rv$job)
      rv$partial <- progress$text
      if (progress$state == "running") {
        return()
      }
      rv$is_waiting <- FALSE
      rv$job <- NULL
      rv$partial <- ""
      shiny::removeNotification("ravel-thinking")
      if (progress$state == "completed") {
        rv$messages <- c(rv$messages, list(progress$result$message))
        rv$usage <- progress$result$message$usage
        set_pending_actions(progress$result$actions)
      } else {
        rv$messages <- c(rv$messages, list(list(
          role = "system",
          content = paste("Request", progress$state, progress$error %||% "")
        )))
      }
    })

    shiny::observeEvent(input$stop_request, {
      if (!is.null(rv$job)) ravel_cancel_chat(rv$job)
    })
    session$onSessionEnded(function() {
      shiny::isolate(if (!is.null(rv$job)) ravel_cancel_chat(rv$job))
    })

    output$usage_summary <- shiny::renderText({
      if (is.null(rv$usage)) {
        return("")
      }
      usage <- rv$usage
      if (identical(usage$source, "unavailable")) return("Provider did not report token usage.")
      paste(c(
        paste("Input:", usage$input_tokens %||% "unknown", "tokens"),
        paste("Output:", usage$output_tokens %||% "unknown", "tokens"),
        if (!is.null(usage$estimated_cost)) {
          sprintf("Estimated cost: %.4f %s", usage$estimated_cost, usage$currency %||% "")
        }
      ), collapse = "\n")
    })
    shiny::observeEvent(input$save_privacy, {
      policy <- ravel_context_policy()
      policy$schema_only <- isTRUE(input$schema_only)
      policy$excluded_columns <- trimws(strsplit(input$excluded_columns, ",", fixed = TRUE)[[1]])
      ravel_set_setting("context_policy", policy)
      context_refresh_nonce(context_refresh_nonce() + 1L)
    })
    shiny::observeEvent(input$inspect_context, {
      context <- ravel_prepare_chat_context(input$prompt %||% "", live_context())
      shiny::showModal(shiny::modalDialog(
        title = "Outgoing context", shiny::tags$pre(ravel_context_preview(context)),
        size = "l", easyClose = TRUE
      ))
    })
    shiny::observeEvent(input$prepare_tool, {
      code <- ravel_tool_preview(
        input$analysis_tool, input$tool_object,
        input$tool_other, input$tool_keys, input$code_preview
      )
      set_pending_actions(list(ravel_preview_code(code, label = "Run selected analysis tool")))
    })
    shiny::observeEvent(input$remember_decision, {
      result <- tryCatch(ravel_remember(input$memory_key, input$memory_text), error = function(e) e)
      if (inherits(result, "error")) {
        shiny::showNotification(conditionMessage(result), type = "error")
      } else {
        shiny::showNotification("Decision saved for this project in this session.")
      }
    })
    shiny::observeEvent(input$prepare_undo, {
      action <- tryCatch(ravel_stage_undo(input$undo_id), error = function(e) e)
      if (inherits(action, "error")) {
        shiny::showNotification(conditionMessage(action), type = "error")
      } else {
        set_pending_actions(list(action))
      }
    })

    shiny::observeEvent(input$run_code, {
      code <- input$code_preview %||% ""
      if (identical(rv$pending_action$type %||% "", "mcp_approval")) {
        shiny::showNotification(
          "Review this remote MCP call with Approve MCP or Reject MCP.",
          type = "warning"
        )
        return()
      }
      if (!nzchar(trimws(code))) {
        shiny::showNotification("No staged code is available.", type = "warning")
        return()
      }

      action <- rv$pending_action
      if (!is.null(action) && action$type %in%
        c(
          "patch_file", "undo_file", "write_file", "append_file", "export_plot",
          "clean_run", "profile_code"
        )) {
        if (!identical(code, ravel_action_preview_text(action))) {
          shiny::showNotification(
            "This is a structured action. Prepare a new preview to change it.",
            type = "warning"
          )
          return()
        }
        result <- tryCatch(ravel_apply_action(ravel_approve_action(action)), error = function(e) e)
        if (inherits(result, "error")) {
          shiny::showNotification(conditionMessage(result), type = "error")
        } else {
          rv$messages <- c(rv$messages, list(list(
            role = "system",
            content = paste(utils::capture.output(utils::str(result)), collapse = "\n")
          )))
          advance_pending_action()
        }
        return()
      }
      if (is.null(action) || !identical(action$type, "run_code")) {
        action <- ravel_preview_code(code, provider = input$provider, model = input$model)
      } else {
        action$payload$code <- code
      }

      action <- ravel_approve_action(action)
      result <- tryCatch(
        ravel_run_code(action, approve = FALSE),
        error = function(e) e
      )

      if (inherits(result, "error")) {
        shiny::showNotification(conditionMessage(result), type = "error", duration = NULL)
        return()
      }

      output_text <- paste(
        c(result$output, result$messages, result$warnings, result$error),
        collapse = "\n"
      )
      rv$messages <- c(
        rv$messages,
        list(list(role = "system", content = paste("Execution result:\n", output_text)))
      )
      if (inherits(result$value, "ravel_action")) {
        advance_pending_action(list(result$value))
      } else {
        advance_pending_action()
      }
      shiny::showNotification("Code executed through Ravel.", type = "message")
    })

    shiny::observeEvent(input$insert_code, {
      code <- input$code_preview %||% ""
      if (identical(rv$pending_action$type %||% "", "mcp_approval")) {
        shiny::showNotification(
          "Remote MCP arguments cannot be inserted as code.",
          type = "warning"
        )
        return()
      }
      if (!nzchar(trimws(code))) {
        shiny::showNotification("No staged text is available.", type = "warning")
        return()
      }

      result <- tryCatch(
        ravel_insert_active_doc(code),
        error = function(e) e
      )

      if (inherits(result, "error")) {
        shiny::showNotification(conditionMessage(result), type = "error", duration = NULL)
      } else {
        advance_pending_action()
        shiny::showNotification("Inserted into the active document.", type = "message")
      }
    })

    respond_to_mcp <- function(approve) {
      action <- rv$pending_action
      if (is.null(action) || !identical(action$type, "mcp_approval")) {
        shiny::showNotification("No remote MCP call is waiting for review.", type = "warning")
        return()
      }

      rv$is_waiting <- TRUE
      turn <- tryCatch(
        ravel_complete_mcp_approval(action, approve = approve),
        error = function(e) e
      )
      rv$is_waiting <- FALSE

      if (inherits(turn, "error")) {
        shiny::showNotification(conditionMessage(turn), type = "error", duration = NULL)
        return()
      }

      rv$messages <- c(rv$messages, list(turn$message))
      advance_pending_action(turn$actions)
      notification <- if (isTRUE(approve)) {
        "MCP call approved and continued."
      } else {
        "MCP call rejected and continued."
      }
      shiny::showNotification(notification, type = "message")
    }

    shiny::observeEvent(input$approve_mcp, respond_to_mcp(TRUE))
    shiny::observeEvent(input$reject_mcp, respond_to_mcp(FALSE))

    shiny::observeEvent(input$done, {
      shiny::stopApp(invisible(NULL))
    })

    shiny::observeEvent(input$cancel, {
      shiny::stopApp(invisible(NULL))
    })
  }

  shiny::runGadget(ui, server, viewer = ravel_gadget_viewer("chat"))
}

ravel_launch_settings_gadget <- function() {
  settings <- ravel_read_settings()
  providers <- ravel_list_providers()

  ui <- miniUI::miniPage(
    miniUI::gadgetTitleBar("Ravel Setup"),
    miniUI::miniContentPanel(
      shiny::tabsetPanel(
        id = "setup_tabs",
        shiny::tabPanel(
          "Overview",
          shiny::p(
            paste(
              "Ravel should be easy to install, easy to trust, and easy to recover",
              "when setup goes wrong."
            )
          ),
          shiny::fluidRow(
            shiny::column(
              width = 4,
              shiny::actionButton("refresh_status", "Refresh Checks")
            ),
            shiny::column(
              width = 4,
              shiny::actionButton("open_chat", "Open Chat", class = "btn-primary")
            )
          ),
          shiny::tags$br(),
          shiny::verbatimTextOutput("setup_summary"),
          shiny::tableOutput("doctor_table")
        ),
        shiny::tabPanel(
          "Provider Setup",
          shiny::selectInput(
            "provider",
            "Provider",
            choices = stats::setNames(providers$provider, providers$label),
            selected = settings$default_provider
          ),
          shiny::uiOutput("openai_mode_ui"),
          shiny::verbatimTextOutput("provider_status"),
          shiny::verbatimTextOutput("provider_actions"),
          shiny::uiOutput("credential_inputs"),
          shiny::checkboxInput(
            "persist",
            "Persist secrets with keyring when available",
            value = TRUE
          ),
          shiny::fluidRow(
            shiny::column(
              width = 4,
              shiny::actionButton("save_auth", "Save Credentials", class = "btn-primary")
            ),
            shiny::column(width = 4, shiny::actionButton("launch_login", "Launch Sign-In")),
            shiny::column(width = 4, shiny::actionButton("verify_provider", "Verify Connection"))
          ),
          shiny::tags$br(),
          shiny::fluidRow(
            shiny::column(width = 4, shiny::actionButton("open_docs", "Open Docs")),
            shiny::column(width = 4, shiny::actionButton("open_keys", "Open Key Page")),
            shiny::column(width = 4, shiny::actionButton("clear_auth", "Clear Stored Auth"))
          )
        )
      )
    )
  )

  server <- function(input, output, session) {
    refresh_counter <- shiny::reactiveVal(0L)

    refresh_status <- function() {
      refresh_counter(refresh_counter() + 1L)
    }

    provider_name <- shiny::reactive({
      input$provider %||% settings$default_provider %||% "openai"
    })

    doctor <- shiny::reactive({
      refresh_counter()
      ravel_doctor()
    })

    provider_info <- shiny::reactive({
      refresh_counter()
      ravel_provider_setup_info(provider_name())
    })

    output$setup_summary <- shiny::renderText({
      checks <- doctor()
      ready_providers <- vapply(ravel_ready_providers(), `[[`, character(1), "provider")

      if (length(ready_providers)) {
        paste(
          sprintf("Ready providers: %s.", paste(ready_providers, collapse = ", ")),
          "",
          "Open chat now, or keep configuring more providers while you are here.",
          "",
          sprintf("%d of %d checks are currently passing.", sum(checks$ok), nrow(checks)),
          sep = "\n"
        )
      } else {
        paste(
          "No provider is fully ready yet.",
          "",
          "Use the Provider Setup tab to sign in with OpenAI or Copilot,",
          "or save an API key for Gemini or Anthropic.",
          "",
          sprintf("%d of %d checks are currently passing.", sum(checks$ok), nrow(checks)),
          sep = "\n"
        )
      }
    })

    output$doctor_table <- shiny::renderTable(
      {
        checks <- doctor()
        data.frame(
          Check = checks$check,
          Ready = ifelse(checks$ok, "yes", "no"),
          Detail = checks$detail,
          Fix = checks$fix,
          check.names = FALSE,
          stringsAsFactors = FALSE
        )
      },
      striped = TRUE,
      bordered = TRUE,
      spacing = "xs"
    )

    output$openai_mode_ui <- shiny::renderUI({
      if (!identical(provider_name(), "openai")) {
        return(NULL)
      }

      shiny::selectInput(
        "openai_auth_mode",
        "OpenAI auth mode",
        choices = c(
          auto = "auto",
          api_key = "api_key",
          codex_cli = "codex_cli"
        ),
        selected = ravel_read_settings()$provider_auth_modes$openai %||% "auto"
      )
    })

    output$provider_status <- shiny::renderText({
      info <- provider_info()
      status <- info$auth
      paste(
        sprintf("Provider: %s", info$label),
        sprintf("Configured: %s", if (isTRUE(status$configured)) "yes" else "no"),
        sprintf("Available locally: %s", if (isTRUE(status$available)) "yes" else "no"),
        sprintf("Auth mode: %s", status$mode),
        status$detail,
        sep = "\n"
      )
    })

    output$provider_actions <- shiny::renderText({
      info <- provider_info()
      caps <- ravel_provider_capabilities(provider_name())
      lines <- c(
        sprintf("Supported auth modes: %s", paste(caps$auth_modes, collapse = ", ")),
        sprintf("Default model: %s", caps$default_model),
        if (!is.null(info$login$command)) sprintf("Login command: %s", info$login$command),
        if (!is.null(info$binary)) sprintf("Detected CLI: %s", info$binary),
        if (!is.null(info$docs_url)) sprintf("Docs: %s", info$docs_url),
        if (!is.null(info$api_keys_url)) sprintf("API keys / console: %s", info$api_keys_url)
      )
      paste(lines, collapse = "\n")
    })

    output$credential_inputs <- shiny::renderUI({
      switch(provider_name(),
        openai = shiny::tagList(
          shiny::passwordInput("openai_key", "OpenAI API key", value = ""),
          shiny::textAreaInput(
            "openai_mcp_tools_json",
            "Remote MCP servers (JSON, optional)",
            value = ravel_mcp_tools_to_json(ravel_read_settings()$openai_mcp_tools %||% list()),
            rows = 8,
            width = "100%"
          ),
          shiny::helpText(
            "Leave this blank if you prefer the official Codex CLI sign-in path.",
            paste(
              "The saved auth mode controls whether Ravel prefers API requests,",
              "Codex CLI, or auto fallback."
            ),
            paste(
              "Remote MCP servers must use HTTPS. Ravel shows each tool call and its",
              "arguments for approval before data is sent; use require_approval: never only",
              "for a server and data flow you have already reviewed."
            )
          )
        ),
        gemini = shiny::tagList(
          shiny::passwordInput("gemini_key", "Gemini API key", value = ""),
          shiny::passwordInput(
            "gemini_token",
            "Externally managed Gemini OAuth access token",
            value = ""
          ),
          shiny::textInput(
            "gemini_user_project",
            "Google Cloud user project (required with OAuth access token)",
            value = ravel_gemini_user_project()
          ),
          shiny::helpText(
            paste(
              "Use an auth or appropriately restricted Gemini API key for the simplest setup.",
              "For OAuth, obtain and refresh the access token with an official Google flow;",
              "Ravel sends it with the required Google Cloud user-project header."
            )
          )
        ),
        anthropic = shiny::tagList(
          shiny::passwordInput("anthropic_key", "Anthropic API key", value = ""),
          shiny::helpText("Anthropic support is API-key only. Consumer Claude login is not used.")
        ),
        ollama = shiny::tagList(
          shiny::textInput(
            "ollama_model", "Installed local model",
            ravel_get_setting("ollama_model", "")
          ),
          shiny::textInput("ollama_url", "Loopback server URL", ravel_get_setting("ollama_url")),
          shiny::helpText("No model is downloaded. Cloud model routes are blocked.")
        ),
        copilot = shiny::tagList(
          shiny::helpText(
            "Copilot uses the official Copilot CLI login flow or a supported GitHub token.",
            "No separate API key field is required here."
          )
        )
      )
    })

    shiny::observeEvent(input$refresh_status, {
      refresh_status()
      shiny::showNotification("Ravel readiness checks refreshed.", type = "message")
    })

    shiny::observeEvent(input$save_auth, {
      selected_provider <- provider_name()
      ravel_set_setting("default_provider", selected_provider)
      if (selected_provider == "ollama") {
        checked <- tryCatch(
          {
            ravel_ollama_model(input$ollama_model)
            old_url <- ravel_get_setting("ollama_url")
            ravel_set_setting("ollama_url", input$ollama_url)
            tryCatch(ravel_ollama_url(), error = function(e) {
              ravel_set_setting("ollama_url", old_url)
              stop(e)
            })
            ravel_set_setting("ollama_model", input$ollama_model)
          },
          error = function(e) e
        )
        if (inherits(checked, "error")) {
          shiny::showNotification(conditionMessage(checked), type = "error")
          return()
        }
      }

      if (identical(selected_provider, "openai")) {
        modes <- ravel_get_setting("provider_auth_modes", default = list())
        modes$openai <- input$openai_auth_mode %||% "auto"
        ravel_set_setting("provider_auth_modes", modes)
        mcp_tools <- tryCatch(
          ravel_mcp_tools_from_json(input$openai_mcp_tools_json %||% ""),
          error = function(e) e
        )
        if (inherits(mcp_tools, "error")) {
          shiny::showNotification(conditionMessage(mcp_tools), type = "error", duration = NULL)
          return()
        }
        ravel_set_setting("openai_mcp_tools", mcp_tools)
      }

      if (nzchar(trimws(input$openai_key %||% ""))) {
        ravel_set_api_key("openai", trimws(input$openai_key), persist = input$persist)
      }
      if (nzchar(trimws(input$gemini_key %||% ""))) {
        ravel_set_api_key("gemini", trimws(input$gemini_key), persist = input$persist)
      }
      if (nzchar(trimws(input$gemini_token %||% ""))) {
        ravel_set_bearer_token("gemini", trimws(input$gemini_token), persist = input$persist)
      }
      if (identical(selected_provider, "gemini")) {
        ravel_set_setting("gemini_user_project", trimws(input$gemini_user_project %||% ""))
      }
      if (nzchar(trimws(input$anthropic_key %||% ""))) {
        ravel_set_api_key("anthropic", trimws(input$anthropic_key), persist = input$persist)
      }

      refresh_status()
      shiny::showNotification("Ravel setup updated.", type = "message")
    })

    shiny::observeEvent(input$launch_login, {
      result <- tryCatch(
        {
          ravel_launch_login(provider_name(), mode = input$openai_auth_mode %||% NULL)
          NULL
        },
        error = function(e) e
      )

      if (inherits(result, "error")) {
        shiny::showNotification(conditionMessage(result), type = "error", duration = NULL)
      } else {
        shiny::showNotification(
          sprintf("Launched the official %s sign-in flow.", provider_info()$label),
          type = "message"
        )
      }
    })

    shiny::observeEvent(input$verify_provider, {
      verification <- ravel_verify_provider(provider_name())
      refresh_status()

      if (isTRUE(verification$ok)) {
        shiny::showNotification(
          sprintf("%s verified successfully.", provider_info()$label),
          type = "message"
        )
      } else {
        shiny::showNotification(
          paste("Provider verification failed:", verification$content),
          type = "error",
          duration = NULL
        )
      }
    })

    shiny::observeEvent(input$open_docs, {
      ravel_open_provider_page(provider_name(), "docs")
    })

    shiny::observeEvent(input$open_keys, {
      result <- tryCatch(
        {
          ravel_open_provider_page(provider_name(), "api_keys")
          NULL
        },
        error = function(e) e
      )
      if (inherits(result, "error")) {
        shiny::showNotification(conditionMessage(result), type = "error", duration = NULL)
      }
    })

    shiny::observeEvent(input$clear_auth, {
      ravel_logout(provider_name())
      refresh_status()
      shiny::showNotification(
        sprintf("Cleared stored auth for %s.", provider_name()),
        type = "message"
      )
    })

    shiny::observeEvent(input$open_chat, {
      if (!ravel_has_ready_provider()) {
        shiny::showNotification(
          "Finish at least one provider setup path before opening chat.",
          type = "warning"
        )
        return()
      }
      shiny::stopApp("chat")
    })

    shiny::observeEvent(input$done, {
      shiny::stopApp(invisible(NULL))
    })

    shiny::observeEvent(input$cancel, {
      shiny::stopApp(invisible(NULL))
    })
  }

  result <- shiny::runGadget(ui, server, viewer = ravel_gadget_viewer("settings"))
  if (identical(result, "chat")) {
    return(invisible(ravel_launch_chat_gadget()))
  }
  invisible(result)
}
