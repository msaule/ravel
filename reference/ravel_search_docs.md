# Retrieve cited passages from local project documentation

Retrieve cited passages from local project documentation

## Usage

``` r
ravel_search_docs(query, root = NULL, limit = 5L)
```

## Arguments

- query:

  Space-separated search words, matched literally and without case.

- root:

  Project root.

- limit:

  Maximum passages to return.

## Value

A data frame of relative paths, line numbers, and bounded excerpts.
Reads at most 100 text documents of 128 KB each; honors .ravelignore.
