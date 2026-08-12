#' Calibrate Ecosystem Model via Genetic Algorithm
#'
#' @param config A named list containing the baseline ecosystem parameters.
#' @param bounds A list containing 'lower' and 'upper' named lists for parameter limits.
#' @param pop_size Integer. Number of individuals in the population.
#' @param max_iter Integer. Maximum generations for calibration.
#' @param n_cores Integer. Number of cores to use for parallel processing.
#'
#' @return A list containing the optimized config and the stabilized simulation results.
#' @export
calibrate_foodweb_ga <- function(config, bounds, pop_size = 100, max_iter = 150, n_cores = parallel::detectCores() - 1) {
  
  if (!requireNamespace("GA", quietly = TRUE)) stop("Please install the 'GA' package.")
  if (!requireNamespace("doParallel", quietly = TRUE)) stop("Please install the 'doParallel' package.")
  
  tl.max <- config$tl.max
  config$harvest.tot <- 0 # Force unfished state
  
  # Flatten bounds for the GA chromosome (Now including pred.bio_init)
  lower_vec <- c(bounds$lower$pred.cons, bounds$lower$pred.resp, bounds$lower$pred.assim, bounds$lower$pred.mort, bounds$lower$pred.bio_init)
  upper_vec <- c(bounds$upper$pred.cons, bounds$upper$pred.resp, bounds$upper$pred.assim, bounds$upper$pred.mort, bounds$upper$pred.bio_init)
  
  # --- UNIFIED FITNESS FUNCTION ---
  fitness_eval <- function(opt_params) {
    base_config <- config
    
    # Extract 5 parameter sets instead of 4
    base_config$pred.cons     <- opt_params[1:tl.max]
    base_config$pred.resp     <- opt_params[(tl.max + 1):(2 * tl.max)]
    base_config$pred.assim    <- opt_params[(2 * tl.max + 1):(3 * tl.max)]
    base_config$pred.mort     <- opt_params[(3 * tl.max + 1):(4 * tl.max)]
    base_config$pred.bio_init <- opt_params[(4 * tl.max + 1):(5 * tl.max)]
    
    res <- EOFenergetics::run_eco_energetic_model(base_config)
    
    n_steps <- nrow(res)
    # Evaluate the last 20% of the simulation for equilibrium/survival
    tail_n <- max(10, floor(0.2 * n_steps))
    tail_idx <- (n_steps - tail_n + 1):n_steps
    
    fitness <- 0
    cols_to_check <- c("ppd", paste0("pred.bio_", 1:tl.max))
    
    for (col in cols_to_check) {
      # Identify baseline initial condition dynamically chosen by the GA
      if (col == "ppd") {
        init_val <- base_config$pp_init
      } else {
        idx <- as.numeric(gsub("pred.bio_", "", col))
        init_val <- base_config$pred.bio_init[idx]
      }
      
      tail_vals <- res[[col]][tail_idx]
      
      # CRITERION 1: No Extinction
      if (any(tail_vals <= 1e-3)) return(-1e6)
      
      # CRITERION 3: No large oscillations (Penalize Coefficient of Variation)
      # Add small epsilon to denominator to prevent division by zero
      cv <- sd(tail_vals) / (mean(tail_vals) + 1e-6)
      fitness <- fitness - (cv * 1000)
      
      # CRITERION 2: No species grow > 3x their initial biomass
      if (any(tail_vals > (3 * init_val))) return(-1e6)
      
      # Split the tail index into two halves for comparison
      half_length <- floor(length(tail_vals) / 2)
      mid_vals <- tail_vals[1:half_length]
      end_vals <- tail_vals[(half_length + 1):length(tail_vals)]
      
      # CRITERION 4: Biomass slopes trend towards zero (Fast Proxy)
      # Penalize the absolute difference between the mid period and end period
      trend_diff <- abs(mean(end_vals) - mean(mid_vals))
      
      # You may need to adjust the 5000 multiplier since the scale of trend_diff 
      # will be different from the lm() slope
      fitness <- fitness - (trend_diff * 5000)
    }
    
    return(fitness)
  }
  
  # --- EXECUTE SINGLE-STAGE GA ---
  message(sprintf("Starting GA Calibration (Max Iterations = %d, Cores = %d)", max_iter, n_cores))
  ga_run <- GA::ga(
    type = "real-valued",
    fitness = fitness_eval,
    lower = lower_vec,
    upper = upper_vec,
    popSize = pop_size,
    maxiter = max_iter,
    run = 30, # Stop early if fitness plateaus for 30 generations
    parallel = n_cores,
    monitor = FALSE
  )
  
  # --- RECONSTRUCT BEST MODEL ---
  opt_p <- ga_run@solution[1, ] 
  
  optimized_config <- config
  optimized_config$pred.cons     <- opt_p[1:tl.max]
  optimized_config$pred.resp     <- opt_p[(tl.max + 1):(2 * tl.max)]
  optimized_config$pred.assim    <- opt_p[(2 * tl.max + 1):(3 * tl.max)]
  optimized_config$pred.mort     <- opt_p[(3 * tl.max + 1):(4 * tl.max)]
  
  # Temporarily set bio_init to the GA's optimized parameters to generate the true equilibrium
  optimized_config$pred.bio_init <- opt_p[(4 * tl.max + 1):(5 * tl.max)]
  
  # Run the final simulation to achieve steady state
  final_results <- EOFenergetics::run_eco_energetic_model(optimized_config)
  
  # --- LOCK IN TRUE EQUILIBRIUM BIOMASS ---
  n_steps <- nrow(final_results)
  tail_n <- max(10, floor(0.2 * n_steps))
  tail_idx <- (n_steps - tail_n + 1):n_steps
  
  # Extract the actual stabilized mean for each trophic level and overwrite the config
  for (i in 1:tl.max) {
    bio_col <- paste0("pred.bio_", i)
    true_eq_biomass <- mean(final_results[[bio_col]][tail_idx])
    optimized_config$pred.bio_init[i] <- true_eq_biomass
  }
  
  # Optionally lock in the primary producer baseline as well
  optimized_config$pp_init <- mean(final_results$ppd[tail_idx])
  
  message("Calibration complete. Best fitness score: ", round(ga_run@fitnessValue, 2))
  
  return(list(
    Optimized_Config = optimized_config,
    Simulation_Results = final_results,
    Fitness_Score = ga_run@fitnessValue,
    GA_Model = ga_run
  ))
}