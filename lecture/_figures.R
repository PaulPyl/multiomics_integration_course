# Figures rendered live in slides.qmd.
#
# All maths glyphs go through plotmath (parse = TRUE / expression()), not literal
# unicode: the graphics device silently drops characters like the times sign and
# lambda from the default font, which shows up as "n .. 1" and "best .." rather
# than as an error.

suppressPackageStartupMessages({
  library(ggplot2); library(tibble); library(dplyr); library(tidyr)
  library(glmnet);  library(patchwork)
})

TEAL <- "#0d7a7a"; DARK <- "#14332e"; ACC <- "#d1552b"; MUTE <- "#9aa8a5"
GRID <- "#e8edec"; SUBT <- "#5c6b68"; AXTX <- "#7d8b88"

theme_kimn <- function(base = 17) {
  theme_minimal(base_size = base) +
    theme(
      plot.title       = element_text(face = "bold", colour = DARK, size = rel(1.0)),
      plot.subtitle    = element_text(colour = SUBT, size = rel(0.82)),
      axis.title       = element_text(colour = SUBT, size = rel(0.82)),
      axis.text        = element_text(colour = AXTX, size = rel(0.74)),
      panel.grid.minor = element_blank(),
      panel.grid.major = element_line(colour = GRID, linewidth = 0.4),
      legend.position  = "none",
      plot.background  = element_rect(fill = "transparent", colour = NA),
      panel.background = element_rect(fill = "transparent", colour = NA)
    )
}

# Shared simulated problem: 60 samples, 40 features, only 5 of them real.
# Deliberately p-close-to-n so the penalty has visible work to do.
sim_problem <- function(n = 60, p = 40, k = 5, seed = 42) {
  set.seed(seed)
  X <- matrix(rnorm(n * p), n, p)
  beta <- c(rep(c(2.4, -1.9), length.out = k), rep(0, p - k))
  list(X = X, y = as.vector(X %*% beta + rnorm(n, 0, 1.4)), k = k)
}

# --------------------------------------------------------------------------
# 1. What "fitting a linear model" means, and the same thing as matrices.
fig_linear_model <- function() {
  set.seed(7)
  d <- tibble(x = runif(40, 0, 10)) |> mutate(y = 1.2 + 0.75 * x + rnorm(40, 0, 1.1))
  fit <- lm(y ~ x, d); d$fitted <- fitted(fit)

  p1 <- ggplot(d, aes(x, y)) +
    geom_segment(aes(xend = x, yend = fitted), colour = ACC, linewidth = 0.6, alpha = 0.85) +
    geom_point(size = 2.4, colour = DARK) +
    geom_abline(intercept = coef(fit)[1], slope = coef(fit)[2],
                colour = TEAL, linewidth = 1.3) +
    labs(title = "One feature",
         x = "a feature", y = "the outcome") +
    theme_kimn()

  rect <- function(x0, y0, w, h, fill, lab, sz = 6.5) list(
    annotate("rect", xmin = x0, xmax = x0 + w, ymin = y0, ymax = y0 + h,
             fill = fill, colour = DARK, linewidth = 0.5),
    annotate("text", x = x0 + w/2, y = y0 + h/2, label = lab,
             size = sz, colour = DARK, fontface = "bold")
  )
  dim_lab <- function(x, y, lab) annotate("text", x = x, y = y, label = lab,
                                          parse = TRUE, size = 3.9, colour = AXTX)

  # Block geometry is driven by n and p so the drawing cannot contradict the
  # dimension labels: y and X share the height n, and b's height equals X's
  # width because b is p x 1. coord_fixed() is what makes that true on screen --
  # with coord_cartesian the panel aspect stretches the rectangles and a square
  # X can be drawn from unequal numbers.
  n <- 2.0    # samples  -> height of y and X
  p <- 3.0    # features -> width of X, and height of b
  vw <- 0.5   # width of a single-column vector

  x_y  <- 0.0                 # left edge of y
  x_X  <- x_y + vw + 0.60     # left edge of X
  x_b  <- x_X + p + 0.58      # left edge of b
  midy <- n / 2
  b_lo <- midy - p / 2        # b is taller than X here, because p > n

  p2 <- ggplot() +
    rect(x_y, 0.0, vw, n, "#dfeae8", "y") +
    annotate("text", x = x_y + vw + 0.30, y = midy,
             label = "phantom(0) %~~% phantom(0)",
             parse = TRUE, size = 7, colour = DARK) +
    rect(x_X, 0.0, p, n, "#eaf1f0", "X") +
    annotate("text", x = x_X + p + 0.29, y = midy,
             label = "phantom(0) %*% phantom(0)",
             parse = TRUE, size = 6, colour = DARK) +
    rect(x_b, b_lo, vw, p, "#f6ded4", "b") +
    dim_lab(x_y + vw/2, n + 0.24, "n %*% 1") +
    dim_lab(x_X + p/2,  n + 0.24, "n %*% p") +
    dim_lab(x_b + vw/2, b_lo + p + 0.24, "p %*% 1") +
    # b is the tallest thing on the panel (p > n), so the vertical limits key off
    # b, not off X, or its top edge and dimension label get clipped. Keep the
    # padding tight: coord_fixed letterboxes, so every spare unit of range
    # shrinks the blocks. ("one weight per feature" used to be annotated below b;
    # it is dropped because the slide's third bullet already says it, and the
    # space it cost was making the whole schematic small.)
    coord_fixed(ratio = 1, xlim = c(-0.2, x_b + vw + 0.40),
                ylim = c(b_lo - 0.26, b_lo + p + 0.52), expand = FALSE) +
    labs(title = "Many features at once") +
    theme_void(base_size = 15) +
    theme(plot.title = element_text(face = "bold", colour = DARK, hjust = 0),
          plot.background = element_rect(fill = "transparent", colour = NA))

  p1 + p2 + plot_layout(widths = c(1, 1.12))
}

