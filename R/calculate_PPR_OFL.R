#' Calculate Ecosystem OFL
#'
#' @param config A named list containing the ecosystem parameters.
#' @param mean_tl Logical. If TRUE, calculates OFL using a biomass-weighted mean trophic level. 
#'                If FALSE, uses discrete trophic levels.
#' @param management_buffer Numeric. Proportion of the OFL to set as the actual harvest target.
#'
#' @return A list containing the calculated True OFL and the updated config list.
#' @export
calculate_PPR_OFL <- function(config, mean_tl = FALSE, management_buffer = 1.0) {
  
  # 1. Extract necessary parameters from the config list
  PP       <- config$ppd
  max.tl   <- config$tl.max
  TE       <- config$pred.assim
  p        <- config$pred.harvest.prop
  bio_init <- config$pred.bio_init
  
  # 2. Determine the denominator (sum of Primary Production Requirements)
  sum_req <- 0
  
  if (mean_tl) {
    # Calculate Biomass-Weighted Mean Trophic Level
    # Note: Consumer levels start at TL 2
    TL_vec <- 2:(max.tl + 1)
    
    # Check to prevent division by zero if bio_init sum is 0
    if (sum(bio_init) == 0) stop("Sum of initial biomass cannot be 0 when mean_tl = TRUE")
    
    system_mean_TL <- sum(TL_vec * bio_init) / sum(bio_init)
    
    for (i in 1:max.tl) {
      if (p[i] > 0) {
        # Apply the system-wide mean TL to the requirement term
        term <- p[i] * (1 / TE[i])^(system_mean_TL - 1)
        sum_req <- sum_req + term
      }
    }
    
  } else {
    # Use discrete actual Trophic Levels
    for (i in 1:max.tl) {
      if (p[i] > 0) {
        TL_i <- i + 1
        term <- p[i] * (1 / TE[i])^(TL_i - 1)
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