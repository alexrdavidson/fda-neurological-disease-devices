# ============================================================
# Figure 2 - Sankey: DDPP function -> clinical pathway stage -> predicate divergence
# Data: public dataset (Devices + Predicates sheets), one record per device
# Updated 17.12.26 for the R2 revision ("risk of creep" renamed "predicate divergence")
# ============================================================

library(tidyverse)
library(readxl)
library(networkD3)
library(htmlwidgets)
library(jsonlite)

# ---- Settings ----
base_dir  <- "."   # run from the repository root (set your working directory there)
data_file <- file.path(base_dir, "data", "fda-neurological-ai-devices.xlsx")
out_dir   <- file.path(base_dir, "figures")

# ---- 1. Load and join ----
devices    <- read_excel(data_file, sheet = "Devices")
predicates <- read_excel(data_file, sheet = "Predicates")
stopifnot(!anyDuplicated(devices$`Submission number`), !anyDuplicated(predicates$`Submission number`))   # one row per device

df <- devices %>%
  select(`Submission number`, ddpp = `DDPP function`, pathway = `Clinical pathway stage`, fda = `FDA pathway`) %>%
  left_join(select(predicates, `Submission number`, divergence = `Predicate divergence`), by = "Submission number") %>%
  mutate(
    divergence = case_when(
      fda == "De Novo"                          ~ "De Novo (no predicate)",
      divergence %in% c("High", "Medium", "Low") ~ divergence,
      TRUE                                      ~ "Not rated"
    )
  )
cat("Devices in Figure 2:", nrow(df), "\n")

# ---- 2. Labels with totals ----
ddpp_map <- df %>% count(ddpp)       %>% mutate(ddpp_label = paste0(ddpp, " n=", n))
path_map <- df %>% count(pathway)    %>% mutate(path_label = paste0(pathway, " n=", n))
div_map  <- df %>% count(divergence) %>% mutate(div_label  = paste0(divergence, " n=", n))
print(ddpp_map); print(path_map); print(div_map)

flows <- df %>%
  left_join(ddpp_map, by = "ddpp") %>% left_join(path_map, by = "pathway") %>% left_join(div_map, by = "divergence") %>%
  count(ddpp_label, path_label, div_label, name = "n")

# ---- 3. Nodes and links (stage-prefixed keys: "Diagnostic" appears in two columns) ----
nodes <- bind_rows(
  tibble(name = unique(flows$ddpp_label), key = paste0("DDPP::", unique(flows$ddpp_label))),
  tibble(name = unique(flows$path_label), key = paste0("PATH::", unique(flows$path_label))),
  tibble(name = unique(flows$div_label),  key = paste0("DIV::",  unique(flows$div_label)))
) %>% mutate(id = row_number() - 1)

make_links <- function(from, to, fp, tp) {
  flows %>% group_by(src = .data[[from]], tgt = .data[[to]]) %>% summarise(value = sum(n), .groups = "drop") %>%
    mutate(source = nodes$id[match(paste0(fp, src), nodes$key)], target = nodes$id[match(paste0(tp, tgt), nodes$key)]) %>%
    select(source, target, value)
}
links <- bind_rows(make_links("ddpp_label", "path_label", "DDPP::", "PATH::"),
                   make_links("path_label", "div_label", "PATH::", "DIV::")) %>% as.data.frame()
nodes <- as.data.frame(nodes)

# ---- 4. Colours (keyed on stage + base label so "Diagnostic" can differ by column) ----
node_colors <- list(
  "DDPP::Descriptive" = "#9ECAE1", "DDPP::Diagnostic" = "#BDBDBD", "DDPP::Predictive" = "#A1D99B", "DDPP::Prescriptive" = "#FCAE91",
  "PATH::Diagnostic" = "#8DA0CB", "PATH::Screening" = "#66C2A5", "PATH::Follow-up" = "#FC8D62", "PATH::Medical treatment" = "#E78AC3",
  "DIV::High" = "#D55E00", "DIV::Medium" = "#E69F00", "DIV::Low" = "#56B4E9",
  "DIV::De Novo (no predicate)" = "#D9D9D9", "DIV::Not rated" = "#F0F0F0"
)

# ---- 5. Sankey ----
s <- sankeyNetwork(
  Links = links, Nodes = nodes, Source = "source", Target = "target", Value = "value",
  NodeID = "name", NodeGroup = "key", sinksRight = TRUE, nodeWidth = 30, nodePadding = 30,
  fontSize = 12, fontFamily = "Arial", iterations = 64
)

s <- htmlwidgets::onRender(s, paste0("
function(el, x) {
  var svg = d3.select(el).select('svg');
  var nodeColors = ", jsonlite::toJSON(node_colors, auto_unbox = TRUE), ";
  function getColor(d) { var stage = d.group.split('::')[0]; return nodeColors[stage + '::' + d.name.split(' n=')[0]] || '#CCCCCC'; }
  svg.selectAll('.node rect').style('fill', function(d) { return getColor(d); }).style('stroke', 'black').style('stroke-width', '1px');
  svg.selectAll('.link').style('stroke', '#B8B8B8').style('stroke-opacity', 0.5);
  svg.selectAll('.label-bg').remove();
  svg.selectAll('.node text').style('fill', 'black').each(function() {
    var b = this.getBBox(), p = 2;
    d3.select(this.parentNode).insert('rect', 'text').attr('class', 'label-bg')
      .attr('x', b.x - p).attr('y', b.y - p).attr('width', b.width + 2 * p).attr('height', b.height + 2 * p)
      .attr('rx', 3).attr('ry', 3).style('fill', 'white').style('stroke', '#666').style('stroke-width', '0.5px');
  });
  var nw = (x.options && x.options.nodeWidth) ? x.options.nodeWidth : 30;
  var cs = []; svg.selectAll('.node').each(function(d) { cs.push(d.x + nw / 2); });
  cs = Array.from(new Set(cs)).sort(d3.ascending);
  svg.selectAll('.column-labels').remove();
  svg.append('g').attr('class', 'column-labels').selectAll('text')
    .data(['DDPP function', 'Clinical pathway stage', 'Predicate divergence']).enter().append('text')
    .attr('x', function(d, i) { return cs[i]; }).attr('y', -5).attr('text-anchor', 'middle')
    .style('font-family', 'Arial').style('font-size', '14px').text(function(d) { return d; });
}"))

s

# ---- 6. Save ----
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
htmlwidgets::saveWidget(s, file = file.path(out_dir, "Figure2_ddpp_pathway_divergence.html"), selfcontained = TRUE)
cat("Saved to", out_dir, "\n")