# --------------------------------------------------------------------------
# 1b. The y ~ X b picture again, cell by cell, with and without the penalty.
#
# Same proportions as the right panel of fig_linear_model() (n : p = 2 : 3, so
# b is taller than X), but now split into one cell per sample / feature so that
# "one weight per feature" is visible. With the penalty, most cells of b are
# exactly zero and the matching columns of X are greyed out: those features no
# longer take part in the prediction.
W_LS    <- c(1.6, -1.1, 0.7, -0.5, 0.9, 0.35, -0.8, 0.45, -0.25)
W_LASSO <- c(1.2,  0,   0,    0,   0.6, 0,    -0.5, 0,     0)

fig_blocks_cells <- function(w, title) {
  n_s <- 6; p_f <- length(w); u <- 1 / 3     # cell size; n = 2, p = 3 as before
  n <- n_s * u; p <- p_f * u; vw <- 0.5
  x_y <- 0; x_X <- x_y + vw + 0.60; x_b <- x_X + p + 0.58
  midy <- n / 2; b_lo <- midy - p / 2
  used <- w != 0
  shade <- function(a) vapply(a, function(ai) grDevices::adjustcolor(ACC, alpha.f = ai), "")

  cols <- tibble(j = seq_len(p_f), x0 = x_X + (j - 1) * u, used = used)
  bcell <- tibble(j = seq_len(p_f), y1 = b_lo + p - (j - 1) * u, w = w) |>
    mutate(fill = ifelse(w == 0, "#ffffff", shade(0.25 + 0.6 * abs(w) / max(abs(W_LS)))))

  ggplot() +
    # y: one cell per sample
    annotate("rect", xmin = x_y, xmax = x_y + vw, ymin = (0:(n_s - 1)) * u,
             ymax = (1:n_s) * u, fill = "#dfeae8", colour = "white", linewidth = 0.6) +
    annotate("rect", xmin = x_y, xmax = x_y + vw, ymin = 0, ymax = n,
             fill = NA, colour = DARK, linewidth = 0.5) +
    annotate("text", x = x_y + vw / 2, y = midy, label = "y", size = 6.5,
             colour = DARK, fontface = "bold") +
    annotate("text", x = x_y + vw + 0.30, y = midy, label = "phantom(0) %~~% phantom(0)",
             parse = TRUE, size = 7, colour = DARK) +
    # X: one column per feature, unused features greyed out
    geom_rect(data = cols, aes(xmin = x0, xmax = x0 + u, ymin = 0, ymax = n),
              fill = ifelse(cols$used, "#cfe3e0", "#f4f6f6"),
              colour = "white", linewidth = 0.6) +
    annotate("segment", x = x_X, xend = x_X + p, y = (1:(n_s - 1)) * u,
             yend = (1:(n_s - 1)) * u, colour = "white", linewidth = 0.6) +
    annotate("rect", xmin = x_X, xmax = x_X + p, ymin = 0, ymax = n,
             fill = NA, colour = DARK, linewidth = 0.5) +
    annotate("text", x = x_X + p / 2, y = midy, label = "X", size = 6.5,
             colour = DARK, fontface = "bold") +
    annotate("text", x = x_X + p + 0.29, y = midy, label = "phantom(0) %*% phantom(0)",
             parse = TRUE, size = 6, colour = DARK) +
    # b: one cell per feature, zeros printed as 0
    geom_rect(data = bcell, aes(xmin = x_b, xmax = x_b + vw, ymin = y1 - u, ymax = y1),
              fill = bcell$fill, colour = "#c9d3d1", linewidth = 0.4) +
    geom_text(data = filter(bcell, w == 0), aes(x = x_b + vw / 2, y = y1 - u / 2),
              label = "0", size = 3.6, colour = MUTE) +
    annotate("rect", xmin = x_b, xmax = x_b + vw, ymin = b_lo, ymax = b_lo + p,
             fill = NA, colour = DARK, linewidth = 0.5) +
    annotate("text", x = x_b + vw + 0.12, y = midy, label = "b", size = 6.5,
             colour = DARK, fontface = "bold", hjust = 0) +
    coord_fixed(ratio = 1, xlim = c(-0.2, x_b + vw + 0.45),
                ylim = c(b_lo - 0.10, b_lo + p + 0.40), expand = FALSE) +
    labs(title = title) +
    theme_void(base_size = 15) +
    theme(plot.title = element_text(face = "bold", colour = DARK, hjust = 0),
          plot.background = element_rect(fill = "transparent", colour = NA))
}

