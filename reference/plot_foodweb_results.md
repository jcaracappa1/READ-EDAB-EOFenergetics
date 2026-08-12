# Plot Marine Ecosystem Mass Balance Results

Plot Marine Ecosystem Mass Balance Results

## Usage

``` r
plot_foodweb_results(
  results_df,
  plot_type = "biomass",
  include_pp = F,
  t_start = NULL
)
```

## Arguments

- results_df:

  Dataframe output from `simulate_marine_foodweb`

- plot_type:

  Character. Either "biomass", "harvest", "flux", or "cumulative".

- t_start:

  Numeric. Optional start year of plots

## Value

A ggplot object
