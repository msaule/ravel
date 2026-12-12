ravel_project_root <- function() {
  if (rstudioapi::isAvailable() && rstudioapi::hasFun("getActiveProject")) {
    project <- tryCatch(rstudioapi::getActiveProject(), error = function(e) NULL)
    if (!is.null(project) && nzchar(project)) {
      return(project)
    }
  }
  getwd()
}

#' List project files for context gathering
#'
#' @param root Optional project root.
#' @param limit Maximum number of file paths to return.
#'
#' @return A character vector of relative paths.
#' @export
ravel_list_project_files <- function(root = NULL, limit = 200L) {
  root <- ravel_normalize_path(root %||% ravel_project_root())
  stopifnot(is.numeric(limit), length(limit) == 1L, is.finite(limit), limit >= 0)
  queue <- root
  seen <- character()
  files <- character()
  excluded <- c(".git", "renv", "packrat", "node_modules", "check", ".Rproj.user", ".venv")
  while (length(queue) && length(files) < limit && length(seen) < 1000L) {
    directory <- queue[[1]]
    queue <- queue[-1]
    canonical <- ravel_normalize_path(directory)
    if (canonical %in% seen || !ravel_path_is_within(canonical, root)) next
    seen <- c(seen, canonical)
    entries <- list.files(directory, recursive = FALSE, full.names = TRUE, no.. = TRUE)
    entries <- entries[!vapply(entries, ravel_path_ignored, logical(1), root = root)]
    directories <- dir.exists(entries)
    keep <- !basename(entries) %in% excluded & !grepl("\\.Rcheck$", entries)
    queue <- c(queue, entries[directories & keep])
    paths <- entries[!directories & keep]
    files <- c(files, vapply(paths, ravel_relative_path, character(1), root = root))
  }
  unname(utils::head(files, limit))
}

ravel_write_file_text <- function(path, text, append = FALSE) {
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  if (append && file.exists(path)) {
    write(text, file = path, append = TRUE)
  } else {
    writeLines(text, con = path, useBytes = TRUE)
  }
  invisible(path)
}
