#' Compute model diagnostics with explicit evidence
#'
#' @param model A fitted lm or glm object.
#' @param extended Also run optional performance checks when installed.
#' @return A list of computed evidence, cautions, and recommended checks.
#' @export
ravel_diagnose_model <- function(model, extended = FALSE) {
  if (!inherits(model, "lm")) cli::cli_abort("Supported models are lm and glm.")
  safe <- function(expr) tryCatch(expr, error = function(e) NULL)
  is_glm <- inherits(model, "glm")
  n <- stats::nobs(model)
  p <- model$rank
  cooks <- safe(stats::cooks.distance(model))
  leverage <- safe(stats::hatvalues(model))
  evidence <- list(
    n = n, rank = p, residual_df = stats::df.residual(model),
    aliased_terms = names(stats::coef(model))[is.na(stats::coef(model))],
    influential_count = if (length(cooks) && n > 0) sum(cooks > 4 / n, na.rm = TRUE),
    high_leverage_count = if (length(leverage) && n > 0) {
      sum(leverage > 2 * p / n, na.rm = TRUE)
    },
    thresholds = list(cooks = if (n > 0) 4 / n, leverage = if (n > 0) 2 * p / n)
  )
  cautions <- "Influence thresholds are screening heuristics, not automatic exclusion rules."
  if (is_glm) {
    evidence$converged <- model$converged
    evidence$family <- model$family$family
    evidence$link <- model$family$link
    if (model$family$family %in% c("poisson", "quasipoisson", "quasibinomial") &&
          stats::df.residual(model) > 0) {
      evidence$pearson_dispersion <- sum(stats::residuals(model, type = "pearson")^2,
        na.rm = TRUE
      ) / stats::df.residual(model)
    }
    if (model$family$family == "binomial") {
      evidence$extreme_fitted_count <- sum(model$fitted.values < 1e-8 |
                                             model$fitted.values > 1 - 1e-8)
      cautions <- c(cautions, "Extreme fitted values do not by themselves prove separation.")
    }
  }
  optional <- NULL
  if (extended) {
    ravel_require_optional("performance")
    optional <- list(
      collinearity = safe(as.data.frame(performance::check_collinearity(model))),
      overdispersion = if (is_glm) safe(performance::check_overdispersion(model))
    )
  }
  list(
    computed = evidence, optional = optional, cautions = cautions,
    recommended = ravel_suggest_diagnostics(model),
    recommended_status = "not executed"
  )
}

#' Predict outcomes or compute contrasts with uncertainty
#'
#' @param model A fitted model supported by marginaleffects.
#' @param newdata Explicit data frame defining the prediction population.
#' @param variables Optional contrasts specification for marginaleffects.
#' @param average Average over rows of newdata rather than return row-level results.
#' @param conf_level Confidence level.
#' @return Predictions or comparisons plus the scale and population definition.
#' @export
ravel_model_effects <- function(model, newdata, variables = NULL,
                                average = FALSE, conf_level = 0.95) {
  ravel_check_frame(newdata)
  ravel_require_optional("marginaleffects")
  args <- list(model = model, newdata = newdata, type = "response", conf_level = conf_level)
  if (is.null(variables)) {
    fun <- if (average) marginaleffects::avg_predictions else marginaleffects::predictions
  } else {
    args$variables <- variables
    fun <- if (average) marginaleffects::avg_comparisons else marginaleffects::comparisons
  }
  result <- do.call(fun, args)
  list(
    results = as.data.frame(result), scale = "response",
    population_rows = nrow(newdata), averaged = average,
    population = "Explicit newdata; rows receive equal weight.",
    caveat = "Model-based predictions and contrasts do not establish causation."
  )
}
