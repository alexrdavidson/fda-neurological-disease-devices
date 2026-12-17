# ============================================================
# Figure 1 - Sankey: FDA lead panel -> neurological subspecialty -> AI type
# Data: public dataset (Devices sheet), one record per device
# Updated 17.12.26 for the R2 revision
# ============================================================

library(tidyverse)
library(readxl)
library(networkD3)
library(htmlwidgets)
library(jsonlite)
library(scales)

# ---- Settings ----
base_dir  <- "."   # run from the repository root (set your working directory there)
data_file <- file.path(base_dir, "data", "fda-neurological-ai-devices.xlsx")
out_dir   <- file.path(base_dir, "figures")
# 56 devices were extracted more than once; TRUE keeps the first extraction so each device is counted once

# ---- 1. Load data ----
devices <- read_excel(data_file, sheet = "Devices")
stopifnot(!anyDuplicated(devices$`Submission number`))   # one row per device
cat("Devices in Figure 1:", nrow(devices), "\n")

# ---- 2. Standardise fields ----
first_item <- function(x) str_squish(str_split_i(as.character(x), "\\s*,\\s*", 1))

df <- devices %>%
  transmute(
    lead_specialty = str_squish(`FDA lead panel`),
    neuro_subspec  = first_item(`Neurological subspecialty`),
    ai_raw         = str_squish(`AI type`)
  ) %>%
  mutate(
    neuro_subspec = if_else(is.na(neuro_subspec) | neuro_subspec == "", "Unspecified", neuro_subspec),
    ai_group = case_when(
      str_detect(ai_raw, regex("deep|cnn|convol", TRUE))                 ~ "Deep learning",
      str_detect(ai_raw, regex("principal component|pca", TRUE))         ~ "Unsupervised learning",
      str_detect(ai_raw, regex("random forest|decision tree", TRUE))     ~ "Decision trees",
      str_detect(ai_raw, regex("bayes", TRUE))                           ~ "Bayesian algorithms",
      str_detect(ai_raw, regex("not stated", TRUE))                      ~ "Unreported",
      TRUE                                                               ~ "ML (unspecified)"
    )
  )

# ---- 3. Collapse AI categories with fewer than 5 devices into "Other" ----
key_ai_groups <- c("Deep learning", "ML (unspecified)", "Unreported")
small_ai <- df %>% count(ai_group) %>% filter(!(ai_group %in% key_ai_groups), n < 5) %>% pull(ai_group)
df <- df %>% mutate(ai_group = if_else(ai_group %in% small_ai, "Other", ai_group))

# ---- 4. Labels with totals (every column sums to the number of devices) ----
lead_map  <- df %>% count(lead_specialty) %>% mutate(lead_label  = paste0(lead_specialty, " n=", n))
neuro_map <- df %>% count(neuro_subspec)  %>% mutate(neuro_label = paste0(neuro_subspec, " n=", n))
ai_map    <- df %>% count(ai_group)       %>% mutate(ai_label    = paste0(ai_group, " n=", n))
stopifnot(sum(lead_map$n) == nrow(df), sum(neuro_map$n) == nrow(df), sum(ai_map$n) == nrow(df))
print(lead_map); print(neuro_map); print(ai_map)

flows <- df %>%
  left_join(select(lead_map, lead_specialty, lead_label), by = "lead_specialty") %>%
  left_join(select(neuro_map, neuro_subspec, neuro_label), by = "neuro_subspec") %>%
  left_join(select(ai_map, ai_group, ai_label), by = "ai_group") %>%
  count(lead_label, neuro_label, ai_label, name = "n")

# ---- 5. Nodes and links (stage-prefixed keys so labels can never collide) ----
nodes <- bind_rows(
  tibble(name = unique(flows$lead_label),  key = paste0("LEAD::",  unique(flows$lead_label))),
  tibble(name = unique(flows$neuro_label), key = paste0("NEURO::", unique(flows$neuro_label))),
  tibble(name = unique(flows$ai_label),    key = paste0("AI::",    unique(flows$ai_label)))
) %>% mutate(id = row_number() - 1)

