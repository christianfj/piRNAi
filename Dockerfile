# piRNAi app, as a container that runs the same on Intel/AMD and Apple Silicon computers.
#   docker run --rm -p 3838:3838 ghcr.io/christianfj/pirnai:<version>      then open http://localhost:3838
# Everything is pinned: the base image by digest, the CRAN packages by a dated snapshot, Bioconductor by release.
ARG R_IMAGE=rocker/r-ver:4.5.3@sha256:c3f39b365d1077fe24f8e9ab2742e352b6d3950897f51af1624a5bb5550c21c0
FROM ${R_IMAGE}
ARG CRAN_SNAPSHOT=https://p3m.dev/cran/__linux__/noble/2026-09-30
ARG BIOC_VERSION=3.22
ARG VERSION=dev
ARG SOURCE_COMMIT=unknown

LABEL org.opencontainers.image.title="piRNAi" \
      org.opencontainers.image.description="Design of piRNA-mediated interference (piRNAi) transgenes in C. elegans (Priyadarshini et al. 2022, Nature Methods)" \
      org.opencontainers.image.source="https://github.com/christianfj/piRNAi" \
      org.opencontainers.image.licenses="GPL-3.0-only" \
      org.opencontainers.image.version="${VERSION}" \
      org.opencontainers.image.revision="${SOURCE_COMMIT}"

# curl is used by the health check; zlib's header is needed to compile the Bioconductor package XVector.
RUN apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30 update \
 && apt-get -o Acquire::Retries=5 -o Acquire::http::Timeout=30 -o Acquire::https::Timeout=30 install -y --no-install-recommends curl zlib1g-dev \
 && rm -rf /var/lib/apt/lists/*

# R packages: shiny, shinythemes and DT from the dated CRAN snapshot; Biostrings (with what it needs) from Bioconductor
# release ${BIOC_VERSION}, which matches R 4.5. The versions that were installed are written to a file in the image.
RUN R -q -e "options(repos = c(CRAN = '${CRAN_SNAPSHOT}'), Ncpus = max(1, parallel::detectCores())); \
      install.packages(c('shiny', 'shinythemes', 'DT', 'BiocManager')); \
      BiocManager::install('Biostrings', version = '${BIOC_VERSION}', update = FALSE, ask = FALSE)" \
 && R -q -e "stopifnot(startsWith(as.character(packageVersion('Biostrings')), '2.78')); \
      p <- c('shiny', 'shinythemes', 'DT', 'Biostrings'); \
      cat(sprintf('%s %s\n', p, vapply(p, function(x) as.character(packageVersion(x)), '')), sep = '', \
          file = '/usr/local/share/pirnai-packages.txt')" \
 && cat /usr/local/share/pirnai-packages.txt && rm -rf /tmp/*

# Run as an unprivileged user; the app writes a temporary folder per visit into WorkingSpace/users.
RUN useradd --create-home --uid 1000 app
WORKDIR /app

# The app, its database and the reference results.
COPY LICENSE README.md CITATION.cff ui.R server.R /app/
COPY www /app/www
COPY WorkingSpace /app/WorkingSpace
COPY DataBase /app/DataBase
COPY tests/reference /app/tests/reference
COPY docker/start.R /usr/local/share/pirnai/start.R
COPY docker/pirnai-check /usr/local/bin/pirnai-check
RUN chmod 755 /usr/local/bin/pirnai-check && mkdir -p /app/WorkingSpace/users && chown app:app /app/WorkingSpace/users

# Build-time check: the app's packages must load.
RUN R -q -e "suppressPackageStartupMessages({library(shiny); library(shinythemes); library(DT); library(Biostrings)}); stopifnot(file.exists('/app/DataBase/WBGene00001864_D1086.4a.txt'))"

ENV PIRNAI_VERSION=${VERSION} PIRNAI_COMMIT=${SOURCE_COMMIT}
USER app
EXPOSE 3838
HEALTHCHECK --interval=30s --timeout=5s --start-period=30s --retries=3 \
  CMD curl -fsS http://localhost:3838/ > /dev/null || exit 1

CMD ["Rscript", "/usr/local/share/pirnai/start.R"]
