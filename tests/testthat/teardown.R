if (exists("tmp_root", inherits = FALSE)) {
  unlink(tmp_root, recursive = TRUE, force = TRUE)
}

options(ravel.user_dirs = NULL)
