#' Reference a value produced by an approved action
#'
#' @param action_id ID of a successful run_code action in the current session.
#' @param label Short result label used in the evidence record.
#' @param inputs Named list of input objects to fingerprint for later stale checks.
#' @return Recorded value, code, input hashes, and a reproducible Quarto inline expression.
#'   The expression reruns the recorded code; review it before rendering.
#' @export
ravel_result_reference <- function(action_id, label = "result", inputs = list()) {
  result <- ravel_runtime_state()$execution_results[[action_id]]
  if (is.null(result)) cli::cli_abort("No successful recorded code execution for this action.")
  if (length(inputs) && (is.null(names(inputs)) || any(!nzchar(names(inputs))))) {
    cli::cli_abort("Name all provenance inputs.")
  }
  hashes <- vapply(inputs, digest::digest, character(1), algo = "sha256")
  # A local block preserves all reviewed expressions and avoids comma-separated expression syntax.
  expressions <- vapply(as.list(parse(text = result$code)), function(x) {
    paste(deparse(x, width.cutoff = 500L), collapse = " ")
  }, character(1))
  inline <- paste0("`r local({ ", paste(expressions, collapse = "; "), " })`")
  if (grepl("`", result$code, fixed = TRUE)) inline <- NULL
  reference <- list(
    action_id = action_id, label = label, value = result$value,
    code = result$code, executed_at = result$executed_at,
    input_hashes = hashes, inline = inline,
    note = "Provenance covers the reviewed execution and explicitly named inputs."
  )
  state <- ravel_runtime_state()
  state$result_references[[label]] <- reference
  ravel_set_runtime_state(state)
  reference
}

#' Check recorded report results and Quarto execution settings
#'
#' @param references List of result references, defaulting to current session records.
#' @param inputs Named list of current input objects used to detect changes.
#' @param path Optional Quarto file to inspect without rendering.
#' @return Stale or uncheckable evidence status and cache/freeze indicators.
#' @export
ravel_report_check <- function(references = NULL, inputs = list(), path = NULL) {
  references <- references %||% ravel_runtime_state()$result_references %||% list()
  current <- vapply(inputs, digest::digest, character(1), algo = "sha256")
  findings <- lapply(references, function(ref) {
    required <- names(ref$input_hashes)
    missing <- setdiff(required, names(current))
    changed <- required[required %in% names(current) &
                          ref$input_hashes != current[required]]
    changed <- changed[!is.na(changed)]
    list(
      label = ref$label, action_id = ref$action_id, missing_inputs = missing,
      changed_inputs = changed,
      status = if (length(changed)) {
        "stale"
      } else if (length(missing) || !length(required)) {
        "unverified"
      } else {
        "inputs_unchanged"
      }
    )
  })
  lines <- if (!is.null(path)) readLines(path, warn = FALSE) else character()
  numeric_prose <- grep("[0-9]", lines)
  list(
    results = findings,
    cache_lines = grep("^\\s*(#\\|\\s*)?cache\\s*:", lines),
    freeze_lines = grep("^\\s*freeze\\s*:", lines),
    numeric_lines_for_review = numeric_prose,
    note = paste(
      "Numeric lines are review candidates, not proof of unsupported claims.",
      "No document or cache is executed or refreshed."
    )
  )
}

#' Summarize a ggplot without sharing its raw data
#'
#' @param plot A ggplot object explicitly selected by the user.
#' @return Mappings, layers, scales, labels, and data dimensions.
#' @export
ravel_summarize_plot <- function(plot) {
  ravel_require_optional("ggplot2")
  if (!inherits(plot, "ggplot")) cli::cli_abort("Supply a ggplot object.")
  mapping <- function(x) lapply(x, function(value) paste(deparse(value), collapse = " "))
  list(
    kind = "ggplot", mapping = mapping(plot$mapping),
    layers = lapply(plot$layers, function(layer) {
      list(
        geom = class(layer$geom)[1L], stat = class(layer$stat)[1L],
        mapping = mapping(layer$mapping)
      )
    }),
    scales = lapply(plot$scales$scales, function(scale) {
      list(class = class(scale)[1L], aesthetics = scale$aesthetics)
    }),
    labels = lapply(ggplot2::get_labs(plot), function(x) {
      if (is.character(x)) x else paste(deparse(x), collapse = " ")
    }),
    rows = if (is.data.frame(plot$data)) nrow(plot$data),
    columns = if (is.data.frame(plot$data)) names(plot$data)
  )
}

#' Stage a plot export
#'
#' @param plot A ggplot object.
#' @param path Project-relative or absolute output path, with png or pdf extension.
#' @param width,height Output dimensions in inches.
#' @return An approval-gated file action with stale-file detection.
#' @export
ravel_stage_plot_export <- function(plot, path, width = 7, height = 5) {
  ravel_require_optional("ggplot2")
  if (!inherits(plot, "ggplot") || !tolower(tools::file_ext(path)) %in% c("png", "pdf")) {
    cli::cli_abort("Supply a ggplot and a PNG or PDF output path.")
  }
  stopifnot(
    is.numeric(width), is.numeric(height), length(width) == 1L,
    length(height) == 1L, is.finite(width), is.finite(height),
    width > 0, height > 0, width <= 50, height <= 50
  )
  path <- ravel_resolve_file_target(path)
  ravel_new_action(
    "export_plot", paste("Export", basename(path)),
    list(
      plot = plot, path = path, width = width, height = height,
      text = paste("Export plot to", path, "at", width, "x", height, "inches"),
      before_hash = ravel_file_fingerprint(path),
      safety = ravel_file_action_safety(path)
    )
  )
}

#' Select an image attachment for a provider request
#'
#' @param path PNG or JPEG file, at most 5 MB. No network request is made.
#' @return A bounded image attachment for context$images. Review via ravel_context_preview.
#' @export
ravel_image_attachment <- function(path) {
  path <- ravel_normalize_path(path)
  extension <- tolower(tools::file_ext(path))
  if (!file.exists(path) || dir.exists(path) || !extension %in% c("png", "jpg", "jpeg") ||
        file.info(path)$size > 5 * 1024^2 || file.info(path)$size == 0) {
    cli::cli_abort("Select a PNG or JPEG file of at most 5 MB.")
  }
  list(
    path = path, mime = if (extension == "png") "image/png" else "image/jpeg",
    bytes = file.info(path)$size, hash = ravel_file_fingerprint(path)
  )
}

ravel_image_data <- function(image) {
  current <- ravel_image_attachment(image$path)
  if (!identical(current$hash, image$hash)) {
    cli::cli_abort("Image changed since selection; review a fresh attachment.")
  }
  jsonlite::base64_enc(readBin(current$path, "raw", n = current$bytes))
}
