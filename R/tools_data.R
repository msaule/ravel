ravel_require_optional <- function(package) {
  if (!requireNamespace(package, quietly = TRUE)) {
    cli::cli_abort("Install optional package {.pkg {package}} to use this feature.")
  }
}

ravel_check_frame <- function(x) {
  if (!is.data.frame(x) || anyDuplicated(names(x))) {
    cli::cli_abort("Supply a data frame with unique column names.")
  }
}

#' Inspect data quality without changing data
#'
#' @param x A local data frame.
#' @param keys Optional column names forming a key.
#' @return A list of dimensions, column statistics, key counts, and suggested checks.
#' @export
ravel_data_health <- function(x, keys = character()) {
  ravel_check_frame(x)
  if (!all(keys %in% names(x))) cli::cli_abort("Unknown key columns.")
  columns <- lapply(x, function(col) {
    is_numeric <- is.numeric(col)
    finite <- if (is_numeric) col[is.finite(col)] else numeric()
    list(
      class = class(col), missing = sum(is.na(col)),
      distinct = length(unique(col)),
      nonfinite = if (is_numeric) sum(!is.finite(col) & !is.na(col)) else NULL,
      range = if (length(finite)) range(finite) else NULL,
      levels = if (is.factor(col)) nlevels(col) else NULL
    )
  })
  checks <- lapply(names(x), function(name) {
    quoted <- paste0("x[[", encodeString(name, quote = '"'), "]]")
    list(
      column = name,
      suggestion = paste0("stopifnot(!anyNA(", quoted, "))"),
      status = "candidate; confirm whether missing values are allowed"
    )
  })
  structure(list(
    rows = nrow(x), cols = ncol(x), columns = columns,
    duplicate_rows = sum(duplicated(x)), keys = keys,
    duplicate_keys = if (length(keys)) sum(duplicated(x[keys])) else NULL,
    missing_keys = if (length(keys)) sum(!stats::complete.cases(x[keys])) else NULL,
    suggested_checks = checks
  ), class = c("ravel_data_health", "list"))
}

#' @rdname ravel_data_health
#' @param ... Additional arguments passed to print.
#' @export
print.ravel_data_health <- function(x, ...) {
  cat(sprintf("Rows: %d   Columns: %d   Duplicate rows: %d\n", x$rows, x$cols, x$duplicate_rows))
  if (length(x$keys)) {
    cat(sprintf(
      "Key: %s   Duplicate keys: %d   Missing keys: %d\n",
      paste(x$keys, collapse = ", "), x$duplicate_keys, x$missing_keys
    ))
  }
  if (length(x$columns)) {
    table <- do.call(rbind, lapply(names(x$columns), function(name) {
      col <- x$columns[[name]]
      data.frame(
        column = name, type = paste(col$class, collapse = "/"),
        missing = col$missing, distinct = col$distinct,
        range = if (length(col$range)) paste(col$range, collapse = " to ") else "",
        stringsAsFactors = FALSE
      )
    }))
    print(table, row.names = FALSE, ...)
  }
  cat("Validation rules remain suggestions until you select them.\n")
  invisible(x)
}

#' Compare a data frame before and after a transformation
#'
#' @param before,after Local data frames captured before and after an approved run.
#' @param keys Optional key column names present in both frames.
#' @return A list of dimension, schema, missingness, grouping, and key changes.
#' @export
ravel_compare_data <- function(before, after, keys = character()) {
  a <- ravel_data_health(before, keys)
  b <- ravel_data_health(after, keys)
  common <- intersect(names(before), names(after))
  list(
    rows_before = a$rows, rows_after = b$rows, row_change = b$rows - a$rows,
    added_columns = setdiff(names(after), names(before)),
    removed_columns = setdiff(names(before), names(after)),
    columns = stats::setNames(lapply(common, function(name) {
      list(before = a$columns[[name]], after = b$columns[[name]])
    }), common),
    groups_before = setdiff(names(attr(before, "groups")), ".rows"),
    groups_after = setdiff(names(attr(after, "groups")), ".rows"),
    duplicate_keys_before = a$duplicate_keys, duplicate_keys_after = b$duplicate_keys
  )
}

