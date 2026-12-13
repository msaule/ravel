# Store an externally managed OAuth access token for a provider

Store an externally managed OAuth access token for a provider

## Usage

``` r
ravel_set_bearer_token(provider = c("gemini"), token, persist = TRUE)
```

## Arguments

- provider:

  Provider name.

- token:

  OAuth access token value. Ravel does not initiate or refresh OAuth
  tokens; use an official Google flow or Application Default Credentials
  tooling to obtain and refresh the token.

- persist:

  Whether to try to persist the token using `keyring`.

## Value

The stored token, invisibly.
