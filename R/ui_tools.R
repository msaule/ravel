ravel_tool_preview <- function(tool, object = "", other = "", keys = "", code = "") {
  literal <- function(x) paste(deparse(x, width.cutoff = 80L), collapse = "\n")
  target <- paste0("get(", literal(object), ", inherits = TRUE)")
  second <- paste0("get(", literal(other), ", inherits = TRUE)")
  keys <- trimws(strsplit(keys, ",", fixed = TRUE)[[1]])
  keys <- keys[nzchar(keys)]
  switch(tool,
    health = paste0("ravel::ravel_data_health(", target, ", keys = ", literal(keys), ")"),
    compare = paste0(
      "ravel::ravel_compare_data(", target, ", ", second,
      ", keys = ", literal(keys), ")"
    ),
    join = paste0(
      "ravel::ravel_join_audit(", target, ", ", second,
      ", by = ", literal(keys), ")"
    ),
    diagnostics = paste0("ravel::ravel_diagnose_model(", target, ")"),
    effects = paste0("ravel::ravel_model_effects(", target, ", newdata = ", second, ")"),
    plot = paste0("ravel::ravel_summarize_plot(", target, ")"),
    table = paste0("ravel::ravel_table_context(", target, ")"),
    repro = "ravel::ravel_reproducibility_check()",
    targets = "ravel::ravel_targets_context()",
    report = "ravel::ravel_report_check()",
    reprex = paste0("ravel::ravel_stage_reprex(", literal(code), ")"),
    profile = paste0("ravel::ravel_stage_profile(", literal(code), ")"),
    cli::cli_abort("Unknown analysis tool.")
  )
}
