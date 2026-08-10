#' Function to plot PPR Ratio Statistics
#' 
#' @param results_df results_df Dataframe output from `simulate_marine_foodweb`
#' @param config_df A dataframe with two columns: 'Parameter' and 'Value'.
#' 
#' @export
#' 


plot_ppr_ratio = function(results_df, config_df){
  
  ppd = config_df$ppd
  tl.assim = data.frame(TL = 1:config_df$tl.max,TE = config_df$pred.assim)
  

  #Get predator biomass
  pred.bio = results_df |> 
    dplyr::select(Time, dplyr::starts_with('pred.bio_')) |> 
    tidyr::pivot_longer(dplyr::starts_with('pred.bio_'),names_to = 'pred.id',values_to = 'biomass') |> 
    tidyr::separate(pred.id, c('trash','TL'),sep = '_',remove = F) |> 
    dplyr::select(-trash,-pred.id)
  
  #get predator harvest
  pred.harvest = results_df |> 
    dplyr::select(Time, dplyr::starts_with('pred.harvest_')) |> 
    tidyr::pivot_longer(dplyr::starts_with('pred.harvest_'),names_to = 'pred.id',values_to = 'harvest') |> 
    tidyr::separate(pred.id, c('trash','TL'),sep = '_',remove = F) |> 
    dplyr::select(-trash,-pred.id)
  
  #Join and calculate F rate and PPR
  pred.stats = pred.bio |> 
    dplyr::left_join(pred.harvest, by = c('Time','TL')) |> 
    dplyr::mutate(TL = as.numeric(TL)) |> 
    dplyr::left_join(tl.assim) |> 
    dplyr::mutate(f.mort = harvest/biomass,
                  ppr = (harvest/9)*(1/TE)^(TL-1+1)
                  )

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
                     ppr.tot = sum(ppr,na.rm=T)
                     ) |> 
    dplyr::mutate(ppr.ratio = ppr.tot/ppd) |> 
    tidyr::pivot_longer(cols = -Time)
  
  p = ggplot2::ggplot(pred.ppr, ggplot2::aes(x = Time, y = value))+
    ggplot2::geom_line()+
    ggplot2::facet_wrap(~name, scales = 'free_y', ncol = 1)+
    ggplot2::theme_bw()
  
  return(list(ppr.stats = pred.ppr,
              plot = p))
  }
    
  
  
  
  
