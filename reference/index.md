# Package index

## Addins and setup

- [`ravel_chat_addin()`](https://msaule.dev/ravel/reference/ravel_chat_addin.md)
  : Launch the Ravel chat addin
- [`ravel_settings_addin()`](https://msaule.dev/ravel/reference/ravel_settings_addin.md)
  : Launch the Ravel settings addin
- [`ravel_setup_addin()`](https://msaule.dev/ravel/reference/ravel_setup_addin.md)
  : Launch the Ravel setup assistant
- [`ravel_doctor()`](https://msaule.dev/ravel/reference/ravel_doctor.md)
  : Inspect local Ravel readiness
- [`ravel_verify_provider()`](https://msaule.dev/ravel/reference/ravel_verify_provider.md)
  : Verify a provider with a tiny live prompt

## Context and orchestration

- [`ravel_collect_context()`](https://msaule.dev/ravel/reference/ravel_collect_context.md)
  : Collect context for a Ravel chat turn
- [`ravel_chat_turn()`](https://msaule.dev/ravel/reference/ravel_chat_turn.md)
  : Run one chat turn through a provider
- [`ravel_list_project_files()`](https://msaule.dev/ravel/reference/ravel_list_project_files.md)
  : List project files for context gathering
- [`ravel_list_providers()`](https://msaule.dev/ravel/reference/ravel_list_providers.md)
  : List configured providers
- [`ravel_provider_capabilities()`](https://msaule.dev/ravel/reference/ravel_provider_capabilities.md)
  : Report provider capabilities
- [`ravel_start_chat()`](https://msaule.dev/ravel/reference/ravel_start_chat.md)
  : Start a cancellable background chat request
- [`ravel_poll_chat()`](https://msaule.dev/ravel/reference/ravel_poll_chat.md)
  [`ravel_cancel_chat()`](https://msaule.dev/ravel/reference/ravel_poll_chat.md)
  : Read progress or cancel a background chat
- [`ravel_usage_summary()`](https://msaule.dev/ravel/reference/ravel_usage_summary.md)
  : Summarize reported token usage and estimated cost
- [`ravel_discover_local_model()`](https://msaule.dev/ravel/reference/ravel_discover_local_model.md)
  : Discover a local Ollama model's capabilities
- [`ravel_context_preview()`](https://msaule.dev/ravel/reference/ravel_context_preview.md)
  : Preview the exact serialized context used in a provider prompt
- [`ravel_set_context_policy()`](https://msaule.dev/ravel/reference/ravel_set_context_policy.md)
  : Configure outgoing context controls
- [`ravel_remember()`](https://msaule.dev/ravel/reference/ravel_remember.md)
  : Remember an explicitly supplied analysis decision
- [`ravel_project_memory()`](https://msaule.dev/ravel/reference/ravel_project_memory.md)
  : Read or forget project decisions
- [`ravel_search_docs()`](https://msaule.dev/ravel/reference/ravel_search_docs.md)
  : Retrieve cited passages from local project documentation
- [`ravel_mcp_tool()`](https://msaule.dev/ravel/reference/ravel_mcp_tool.md)
  : Declare a remote MCP tool for OpenAI Responses API calls
- [`ravel_mcp_tools()`](https://msaule.dev/ravel/reference/ravel_mcp_tools.md)
  : Normalize MCP tool definitions for provider requests
- [`ravel_read_history()`](https://msaule.dev/ravel/reference/ravel_read_history.md)
  : Read recent Ravel history entries

## Auth and settings

- [`ravel_auth_status()`](https://msaule.dev/ravel/reference/ravel_auth_status.md)
  : Report provider auth status
- [`ravel_login()`](https://msaule.dev/ravel/reference/ravel_login.md) :
  Start a provider login flow
- [`ravel_logout()`](https://msaule.dev/ravel/reference/ravel_logout.md)
  : Logout a provider from Ravel-managed credentials
- [`ravel_launch_login()`](https://msaule.dev/ravel/reference/ravel_launch_login.md)
  : Launch an official provider login flow
- [`ravel_open_provider_page()`](https://msaule.dev/ravel/reference/ravel_open_provider_page.md)
  : Open an official provider documentation or key-management page
- [`ravel_set_api_key()`](https://msaule.dev/ravel/reference/ravel_set_api_key.md)
  : Store an API key for a provider
- [`ravel_set_bearer_token()`](https://msaule.dev/ravel/reference/ravel_set_bearer_token.md)
  : Store an externally managed OAuth access token for a provider
- [`ravel_get_setting()`](https://msaule.dev/ravel/reference/ravel_get_setting.md)
  : Get a Ravel setting
- [`ravel_set_setting()`](https://msaule.dev/ravel/reference/ravel_set_setting.md)
  : Set a Ravel setting

## Safe actions and analysis helpers

- [`ravel_preview_code()`](https://msaule.dev/ravel/reference/ravel_preview_code.md)
  : Preview generated code as a staged action
- [`ravel_run_code()`](https://msaule.dev/ravel/reference/ravel_run_code.md)
  : Run R code with explicit approval semantics
- [`ravel_apply_action()`](https://msaule.dev/ravel/reference/ravel_apply_action.md)
  : Execute a staged action
- [`ravel_stage_file_write()`](https://msaule.dev/ravel/reference/ravel_stage_file_write.md)
  : Stage a file write action
- [`ravel_stage_patch()`](https://msaule.dev/ravel/reference/ravel_stage_patch.md)
  : Stage selected line edits with stale-file detection
- [`ravel_stage_undo()`](https://msaule.dev/ravel/reference/ravel_stage_undo.md)
  : Stage undo of a Ravel-managed file change
- [`ravel_approve_action()`](https://msaule.dev/ravel/reference/ravel_approve_action.md)
  : Approve a staged action
- [`ravel_reject_action()`](https://msaule.dev/ravel/reference/ravel_reject_action.md)
  : Reject a staged action
- [`ravel_summarize_object()`](https://msaule.dev/ravel/reference/ravel_summarize_object.md)
  : Summarize an R object for provider context
- [`ravel_summarize_model()`](https://msaule.dev/ravel/reference/ravel_summarize_model.md)
  : Summarize a model object
- [`ravel_interpret_model()`](https://msaule.dev/ravel/reference/ravel_interpret_model.md)
  : Interpret a model in plain English
- [`ravel_suggest_diagnostics()`](https://msaule.dev/ravel/reference/ravel_suggest_diagnostics.md)
  : Suggest diagnostics for a model
- [`ravel_draft_quarto_section()`](https://msaule.dev/ravel/reference/ravel_draft_quarto_section.md)
  : Draft a Quarto section from analysis context

## Data quality and model diagnostics

- [`ravel_data_health()`](https://msaule.dev/ravel/reference/ravel_data_health.md)
  [`print(`*`<ravel_data_health>`*`)`](https://msaule.dev/ravel/reference/ravel_data_health.md)
  : Inspect data quality without changing data
- [`ravel_compare_data()`](https://msaule.dev/ravel/reference/ravel_compare_data.md)
  : Compare a data frame before and after a transformation
- [`ravel_join_audit()`](https://msaule.dev/ravel/reference/ravel_join_audit.md)
  : Audit equality join keys without performing a join
- [`ravel_validation_code()`](https://msaule.dev/ravel/reference/ravel_validation_code.md)
  : Generate validation code from user-selected rules
- [`ravel_diagnose_model()`](https://msaule.dev/ravel/reference/ravel_diagnose_model.md)
  : Compute model diagnostics with explicit evidence
- [`ravel_model_effects()`](https://msaule.dev/ravel/reference/ravel_model_effects.md)
  : Predict outcomes or compute contrasts with uncertainty

## Reproducibility and execution evidence

- [`ravel_reproducibility_check()`](https://msaule.dev/ravel/reference/ravel_reproducibility_check.md)
  : Inspect reproducibility risks without executing project files
- [`ravel_stage_reprex()`](https://msaule.dev/ravel/reference/ravel_stage_reprex.md)
  : Stage a reproducible example for a fresh R process
- [`ravel_targets_context()`](https://msaule.dev/ravel/reference/ravel_targets_context.md)
  : Read targets error and dependency metadata
- [`ravel_stage_targets_inspection()`](https://msaule.dev/ravel/reference/ravel_stage_targets_inspection.md)
  : Stage inspection of current targets dependencies and outdated
  targets
- [`ravel_stage_profile()`](https://msaule.dev/ravel/reference/ravel_stage_profile.md)
  : Stage profiling and optional output comparison in a fresh R process
- [`ravel_result_reference()`](https://msaule.dev/ravel/reference/ravel_result_reference.md)
  : Reference a value produced by an approved action
- [`ravel_report_check()`](https://msaule.dev/ravel/reference/ravel_report_check.md)
  : Check recorded report results and Quarto execution settings

## Plots and database queries

- [`ravel_summarize_plot()`](https://msaule.dev/ravel/reference/ravel_summarize_plot.md)
  : Summarize a ggplot without sharing its raw data
- [`ravel_stage_plot_export()`](https://msaule.dev/ravel/reference/ravel_stage_plot_export.md)
  : Stage a plot export
- [`ravel_image_attachment()`](https://msaule.dev/ravel/reference/ravel_image_attachment.md)
  : Select an image attachment for a provider request
- [`ravel_table_context()`](https://msaule.dev/ravel/reference/ravel_table_context.md)
  : Inspect a lazy database table without collecting its rows

## Developer internals

- [`ravel_new_action()`](https://msaule.dev/ravel/reference/ravel_new_action.md)
  : Create a new staged Ravel action
