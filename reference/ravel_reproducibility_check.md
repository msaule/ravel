# Inspect reproducibility risks without executing project files

Inspect reproducibility risks without executing project files

## Usage

``` r
ravel_reproducibility_check(root = NULL, files = NULL)
```

## Arguments

- root:

  Project root.

- files:

  Optional relative R or Quarto files. At most 100 files of 128 KB each.

## Value

Static findings and installed-versus-lockfile package versions.
