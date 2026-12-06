#!/usr/bin/env Rscript
# Captures what the piRNAi app produces for a fixed set of inputs, so that two versions of the app can be
# compared exactly (the design code uses no random numbers, so identical code gives identical output).
#
# Usage:   Rscript tests/reference/capture_reference.R <app folder> <output folder>
# Example: Rscript tests/reference/capture_reference.R . /tmp/after
#          diff -r tests/reference/expected /tmp/after        # no output = identical
#
# It runs the real server.R with shiny::testServer (no browser). For every case it writes one text file with
# the error message, the displayed table and sequence, and the annotated GenBank file that the download buttons give.
# Cases: Simple design (13 genes/isoforms x 24 option combinations), Advanced construct (all five clusters and four
# error cases), the Advanced gene search and the common-fluorophore search.
# If the packages are in a separate library folder, set PIRNAI_RLIB to it.

args <- commandArgs(trailingOnly = TRUE)
if (length(args) != 2) stop("Usage: capture_reference.R <app folder> <output folder>")
lib <- Sys.getenv("PIRNAI_RLIB")
if (nzchar(lib)) .libPaths(c(lib, .libPaths()))
suppressPackageStartupMessages({ library(shiny); library(shinythemes); library(DT); library(Biostrings) })

app <- normalizePath(args[1]); dir.create(args[2], recursive = TRUE, showWarnings = FALSE)
out <- normalizePath(args[2]); setwd(app)

show <- function(expr) {                       # text of an output; empty or not-yet-created outputs read "<EMPTY>"
  v <- tryCatch(expr, error = function(e) {
    if (grepl("hasn't been defined yet", conditionMessage(e), fixed = TRUE)) NULL
    else paste0("<ERROR: ", conditionMessage(e), ">")
  })
  if (is.null(v)) return("<EMPTY>")
  if (!is.character(v)) v <- as.character(jsonlite::toJSON(v, auto_unbox = TRUE, digits = NA))
  paste(v, collapse = "\n")
}
touch <- function(expr) invisible(try(expr, silent = TRUE))   # opens an output without reading it
read_user_file <- function(token, name) {
  f <- file.path("WorkingSpace/users", token, name)
  if (!file.exists(f)) return("<NO FILE>")
  lines <- readLines(f, warn = FALSE)
  # The LOCUS line carries the current date, written by date() split on single spaces; it is blank-day/time-for-year on
  # days 1 to 9 of a month and changes at every run, so it is replaced here by a fixed text.
  lines <- sub("^(LOCUS .* linear) .*$", "\\1 <DATE>", lines)
  paste(lines, collapse = "\n")
}
clear_user_files <- function(token) {
  for (f in list.files(file.path("WorkingSpace/users", token), full.names = TRUE)) file.remove(f)
}
write_case <- function(name, sections) {
  txt <- unlist(Map(function(h, b) c(paste0("##### ", h), b, ""), names(sections), sections), use.names = FALSE)
  writeLines(txt, file.path(out, paste0(name, ".out")))
}

Genes <- read.table("WorkingSpace/Gene_DB.tsv", sep = "\t", header = FALSE, stringsAsFactors = FALSE)
MainDB <- read.table("WorkingSpace/Main_DB.tsv", sep = "\t", header = FALSE, stringsAsFactors = FALSE)
isoforms_of <- function(typed) {                # same lookup as the app's search box
  wbid <- ""
  if (typed %in% Genes[, 1]) wbid <- typed
  if (typed %in% Genes[, 2]) wbid <- Genes[Genes[, 2] == typed, 1][1]
  if (typed %in% MainDB[, 3]) wbid <- MainDB[MainDB[, 3] == typed, 1][1]
  Genes[Genes[, 1] == wbid, 2]
}

## ---------------------------------------------------------------- Simple design
simple_genes <- c("him-5", "him-8", "oma-1", "unc-22", "unc-119", "mex-5", "pie-1", "his-72", "dpy-10",
                  "Cbr-him-8", "daf-2", "WBGene00001864", "D1086.4b")
combos <- expand.grid(selectMM = c("1", "2", "3"), Simp_dist = c("1", "2"), Uracil_comp = c("1", "2"),
                      FlaControl = c(FALSE, TRUE), stringsAsFactors = FALSE)
for (typed in simple_genes) {
  isos <- isoforms_of(typed)
  isos <- if (typed == "him-5") isos else isos[1]   # both isoforms for him-5, the first one otherwise
  testServer(".", {
  session$setInputs(warm_up = 0)   # the first flush of a test session swallows the first value of ignoreInit buttons
    tok <- session$token; counter <- 0
    session$setInputs(geneinput = typed, actiongenesearch = 1)
    for (iso in isos) for (i in seq_len(nrow(combos))) {
      cb <- combos[i, ]; counter <- counter + 1; clear_user_files(tok)
      session$setInputs(isoform = iso, selectMM = cb$selectMM, Simp_dist = cb$Simp_dist,
                        Uracil_comp = cb$Uracil_comp, FlaControl = cb$FlaControl, actionPI = counter)
      touch(output$downloadseq)        # the app writes piRNAs.txt while it renders this button
      case <- sprintf("simple__%s__%s__MM%s_dist%s_ura%s_ctl%s", gsub("[^A-Za-z0-9._-]", "_", typed), iso,
                      cb$selectMM, cb$Simp_dist, cb$Uracil_comp, ifelse(cb$FlaControl, "T", "F"))
      write_case(case, list(
        ErrorMessage = show(output$ErrorMessage), SelPiTab = show(output$SelPiTab),
        SimpleFragment = show(output$SimpleFragment), `piRNAs.txt (GenBank file)` = read_user_file(tok, "piRNAs.txt")))
    }
    unlink(file.path("WorkingSpace/users", tok), recursive = TRUE)
  })
}
cat("Simple design cases:", length(list.files(out, pattern = "^simple__")), "\n")