fig_blocks_ls    <- function() fig_blocks_cells(W_LS,    "Least squares")
fig_blocks_lasso <- function() fig_blocks_cells(W_LASSO, "LASSO")

# --------------------------------------------------------------------------
# 2. LASSO: grow the penalty and weights snap to exactly zero.
fig_lasso_paths <- function() {
  s <- sim_problem()
  f <- glmnet(s$X, s$y, alpha = 1)

  paths <- as_tibble(t(as.matrix(f$beta))) |>
    mutate(loglam = log(f$lambda)) |>
    pivot_longer(-loglam, names_to = "var", values_to = "coef") |>
    mutate(real = as.integer(sub("V", "", var)) <= s$k)

  p1 <- ggplot(paths, aes(loglam, coef, group = var)) +
    geom_hline(yintercept = 0, colour = "#c3cecc", linewidth = 0.5) +
    geom_line(data = ~ filter(.x, !real), colour = MUTE, linewidth = 0.45, alpha = 0.75) +
    geom_line(data = ~ filter(.x, real),  colour = ACC,  linewidth = 1.15) +
    labs(title = "Every feature's weight",
         x = expression(log(lambda)), y = "weight") +
    theme_kimn()

  p2 <- ggplot(tibble(loglam = log(f$lambda), nzero = f$df), aes(loglam, nzero)) +
    geom_hline(yintercept = s$k, linetype = "dashed", colour = ACC, linewidth = 0.6) +
    geom_step(colour = TEAL, linewidth = 1.1) +
    annotate("text", x = -5.6, y = s$k + 3.4, label = "the 5 real ones",
             colour = ACC, size = 3.9, hjust = 0, fontface = "bold") +
    labs(title = "How many survive",
         x = expression(log(lambda)), y = "non-zero weights") +
    theme_kimn()

  p1 | p2
}

