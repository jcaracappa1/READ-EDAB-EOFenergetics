#' Calculate Ecosystem OFL and Run Harvest Scenario
#'
#' @param config A named list containing the ecosystem parameters.
#' @param management_buffer Numeric. Proportion of the OFL to actually extract (e.g., 0.5 for a 50% buffer).
#'
#' @return A list containing the True OFL, the Buffered OFL, and the results dataframe from `run_eco_energetic_model`.
#' @export
#' 
run_max_harvest_scenario <- function(config, management_buffer = 1.0) {
  
  # 1. Extract necessary parameters directly from the list
  PP <- config$ppd
  max.tl <- config$tl.max
  TE <- config$pred.assim
  p <- config$pred.harvest.prop
  
  # 2. Calculate the True OFL based on the provided equation
  true_OFL <- 0
  
  for (i in 1:max.tl) {
    # Only calculate for trophic levels that are actually targeted for harvest
    if (p[i] > 0) {
      # Trophic level (TL) for consumer i is i + 1 (since PP is TL 1)
      TL_i <- i + 1
      
      # Calculate the limit term for this specific trophic level
      term <- (PP * (TE[i]^TL_i)) / p[i]
      
      # Add to the system-wide OFL
      true_OFL <- true_OFL + term
    }
  }
  
  # 3. Apply the management buffer
  buffered_OFL <- true_OFL * management_buffer
  
  # 4. Generate the revised configuration list
  new_config <- config
  new_config$harvest.tot <- buffered_OFL
  
  # 5. Run the ecosystem energetic model with the updated config
  # (Assumes run_eco_energetic_model is loaded in your environment)
  sim_results <- EOFenergetics::run_eco_energetic_model(new_config)
  
  # 6. Return the outputs
  return(list(
    True_OFL = true_OFL,
    Buffered_OFL = buffered_OFL,
    Simulation_Results = sim_results
  ))
}