make_links <- function(from, to, from_prefix, to_prefix) {
  flows %>%
    group_by(src = .data[[from]], tgt = .data[[to]]) %>%
    summarise(value = sum(n), .groups = "drop") %>%
    mutate(source = nodes$id[match(paste0(from_prefix, src), nodes$key)],
           target = nodes$id[match(paste0(to_prefix, tgt), nodes$key)]) %>%
    select(source, target, value)
}
links <- bind_rows(make_links("lead_label", "neuro_label", "LEAD::", "NEURO::"),
                   make_links("neuro_label", "ai_label", "NEURO::", "AI::")) %>%
  as.data.frame()
nodes <- as.data.frame(nodes)

# ---- 6. Colours ----
my_colors_list <- list(
  "Radiology" = "#ADD8E6", "Neurology" = "#FFB6C1", "Orthopedic/Neuro" = "#D8BFD8",
  "Deep learning" = "#8DA0CB", "ML (unspecified)" = "#FC8D62", "Unreported" = "#66C2A5",
  "Unsupervised learning" = "#E78AC3", "Decision trees" = "#A6D854", "Bayesian algorithms" = "#FFD92F",
  "Other" = "#BDBDBD"
)
subspecs <- sort(unique(df$neuro_subspec))
my_colors_list <- c(my_colors_list, as.list(setNames(hue_pal(l = 75, c = 80)(length(subspecs)), subspecs)))

# ---- 7. Sankey ----
sankeyPlot <- sankeyNetwork(
  Links = links, Nodes = nodes, Source = "source", Target = "target", Value = "value",
  NodeID = "name", NodeGroup = "key", sinksRight = FALSE, nodeWidth = 30, nodePadding = 42,
  fontSize = 12, fontFamily = "Arial", iterations = 64
)

sankeyPlot <- htmlwidgets::onRender(
  sankeyPlot,
  paste0('
function(el, x) {
  var svg = d3.select(el).select("svg");
  var height = +svg.attr("height");
  svg.attr("height", height + 80);
  var nodeColors = ', jsonlite::toJSON(my_colors_list, auto_unbox = TRUE), ';
  function getNodeColor(name) { return nodeColors[name.split(" n=")[0]] || "#CCCCCC"; }
  svg.selectAll(".node rect").style("fill", function(d) { return getNodeColor(d.name); }).style("stroke", "black");
  svg.selectAll(".link").style("stroke", "#B8B8B8").style("stroke-opacity", 0.5);
  svg.selectAll(".label-bg").remove();
  svg.selectAll(".node text").style("fill", "black").each(function(d) {
    var b = this.getBBox(), p = 2;
    d3.select(this.parentNode).insert("rect", "text").attr("class", "label-bg")
      .attr("x", b.x - p).attr("y", b.y - p).attr("width", b.width + 2 * p).attr("height", b.height + 2 * p)
      .attr("rx", 3).attr("ry", 3).style("fill", "white").style("stroke", "#666").style("stroke-width", "0.5px");
  });
  var xs = []; svg.selectAll(".node").each(function(d) { xs.push(d.x); });
  xs = Array.from(new Set(xs)).sort(d3.ascending);
  svg.selectAll(".column-labels").remove();
  svg.append("g").attr("class", "column-labels").selectAll("text")
    .data(["FDA lead panel", "Neurological subspecialty", "AI type"]).enter().append("text")
    .attr("x", function(d, i) { return xs[i] + x.options.nodeWidth / 2; }).attr("y", height + 60)
    .attr("text-anchor", "middle").style("font-family", "Arial").style("font-size", "14px")
    .text(function(d) { return d; });
}'))

sankeyPlot

# ---- 8. Save ----
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
htmlwidgets::saveWidget(sankeyPlot, file = file.path(out_dir, "Figure1_lead_subspecialty_aitype.html"), selfcontained = TRUE)
cat("Saved to", out_dir, "\n")
