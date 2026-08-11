# Simulate Marine Ecosystem Bioenergetics from Config (with Per-TL Harvest Tracking)

Simulate Marine Ecosystem Bioenergetics from Config (with Per-TL Harvest
Tracking)

## Usage

``` r
run_eco_energetic_model(config, harvest_ts = NULL)
```

## Arguments

- harvest_ts:

  A optional dataframe with columns 'Time' and 'Harvest', representing
  the time series of total harvests to be applied at each timestep.

- config_df:

  A dataframe with two columns: 'Parameter' and 'Value'.

## Value

A data.frame containing the biomass of all pools and annual harvests
over time.
