#' Simulate Marine Ecosystem Bioenergetics from Config
#'
#' @param config_df A dataframe with two columns: 'Parameter' and 'Value'.
#'
#' @return A data.frame containing the biomass of all pools over time.
simulate_marine_foodweb <- function(config_df) {
  
  # --- Helper functions to parse the config dataframe ---
  get_scalar <- function(param_name) {
    val <- config_df$Value[config_df$Parameter == param_name]
    if (length(val) == 0) stop(paste("Missing parameter in config:", param_name))
    return(as.numeric(val))
  }
  
  get_vector <- function(param_name) {
    val <- config_df$Value[config_df$Parameter == param_name]
    if (length(val) == 0) stop(paste("Missing parameter in config:", param_name))
    # Split by comma, remove whitespace, and convert to numeric
    return(as.numeric(trimws(unlist(strsplit(val, ",")))))
  }
  
  # 1. Parse parameters from the config dataframe
  time_steps   <- get_scalar("time_steps")
  ppr          <- get_scalar("ppr")
  ppd_init     <- get_scalar("ppd_init")
  pp.seq       <- get_scalar("pp.seq")
  seq.bio_init <- get_scalar("seq.bio_init")
  tl.max       <- get_scalar("tl.max")
  
  cons.tl     <- get_vector("cons.tl")
  resp.tl     <- get_vector("resp.tl")
  assim.tl    <- get_vector("assim.tl")
  bio.tl_init <- get_vector("bio.tl_init")
  
  # 2. Validate inputs
  if(length(cons.tl) != tl.max) stop("cons.tl must be of length tl.max")
  if(length(resp.tl) != tl.max) stop("resp.tl must be of length tl.max")
  if(length(assim.tl) != tl.max) stop("assim.tl must be of length tl.max")
  if(length(bio.tl_init) != tl.max) stop("bio.tl_init must be of length tl.max")
  
  # 3. Setup the accounting table
  out <- data.frame(
    Time = 1:time_steps,
    ppd = numeric(time_steps),
    seq.bio = numeric(time_steps),
    Cumulative_Respiration = numeric(time_steps)
  )
  
  for(i in 1:tl.max) {
    out[[paste0("bio.tl_", i)]] <- numeric(time_steps)
  }
  
  # 4. Set Initial Conditions (t = 1)
  out$ppd[1] <- ppd_init
  out$seq.bio[1] <- seq.bio_init
  out$Cumulative_Respiration[1] <- 0
  for(i in 1:tl.max) {
    out[[paste0("bio.tl_", i)]][1] <- bio.tl_init[i]
  }
  
  # 5. Run the simulation
  for(t in 2:time_steps) {
    
    # Extract previous state
    prev_ppd <- out$ppd[t-1]
    prev_seq <- out$seq.bio[t-1]
    prev_resp <- out$Cumulative_Respiration[t-1]
    prev_tl <- as.numeric(out[t-1, 5:ncol(out)])
    
    # Calculate Primary Producer fluxes
    sequestration_flux <- prev_ppd * pp.seq
    consumed_by_tl1 <- prev_ppd * cons.tl[1]
    
    # Update Primary Producers & Sequestration
    out$ppd[t] <- max(0, prev_ppd + ppr - sequestration_flux - consumed_by_tl1)
    out$seq.bio[t] <- prev_seq + sequestration_flux
    
    current_resp_flux <- 0
    
    # Calculate Trophic Level fluxes
    for(i in 1:tl.max) {
      
      # Determine consumption based on the prior level
      if (i == 1) {
        consumption <- consumed_by_tl1
      } else {
        consumption <- prev_tl[i-1] * cons.tl[i]
      }
      
      # Partition the consumed carbon
      assimilation <- consumption * assim.tl[i]
      respiration  <- consumption * resp.tl[i]
      current_resp_flux <- current_resp_flux + respiration
      
      # Determine loss to the next trophic level (predation)
      if (i < tl.max) {
        predation <- prev_tl[i] * cons.tl[i+1]
      } else {
        predation <- 0
      }
      
      # Update Trophic Level Biomass
      out[[paste0("bio.tl_", i)]][t] <- max(0, prev_tl[i] + assimilation - predation)
    }
    
    # Update cumulative respiration
    out$Cumulative_Respiration[t] <- prev_resp + current_resp_flux
  }
  
  return(out)
}