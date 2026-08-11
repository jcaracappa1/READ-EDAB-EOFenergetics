# Calibrate Ecosystem Model via Staged Genetic Algorithm

Calibrate Ecosystem Model via Staged Genetic Algorithm

## Usage

``` r
calibrate_foodweb_ga(
  config,
  bounds,
  pop_size = 100,
  max_iter_stage1 = 50,
  max_iter_stage2 = 100,
  n_cores = parallel::detectCores() - 1
)
```

## Arguments

- config:

  A named list containing the baseline ecosystem parameters.

- bounds:

  A list containing 'lower' and 'upper' named lists for the parameter
  limits.

- pop_size:

  Integer. Number of individuals in the population.

- max_iter_stage1:

  Integer. Maximum generations for survival calibration.

- max_iter_stage2:

  Integer. Maximum generations for equilibrium calibration.

- n_cores:

  Integer. Number of cores to use for parallel processing.

## Value

A list containing the optimized config and the stabilized simulation
results.
