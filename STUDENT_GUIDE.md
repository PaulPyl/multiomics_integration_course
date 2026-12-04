# KIMN20 lab: how to get started

In this lab you will integrate several omics layers measured on the same
patients, first with **MOFA** (unsupervised: finds the main sources of variation
across all layers) and then with **DIABLO** (supervised: finds features that
separate known groups). The last part you do with your own code.

You work in RStudio on the course server. Everything is installed already.

## 1. Set up (about 10 minutes)

1. **Log in** to the course RStudio Server with the account you were given.
2. **Create the project.** File → New Project → Version Control → Git. Paste the
   repository URL you were given and click Create Project.
   Always work from this project (reopen it with File → Open Project). If you
   open only the folder, the course's packages are not loaded.
3. **Check the server.** In the R console, run:
   ```r
   source("setup/check_server.R")
   ```
   Every line should say `ok` (some say `info`, which is fine). The last line
   should read *Everything the labs need is here.* If you see `FAIL` or `WARN`,
   tell us now rather than later.

### No access to the course server? Use a GitHub Codespace

A Codespace is the same RStudio running in your browser on a GitHub machine,
so you need to install nothing. You need a free GitHub account; the free
allowance (120 core-hours a month, about 30 hours on the machine we use) is
plenty for the lab.

1. Open the course repository on GitHub and click **Code → Codespaces →
   Create codespace on main**. If you are offered a machine type, choose
   **4-core**.
2. Wait about a minute. The Codespace opens in a **VS Code** window; this is
   normal, RStudio runs next to it. A second browser tab with RStudio may open
   by itself (allow pop-ups if your browser asks). If not, open the **Ports** tab
   in the bottom panel of VS Code and click the globe icon next to port **8787**
   (RStudio). If the page does not load, remove the 8787 row (right-click →
   Stop Forwarding Port), click **Add Port**, enter `8787`, and use the globe
   icon again.
3. In RStudio's Files pane, open `multiomics_integration_course`, then click
   `multiomics_integration_course.Rproj` to open it as a project.
4. Continue from step 3 above: run `source("setup/check_server.R")` and work
   through the labs.

Good to know:
- **Save your results out.** In the Files pane, tick the rendered `.html`, then
  **More → Export**. The Codespace is deleted after 30 days of not being used.
- **Delete it when you finish** (github.com/codespaces → `…` → Delete), after
  exporting what you need. A stopped Codespace still takes up storage, which
  counts against your free allowance (15 GB-months). It stops by itself after 30
  minutes of inactivity, so you are not charged for compute while you are away.
- **Docker instead:** if you prefer to run it on your own computer, see the
  Docker section in the `README.md`.

## 2. The labs, in this order

Open each file in `labs/`, then press **Knit** (top of the editor) to produce
the HTML report, or run the chunks one by one with the green arrows to follow
along. Long outputs, such as the MOFA training log, are folded: click the
heading to expand them. Click a figure to enlarge it.

| Order | File | What you do |
|---|---|---|
| 1 | `01_CLL_MOFA.Rmd` | Learn MOFA on a leukaemia cohort (4 omics layers, 200 patients). Read through, run it, and check that the factors make sense. |
| 2 | `02_CLL_DIABLO.Rmd` | The same cohort with DIABLO. Compare what it finds with MOFA. |
| 3 | `03a_TCGA_MOFA_vs_DIABLO.Rmd` | Both methods on breast cancer (TCGA). Run it and **write your interpretation** under each result. |
| 4 | `03b_TCGA_your_code.Rmd` | **Write the code yourselves** to solve two tasks (see below). |

Labs 1 and 2 are for understanding the methods; take your time with the
questions in the text. Knitting a lab can take a few minutes, because MOFA
trains a model.

## 3. The actual work: 03a and 03b

**03a: run and interpret.** Knit the document, then answer the questions in the
text in your own words. Try the suggested change of `nFactors` and see what
happens to the plots. Hand in the rendered HTML.

**03b: write your own code.** Work in your group. There are two tasks, and the
`# TODO` chunks tell you what output to produce:

1. **Characterise a factor.** Pick a clinical covariate. Find which MOFA factor
   relates to it, test that properly, plot it, and find which features drive the
   factor.
2. **Was integration worth it?** Drop one omics layer and compare. Did using all
   three layers give you more than two?

There is no single right answer, and different groups will get different
results. What matters is that you can explain what you did and why.

## If something goes wrong

- **Packages missing, or `source("setup/check_server.R")` fails:** you probably
  opened the folder and not the project. Use File → Open Project.
- **A knit fails halfway:** read the first error in the *Background Jobs* or
  *R Markdown* tab; it names the chunk. Fix it, and knit again.
- **Anything else:** ask. Say which lab and chunk you were in and paste the
  error message.

Do not install packages yourself; the server already has what you need.
