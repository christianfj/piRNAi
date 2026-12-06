# Starts the app inside the container and first prints the versions it runs with.
suppressPackageStartupMessages({ library(shiny); library(shinythemes); library(DT); library(Biostrings) })
setwd("/app")
cat(sprintf("piRNAi %s (commit %s) | R %s | shiny %s | Biostrings %s\n",
            Sys.getenv("PIRNAI_VERSION"), substr(Sys.getenv("PIRNAI_COMMIT"), 1, 9), getRversion(),
            packageVersion("shiny"), packageVersion("Biostrings")))
runApp("/app", host = "0.0.0.0", port = 3838, launch.browser = FALSE)
