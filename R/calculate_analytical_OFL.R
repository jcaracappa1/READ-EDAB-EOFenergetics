#' Calculate Replacement Yield Analytical OFL (Mortality Flux)
#'
#' @param config A named list containing the ecosystem parameters.
#' @param management_buffer Numeric. Buffer applied to the final calculated OFL (default 1.0).
#'
#' @return A list containing the sustainable OFL, limiting TL, mortality fluxes, and adjusted config.
#' @export
calculate_analytical_OFL <- function(config, management_buffer = 1.0) {
  
  calc_balance <- function(p) {
    # Extract baseline parameters
    B <- config$pred.bio_init 
    M <- config$pred.mort
    tl.max <- config$tl.max
    
    Mort_flux <- numeric(tl.max)
    OFL_limits <- numeric(tl.max)
    
    for (i in 1:tl.max) {
      
      # 1. Calculate the Unfished Mortality Flux
      # At perfectly calibrated equilibrium, quadratic mortality = B * M
      Mort_flux[i] <- B[i] * M[i]
      
      # 2. Determine the system Harvest Limit based on this level's proportion (p)
      if (p[i] > 0) {
        OFL_limits[i] <- Mort_flux[i] / p[i]
      } else {
        OFL_limits[i] <- Inf
      }
    }
    
    return(list(
      System_OFL = min(OFL_limits),
      Limiting_Trophic_Level = which.min(OFL_limits),
      Mort_flux = Mort_flux
    ))
  }
  
  # Pass 1: Calculate the safe mortality flux limits for each level
  initial_run <- calc_balance(config$pred.harvest.prop)
  
  # Extract the raw mortality fluxes to use as our ideal, perfectly balanced catch proportions
  ideal_flux <- initial_run$Mort_flux
  
  # Rewrite pred.harvest.prop to perfectly match the available mortality distribution
  if (sum(ideal_flux) == 0) {
    new_props <- config$pred.harvest.prop 
  } else {
    new_props <- ideal_flux / sum(ideal_flux)
  }
  
  # Pass 2: Recalculate true system OFL under the perfectly matched proportions
  final_run <- calc_balance(new_props)
  
  # Generate the adjusted config
  adjusted_config <- config
  adjusted_config$pred.harvest.prop <- new_props
  adjusted_config$harvest.tot <- final_run$System_OFL * management_buffer 
  
  return(list(
    System_OFL = final_run$System_OFL, 
    Limiting_Trophic_Level = final_run$Limiting_Trophic_Level,
    Mortality_Flux = initial_run$Mort_flux,
    adjusted_config = adjusted_config
  ))
}