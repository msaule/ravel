# Discover a local Ollama model's capabilities

Discover a local Ollama model's capabilities

## Usage

``` r
ravel_discover_local_model(model = NULL)
```

## Arguments

- model:

  Local model name. Defaults to the ollama_model setting.

## Value

Server-reported model capabilities, endpoint, and verification
timestamp. Contacts the configured loopback server only when called
explicitly.
