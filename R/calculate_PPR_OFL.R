#' Calculate Ecosystem OFL
#'
#' @param config A named list containing the ecosystem parameters.
#' @param mean_tl Logical. If TRUE, calculates OFL using a catch-weighted mean trophic level. 
#'                If FALSE, uses discrete trophic levels.
#' @param management_buffer Numeric. Proportion of the OFL to set as the actual harvest target.
#'
#' @return A list containing the calculated True OFL and the updated config list.
#' @export
calculate_PPR_OFL <- function(config, mean_tl = FALSE, management_buffer = 1.0) {
  
  # 1. Extract necessary parameters from the config list
  PP       <- config$ppd
  max.tl   <- config$tl.max
  
  # Calculate true mechanistic Transfer Efficiency (TE)
  TE <- numeric(max.tl)
  for (i in 1:max.tl) {
    if (i == 1) {
      # TL 1 competes with primary production sequestration
      TE[i] <- (config$pred.cons[1] / (config$pred.cons[1] + config$pp.seq)) * config$pred.assim[1]
    } else {
      # TL i competes with TL i-1's natural mortality
      TE[i] <- (config$pred.cons[i] / (config$pred.cons[i] + config$pred.mort[i-1])) * config$pred.assim[i]
    }
  }
  p        <- config$pred.harvest.prop
  
  # Use exact trophic levels from config if available, otherwise assume TL = index + 1
  if (!is.null(config$pred.tl)) {
    TL <- config$pred.tl
  } else {
    TL <- 2:(max.tl + 1)
  }
  
  # 2. Determine the denominator (sum of Primary Production Requirements)
  sum_req <- 0
  
  if (mean_tl) {
    # Check to prevent division by zero
    if (sum(p) == 0) stop("Sum of harvest proportions cannot be 0 when mean_tl = TRUE")
    
    # Calculate Catch-Weighted Mean Trophic Level (mTLc)
    system_mean_TL <- sum(TL * p) / sum(p)
    pathway_TE <- exp(mean(log(TE)))
    sum_req = (1 / pathway_TE)^(system_mean_TL - 1)
    # for (i in 1:max.tl) {
    #   
    # 
    #   if (p[i] > 0) {
    #     # Apply the system-wide mean TL to the requirement term using the heuristic exponentiation
    #     pathway_TE <- exp(mean(log(TE[1:i])))
    #     term <- p[i] * (1 / pathway_TE[i])^(system_mean_TL - 1)
    #     sum_req <- sum_req + term
    #   }
    # }
    
  } else {
    # Use discrete actual Trophic Levels using the heuristic exponentiation
    for (i in 1:max.tl) {
      if (p[i] > 0) {
        # pathway_TE <- exp(mean(log(TE[1:i])))
        # term <- p[i] * (1 / pathway_TE)^(TL[i] - 1)
        term <- p[i] * (1 / TE[i])^(TL[i] - 1)
        sum_req <- sum_req + term
      }
    }
  }
  
  # 3. Calculate True OFL: Total Primary Production / Total System Requirements
  true_OFL <- PP / sum_req
  
  # 4. Apply the management buffer for the adjusted configuration
  buffered_OFL <- true_OFL * management_buffer
  
  # 5. Generate the revised configuration list
  adjusted_config <- config
  adjusted_config$harvest.tot <- buffered_OFL
  
  # 6. Return the expected output list
  return(list(
    True_OFL = true_OFL,
    config = adjusted_config
  ))
}