# --------------------------------------------------------------------------
# 3. Choosing the penalty: cross-validation, and a grid when there is >1 knob.
fig_choosing_lambda <- function() {
  s  <- sim_problem()
  set.seed(11)
  cv <- cv.glmnet(s$X, s$y, alpha = 1, nfolds = 10)

  d <- tibble(loglam = log(cv$lambda), m = cv$cvm, lo = cv$cvlo, hi = cv$cvup)
  best <- log(cv$lambda.min)

  p1 <- ggplot(d, aes(loglam, m)) +
    geom_ribbon(aes(ymin = lo, ymax = hi), fill = TEAL, alpha = 0.15) +
    geom_line(colour = TEAL, linewidth = 1.1) +
    geom_vline(xintercept = best, linetype = "dashed", colour = ACC, linewidth = 0.7) +
    annotate("text", x = best + 0.25, y = max(d$hi) * 0.93, label = "best~lambda",
             parse = TRUE, colour = ACC, size = 4.4, hjust = 0, fontface = "bold") +
    labs(title = "One knob: cross-validate",
         x = expression(log(lambda)), y = "held-out error") +
    theme_kimn()

  gd <- expand_grid(b1 = 1:10, b2 = 1:10) |>
    mutate(score = exp(-((b1 - 5)^2 + (b2 - 7)^2) / 12))
  p2 <- ggplot(gd, aes(b1, b2, fill = score)) +
    geom_tile(colour = "white", linewidth = 0.7) +
    geom_point(data = ~ filter(.x, score == max(score)),
               shape = 21, size = 9, stroke = 2.4, fill = NA, colour = ACC) +
    scale_fill_gradient(low = "#f2f6f5", high = TEAL) +
    scale_x_continuous(breaks = c(1, 5, 10)) +
    scale_y_continuous(breaks = c(1, 7, 10)) +
    coord_equal() +
    labs(title = "Two knobs: a grid",
         x = "features kept, omic 1", y = "features kept, omic 2") +
    theme_kimn()

  p1 + p2 + plot_layout(widths = c(1.35, 1))
}

# --------------------------------------------------------------------------
# 4. Why the seed matters: a bumpy objective and four starting points.
fig_local_optima <- function() {
  f  <- function(x) 0.55 * sin(2.4 * x) + 0.30 * sin(5.1 * x + 1) + 0.05 * (x - 4)^2
  df <- function(x) 0.55 * 2.4 * cos(2.4 * x) + 0.30 * 5.1 * cos(5.1 * x + 1) + 0.10 * (x - 4)

  curve <- tibble(x = seq(0, 8, length.out = 900)) |> mutate(y = f(x))
  descend <- function(x0, steps = 220, eta = 0.045) {
    x <- x0; for (i in seq_len(steps)) x <- x - eta * df(x); x
  }
  starts <- c(0.6, 2.7, 5.0, 7.4)
  pts <- tibble(start = starts, end = vapply(starts, descend, numeric(1))) |>
    mutate(ys = f(start), ye = f(end))
  gmin <- curve |> slice_min(y, n = 1)

  ggplot(curve, aes(x, y)) +
    geom_line(colour = DARK, linewidth = 1.1) +
    geom_segment(data = pts, aes(x = start, y = ys, xend = end, yend = ye),
                 arrow = arrow(length = unit(0.2, "cm"), type = "closed"),
                 colour = "#7f8f8c", linewidth = 0.7, inherit.aes = FALSE) +
    geom_point(data = pts, aes(start, ys), size = 3.0, colour = MUTE, inherit.aes = FALSE) +
    geom_point(data = pts, aes(end, ye), size = 3.6, colour = ACC, inherit.aes = FALSE) +
    geom_point(data = gmin, size = 5.4, shape = 21, stroke = 1.7, fill = NA, colour = TEAL) +
    annotate("text", x = gmin$x, y = gmin$y - 0.32, label = "global optimum",
             colour = TEAL, size = 4.3, fontface = "bold") +
    labs(title = "Four starts, four answers",
         x = "parameters", y = "objective (lower is better)") +
    theme_kimn()
}

