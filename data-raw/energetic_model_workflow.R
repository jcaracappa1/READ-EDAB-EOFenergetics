config = list(
  time_steps = 100,
  ppd = 2000,
  pp_init = 10000,
  pp.seq = 0.05,
  seq.bio_init = 0,
  tl.max = 3,
  pred.cons = c(0.2,0.1,0.05),
  pred.resp = c(0.6, 0.6, 0.6),
  pred.assim = c(0.08, 0.08, 0.08),
  pred.bio_init = c(500,200,100),
  pred.mort = c(0.02,0.02,0.02),
  harvest.tot = c(10),
  pred.harvest.prop = c(0.5,0.3,0.2),
  det.bio_init = 0
)

# Run the model using the config
results <- EOFenergetics::run_eco_energetic_model(config)

EOFenergetics::plot_foodweb_results(results, plot_type = 'biomass')
EOFenergetics::plot_foodweb_results(results, plot_type = 'harvest')
EOFenergetics::plot_foodweb_results(results, plot_type = 'flux')
EOFenergetics::plot_foodweb_results(results, plot_type = 'cumulative')


max_scenario <- EOFenergetics::run_max_harvest_scenario(config, management_buffer = 1.0)
