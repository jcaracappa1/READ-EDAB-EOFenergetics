#' Calibrate Ecosystem Model via Staged Genetic Algorithm
#'
#' @param config A named list containing the baseline ecosystem parameters.
#' @param bounds A list containing 'lower' and 'upper' named lists for the parameter limits.
#' @param pop_size Integer. Number of individuals in the population.
#' @param max_iter_stage1 Integer. Maximum generations for survival calibration.
#' @param max_iter_stage2 Integer. Maximum generations for equilibrium calibration.
#' @param n_cores Integer. Number of cores to use for parallel processing.
#'
#' @return A list containing the optimized config and the stabilized simulation results.
#' @export
calibrate_foodweb_ga <- function(config, bounds, pop_size = 100, max_iter_stage1 = 50, max_iter_stage2 = 100, n_cores = parallel::detectCores() - 1) {
  
  if (!requireNamespace("GA", quietly = TRUE)) stop("Please install the 'GA' package.")
  if (!requireNamespace("doParallel", quietly = TRUE)) stop("Please install the 'doParallel' package.")
  
  tl.max <- config$tl.max
  config$harvest.tot <- 0 # Force unfished state
  
  # 1. Flatten bounds for the GA chromosome
  lower_vec <- c(bounds$lower$pred.cons, bounds$lower$pred.resp, bounds$lower$pred.assim, bounds$lower$pred.mort)
  upper_vec <- c(bounds$upper$pred.cons, bounds$upper$pred.resp, bounds$upper$pred.assim, bounds$upper$pred.mort)
  
  # --- FITNESS FUNCTION: STAGE 1 (SURVIVAL) ---
  # Goal: Keep biomass > 0. We gently penalize deviation from initial mass just to guide it, 
  # but the main goal is avoiding the massive extinction penalty.
  fitness_stage1 <- function(opt_params) {
    base_config <- config
    base_config$pred.cons  <- opt_params[1:tl.max]
    base_config$pred.resp  <- opt_params[(tl.max + 1):(2 * tl.max)]
    base_config$pred.assim <- opt_params[(2 * tl.max + 1):(3 * tl.max)]
    base_config$pred.mort  <- opt_params[(3 * tl.max + 1):(4 * tl.max)]
    
    res <- EOFenergetics::run_eco_energetic_model(base_config)
    fitness <- 0
    n_steps <- nrow(res)
    tail_idx <- max(1, n_steps - 10):n_steps # Just check the very end for survival
    
    # Check Extinction
    if (any(res$ppd[tail_idx] <= 1e-3)) return(-1e6)
    
    for (i in 1:tl.max) {
      bio_col <- paste0("pred.bio_", i)
      if (any(res[[bio_col]][tail_idx] <= 1e-3)) return(-1e6)
      
      # Light penalty to keep it somewhat near initial conditions (helps Stage 2)
      init_val <- base_config$pred.bio_init[i]
      fitness <- fitness - abs(mean(res[[bio_col]][tail_idx]) - init_val) / init_val
    }
    return(fitness)
  }
  
  # --- FITNESS FUNCTION: STAGE 2 (STABILITY & EQUILIBRIUM) ---
  # Goal: Flat slopes (low variance) and close to initial conditions.
  fitness_stage2 <- function(opt_params) {
    base_config <- config
    base_config$pred.cons  <- opt_params[1:tl.max]
    base_config$pred.resp  <- opt_params[(tl.max + 1):(2 * tl.max)]
    base_config$pred.assim <- opt_params[(2 * tl.max + 1):(3 * tl.max)]
    base_config$pred.mort  <- opt_params[(3 * tl.max + 1):(4 * tl.max)]
    
    res <- EOFenergetics::run_eco_energetic_model(base_config)
    fitness <- 0
    n_steps <- nrow(res)
    tail_n <- max(5, floor(0.1 * n_steps))
    tail_idx <- (n_steps - tail_n + 1):n_steps
    
    # Still heavily penalize extinction
    if (any(res$ppd[tail_idx] <= 1e-3)) return(-1e6)
    
    # Variance and deviation for PP
    ppd_tail <- res$ppd[tail_idx]
    fitness <- fitness - (sd(ppd_tail) / mean(ppd_tail)) * 1000
    fitness <- fitness - (abs(mean(ppd_tail) - base_config$pp_init) / base_config$pp_init) * 1000
    
    for (i in 1:tl.max) {
      bio_col <- paste0("pred.bio_", i)
      tail_vals <- res[[bio_col]][tail_idx]
      
      if (any(tail_vals <= 1e-3)) return(-1e6)
      
      # Penalize variance (lack of equilibrium)
      fitness <- fitness - (sd(tail_vals) / mean(tail_vals)) * 1000 
      
      # Penalize deviation from target baseline
      init_val <- base_config$pred.bio_init[i]
      fitness <- fitness - (abs(mean(tail_vals) - init_val) / init_val) * 1000
    }
    return(fitness)
  }
  
  # --- EXECUTE STAGE 1 ---
  message(sprintf("Starting Stage 1: Survival (Max Iterations = %d, Cores = %d)", max_iter_stage1, n_cores))
  ga_stage1 <- GA::ga(
    type = "real-valued",
    fitness = fitness_stage1,
    lower = lower_vec,
    upper = upper_vec,
    popSize = pop_size,
    maxiter = max_iter_stage1,
    run = 20, # Stop early if fitness hasn't improved in 20 generations
    parallel = n_cores,
    monitor = FALSE
  )
  
  # Extract the best solutions from Stage 1 to seed Stage 2
  # Keep top 20% of the population that survived
  best_indices <- order(ga_stage1@fitness, decreasing = TRUE)[1:ceiling(pop_size * 0.2)]
  survivor_genes <- ga_stage1@population[best_indices, , drop = FALSE]
  
  # --- EXECUTE STAGE 2 ---
  message(sprintf("Starting Stage 2: Equilibrium (Max Iterations = %d)", max_iter_stage2))
  ga_stage2 <- GA::ga(
    type = "real-valued",
    fitness = fitness_stage2,
    lower = lower_vec,
    upper = upper_vec,
    popSize = pop_size,
    maxiter = max_iter_stage2,
    run = 30, # Stop early if fitness plateaus
    suggestions = survivor_genes, # Seed with Stage 1 survivors
    parallel = n_cores,
    monitor = FALSE
  )
  
  # --- RECONSTRUCT BEST MODEL ---
  opt_p <- ga_stage2@solution[1, ] # Take the absolute best individual
  
  optimized_config <- config
  optimized_config$pred.cons  <- opt_p[1:tl.max]
  optimized_config$pred.resp  <- opt_p[(tl.max + 1):(2 * tl.max)]
  optimized_config$pred.assim <- opt_p[(2 * tl.max + 1):(3 * tl.max)]
  optimized_config$pred.mort  <- opt_p[(3 * tl.max + 1):(4 * tl.max)]
  
  final_results <- EOFenergetics::run_eco_energetic_model(optimized_config)
  
  message("Calibration complete. Best fitness score: ", round(ga_stage2@fitnessValue, 2))
  
  return(list(
    Optimized_Config = optimized_config,
    Simulation_Results = final_results,
    Fitness_Score = ga_stage2@fitnessValue,
    GA_Model = ga_stage2
  ))
}