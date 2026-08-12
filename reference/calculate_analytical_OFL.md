# Calculate Flux-Based Analytical OFL (Steady-State Surplus)

Calculate Flux-Based Analytical OFL (Steady-State Surplus)

## Usage

``` r
calculate_analytical_OFL(config, management_buffer = 1)
```

## Arguments

- config:

  A named list containing the ecosystem parameters.

- management_buffer:

  Numeric. Buffer applied to the final calculated OFL (default 1.0).

## Value

A list containing the sustainable OFL, limiting TL, surplus fluxes, and
adjusted config.
