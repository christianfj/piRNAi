# piRNAi: design of piRNA-mediated interference transgenes in *C. elegans*

A Shiny app that designs the synthetic DNA fragments needed for **piRNA interference (piRNAi)**, a method that silences germline genes
in *C. elegans* with synthetic guide piRNAs (sg-piRNAs). You type a gene, the app chooses six 20-base sg-piRNAs that are specific to it,
and gives you the sequence of the transgene to order, as an annotated GenBank file.

* **The method and the paper:** Priyadarshini, M., Ni, J.Z., Vargas-Velazquez, A.M., Gu, S.G. and Frøkjær-Jensen, C. (2022).
  *Reprogramming the piRNA pathway for multiplexed and transgenerational gene silencing in C. elegans.* Nature Methods 19:187-194.
  [doi:10.1038/s41592-021-01369-z](https://doi.org/10.1038/s41592-021-01369-z)
* **Online version:** [www.wormbuilder.org/piRNAi](https://www.wormbuilder.org/piRNAi/) (hosted by the laboratory; it may be retired without
  notice, so this repository is the permanent way to use the tool).
* **Downloads of the app** (guide-piRNA tracks for WormBase WS270 and the annotated fluorophore sequences), with a permanent DOI:
  [10.5281/zenodo.24770210](https://doi.org/10.5281/zenodo.24770210)

## Who made it
Developed by **Amhed M. Vargas-Velazquez** in the Frøkjær-Jensen laboratory (Laboratory of Synthetic Genome Biology, KAUST), as part of the
paper above. This copy of the repository keeps his history; it is archived and maintained for the scientific record by Christian
Frøkjær-Jensen. The changes made since the last commit of the live app are listed under "What changed in this copy".

## This repository and its relatives
The project grew in several repositories. This one is the latest version of the app, the one that runs online.

| Repository | What it is |
|---|---|
| **piRNAi** (this one) | the app, version of August 2022, with its database of target sequences |
| [piRNAiBuilder](https://github.com/christianfj/piRNAiBuilder) | the first version of the app (2020); the paper's Code availability section cites it. Superseded by this repository. Archived: [10.5281/zenodo.24916145](https://doi.org/10.5281/zenodo.24916145) |
| [piRNAi-DB](https://github.com/christianfj/piRNAi-DB) | the first method (BLAST) for finding unique 20-mers, used to build the early database. Archived: [10.5281/zenodo.24916170](https://doi.org/10.5281/zenodo.24916170) |
| [CelegansHammingAlignments](https://github.com/christianfj/CelegansHammingAlignments) | the C++ program for the exhaustive Hamming-distance search that made the final database. Archived: [10.5281/zenodo.24916117](https://doi.org/10.5281/zenodo.24916117) |
| [piRNAi_reprogramming](https://github.com/christianfj/piRNAi_reprogramming) | the analysis of the sequencing data of the paper (GEO [GSE165210](https://www.ncbi.nlm.nih.gov/geo/query/acc.cgi?acc=GSE165210)); also archived at [10.5281/zenodo.5599659](https://doi.org/10.5281/zenodo.5599659) |

## How the app works
The app consists of two R scripts, `ui.R` (what the user sees) and `server.R` (the computation), and a text-based database of piRNAi
target sequences in the `DataBase` folder: one text file per isoform of a *C. elegans* or *C. briggsae* gene (51,725 files:
28,113 *C. elegans* and 23,612 *C. briggsae* isoforms), each listing the 20-mers with their position, GC content and level of uniqueness
(the smallest number of mismatches to any other protein-coding gene, computed with an exhaustive Hamming-distance search on the WormBase annotations, WS270 for *C. elegans* and WS190 for *C. briggsae*).
Plain text files need no database software to install.

`ui.R`: choose a gene and isoform -> `server.R`: read that isoform's file and select the best 20-mers for the chosen settings -> `ui.R`: show them
and offer the annotated GenBank file. Everything the design does is deterministic: the same input always gives the same output.

**Designer tab.** *Simple:* type a gene name, a WormBase ID or a transcript name, choose the isoform and the specificity (at least 4, 3 or 2 mismatches
to every other gene), whether the sg-piRNAs are spread over the cDNA or near its 3' end, the 5' uracil complementarity (no preference, or cytosine), and optionally a negative control
(sg-piRNAs in the sense orientation). *Advanced:* type your own 20-mers into one of five piRNA clusters, or search the database for 20-mers that fit,
or choose the ready-made sg-piRNAs for common fluorophores. **Downloads tab:** the guide-piRNA tracks and the annotated fluorophore sequences.

## Run it with Docker (no R needed)
The easiest way, and the one that keeps working: one command runs the app and its database as a container that behaves the same on Windows,
Intel and Apple Silicon Macs and Linux. Step by step, for biologists: [docs/QUICKSTART.md](docs/QUICKSTART.md).

```sh
docker run -d --name pirnai -p 3838:3838 ghcr.io/christianfj/pirnai:latest      # then open http://localhost:3838
docker exec pirnai pirnai-check                                                  # optional: repeats the 375 reference cases
```

Use a fixed version (`ghcr.io/christianfj/pirnai:v1.0.0`) for reproducibility. The image is built from this repository by GitHub Actions: the base image is
pinned by digest, the CRAN packages by a dated snapshot and Bioconductor by release, it runs without root, and it is only published when the 375 reference
cases come out exactly as expected inside it (on both amd64 and arm64). Each release also carries a saved copy of the image, archived on Zenodo.

## Run it yourself
You need R (4.x) and these packages. `Biostrings` is a Bioconductor package, so it is not installed with `install.packages` alone:

```r
install.packages(c("shiny", "shinythemes", "DT", "BiocManager"))
BiocManager::install("Biostrings")
```

Then, in a terminal:

```sh
git clone https://github.com/christianfj/piRNAi
cd piRNAi
R -e "shiny::runApp('.', host = '127.0.0.1', port = 5100)"
```

and open <http://127.0.0.1:5100> in a web browser. (The app keeps a temporary folder per visit in `WorkingSpace/users/` and removes it when the visit ends.)
It was written with R 3.6 and has been checked with R 4.5.3 (shiny 1.14.0, Bioconductor 3.22).

## Check that your copy gives the same results
`tests/reference/` holds the output of the unmodified app for 375 fixed inputs (336 simple designs, the advanced constructs for all five clusters, the gene
and fluorophore searches) and the script that reproduces it:

```sh
Rscript tests/reference/capture_reference.R . /tmp/piRNAi_now
diff -r tests/reference/expected /tmp/piRNAi_now && echo identical
```

## Results compared with the screenshots in the paper
The screenshots of the app in the paper (Extended Data Fig. 6) were made with the database of 2 November 2021, which was incomplete: for *him-5*
isoform D1086.4a it listed 169 candidate 20-mers, today 207. The database was completed on 8 and 9 December 2021, just after the paper was accepted:
2,500 files and about 7.3 million rows were added (11,914 files differ from November 2021). **No entry that existed in November 2021 was changed
or removed** (checked for every file with git), so every sg-piRNA that the earlier version proposed is still in the database with the same level of
uniqueness. Because the app chooses among all candidates, it can now propose different, equally valid sg-piRNAs from those in the screenshots. For
*him-5* (stringent, distributed) the screenshot's six sg-piRNAs (positions 60, 118, 167, 289, 562 and 613) are reproduced exactly by the November 2021
database and the app's rule; today's database gives 60, 132, 266, 455, 604 and 733.

## How the database was made
The scripts in `src/` produce the `DataBase` folder from the results of [piRNAi-DB](https://github.com/christianfj/piRNAi-DB) (BLAST) and
[CelegansHammingAlignments](https://github.com/christianfj/CelegansHammingAlignments) (Hamming distances). The raw genome and transcript files are not
part of this repository (they come from WormBase WS270 and WS190).

## What changed in this copy
Changes after the last commit of the live app (`430b573`, 2026-11-30), none of them to the design code (the 375 reference cases are identical):
the Google Analytics snippet was removed; the download links point to the Zenodo archive instead of an Amazon bucket that is being closed;
the two fluorophores from the Goldstein lab are labelled correctly; the contact address of the corresponding author is the permanent one; the README was
corrected (file count, run command, Bioconductor installation) and rewritten; `CITATION.cff` and `tests/reference/` were added.

## Licence
GNU General Public License v3.0, see [LICENSE](LICENSE).

## Contact
Questions about the method or the tool: Christian Frøkjær-Jensen, <christianfj@gmail.com>. Questions about the code: Amhed M. Vargas-Velazquez,
<amhed.velazquez@kaust.edu.sa>.

## Citation
Please cite the paper: Priyadarshini, M., Ni, J.Z., Vargas-Velazquez, A.M., Gu, S.G. and Frøkjær-Jensen, C. Reprogramming the piRNA pathway for
multiplexed and transgenerational gene silencing in *C. elegans*. Nat Methods 19, 187-194 (2022).
[doi:10.1038/s41592-021-01369-z](https://doi.org/10.1038/s41592-021-01369-z). GitHub's "Cite this repository" button (from `CITATION.cff`) gives the same.

To cite the software itself (the version that you used, with the Docker image archived next to it):
* version 1.0.0 (released 2026-12-06): [10.5281/zenodo.24889903](https://doi.org/10.5281/zenodo.24889903)
* all versions (this DOI always points to the latest): [10.5281/zenodo.24889902](https://doi.org/10.5281/zenodo.24889902)
