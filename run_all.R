# run_all.R
# Runs the whole project from start to finish.
# Open verkor-twitter-network-R.Rproj in RStudio, then run: source("run_all.R")

# Step 1 needs the raw data, which is not shared (see data-raw/README.md).
# If it is missing, the processed data already in data/ is used instead.
if (file.exists("data-raw/verkorTotal.Rdata")) source("R/01_build_dataset.R")

source("R/02_timeline.R")
source("R/03_network.R")
source("R/04_text.R")

# Build the HTML report into docs/ (published with GitHub Pages)
rmarkdown::render("report/report.Rmd", output_dir = "docs", output_file = "index.html",
                  knit_root_dir = getwd())
