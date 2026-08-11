# Calculate Ecosystem OFL

Calculate Ecosystem OFL

## Usage

``` r
calculate_PPR_OFL(config, mean_tl = FALSE, management_buffer = 1)
```

## Arguments

- config:

  A named list containing the ecosystem parameters.

- mean_tl:

  Logical. If TRUE, calculates OFL using a biomass-weighted mean trophic
  level. If FALSE, uses discrete trophic levels.

- management_buffer:

  Numeric. Proportion of the OFL to set as the actual harvest target.

## Value

A list containing the calculated True OFL and the updated config list.
