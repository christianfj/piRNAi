# Reference outputs of the piRNAi app

`expected/` holds what the app produced for 375 fixed inputs, captured from the **unmodified** code of commit `430b573`
(Amhed Vargas's last commit of the live app, 2026-11-30, before any consolidation change). The design code uses no random
numbers, so the same code gives the same output, byte for byte (two runs were compared and were identical).

| Cases | Files | What |
|---|---|---|
| 336 | `simple__*` | Simple design: 13 typed genes or isoforms (him-5 with both isoforms, a transcript name, a WormBase ID, a C. briggsae gene) x 3 specificities x 2 positions x 2 uracil settings x control on/off. Table, sequence, error message and the annotated GenBank file. 284 give a design, 52 give the app's own "not enough" or "overlapping" error. |
| 12 | `advanced__*` | Advanced construct: all five clusters with all their boxes, clusters 3 to 5 with only six boxes, and four input errors (missing, wrong length, bad character, low GC warning). |
| 6 | `advsearch__*` | Advanced gene search table for him-5 (3 specificities x 2 GC ranges). |
| 21 | `fluo__*` | Common-fluorophore search tables (7 fluorophores x 3 specificity settings). |

The only thing left out is the date in the GenBank `LOCUS` line: it changes with every run (and has a small old bug, see below), so it is replaced by `<DATE>`.

## Check a version of the app against the reference
```
export PIRNAI_RLIB=/path/to/r/library        # only if shiny, shinythemes, DT and Biostrings are in a separate folder
Rscript tests/reference/capture_reference.R . /tmp/piRNAi_now
diff -r tests/reference/expected /tmp/piRNAi_now && echo identical
```
It takes about two minutes. Any difference means a change in what the app produces. `MANIFEST.tsv` lists the SHA-256 of every case.
The same script can be pointed at an unpacked Docker image (`docker run --rm -v ...`) to show that the container gives the same results.

## Known quirk found while making the reference (not changed)
The `LOCUS` line of the GenBank files is written with R's `date()` split on single spaces. On days 1 to 9 of a month the day is empty
and the time stands where the year should be (for example `-Dec-15:02:52`). It does not affect any sequence or annotation.
