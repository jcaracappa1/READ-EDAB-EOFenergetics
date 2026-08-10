config = list(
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
  harvest.tot = 500,
  pred.harvest.prop = c(0.5,0.3,0.2),
  det.bio_init = 0
)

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

harvest_ts = data.frame( Time = 1:config$time_steps, harvest = 700 * runif(config$time_steps,min = 0.75, max = 1.25))
# Run the model using the config
results <- EOFenergetics::run_eco_energetic_model(config)
results_calib <- EOFenergetics::calibrate_foodweb_ga(config, config_bounds)
config_calib = results_calib$Optimized_Config


config_ofl_meantl = EOFenergetics::calculate_PPR_OFL(config_calib,mean_tl = F,management_buffer = 0.9)
config_ofl_truetl = EOFenergetics::calculate_PPR_OFL(config_calib,mean_tl = T,management_buffer = 0.9)
config_ofl_true = EOFenergetics::calculate_analytical_OFL(config_calib,management_buffer = 0.9)

results_calib = EOFenergetics::run_eco_energetic_model(config = config_calib)
results_ofl_meantl = EOFenergetics::run_eco_energetic_model(config = config_ofl_meantl$config)
results_ofl_truetl = EOFenergetics::run_eco_energetic_model(config = config_ofl_truetl$config)
results_ofl_true = EOFenergetics::run_eco_energetic_model(config = config_ofl_true$adjusted_config)
results_ofl_true_varF = EOFenergetics::run_eco_energetic_model(config = config_ofl_true$adjusted_config, harvest_ts = harvest_ts)

results_df = results_calib
EOFenergetics::plot_foodweb_results(results_calib, plot_type = 'biomass')
EOFenergetics::plot_foodweb_results(results_ofl_meantl, plot_type = 'biomass')
EOFenergetics::plot_foodweb_results(results_ofl_truetl, plot_type = 'biomass')
EOFenergetics::plot_foodweb_results(results_ofl_true, plot_type = 'biomass')
EOFenergetics::plot_foodweb_results(results_ofl_true_varF, plot_type = 'biomass')

EOFenergetics::plot_ppr_ratio(results_ofl_true_varF, config_df = config_ofl_true$adjusted_config)

valid_harvest = EOFenergetics::search_viable_harvest_compositions(config = config_calib, n_samples =10000)
# 
# EOFenergetics::plot_foodweb_results(results, plot_type = 'biomass')
# EOFenergetics::plot_foodweb_results(results, plot_type = 'harvest')
# EOFenergetics::plot_foodweb_results(results, plot_type = 'flux')
# EOFenergetics::plot_foodweb_results(results, plot_type = 'cumulative')
# 
# EOFenergetics::plot_foodweb_results(results_config$Simulation_Results, plot_type = 'biomass')
# EOFenergetics::plot_foodweb_results(results_config$Simulation_Results, plot_type = 'harvest')
# EOFenergetics::plot_foodweb_results(results_config$Simulation_Results, plot_type = 'flux')
# EOFenergetics::plot_foodweb_results(results_config$Simulation_Results, plot_type = 'cumulative')
# 
# max_scenario <- EOFenergetics::run_max_harvest_scenario(config_calib, management_buffer = 1.0)
# max_scenario_8 <- EOFenergetics::run_max_harvest_scenario(config_calib, management_buffer = 0.8)
# max_scenario_25 <- EOFenergetics::run_max_harvest_scenario(config_calib, management_buffer = 0.25)
# max_scenario_01 <- EOFenergetics::run_max_harvest_scenario(config_calib, management_buffer = 0.01)
# max_scenario_0 <- EOFenergetics::run_max_harvest_scenario(config_calib, management_buffer = 0)
# 
# EOFenergetics::plot_foodweb_results(max_scenario$Simulation_Results, plot_type = 'biomass')
# EOFenergetics::plot_foodweb_results(max_scenario_8$Simulation_Results, plot_type = 'biomass')
# EOFenergetics::plot_foodweb_results(max_scenario_25$Simulation_Results, plot_type = 'biomass')
# EOFenergetics::plot_foodweb_results(max_scenario_01$Simulation_Results, plot_type = 'biomass')
# EOFenergetics::plot_foodweb_results(max_scenario_0$Simulation_Results, plot_type = 'biomass')
# 
# EOFenergetics::plot_foodweb_results(max_scenario$Simulation_Results, plot_type = 'harvest')
# EOFenergetics::plot_foodweb_results(max_scenario_5$Simulation_Results, plot_type = 'harvest')
# EOFenergetics::plot_foodweb_results(max_scenario_25$Simulation_Results, plot_type = 'harvest')
# EOFenergetics::plot_foodweb_results(max_scenario_01$Simulation_Results, plot_type = 'harvest')
# EOFenergetics::plot_foodweb_results(max_scenario_0$Simulation_Results, plot_type = 'harvest')
