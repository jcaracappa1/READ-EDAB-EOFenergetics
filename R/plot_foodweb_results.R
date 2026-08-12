#' Plot Marine Ecosystem Mass Balance Results
#'
#' @param results_df Dataframe output from `simulate_marine_foodweb`
#' @param plot_type Character. Either "biomass", "harvest", "flux", or "cumulative".
#' @param t_start Numeric. Optional start year of plots
#'
#' @return A ggplot object
#' @export
#' 
plot_foodweb_results <- function(results_df, plot_type = "biomass", include_pp = F,t_start = NULL) {
  
  if (plot_type == "biomass") {
    
    #Det biomass columns
    bio_cols = grep('.bio_',names(results_df),value =T)
    if(include_pp){
      plot.df = results_df |> 
        dplyr::select(Time, ppd, dplyr::all_of(bio_cols))
    }else{
      plot.df = results_df |> 
        dplyr::select(Time, dplyr::all_of(bio_cols))
    }
    
    title_text <- "Marine Ecosystem Biomass Over Time"
    y_text <- "Mass (mg C)"
    
  } else if (plot_type == "harvest") {
    # Keep only time and the annual harvest columns
    harv_cols <- grep(".harvest", names(results_df), value = TRUE)
    plot.df = results_df |> 
      dplyr::select(Time, dplyr::all_of(harv_cols))
    
    title_text <- "Annual Harvest by Trophic Level"
    y_text <- "Harvest Rate (mg C y-1)"
    
  } else if(plot_type == 'flux'){
    
    flux_cols = grep('.flux', names(results_df), value =T)
    plot.df = results_df |> 
      dplyr::select(Time, dplyr::all_of(flux_cols))
    
    title_text <- "Annual Removal Fluxes"
    y_text <- "Fluxes (mg C y-1)"
    
  }else if(plot_type == 'cumulative'){
    
    cum_cols = grep('.cum', names(results_df),value =T)
    plot.df = results_df |> 
      dplyr::select(Time, dplyr::all_of(cum_cols))
    
    title_text <- "Cumulative Removal Pools"
    y_text <- "Biomass (mg C y-1)"
  }else {
    stop("plot_type must be 'biomass', 'harvest', 'flux', 'cumulative'")
  }
  
  # Reshape data
  long_df <- tidyr::pivot_longer(plot.df, cols = -Time, names_to = "Var", values_to = "Value")
  
  # Clean up names for the legend
  long_df$Var <- gsub("ppd", "Primary Producers", long_df$Var)
  long_df$Var <- gsub("seq.bio", "Sequestered Biomass", long_df$Var)
  long_df$Var <- gsub("pred.bio_", "Predator Predator ", long_df$Var)
  long_df$Var <- gsub("pred.harvest_", "Harvest: Predator  ", long_df$Var)
  long_df$Var <- gsub("respiration.cum", "Cumulative Respiration", long_df$Var)
  long_df$Var <- gsub("harvest.cum", "Cumulative Harvest", long_df$Var)
  long_df$Var <- gsub("detritus.cum", "Cumulative Detritus", long_df$Var)
  long_df$Var <- gsub("respiration.flux", "Respiration Flux", long_df$Var)
  long_df$Var <- gsub("harvest.flux", "Harvest Flux", long_df$Var)
  long_df$Var <- gsub("detritus.flux", "Detritus Flux", long_df$Var)
  
  if(!is.null(t_start)){
    long_df = dplyr::filter(long_df, Time >= t_start)
  }
  # Plot
  ggplot2::ggplot(long_df, ggplot2::aes(x = Time, y = Value, color = Var)) +
    ggplot2::geom_line(linewidth = 1.2) +
    ggplot2::labs(
      title = title_text,
      x = "Time Step",
      y = y_text,
      color = "Legend"
    ) +
    ggplot2::theme_minimal() +
    ggplot2::theme(
      plot.title = ggplot2::element_text(face = "bold", size = 14),
      axis.title = ggplot2::element_text(face = "bold")
    )
}

# Example Usage:
# plot_foodweb_results(results, plot_type = "biomass", include_respiration = FALSE)
# plot_foodweb_results(results, plot_type = "harvest")