#' Audit equality join keys without performing a join
#'
#' @param x,y Local data frames.
#' @param by Shared key names, or a named character vector mapping x keys to y keys.
#' @param na_matches Whether missing key values match.
#' @return Counts of unmatched rows, repeated keys, and expected left join rows.
#' @export
ravel_join_audit <- function(x, y, by, na_matches = c("na", "never")) {
  ravel_check_frame(x)
  ravel_check_frame(y)
  na_matches <- match.arg(na_matches)
  if (!is.character(by) || !length(by) || anyNA(by)) cli::cli_abort("Supply join keys.")
  x_keys <- if (is.null(names(by))) by else names(by)
  y_keys <- unname(by)
  if (!all(x_keys %in% names(x)) || !all(y_keys %in% names(y))) {
    cli::cli_abort("Unknown join keys.")
  }
  a <- x[x_keys]
  b <- y[y_keys]
  names(a) <- names(b) <- paste0("key", seq_along(by))
  if (!all(vapply(a, is.atomic, logical(1))) || !all(vapply(b, is.atomic, logical(1)))) {
    cli::cli_abort("Join audits support atomic key columns.")
  }
  # Match unique key rows through merge so separators inside values cannot collide.
  a$.ravel_row_x <- seq_len(nrow(a))
  b$.ravel_row_y <- seq_len(nrow(b))
  unique_b <- unique(b[seq_along(by)])
  unique_b$.ravel_key_id <- seq_len(nrow(unique_b))
  counted <- merge(b, unique_b, by = names(b)[seq_along(by)], sort = FALSE)
  counts <- tabulate(counted$.ravel_key_id, nbins = nrow(unique_b))
  unique_b$.ravel_key_id <- NULL
  # merge only a key dictionary (one row per key), not all matching pairs.
  unique_b$.ravel_matches <- counts
  matched <- merge(a, unique_b, by = names(a)[seq_along(by)], all.x = TRUE, sort = FALSE)
  n <- matched$.ravel_matches
  if (na_matches == "never") {
    n[!stats::complete.cases(matched[seq_along(by)])] <- NA_integer_
  }
  # Use row dictionaries with a marker to identify right-side keys absent from x.
  dictionary <- unique(a[seq_along(by)])
  dictionary$.ravel_present <- rep.int(TRUE, nrow(dictionary))
  right <- merge(b, dictionary, by = names(b)[seq_along(by)], all.x = TRUE)
  right_missing <- is.na(right$.ravel_present)
  if (na_matches == "never") {
    right_missing <- right_missing | !stats::complete.cases(right[seq_along(by)])
  }
  list(
    rows_x = nrow(x), rows_y = nrow(y),
    duplicate_keys_x = sum(duplicated(x[x_keys])),
    duplicate_keys_y = sum(duplicated(y[y_keys])),
    unmatched_x = sum(is.na(n)), unmatched_y = sum(right_missing),
    expected_left_rows = sum(ifelse(is.na(n), 1, n)),
    na_matches = na_matches
  )
}

#' Generate validation code from user-selected rules
#'
#' @param rules Named list of column rules. Supported rules are not_missing,
#'   min, max, and allowed. Rules are supplied explicitly, never inferred as facts.
#' @param object Name of the data frame in the generated code.
#' @param keys Optional unique key columns.
#' @return R code as a character string; nothing is executed.
#' @export
ravel_validation_code <- function(rules, object = "data", keys = character()) {
  if (!is.list(rules) || is.null(names(rules))) cli::cli_abort("Supply named rules.")
  literal <- function(x) paste(deparse(x, width.cutoff = 80L), collapse = "\n")
  target <- paste0("get(", literal(object), ", inherits = TRUE)")
  lines <- c("local({", paste0("  x <- ", target))
  for (name in names(rules)) {
    rule <- rules[[name]]
    if (!is.list(rule) || !all(names(rule) %in% c("not_missing", "min", "max", "allowed"))) {
      cli::cli_abort("Unknown validation rule.")
    }
    col <- paste0("x[[", literal(name), "]]")
    lines <- c(lines, paste0("  stopifnot(", literal(name), " %in% names(x))"))
    if (isTRUE(rule$not_missing)) lines <- c(lines, paste0("  stopifnot(!anyNA(", col, "))"))
    if (!is.null(rule$min)) {
      lines <- c(lines, paste0(
        "  stopifnot(all(", col, " >= ", literal(rule$min),
        ", na.rm = TRUE))"
      ))
    }
    if (!is.null(rule$max)) {
      lines <- c(lines, paste0(
        "  stopifnot(all(", col, " <= ", literal(rule$max),
        ", na.rm = TRUE))"
      ))
    }
    if (!is.null(rule$allowed)) {
      lines <- c(lines, paste0(
        "  stopifnot(all(is.na(", col, ") | ", col,
        " %in% ", literal(rule$allowed), "))"
      ))
    }
  }
  if (length(keys)) {
    lines <- c(
      lines, paste0("  stopifnot(all(", literal(keys), " %in% names(x)))"),
      paste0("  stopifnot(!anyDuplicated(x[", literal(keys), "]))")
    )
  }
  paste(c(lines, "})"), collapse = "\n")
}

#' Inspect a lazy database table without collecting its rows
#'
#' @param x A dbplyr lazy table.
#' @return Column names and rendered SQL. No query is executed.
#' @export
ravel_table_context <- function(x) {
  ravel_require_optional("dbplyr")
  if (!inherits(x, "tbl_lazy")) cli::cli_abort("Supply a dbplyr lazy table.")
  list(
    kind = "lazy_table", columns = colnames(x),
    sql = as.character(dbplyr::sql_render(x)), collected = FALSE
  )
}