## ---------------------------------------------------------------- Advanced construct
him5 <- read.table("DataBase/WBGene00001864_D1086.4a.txt", sep = "\t", header = FALSE, stringsAsFactors = FALSE)
seqs <- unique(sub(";.*$", "", him5[him5[, 3] >= 4, 2]))
seqs <- seqs[order(match(seqs, sub(";.*$", "", him5[, 2])))]
pool <- seqs[seq(1, by = 7, length.out = 8)]              # eight well separated 20-mers
stopifnot(length(pool) == 8, all(nchar(pool) == 20), !anyNA(pool))
sizes <- c(6, 6, 7, 8, 8)                                  # text boxes per cluster in the interface
adv_cases <- list()
for (cl in 1:5) adv_cases[[length(adv_cases) + 1]] <- list(name = paste0("cluster", cl, "_all_boxes"), cl = cl, s = pool[seq_len(sizes[cl])])
for (cl in 3:5) adv_cases[[length(adv_cases) + 1]] <- list(name = paste0("cluster", cl, "_six_boxes"), cl = cl, s = pool[1:6])
adv_cases[[length(adv_cases) + 1]] <- list(name = "error_missing_one", cl = 1, s = c(pool[1:5], ""))
adv_cases[[length(adv_cases) + 1]] <- list(name = "error_wrong_length", cl = 1, s = c(pool[1:5], substr(pool[6], 1, 19)))
adv_cases[[length(adv_cases) + 1]] <- list(name = "error_bad_character", cl = 1, s = c(pool[1:5], sub("^.", "N", pool[6])))
adv_cases[[length(adv_cases) + 1]] <- list(name = "warning_low_gc", cl = 1, s = c(pool[1:5], "ATATATATATATATATATAT"))
for (case in adv_cases) {   # a fresh session for every case: the app does not clear its boxes after an error
  testServer(".", {
  session$setInputs(warm_up = 0)   # the first flush of a test session swallows the first value of ignoreInit buttons
    tok <- session$token
    inp <- setNames(as.list(rep("", 8)), paste0("piRNAseq", 1:8, "_", case$cl))
    for (k in seq_along(case$s)) inp[[paste0("piRNAseq", k, "_", case$cl)]] <- case$s[k]
    do.call(session$setInputs, c(list(clustercon = as.character(case$cl)), inp, list(actionconstruct = 1)))
    touch(output$downloadconstruct)   # the app writes construct.txt while it renders this button
    write_case(paste0("advanced__", case$name), list(
      AdvancedErrorMessage = show(output$AdvancedErrorMessage), AdvancedFragment = show(output$AdvancedFragment),
      `construct.txt (GenBank file)` = read_user_file(tok, "construct.txt")))
    unlink(file.path("WorkingSpace/users", tok), recursive = TRUE)
  })
}
cat("Advanced construct cases:", length(adv_cases), "\n")

## ---------------------------------------------------------------- Advanced gene search (table)
testServer(".", {
  session$setInputs(warm_up = 0)   # the first flush of a test session swallows the first value of ignoreInit buttons
  tok <- session$token
  session$setInputs(Advancedgeneinput = "him-5", actionAdvsearch = 1)
  for (mm in c("1", "2", "3")) for (gc in list(c(30, 70), c(0, 100))) {
    session$setInputs(AdvIsoform = "D1086.4a", AdvSelectMM = mm, Posslider = c(0, 100), Gcslider = gc,
                      CompGroup = c("A", "T", "C", "G"))
    write_case(sprintf("advsearch__him-5__MM%s_gc%d-%d", mm, gc[1], gc[2]),
               list(AdvancedErrorMessage = show(output$AdvancedErrorMessage), Table = show(output$AllPiTab)))
  }
  unlink(file.path("WorkingSpace/users", tok), recursive = TRUE)
})

## ---------------------------------------------------------------- Common fluorophores
fluo <- read.table("WorkingSpace/Fluo_sizes.tab", sep = "\t", stringsAsFactors = FALSE)
testServer(".", {
  session$setInputs(warm_up = 0)   # the first flush of a test session swallows the first value of ignoreInit buttons
  tok <- session$token; counter <- 0
  for (nm in fluo[, 1]) for (mm in list(c("1", "1"), c("1", "2"), c("3", "1"))) {
    counter <- counter + 1
    session$setInputs(FluoInput = nm, ActionFluoSearch = counter)
    session$setInputs(FluoSelectMMG = mm[1], FluoSelectMMF = mm[2], FluoPosslider = c(0, 100), FluoGcslider = c(30, 70),
                      FluoCompGroup = c("A", "T", "C", "G"))
    write_case(sprintf("fluo__%s__G%s_F%s", gsub("[^A-Za-z0-9._-]", "_", nm), mm[1], mm[2]), list(Table = show(output$AllPiTab)))
  }
  unlink(file.path("WorkingSpace/users", tok), recursive = TRUE)
})

## ---------------------------------------------------------------- Manifest
files <- sort(list.files(out, pattern = "\\.out$", full.names = TRUE))
man <- data.frame(case = sub("\\.out$", "", basename(files)), sha256 = unname(tools::sha256sum(files)), bytes = file.size(files))
write.table(man, file.path(out, "MANIFEST.tsv"), sep = "\t", quote = FALSE, row.names = FALSE)
cat("Total cases:", nrow(man), "-> manifest", file.path(out, "MANIFEST.tsv"), "\n")
