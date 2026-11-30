suppressMessages({library(mixOmics); library(MOFAdata); library(data.table); library(dplyr); library(BiocParallel)})
utils::data("CLL_data")
meta <- fread("data/CLL_sample_metadata.txt")
theY <- meta |> filter(!is.na(IGHV)) |> mutate(IGHV_Group = c("IGHV+", "IGHV-")[IGHV + 1])
theX <- lapply(CLL_data, function(x) t(x[, theY$sample]))
Y <- theY$IGHV_Group
set.seed(1)

# 1. number of components: perf() with repeated CV on the non-sparse model
full <- block.plsda(X = theX, Y = Y, ncomp = 5)
p <- perf(full, validation = "Mfold", folds = 5, nrepeat = 10, BPPARAM = MulticoreParam(8))
print(p$choice.ncomp)
print(p$error.rate$overall)

# 2. keepX per block and component
grid <- list(mRNA = c(5, 10, 25, 50), Methylation = c(5, 10, 25, 50),
             Drugs = c(5, 10, 20, 40), Mutations = c(2, 5, 10, 20))
grid <- grid[names(theX)]
print(names(theX))
t0 <- Sys.time()
tune <- tune.block.splsda(X = theX, Y = Y, ncomp = 3, test.keepX = grid,
                          validation = "Mfold", folds = 5, nrepeat = 3,
                          dist = "centroids.dist", design = full$design, BPPARAM = MulticoreParam(8))
print(Sys.time() - t0)
print(tune$choice.keepX)
saveRDS(list(perf = p$choice.ncomp, keepX = tune$choice.keepX, err = tune$error.rate), "scratch_tune.rds")
