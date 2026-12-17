# ============================================================
# Manuscript numbers - every count and percentage in the text, from the public dataset
# Also: chain-level predicate analysis
# Writes a CSV file to the output folder. Added 17.12.26 for the R2 revision.
# ============================================================

library(dplyr)
library(tidyr)
library(readxl)
library(stringr)
library(purrr)

# ---- Settings ----
base_dir  <- "."   # run from the repository root (set your working directory there)
data_file <- file.path(base_dir, "data", "fda-neurological-ai-devices.xlsx")
out_dir   <- file.path(base_dir, "figures")
n_listed   <- 1431   # devices on the FDA AI-enabled device list, accessed 17 April 2026
n_screened <- 1091   # summaries screened (radiology or neurology lead panel, plus 8 from other panels)

devices    <- read_excel(data_file, sheet = "Devices")      # one row per device
predicates <- read_excel(data_file, sheet = "Predicates")
stopifnot(!anyDuplicated(devices$`Submission number`), !anyDuplicated(predicates$`Submission number`))
N <- nrow(devices)

first_item <- function(x) str_squish(str_split_i(as.character(x), "\\s*,\\s*", 1))
ai_group <- function(x) case_when(
  str_detect(x, regex("deep|cnn|convol", TRUE))             ~ "Deep learning",
  str_detect(x, regex("principal component|pca", TRUE))     ~ "Unsupervised learning",
  str_detect(x, regex("random forest|decision tree", TRUE)) ~ "Decision trees",
  str_detect(x, regex("bayes", TRUE))                       ~ "Bayesian algorithms",
  str_detect(x, regex("not stated", TRUE))                  ~ "Unreported",
  TRUE                                                      ~ "ML (unspecified)")

tab <- function(x, domain, denom = N) {
  tibble(value = x) %>% count(value, name = "n") %>% arrange(desc(n)) %>%
    transmute(domain = domain, category = as.character(value), n, denominator = denom,
              percent = round(100 * n / denom, 1))
}

d <- devices %>% mutate(subspecialty = first_item(`Neurological subspecialty`), ai = ai_group(`AI type`))
p510 <- filter(predicates, `FDA pathway` == "510(k)")

numbers <- bind_rows(
  tibble(domain = "Cohort", category = "Included devices (of screened)", n = N, denominator = n_screened, percent = round(100 * N / n_screened, 1)),
  tab(ifelse(as.numeric(format(as.Date(d$`Decision date`), "%Y")) >= 2018, "2018 or later", "Before 2018"), "Decision year"),
  tab(d$`FDA lead panel`, "FDA lead panel"),
  tab(d$subspecialty, "Neurological subspecialty"),
  tab(d$`DDPP function`, "DDPP function"),
  tab(d$`Clinical pathway stage`, "Clinical pathway stage"),
  tab(d$ai, "AI type"),
  tab(d$`Validation type`, "Validation type"),
  tab(d$`Study-design quality`, "Study-design quality"),
  tab(d$`Reporting completeness`, "Reporting completeness"),
  tab(ifelse(d$`Study-design quality` == d$`Reporting completeness`, "Same rating", "Different rating"), "Design vs reporting"),
  tab(paste(d$`Validation type`, d$`Study-design quality`, sep = " / "), "Validation type / design quality"),
  tab(d$`FDA pathway`, "FDA pathway"),
  tab(coalesce(p510$`Predicate divergence`, "Not rated"), "Predicate divergence (510(k))", nrow(p510)),
  tab(coalesce(p510$`Predicate location`, "Not recorded"), "Predicate location (510(k))", nrow(p510))
)

# ---- Chain-level analysis: follow each 510(k) device back through predicates in the cohort ----
links <- predicates %>% select(id = `Submission number`, pred = `Predicate submission number`,
                               pathway = `FDA pathway`, location = `Predicate location`)
trace_chain <- function(start) {
  path <- start
  repeat {
    row <- links[links$id == tail(path, 1), ]
    pk  <- row$pred
    if (length(pk) == 0 || is.na(pk) || pk %in% path) return(list(gens = length(path) - 1, root = tail(path, 1), end = row$location))
    nxt <- links[links$id == pk, ]
    path <- c(path, pk)
    if (nrow(nxt) == 0 || nxt$pathway == "De Novo" || is.na(nxt$pred)) {
      end <- if (nrow(nxt) == 0) row$location else if (nxt$pathway == "De Novo") "De Novo device in cohort" else "In cohort, predicate not recorded"
      return(list(gens = length(path) - 1, root = pk, end = end))
    }
  }
}
chains <- links %>% filter(pathway == "510(k)", !is.na(pred)) %>% pull(id) %>%
  map_dfr(function(k) { r <- trace_chain(k); tibble(device = k, generations = r$gens, root = r$root, end = r$end) })
roots <- distinct(chains, root, end)
chain_numbers <- bind_rows(
  tibble(domain = "Predicate chains", category = "510(k) devices traced", n = nrow(chains)),
  tibble(domain = "Predicate chains", category = "Distinct root devices", n = nrow(roots)),
  tibble(domain = "Predicate chains", category = "Median generations", n = median(chains$generations)),
  tibble(domain = "Predicate chains", category = "Generations, lower quartile", n = unname(quantile(chains$generations, 0.25, type = 6))),
  tibble(domain = "Predicate chains", category = "Generations, upper quartile", n = unname(quantile(chains$generations, 0.75, type = 6))),
  tibble(domain = "Predicate chains", category = "Generations, minimum", n = min(chains$generations)),
  tibble(domain = "Predicate chains", category = "Generations, maximum", n = max(chains$generations)),
  tibble(domain = "Predicate chains", category = "Chains of 3 or more generations", n = sum(chains$generations >= 3)),
  count(roots, end) %>% transmute(domain = "Root devices by type", category = end, n),
  count(chains, end) %>% transmute(domain = "Devices by type of root", category = end, n)
)
numbers <- bind_rows(numbers, chain_numbers)

print(numbers, n = Inf)

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
write.csv(numbers, file.path(out_dir, "manuscript_numbers.csv"), row.names = FALSE)
cat("Saved to", out_dir, "\n")
