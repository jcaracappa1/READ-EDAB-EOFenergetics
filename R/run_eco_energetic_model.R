#' Simulate Marine Ecosystem Bioenergetics from Config (with Per-TL Harvest Tracking)
#'
#' @param config_df A dataframe with two columns: 'Parameter' and 'Value'.
#' @param harvest_ts A optional dataframe with columns 'Time' and 'Harvest', representing the time series of total harvests to be applied at each timestep.
#'
#' @return A data.frame containing the biomass of all pools and annual harvests over time.
#' @export

run_eco_energetic_model = function(config, harvest_ts = NULL){
  
  list2env(config, envir = environment())
  
  #Check inputs
  if(length(pred.cons) != tl.max) stop("cons.tl must be of length tl.max")
  if(length(pred.resp) != tl.max) stop("resp.tl must be of length tl.max")
  if(length(pred.assim) != tl.max) stop("assim.tl must be of length tl.max")
  if(length(pred.bio_init) != tl.max) stop("bio.tl_init must be of length tl.max")
  if(length(pred.harvest.prop) != tl.max) stop("harvest.props must be of length tl.max")
  
  #Setup Dataframe for output
  out <- data.frame(
    Time = 1:time_steps,
    ppd = numeric(time_steps),
    seq.bio = numeric(time_steps),
    respiration.flux = numeric(time_steps),
    respiration.cum = numeric(time_steps),
    harvest.flux = numeric(time_steps),
    harvest.cum = numeric(time_steps),
    detritus.flux = numeric(time_steps),
    detritus.cum = numeric(time_steps)
  )
  for(i in 1:tl.max) {
    out[[paste0("pred.bio_", i)]] <- numeric(time_steps)
    out[[paste0("pred.harvest_", i)]] <- numeric(time_steps)
  }
  
  #Set Initial Conditions (t = 1)
  out$ppd[1] <- pp_init
  out$seq.bio[1] <- seq.bio_init
  out$detritus.cum[1] <- det.bio_init
  out$detritus.flux[1] <- 0
  out$respiration.cum[1] <- 0
  out$respiration.flux[1] <- 0
  out$harvest.flux[1] <- 0
  out$harvest.cum[1] <- 0
  for(i in 1:tl.max) {
    out[[paste0("pred.bio_", i)]][1] <- pred.bio_init[i]
    out[[paste0("pred.harvest_", i)]][1] <- 0  # No harvest on the initial condition step
  }
  
  #Run timestep loop
  for(t in 2:time_steps) {
    
    # Extract previous state safely using exact names
    prev_ppd <- out$ppd[t-1]
    prev_seq <- out$seq.bio[t-1]
    prev_resp <- out$respiration.cum[t-1]
    prev_det <- out$detritus.cum[t-1]
    prev_harvest <- out$harvest.cum[t-1]

    # Extract only the biomass columns for the prior trophic levels
    prev_tl_cols <- paste0("pred.bio_", 1:tl.max)
    prev_tl <- as.numeric(out[t-1, prev_tl_cols])
    
    # Calculate Primary Producer fluxes
    sequestration_flux <- prev_ppd * pp.seq
    consumed_by_tl1 <- prev_ppd * pred.cons[1]
    
    # Update Primary Producers & Sequestration
    out$ppd[t] <- max(0, prev_ppd + ppd - sequestration_flux - consumed_by_tl1)
    out$seq.bio[t] <- prev_seq + sequestration_flux
    
    current_resp_flux <- 0
    current_harvest_flux <- 0
    current_det_flux <- 0
    
    # Calculate Trophic Level fluxes
    for(i in 1:tl.max) {
      
      # Determine consumption based on the prior level
      if (i == 1) {
        consumption <- consumed_by_tl1
      } else {
        consumption <- prev_tl[i-1] * pred.cons[i]
      }
      
     
      # Partition the consumed carbon
      assimilation <- consumption * pred.assim[i]
      respiration  <- consumption * pred.resp[i]
      
      waste <- consumption - assimilation - respiration
      current_resp_flux <- current_resp_flux + respiration
      
      # Determine loss to the next trophic level (predation)
      if (i < tl.max) {
        predation <- prev_tl[i] * pred.cons[i+1]
      } else {
        predation <- 0
      }
      
    
      
      # Calculate intended harvest for this specific trophic level
      if(!is.null(harvest_ts)){
        intended_harvest = harvest_ts$harvest[which(harvest_ts$Time == t)] * pred.harvest.prop[i]
      }else{
        intended_harvest <- harvest.tot * pred.harvest.prop[i]  
      }
      
      # 1. Determine available biomass before harvest (after predation and assimilation)
      pre_harvest_bio <- prev_tl[i] + assimilation - predation
      pre_harvest_bio <- max(0, pre_harvest_bio) 
      
      # 2. Extract the harvest first
      actual_harvest <- min(intended_harvest, pre_harvest_bio)
      post_harvest_bio <- pre_harvest_bio - actual_harvest
      
      # 3. Calculate compensatory mortality on the remaining post-harvest biomass
      mortality <- post_harvest_bio * pred.mort[i] * (post_harvest_bio / pred.bio_init[i])
      
      # 4. Finalize the standing biomass for the next time step
      final_bio <- post_harvest_bio - mortality
      final_bio <- max(0, final_bio)
      
      # Add mortality and waste to the detritus pool
      current_det_flux = current_det_flux + mortality + waste
      
      # Record fluxes for this specific TL
      current_harvest_flux <- current_harvest_flux + actual_harvest
      out[[paste0("pred.harvest_", i)]][t] <- actual_harvest
      out[[paste0("pred.bio_", i)]][t] <- final_bio
    }
    
    # Update cumulative sinks
    out$respiration.flux[t] <- current_resp_flux
    out$harvest.flux[t] <- current_harvest_flux
    out$detritus.flux[t] <- current_det_flux
    
    out$respiration.cum[t] <- current_resp_flux + prev_resp
    out$detritus.cum[t] <- current_det_flux + prev_det
    out$harvest.cum[t] <- current_harvest_flux + prev_harvest
  }
  
  return(out)
}