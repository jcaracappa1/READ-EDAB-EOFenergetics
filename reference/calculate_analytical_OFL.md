# Calculate True Analytical OFL Based on Model Mass Balance

Calculate True Analytical OFL Based on Model Mass Balance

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

A list containing the true OFL, the limiting trophic level, the unfished
baselines, and the adjusted config.
