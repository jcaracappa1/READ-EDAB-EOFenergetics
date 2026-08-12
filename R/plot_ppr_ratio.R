#' Function to plot PPR Ratio Statistics
#' 
#' @param results_df results_df Dataframe output from `simulate_marine_foodweb`
#' @param config_df A dataframe with two columns: 'Parameter' and 'Value'.
#' @param t_start Numeric. start year for plotting
#' 
#' @export
#' 

plot_ppr_ratio = function(results_df, config_df, t_start = NULL){
  
  ppd = config_df$ppd
  max.tl = config_df$tl.max
  
  # --- 1. Calculate Mortality-Adjusted TE & Pathway TE ---
  TE <- numeric(max.tl)
  pathway_TE <- numeric(max.tl)
  
  for (i in 1:max.tl) {
    if (i == 1) {
      # TL 1 competes with primary production sequestration
      TE[i] <- (config_df$pred.cons[1] / (config_df$pred.cons[1] + config_df$pp.seq)) * config_df$pred.assim[1]
    } else {
      # TL i competes with TL i-1's natural mortality
      TE[i] <- (config_df$pred.cons[i] / (config_df$pred.cons[i] + config_df$pred.mort[i-1])) * config_df$pred.assim[i]
    }
    
    # Calculate the geometric mean TE for the specific pathway up to level i
    pathway_TE[i] <- exp(mean(log(TE[1:i])))
  }
  
  # Build the lookup table with the correct Pathway TE
  tl.assim = data.frame(
    pred.id = 1:max.tl,
    TL = config_df$pred.tl,
    TE = TE,
    pathway_TE = pathway_TE
  )
  
  # --- 2. Get predator biomass ---
  pred.bio = results_df |> 
    dplyr::select(Time, dplyr::starts_with('pred.bio_')) |> 
    tidyr::pivot_longer(dplyr::starts_with('pred.bio_'),names_to = 'pred.id',values_to = 'biomass') |> 
    tidyr::separate(pred.id, c('trash','pred.id'),sep = '_',remove = F) |> 
    dplyr::select(-trash)
  
  # --- 3. Get predator harvest ---
  pred.harvest = results_df |> 
    dplyr::select(Time, dplyr::starts_with('pred.harvest_')) |> 
    tidyr::pivot_longer(dplyr::starts_with('pred.harvest_'),names_to = 'pred.id',values_to = 'harvest') |> 
    tidyr::separate(pred.id, c('trash','pred.id'),sep = '_',remove = F) |> 
    dplyr::select(-trash)
  
  # --- 4. Join and calculate F rate and Adjusted PPR ---
  pred.stats = pred.bio |> 
    dplyr::left_join(pred.harvest, by = c('Time','pred.id')) |> 
    dplyr::mutate(pred.id = as.numeric(pred.id)) |>
    dplyr::left_join(tl.assim, by = 'pred.id') |> 
    dplyr::mutate(f.mort = harvest/biomass,
                  # Using the corrected pathway TE to accurately reflect sequential loss
                  ppr = (harvest)*(1/pathway_TE)^(TL-1)
    )
  
  # --- 5. Compile aggregate statistics ---
  pred.ppr = pred.stats |> 
    dplyr::group_by(Time) |> 
    dplyr::mutate(bio.total = sum(biomass,na.rm=T),
                  harvest.total = sum(harvest,na.rm=T)) |>
    dplyr::ungroup() |> 
    dplyr::mutate(biom.prop = biomass/bio.total,
                  harvest.prop = harvest/harvest.total) |> 
    dplyr::group_by(Time) |> 
    dplyr::summarise(mean.TL.bio = sum(TL*biom.prop,na.rm=T),
                     mean.TL.harvt = sum(TL*harvest.prop,na.rm=T),
                     ppr.tot = sum(ppr,na.rm=T),
                     harvest.tot = mean(harvest.total,na.rm=T),
                     biomass.tot = mean(bio.total,na.rm=T)
    ) |> 
    dplyr::mutate(ppr.ratio = ppr.tot/ppd) |> 
    tidyr::pivot_longer(cols = -Time)
  
  
  if(!is.null(t_start)){
    pred.ppr = dplyr::filter(pred.ppr, Time >= t_start)
  }
  
  p = ggplot2::ggplot(pred.ppr, ggplot2::aes(x = Time, y = value))+
    ggplot2::geom_line()+
    ggplot2::facet_wrap(~name, scales = 'free_y', ncol = 1)+
    ggplot2::theme_bw()
  
  return(list(ppr.stats = pred.ppr,
              plot = p))
}