# Choose keepX for the DIABLO model in labs/03a (TCGA-BRCA), the mixOmics way:
# perf() for the number of components, tune.block.splsda() for the features.
# Run from the repository root.
suppressMessages({library(mixOmics); library(BiocParallel)})
data(breast.TCGA)
X <- list(mirna = breast.TCGA$data.train$mirna, mrna = breast.TCGA$data.train$mrna,
          protein = breast.TCGA$data.train$protein)
Y <- breast.TCGA$data.train$subtype
set.seed(1)

full <- block.plsda(X, Y, ncomp = 5)
p <- perf(full, validation = "Mfold", folds = 5, nrepeat = 10, BPPARAM = MulticoreParam(8))
print(p$choice.ncomp)

grid <- list(mirna = c(5, 10, 15, 20, 30), mrna = c(5, 10, 15, 20, 30), protein = c(5, 10, 15, 20, 30))
tune <- tune.block.splsda(X, Y, ncomp = 2, test.keepX = grid, design = full$design,
                          validation = "Mfold", folds = 5, nrepeat = 5,
                          dist = "centroids.dist", BPPARAM = MulticoreParam(8))
print(tune$choice.keepX)
