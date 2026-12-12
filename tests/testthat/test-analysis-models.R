test_that("glm diagnostics use their own branch and computed evidence", {
  model <- stats::glm(am ~ wt, mtcars, family = stats::binomial())
  suggestions <- ravel_suggest_diagnostics(model)
  expect_true(any(grepl("separation", suggestions)))
  result <- ravel_diagnose_model(model)
  expect_true(result$computed$converged)
  expect_equal(result$computed$family, "binomial")
  expect_equal(result$computed$n, nrow(mtcars))
  expect_equal(result$recommended_status, "not executed")
  interpretation <- ravel_interpret_model(model)
  expect_match(interpretation, "link scale", fixed = TRUE)
  expect_false(grepl("rank importance", interpretation, fixed = TRUE) &&
                 !grepl("do not rank importance", interpretation, fixed = TRUE))
})

test_that("linear diagnostics report aliases and influence without dropping rows", {
  data <- transform(mtcars, wt_copy = wt)
  model <- stats::lm(mpg ~ wt + wt_copy, data)
  result <- ravel_diagnose_model(model)
  expect_equal(result$computed$aliased_terms, "wt_copy")
  expect_type(result$computed$influential_count, "integer")
  expect_match(result$cautions, "not automatic exclusion", fixed = TRUE)
})

test_that("effects use the explicit prediction population and report response scale", {
  skip_if_not_installed("marginaleffects")
  model <- stats::lm(mpg ~ wt, mtcars)
  data <- data.frame(wt = c(2, 3))
  result <- ravel_model_effects(model, data)
  expect_equal(result$results$estimate, as.numeric(stats::predict(model, data)))
  expect_equal(result$scale, "response")
  expect_equal(result$population_rows, 2)
  expect_equal(nrow(ravel_model_effects(model, data, average = TRUE)$results), 1)
  expect_true("estimate" %in% names(ravel_model_effects(model, data, "wt")$results))
})

test_that("optional diagnostics are executed only on request", {
  skip_if_not_installed("performance")
  model <- stats::lm(mpg ~ wt + hp, mtcars)
  expect_null(ravel_diagnose_model(model)$optional)
  expect_true(is.data.frame(ravel_diagnose_model(model, extended = TRUE)$optional$collinearity))
})
