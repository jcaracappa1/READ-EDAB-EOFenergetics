#' Estimate Maximum Harvest Limit and Run Scenario
#'
#' @param config_df Base configuration dataframe.
#' @param management_buffer Numeric. Proportion of the theoretical maximum harvest to actually extract (e.g., 1.0 for the absolute maximum, 0.75 for a 25% safety buffer).
#' @param carbon_conv Numeric. Conversion factor for landings (default = 9, from wet weight to carbon).
#'
#' @return A list containing the calculated limits, the new config, and the simulation results.
#' @export


run_max_harvest_scenario <- function(config_df, management_buffer = 1.0, carbon_conv = 9) {
  
  # --- Helper functions to parse the config ---
  get_scalar <- function(param_name) {
    val <- config_df$Value[config_df$Parameter == param_name]
    if (length(val) == 0) stop(paste("Missing parameter in config:", param_name))
    return(as.numeric(val))
  }
  
  get_vector <- function(param_name) {
    val <- config_df$Value[config_df$Parameter == param_name]
    if (length(val) == 0) stop(paste("Missing parameter in config:", param_name))
    return(as.numeric(trimws(unlist(strsplit(val, ",")))))
  }
  
  # 1. Extract necessary parameters
  ppr           <- get_scalar("ppr")
  tl.max        <- get_scalar("tl.max")
  cons.tl       <- get_vector("cons.tl")
  assim.tl      <- get_vector("assim.tl")
  harvest.props <- get_vector("harvest.props")
  
  # 2. Calculate Transfer Efficiency (TE) for each level
  # TE = fraction consumed * fraction assimilated
  TE <- cons.tl * assim.tl
  
  # 3. Calculate the sum of fractions from the Pauly & Christensen equation
  sum_frac <- 0
  for (i in 1:tl.max) {
    # Primary producers are TL 1, consumer level i is TL i + 1
    TL_i <- i + 1
    term <- (harvest.props[i] / carbon_conv) * (1 / TE[1]) * (1 / TE[i])^(TL_i - 1)
    sum_frac <- sum_frac + term
  }
  
  # 4. Calculate the Theoretical Maximum Total Harvest
  theoretical_max_harvest <- ppr / sum_frac
  
  # 5. Apply the management buffer to get the actual total harvest to simulate
  actual_total_harvest <- theoretical_max_harvest * management_buffer
  
  # 6. Generate the new configuration dataframe
  new_config <- config_df
  if ("total_harvest" %in% new_config$Parameter) {
    new_config$Value[new_config$Parameter == "total_harvest"] <- as.character(actual_total_harvest)
  } else {
    new_config <- rbind(
      new_config, 
      data.frame(Parameter = "total_harvest", Value = as.character(actual_total_harvest), stringsAsFactors = FALSE)
    )
  }
  
  # 7. Run the simulation with the newly calculated harvest limit
  sim_results <- simulate_marine_foodweb(new_config)
  
  # 8. Return all components as a list
  return(list(
    Theoretical_Max_Harvest = theoretical_max_harvest,
    Applied_Total_Harvest = actual_total_harvest,
    Management_Buffer = management_buffer,
    New_Config = new_config,
    Simulation_Results = sim_results
  ))
}