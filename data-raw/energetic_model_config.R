# Create the configuration dataframe
my_config <- data.frame(
  Parameter = c(
    "time_steps", 
    "ppr", 
    "ppd_init", 
    "pp.seq", 
    "seq.bio_init", 
    "tl.max",
    "cons.tl", 
    "resp.tl", 
    "assim.tl", 
    "bio.tl_init"
  ),
  Value = c(
    "100", 
    "1000", 
    "500", 
    "0.1", 
    "0", 
    "3",
    "0.2, 0.1, 0.05",   # Vectors entered as comma-separated strings
    "0.4, 0.4, 0.4", 
    "0.4, 0.5, 0.5", 
    "100, 50, 10"
  ),
  stringsAsFactors = FALSE
)

# Run the model using the config
results <- simulate_marine_foodweb(my_config)

# Check the output
head(results)