# Plot Marine Ecosystem Mass Balance Results

Plot Marine Ecosystem Mass Balance Results

## Usage

``` r
plot_foodweb_results(results_df, plot_type = "biomass", include_pp = F)
```

## Arguments

- results_df:

  Dataframe output from `simulate_marine_foodweb`

- plot_type:

  Character. Either "biomass", "harvest", "flux", or "cumulative".

## Value

A ggplot object
