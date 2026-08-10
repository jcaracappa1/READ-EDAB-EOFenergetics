#' Search for Viable Ecosystem Catch Compositions (Parallelized)
#'
#' @param config A named list containing the ecosystem parameters.
#' @param n_samples Integer. Number of random harvest compositions to test.
#' @param equilibrium_tol Numeric. Maximum allowable coefficient of variation (CV) for equilibrium (default 5%).
#' @param n_cores Integer. Number of CPU cores to use.
#'
#' @return A data.frame where each row is a valid set of harvest proportions.
#' @export
search_viable_harvest_compositions <- function(config, n_samples = 10000, equilibrium_tol = 0.05, n_cores = parallel::detectCores() - 1) {
  
  if (!requireNamespace("foreach", quietly = TRUE) || !requireNamespace("doParallel", quietly = TRUE)) {
    stop("Please install the 'foreach' and 'doParallel' packages to use parallel processing.")
  }
  
  tl.max <- config$tl.max
  
  message(sprintf("Testing %d random harvest compositions across %d CPU cores...", n_samples, n_cores))
  
  # 1. Setup the parallel cluster
  cl <- parallel::makeCluster(n_cores)
  doParallel::registerDoParallel(cl)
  
  # Ensure the cluster closes gracefully even if the user interrupts the function
  on.exit(parallel::stopCluster(cl))
  
  # 2. Run the parallelized loop
  # Explicitly export the function and variables to the worker cores
  valid_props <- foreach::foreach(
    s = 1:n_samples, 
    .combine = rbind,
    .export = c("config", "tl.max", "equilibrium_tol", "run_eco_energetic_model"), 
    .errorhandling = "remove" # Automatically drops iterations that throw unexpected errors
  ) %dopar% {
    
    # A. Generate random proportions that mathematically sum to 1.0
    raw_p <- rexp(tl.max, rate = 1)
    p <- raw_p / sum(raw_p)
    
    # B. Inject into a temporary config and run
    test_config <- config
    test_config$pred.harvest.prop <- p
    
    # NOTE: Removed the "EOFenergetics::" namespace assuming it is a local function
    res <- run_eco_energetic_model(test_config)
    
    # C. Evaluate the tail of the simulation
    n_steps <- nrow(res)
    tail_n <- max(5, floor(0.1 * n_steps))
    tail_idx <- (n_steps - tail_n + 1):n_steps
    
    is_viable <- TRUE
    
    # CRITERIA 1: Survival (No Extinctions)
    if (any(res$ppd[tail_idx] <= 1e-3)) is_viable <- FALSE
    
    if (is_viable) {
      for (i in 1:tl.max) {
        bio_col <- paste0("pred.bio_", i)
        if (any(res[[bio_col]][tail_idx] <= 1e-3)) {
          is_viable <- FALSE
          break
        }
      }
    }
    
    # CRITERIA 2: Stability (Low Variance/Equilibrium)
    if (is_viable) {
      if ((sd(res$ppd[tail_idx]) / mean(res$ppd[tail_idx])) > equilibrium_tol) is_viable <- FALSE
      
      if (is_viable) {
        for (i in 1:tl.max) {
          bio_col <- paste0("pred.bio_", i)
          tail_vals <- res[[bio_col]][tail_idx]
          
          # Check Coefficient of Variation
          if ((sd(tail_vals) / mean(tail_vals)) > equilibrium_tol) {
            is_viable <- FALSE
            break
          }
        }
      }
    }
    
    # D. Return the proportion if it survived the filters
    if (is_viable) {
      return(p)
    } else {
      return(NULL)
    }
  }
  
  # 3. Compile and format the output dataframe
  if (is.null(valid_props) || nrow(valid_props) == 0) {
    warning("No viable harvest compositions found under the current total harvest limit.")
    return(data.frame())
  }
  
  out_df <- as.data.frame(valid_props)
  rownames(out_df) <- NULL 
  colnames(out_df) <- paste0("TL_", 1:tl.max, "_Prop")
  
  message(sprintf("Found %d viable compositions out of %d tested.", nrow(out_df), n_samples))
  
  return(out_df)
}