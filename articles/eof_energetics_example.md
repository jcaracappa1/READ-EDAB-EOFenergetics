# EOF Energetics Example

## Introduction

This is an example of the workflow to explore bioenergetic effects of
Ecosystem Overfishing Scenarios. The core of the model is simple
mass-balance simulation in
[`run_eco_energetic_model()`](https://jcaracappa1.github.io/READ-EDAB-EOFenergetics/reference/run_eco_energetic_model.md).
The model is parameterized by a configuration list that contains the
parameters of the food web, including primary production, trophic
transfer efficiencies, and harvest proportions. The model can be
calibrated to reach equilibrium conditions
[`calibrate_foodweb_ga()`](https://jcaracappa1.github.io/READ-EDAB-EOFenergetics/reference/calibrate_foodweb_ga.md),
which uses a genetic algorithm to optimize the configuration parameters.

## Model Design

As of now, the model assumes a static trophic chain, with each species
at a whole number trophic level only preying on the species below it

Primary Producer -\> TL.2 -\> TL.3 ….TL.N

There are some distinct processes that happen to primary producers and
consumers:

- Primary Producers: Grow at a fixed rate per timestep. Are only grazed
  by TL.2. Some fraction of PP is sequestered each time
- Consumers: Only consume one TL lower and are preyed on by one TL
  higher. Some fraction of the lower TL is consumed, some fraction
  assimilated, some fraction lost to respiration, and some fraction lost
  to natural mortality.
- Harvest: Harvest can be a fixed amount or an annual time series. The
  proportion of harvest from each consumer TL is fixed
- Detritus: When consumers die from natural mortality their biomass is
  allocated to detritus. This is accounted for separately from
  sequestered primary production. Though neither detritus or sequestered
  primary production are recycled.

## Config

To start define a set of configuration parameters.All biomass parameters
are in units of mgC. The timestep doesn’t matter but let’s assume
annual.

- time_steps: number of time steps in simulation
- ppd: primary production rate (mg N time-1)
- pp_init: initial primary producer biomass
- pp.seq: proportion of sequestered primary production time-1
- seq.bio_init: initial biomass of sequestered carbon
- tl.max: maximum number of trophic levels in chain.
- pred.cons: proportion of prey (TL-1) consumed by each predator TL
- pred.resp: proportion of consumed biomass lost to respiration
- pred.assim: proportion of consumed biomass assimilated into somatic
  tissue
- pred.mort: proportion of current biomass lost to natural mortality
- pred.bio_init: initial biomass of all consumers
- harvest.tot: total harvest (mg C time-1)
- pred.harvest.prop: proportion of harvest from each TL
- det.bio_init: initial biomass of detritus

``` r

config.orig = list(
  time_steps = 100,
  ppd = 5000,
  pp_init = 10000,
  pp.seq = 0.05,
  seq.bio_init = 0,
  tl.max = 3,
  pred.cons = c(0.1,0.1,0.1),
  pred.resp = c(0.6, 0.6, 0.6),
  pred.assim = c(0.1, 0.1, 0.1),
  pred.bio_init = c(2000,1000,500),
  pred.mort = c(0.01,0.01,0.01),
  harvest.tot = 0,
  pred.harvest.prop = c(0.5,0.3,0.2),
  det.bio_init = 0
)
```

## Running a simulation from a config

We can run the simulation just from the config file with
[`run_eco_energetic_model()`](https://jcaracappa1.github.io/READ-EDAB-EOFenergetics/reference/run_eco_energetic_model.md).
Then plot it with
[`plot_foodweb_results()`](https://jcaracappa1.github.io/READ-EDAB-EOFenergetics/reference/plot_foodweb_results.md).
There are a few different `plot_type` options here for `biomass`,
`harvest`, or `fluxes`.

Unfortunately, it’s an unbalanced model, so most species crash.

![](eof_energetics_example_files/figure-html/unnamed-chunk-2-1.png)

## Calibrating Configs

We can use the `calibrate_foodweb_equilibrium` function to try to find a
balance parameter set for `pred.cons`, `pred.resp`, `pred.assim`, and
`pred.mort`. The details aren’t super important, but it basically looks
for a combination of parameters within the bounds we set, so that
species don’t end up with zero biomass and that the slope trends towards
zero. It also assumes an unfished state regardless of what’s in the
original config.

Here are some sample bounds to go off of. We can then rerun and plot the
output.

``` r

config_bounds <- list(
  lower = list(
    pred.cons  = c(0.5, 0.01, 0.01),
    pred.resp  = c(0.40, 0.40, 0.40),
    pred.assim = c(0.01, 0.01, 0.01),
    pred.mort  = c(0.01, 0.01, 0.01)
  ),
  upper = list(
    pred.cons  = c(0.95, 0.6, 0.6),
    pred.resp  = c(0.95, 0.95, 0.95),
    pred.assim = c(0.30, 0.60, 0.60),
    pred.mort  = c(0.05, 0.05, 0.05)
  )
)

config_calibrated = calibrate_foodweb_ga(config = config.orig, bounds = config_bounds)
```

    ## Starting Stage 1: Survival (Max Iterations = 50, Cores = 3)

    ## Starting Stage 2: Equilibrium (Max Iterations = 100)

    ## Calibration complete. Best fitness score: -124.97

``` r

model_calibrated = run_eco_energetic_model(config = config_calibrated$Optimized_Config)

plot_foodweb_results(model_calibrated, plot_type = 'biomass')
```

![](eof_energetics_example_files/figure-html/unnamed-chunk-3-1.png)

## Calculating OFLs for harvest rates

Much better!

There are two different ways to think about ecosystem OFL. One is based
on first principals and assumes some trophic structure and calculates
the maximum harvest that can be taken from the system without causing a
collapse from via Primary Production Required (PPR). This is done with
`calculate_PPR_OFL`. In `calculate_PPR_OFL` you can choose to either
assume a mean_trophic level or the actual trophic levels with `mean_TL`.

The other is based on a mass-balance accounting of the specific rates we
defined in the config. This one is done with `calculate_PPR_OFL`. This
one returns `OFL_by_level` which is what the catch can be for each TL
assuming a fixed harvest proportion in `config`.

These functions return a modified config object with the harvest rates
set to the calculated OFL.We can also set a `management_target` to scale
the OFL to use.

Let’s run both and compare

``` r

config_ofl_meanTL = calculate_PPR_OFL(config_calibrated$Optimized_Config,mean_tl = F,management_buffer = 0.9)
config_ofl_actualTL = calculate_PPR_OFL(config_calibrated$Optimized_Config,mean_tl = T,management_buffer = 0.9)
config_ofl_analytical = calculate_analytical_OFL(config_calibrated$Optimized_Config,management_buffer = 0.5)

ofl_meanTL = config_ofl_meanTL$True_OFL
ofl_actualTL = config_ofl_actualTL$True_OFL
ofl_analytical = config_ofl_analytical$System_OFL
message('OFL with mean TL: ',ofl_meanTL)
```

    ## OFL with mean TL: 67.6257812582941

``` r

message('OFL with Actual TL: ',ofl_actualTL)
```

    ## OFL with Actual TL: 334.670832274644

``` r

message('OFL with Analytical Method: ',ofl_analytical)
```

    ## OFL with Analytical Method: 250.048443887529

As you can see they care quite different. Let’s see what those look like
in the output

``` r

model_ofl_meanTL = run_eco_energetic_model(config = config_ofl_meanTL$config)
model_ofl_actualTL = run_eco_energetic_model(config = config_ofl_actualTL$config)
model_ofl_analytical = run_eco_energetic_model(config = config_ofl_analytical$adjusted_config)

plot_foodweb_results(model_ofl_meanTL, plot_type = 'biomass')
```

![](eof_energetics_example_files/figure-html/unnamed-chunk-5-1.png)

``` r

plot_foodweb_results(model_ofl_actualTL, plot_type = 'biomass')
```

![](eof_energetics_example_files/figure-html/unnamed-chunk-5-2.png)

``` r

plot_foodweb_results(model_ofl_analytical, plot_type = 'biomass')
```

![](eof_energetics_example_files/figure-html/unnamed-chunk-5-3.png)

We can see here that if choosing the PPR method with `mean_TL = F` we
get a system that crashes. However the `calculate_analytical_OFL` method
get’s us to a more realistic but sustainable state

## Harvest Time Series

In real life, harvest rates aren’t constant. We can supply a harvest
dataframe (`harvest_ts`) to `run_eco_energetic_model` to simulate
different scenarios.

Let’s do one with just some noise around the calculated OFL

``` r

ntime = config_ofl_analytical$adjusted_config$time_steps
harvest_rand = data.frame(Time = 1:ntime, 
                        harvest = ofl_analytical * runif(ntime, 0.75, 1.25))

model_ofl_analytical_randF = run_eco_energetic_model(config = config_ofl_analytical$adjusted_config,
                                                    harvest_ts = harvest_rand)

plot_foodweb_results(model_ofl_analytical_randF, plot_type = 'biomass')
```

![](eof_energetics_example_files/figure-html/unnamed-chunk-6-1.png)

We can supply whatever we want in `harvest_ts` for the time series. So
let’s have one with a linear ramp starting at zero then going to twice
the OFL.

``` r

harvest_ramp = data.frame(Time = 1:ntime,
                          harvest = seq(0, ofl_analytical * 2, length.out = ntime) + rnorm(ntime,0, 100))

model_ofl_analytical_rampF = run_eco_energetic_model(config = config_ofl_analytical$adjusted_config,
                                                    harvest_ts = harvest_ramp)

plot_foodweb_results(model_ofl_analytical_rampF, plot_type = 'biomass')
```

![](eof_energetics_example_files/figure-html/unnamed-chunk-7-1.png)

## PPR Ratio

We can apply the same PPR math back onto the results to see how
different PPR indices change over time. This is done with
[`plot_ppr_ratio()`](https://jcaracappa1.github.io/READ-EDAB-EOFenergetics/reference/plot_ppr_ratio.md).
The PPR ratio is the ratio of the PPR required to support the harvest to
the actual primary production. A ratio greater than 1 indicates that the
system is being overfished.

This function returns a few indicators:

- `mean.TL.bio`: Mean trophic level weigthed by biomass
- `mean.TL.harvt`: Mean trophic level of harvest
- `ppr`: Primary Production Required from (Pauly & Christensen 1995)
- `ppr.ratio`: PPR/Primary Production

Let’s do that for our 3 harvest scenarios: `model_ofl_analytical`,
`model_ofl_analytical_randF`, and `model_ofl_analytical_rampF`

``` r

plot_ppr_ratio(model_ofl_analytical, config_df = config_ofl_analytical$adjusted_config)
```

    ## Joining with `by = join_by(TL)`

    ## $ppr.stats
    ## # A tibble: 400 × 3
    ##     Time name             value
    ##    <int> <chr>            <dbl>
    ##  1     1 mean.TL.bio     1.57  
    ##  2     1 mean.TL.harvt   0     
    ##  3     1 ppr.tot         0     
    ##  4     1 ppr.ratio       0     
    ##  5     2 mean.TL.bio     1.56  
    ##  6     2 mean.TL.harvt   1.26  
    ##  7     2 ppr.tot       281.    
    ##  8     2 ppr.ratio       0.0562
    ##  9     3 mean.TL.bio     1.57  
    ## 10     3 mean.TL.harvt   1.26  
    ## # ℹ 390 more rows
    ## 
    ## $plot

![](eof_energetics_example_files/figure-html/unnamed-chunk-8-1.png)

Fairly stable as we’d expect with a constaint catch near the theoretical
OFL

``` r

plot_ppr_ratio(model_ofl_analytical_randF, config_df = config_ofl_analytical$adjusted_config)
```

    ## Joining with `by = join_by(TL)`

    ## $ppr.stats
    ## # A tibble: 400 × 3
    ##     Time name            value
    ##    <int> <chr>           <dbl>
    ##  1     1 mean.TL.bio     1.57 
    ##  2     1 mean.TL.harvt   0    
    ##  3     1 ppr.tot         0    
    ##  4     1 ppr.ratio       0    
    ##  5     2 mean.TL.bio     1.58 
    ##  6     2 mean.TL.harvt   1.26 
    ##  7     2 ppr.tot       612.   
    ##  8     2 ppr.ratio       0.122
    ##  9     3 mean.TL.bio     1.59 
    ## 10     3 mean.TL.harvt   1.26 
    ## # ℹ 390 more rows
    ## 
    ## $plot

![](eof_energetics_example_files/figure-html/unnamed-chunk-9-1.png)

More variable than before but we didn’t change the mean harvest, so it
looks about the same.

``` r

plot_ppr_ratio(model_ofl_analytical_rampF, config_df = config_ofl_analytical$adjusted_config)
```

    ## Joining with `by = join_by(TL)`

    ## $ppr.stats
    ## # A tibble: 400 × 3
    ##     Time name              value
    ##    <int> <chr>             <dbl>
    ##  1     1 mean.TL.bio      1.57  
    ##  2     1 mean.TL.harvt    0     
    ##  3     1 ppr.tot          0     
    ##  4     1 ppr.ratio        0     
    ##  5     2 mean.TL.bio      1.54  
    ##  6     2 mean.TL.harvt    1.26  
    ##  7     2 ppr.tot       -426.    
    ##  8     2 ppr.ratio       -0.0851
    ##  9     3 mean.TL.bio      1.54  
    ## 10     3 mean.TL.harvt    1.26  
    ## # ℹ 390 more rows
    ## 
    ## $plot

![](eof_energetics_example_files/figure-html/unnamed-chunk-10-1.png)

This is a bit closer to what we’d expect. The PPR ratio is low as catch
starts to increase, but once certain species are fished out it goes back
to a mean level. The simulated fishery right now doesn’t reallocate to
what’s available. If it’s out of one species it doesn’t move on to the
next…yet
