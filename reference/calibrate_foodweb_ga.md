# Calibrate Ecosystem Model via Genetic Algorithm

Calibrate Ecosystem Model via Genetic Algorithm

## Usage

``` r
calibrate_foodweb_ga(
  config,
  bounds,
  pop_size = 100,
  max_iter = 150,
  n_cores = parallel::detectCores() - 1
)
```

## Arguments

- config:

  A named list containing the baseline ecosystem parameters.

- bounds:

  A list containing 'lower' and 'upper' named lists for parameter
  limits.

- pop_size:

  Integer. Number of individuals in the population.

- max_iter:

  Integer. Maximum generations for calibration.

- n_cores:

  Integer. Number of cores to use for parallel processing.

## Value

A list containing the optimized config and the stabilized simulation
results.
