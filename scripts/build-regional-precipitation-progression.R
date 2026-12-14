source("R/regional-precipitation-progression.R")
regional_precipitation_progression<-build_regional_precipitation_progression(
  output_dir=getOption("swc.regional.progression.output","data/diagnostics/regional-precipitation-progression"),
  review_years=getOption("swc.regional.progression.years",NULL))
