#' Diagnostic Tool for Ecosystem Mass Balance
#'
#' @param res The output dataframe from run_eco_energetic_model.
#' @param config The configuration list used to run the model.
#'
#' @return A dataframe showing the expected mass, actual mass, and discrepancy over time.
#' @export
check_mass_balance <- function(res, config) {
  
  time_steps <- nrow(res)
  
  # 1. Calculate Initial Standing Carbon (t = 1)
  initial_carbon <- config$pp_init + config$seq.bio_init + config$det.bio_init + sum(config$pred.bio_init)
  
  # 2. Track Expected Carbon over time
  # At t=1, input is 0. For each subsequent step, we add the config$ppd flux.
  expected_carbon <- initial_carbon + (config$ppd * (res$Time - 1))
  
  # 3. Sum up the Actual Carbon in the simulation at every time step
  actual_carbon <- res$ppd + 
    res$seq.bio + 
    res$respiration.cum + 
    res$detritus.cum + 
    res$harvest.cum
  
  # Add the standing biomass of all consumer levels
  for (i in 1:config$tl.max) {
    actual_carbon <- actual_carbon + res[[paste0("pred.bio_", i)]]
  }
  
  # 4. Compile the diagnostic
  diagnostic_df <- data.frame(
    Time = res$Time,
    Expected_Total = expected_carbon,
    Actual_Total = actual_carbon,
    Discrepancy = actual_carbon - expected_carbon
  )
  
  return(diagnostic_df)
}