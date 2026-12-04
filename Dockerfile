# KIMN20 lab environment: RStudio Server with every package the labs need.
#
#   docker build -t kimn20 .
#   docker run --rm -p 127.0.0.1:8787:8787 -e DISABLE_AUTH=true kimn20
#   then open http://localhost:8787
#
# The labs are copied to ~/multiomics_integration_course. See setup/ENVIRONMENT.md.

FROM bioconductor/bioconductor_docker:RELEASE_3_22

# R packages the labs load (dependencies come with them).
RUN R -q -e 'BiocManager::install(c( \
      "rmarkdown", "knitr", "tidyverse", "data.table", "randomForest", \
      "survminer", "reticulate", "psych", "magick", \
      "MOFA2", "MOFAdata", "mixOmics", "BiocStyle", "AnnotationHub", "ensembldb"), \
      ask = FALSE, update = FALSE, Ncpus = 4)' \
 && R -q -e 'stopifnot(all(c("MOFA2","mixOmics","MOFAdata","survminer") %in% rownames(installed.packages())))'

# mofapy2 in a venv, which the labs use through run_mofa(use_basilisk = FALSE).
# Everyone's R sessions pick it up from Renviron.site.
RUN python3 -m venv /opt/kimn20-venv \
 && /opt/kimn20-venv/bin/pip install --no-cache-dir mofapy2 \
 && /opt/kimn20-venv/bin/python -c "import mofapy2" \
 && echo 'RETICULATE_PYTHON=/opt/kimn20-venv/bin/python' >> "$(Rscript -e 'cat(R.home("etc"))')/Renviron.site"

COPY --chown=rstudio:rstudio . /home/rstudio/multiomics_integration_course

# The precomputed CLL model that lab 01 loads, so it works without reaching EBI.
# Best effort: some build networks cannot reach EBI, and lab 01 downloads the
# file itself on first use if it is missing.
RUN ( curl -fsSL --retry 5 --retry-delay 10 --retry-all-errors \
        -o /home/rstudio/multiomics_integration_course/data/MOFA2_CLL.rds \
        https://ftp.ebi.ac.uk/pub/databases/mofa/cll_vignette/MOFA2_CLL.rds \
      && chown rstudio:rstudio /home/rstudio/multiomics_integration_course/data/MOFA2_CLL.rds ) \
 || echo "MOFA2_CLL.rds not downloaded; lab 01 will fetch it on first use"
