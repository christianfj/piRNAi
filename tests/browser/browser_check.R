#!/usr/bin/env Rscript
# Uses the running app in a real (headless) Chrome, the way a person does: searches him-5, generates the design, looks at the
# Downloads and About tabs, and saves screenshots. Needs the R package chromote and Google Chrome.
# Usage:  Rscript tests/browser/browser_check.R http://localhost:3838 /path/to/screenshots
args <- commandArgs(trailingOnly = TRUE)
url <- if (length(args) >= 1) args[1] else "http://localhost:3838"
out <- if (length(args) >= 2) args[2] else tempdir()
dir.create(out, showWarnings = FALSE, recursive = TRUE)
suppressPackageStartupMessages(library(chromote))
b <- ChromoteSession$new(width = 1300, height = 1000)
errors <- character(0)
invisible(b$Runtime$enable())
b$Runtime$exceptionThrown(function(x) errors <<- c(errors, x$exceptionDetails$text))
ev <- function(js) b$Runtime$evaluate(js, returnByValue = TRUE)$result$value
wait_for <- function(js, what, timeout = 40) {
  t0 <- Sys.time()
  while (!isTRUE(ev(js))) { if (as.numeric(Sys.time() - t0, units = "secs") > timeout) stop("timed out waiting for ", what); Sys.sleep(0.5) }
}
ok <- TRUE
check <- function(cond, msg) { cond <- isTRUE(cond); ok <<- ok && cond; cat(if (cond) "PASS  " else "FAIL  ", msg, "\n", sep = "") }

invisible(b$Page$navigate(url)); invisible(b$Page$loadEventFired()); wait_for("typeof Shiny !== 'undefined' && Shiny.shinyapp && Shiny.shinyapp.isConnected()", "the app to connect")
check(ev("document.title") == "piRNAi app", paste0("page title is 'piRNAi app' (", ev("document.title"), ")"))
check(!isTRUE(ev("!!document.querySelector('script[src*=googletagmanager]')")), "no Google Analytics script on the page")

invisible(ev("Shiny.setInputValue('geneinput', 'him-5'); $('#actiongenesearch').click(); true"))
wait_for("!!document.querySelector('#isoform')", "the isoform menu")
check(grepl("D1086.4a", ev("document.querySelector('#isoform').innerHTML")), "isoform menu lists D1086.4a")
invisible(ev("Shiny.setInputValue('isoform', 'D1086.4a'); true")); Sys.sleep(1)
invisible(ev("$('#actionPI').click(); true"))
wait_for("!!document.querySelector('#SelPiTab table')", "the sg-piRNA table")
rows <- ev("Array.from(document.querySelectorAll('#SelPiTab tbody tr')).map(r => Array.from(r.cells).map(c => c.innerText.trim()).join(' | ')).join('\\n')")
cat(rows, "\n")
check(length(strsplit(rows, "\n")[[1]]) == 6, "six sg-piRNAs are shown")
check(grepl("CGGCGATGCGACCAACTGTT", rows), "the first sg-piRNA (60 to 79) is the one of the paper's figure")
check(ev("!!document.querySelector('#DownApeOut')"), "the 'Download annotated genbank file' button is there")
invisible(b$screenshot(file.path(out, "1_designer.png")))

# Downloads tab
invisible(ev("document.querySelector('a[data-value=\"Downloads\"]').click(); true")); Sys.sleep(1)
links <- ev("Array.from(document.querySelectorAll('#panels-Downloads a, .tab-pane.active a')).map(a => a.href).filter(h => h.includes('zenodo.org/records/24770210/files/')).length")
check(links == 8, paste0("Downloads tab: 8 links to the Zenodo record (", links, ")"))
check(!grepl("amazonaws", ev("document.body.innerHTML")), "no link to the old Amazon bucket on the page")
check(grepl("Goldstein lab", ev("document.body.innerText")), "the Goldstein lab is named")
invisible(b$screenshot(file.path(out, "2_downloads.png")))

# About tab
invisible(ev("document.querySelector('a[data-value=\"About\"]').click(); true")); Sys.sleep(1)
txt <- ev("document.body.innerText")
check(grepl("2017 to 2027", txt) && grepl("christianfj@gmail.com", txt), "About tab: positions 2017 to 2027 and the Gmail address")
check(!grepl("kaust.edu.sa", sub("amhed.velazquez@kaust.edu.sa", "", txt, fixed = TRUE)), "About tab: no other KAUST address")
invisible(b$screenshot(file.path(out, "3_about.png")))

check(length(errors) == 0, paste0("no JavaScript errors (", length(errors), ")"))
invisible(b$close())
cat(if (ok) "\nBROWSER CHECK PASSED\n" else "\nBROWSER CHECK FAILED\n"); quit(status = if (ok) 0 else 1)