# --------------------------------------------------------------------------
# 5. PCA vs PLS-DA on a toy 2-D data set: the direction of largest variance is
# not the direction that separates the groups. Both directions are computed,
# not drawn by hand: PC1 from prcomp(), the PLS-DA direction as the first left
# singular vector of t(X) %*% Y (centred X, centred dummy-coded labels).
fig_pca_vs_plsda_toy <- function() {
  set.seed(3)
  m <- 70
  d <- tibble(
    group = rep(c("A", "B"), each = m),
    x1 = rnorm(2 * m, 0, 2.2),
    x2 = rnorm(2 * m, 0, 0.45) + ifelse(group == "A", -0.75, 0.75)
  )
  X <- scale(as.matrix(d[, c("x1", "x2")]), scale = FALSE)
  Y <- scale(model.matrix(~ 0 + group, d), scale = FALSE)
  pc1  <- prcomp(X)$rotation[, 1]
  pls1 <- svd(crossprod(X, Y))$u[, 1]

  ctr <- colMeans(d[, c("x1", "x2")])
  # Label sits just beyond the arrow tip: to the right of a horizontal-ish
  # arrow, above a vertical-ish one, so it never lands on the points.
  arr <- function(v, len, lab, col) {
    v <- v * sign(v[which.max(abs(v))])
    tip <- ctr + len * v
    horiz <- abs(v[1]) > abs(v[2])
    list(
      annotate("segment", x = ctr[1] - len * v[1], y = ctr[2] - len * v[2],
               xend = tip[1], yend = tip[2],
               colour = col, linewidth = 1.4,
               arrow = arrow(length = unit(0.22, "cm"), type = "closed", ends = "both")),
      annotate("text", x = tip[1] + if (horiz) 0.3 else 0,
               y = tip[2] + if (horiz) 0 else 0.25,
               label = lab, colour = col, fontface = "bold", size = 4.6,
               hjust = if (horiz) 0 else 0.5, vjust = if (horiz) 0.5 else 0)
    )
  }

  ggplot(d, aes(x1, x2)) +
    geom_point(aes(colour = group), size = 2.1, alpha = 0.8) +
    scale_colour_manual(values = c(A = TEAL, B = ACC)) +
    arr(pc1, 5.6, "PCA", DARK) +
    arr(pls1, 2.0, "PLS-DA", "#7a4fa0") +
    coord_fixed(xlim = c(-6.2, 8.2), ylim = c(-2.4, 2.9)) +
    labs(x = "feature 1", y = "feature 2") +
    theme_kimn(base = 15)
}

# --------------------------------------------------------------------------
# 6. The DIABLO design matrix: mixOmics' default (off-diagonal 1, i.e. "full")
# next to the 0.1 often used when classification matters most.
fig_design_matrix <- function() {
  blocks <- c("mRNA", "miRNA", "protein")
  mk <- function(v, lab) expand_grid(row = blocks, col = blocks) |>
    mutate(value = ifelse(row == col, 0, v), which = lab,
           row = factor(row, rev(blocks)), col = factor(col, blocks))
  # Two-line strip titles: on one line the first one is wider than its panel
  # and gets clipped at the slide's figure size (5.6 x 2.7 in).
  d <- bind_rows(mk(1, "design = 1\n(default, \"full\")"),
                 mk(0.1, "design = 0.1\n(classification focus)")) |>
    mutate(which = factor(which, unique(which)))

  ggplot(d, aes(col, row, fill = value)) +
    geom_tile(colour = "white", linewidth = 1.2) +
    geom_text(aes(label = ifelse(row == col, "", as.character(value)),
                  colour = value > 0.5), size = 5.2, fontface = "bold") +
    scale_fill_gradient(low = "#f2f6f5", high = TEAL, limits = c(0, 1)) +
    scale_colour_manual(values = c(`TRUE` = "white", `FALSE` = DARK)) +
    facet_wrap(~ which) +
    coord_equal() +
    labs(x = NULL, y = NULL) +
    theme_kimn(base = 15) +
    theme(panel.grid.major = element_blank(),
          strip.text = element_text(face = "bold", colour = DARK, size = rel(0.85)),
          strip.clip = "off",
          axis.text.x = element_text(angle = 30, hjust = 1))
}
