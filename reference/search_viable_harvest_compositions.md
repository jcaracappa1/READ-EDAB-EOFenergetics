# Search for Viable Ecosystem Catch Compositions (Parallelized)

Search for Viable Ecosystem Catch Compositions (Parallelized)

## Usage

``` r
search_viable_harvest_compositions(
  config,
  n_samples = 10000,
  equilibrium_tol = 0.05,
  n_cores = parallel::detectCores() - 1
)
```

## Arguments

- config:

  A named list containing the ecosystem parameters.

- n_samples:

  Integer. Number of random harvest compositions to test.

- equilibrium_tol:

  Numeric. Maximum allowable coefficient of variation (CV) for
  equilibrium (default 5%).

- n_cores:

  Integer. Number of CPU cores to use.

## Value

A data.frame where each row is a valid set of harvest proportions.
