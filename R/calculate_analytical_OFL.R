#' Calculate True Analytical OFL Based on Model Mass Balance
#'
#' @param config A named list containing the ecosystem parameters.
#' @param management_buffer Numeric. Buffer applied to the final calculated OFL (default 1.0).
#'
#' @return A list containing the true OFL, the limiting trophic level, the unfished baselines, and the adjusted config.
#' @export
#' 
calculate_analytical_OFL <- function(config, management_buffer = 1.0) {
  
  # --- Inner function to run the mass balance math for a given set of proportions ---
  calc_balance <- function(p) {
    PP_input <- config$ppd
    pp.seq   <- config$pp.seq
    C        <- config$pred.cons
    A        <- config$pred.assim
    M        <- config$pred.mort
    tl.max   <- config$tl.max
    
    PP_eq <- PP_input / (pp.seq + C[1])
    
    Base <- numeric(tl.max)
    Loss <- numeric(tl.max)
    OFL_limits <- numeric(tl.max)
    
    for (i in 1:tl.max) {
      C_next <- ifelse(i < tl.max, C[i+1], 0)
      turnover <- C_next + M[i]
      
      if (i == 1) {
        prey_Base_input <- PP_eq * C[1] * A[1]
        prey_Loss_input <- 0
      } else {
        prey_Base_input <- Base[i-1] * C[i] * A[i]
        prey_Loss_input <- Loss[i-1] * C[i] * A[i]
      }
      
      Base[i] <- prey_Base_input / turnover
      Loss[i] <- (prey_Loss_input + p[i]) / turnover
      
      if (Loss[i] > 0) {
        OFL_limits[i] <- Base[i] / Loss[i]
      } else {
        OFL_limits[i] <- Inf 
        message('LOSS > 0 at time',i)
      }
    }
    
    return(list(
      System_OFL = min(OFL_limits),
      Limiting_Trophic_Level = which.min(OFL_limits),
      OFL_by_Level = OFL_limits,
      Unfished_Equilibrium_Biomass = Base
    ))
  }
  
  # 1. Pass 1: Calculate equilibrium cascades using the baseline proportions
  initial_run <- calc_balance(config$pred.harvest.prop)
  
  # 2. Extract limits and handle any levels that are mathematically immune to harvest (Inf)
  limits <- initial_run$OFL_by_Level
  limits[is.infinite(limits)] <- 0 
  
  if (sum(limits) == 0) {
    new_props <- config$pred.harvest.prop # Fallback if system cannot be harvested
  } else {
    # Rewrite pred.harvest.prop based on the calculated limits (relative resilience)
    new_props <- limits / sum(limits)
  }
  
  # 3. Pass 2: Recalculate the true system OFL under the new, safer proportions
  final_run <- calc_balance(new_props)
  
  # 4. Generate the adjusted config
  adjusted_config <- config
  adjusted_config$pred.harvest.prop <- new_props
  adjusted_config$harvest.tot <- final_run$System_OFL * management_buffer 
  
  # 5. Return the full diagnostic list along with the ready-to-use config
  return(list(
    System_OFL = final_run$System_OFL, # This naturally returns the min() from the inner function
    Limiting_Trophic_Level = final_run$Limiting_Trophic_Level,
    OFL_by_Level = final_run$OFL_by_Level,
    Unfished_Equilibrium_Biomass = final_run$Unfished_Equilibrium_Biomass,
    adjusted_config = adjusted_config
  ))
}