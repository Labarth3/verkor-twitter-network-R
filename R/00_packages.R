# 00_packages.R
# Installs (if needed) and loads every package used in the project.
# Run this file first, or let the other scripts source it.

packages <- c(
  "dplyr", "tidyr", "readr", "stringr", "tibble", "forcats", # data wrangling
  "ggplot2", "scales",                                        # charts
  "igraph", "ggraph",                                         # network analysis
  "tidytext", "stopwords",                                    # text mining
  "rmarkdown", "knitr"                                        # report
)

missing <- packages[!packages %in% rownames(installed.packages())]
if (length(missing) > 0) {
  install.packages(missing, repos = "https://cloud.r-project.org")
}

invisible(lapply(packages, function(p) {
  suppressPackageStartupMessages(library(p, character.only = TRUE))
}))

# Make sure output folders exist
dir.create("data", showWarnings = FALSE)
dir.create("figures", showWarnings = FALSE)

# One colour palette for the whole project
pal <- c(
  original  = "#1f77b4",
  retweet   = "#ff7f0e",
  reply     = "#2ca02c",
  quote     = "#9467bd"
)

theme_set(theme_minimal(base_size = 12))
