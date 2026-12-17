# ============================================================
# Figure 3 - Heat map: study-design quality vs reporting completeness
# Data: public dataset (Devices sheet), one record per device
# Updated 17.12.26 for the R2 revision (terms now match the Methods)
# ============================================================

library(ggplot2)
library(dplyr)
library(tidyr)
library(readxl)

# ---- Settings ----
base_dir  <- "."   # run from the repository root (set your working directory there)
data_file <- file.path(base_dir, "data", "fda-neurological-ai-devices.xlsx")
out_dir   <- file.path(base_dir, "figures")

# ---- 1. Load and prepare ----
devices <- read_excel(data_file, sheet = "Devices")
stopifnot(!anyDuplicated(devices$`Submission number`))   # one row per device

levels_q <- c("High", "Medium", "Low")
matrix_data <- devices %>%
  transmute(design = `Study-design quality`, reporting = `Reporting completeness`) %>%
  filter(design %in% levels_q, reporting %in% levels_q) %>%
  count(design, reporting, name = "frequency") %>%
  complete(design = levels_q, reporting = levels_q, fill = list(frequency = 0)) %>%
  mutate(design = factor(design, levels = levels_q), reporting = factor(reporting, levels = levels_q))

n_total    <- sum(matrix_data$frequency)
n_diagonal <- sum(matrix_data$frequency[as.character(matrix_data$design) == as.character(matrix_data$reporting)])
cat("Devices in Figure 3:", n_total, "| on the diagonal:", n_diagonal,
    sprintf("(%.1f%%)", 100 * n_diagonal / n_total), "\n")
print(matrix_data)

# ---- 2. Heat map ----
matrix_plot <- ggplot(matrix_data, aes(x = reporting, y = design, fill = frequency)) +
  geom_tile(color = "white", linewidth = 1.8) +
  geom_text(aes(label = frequency, color = frequency > max(frequency) / 2), size = 6, fontface = "bold", show.legend = FALSE) +
  scale_color_manual(values = c(`TRUE` = "white", `FALSE` = "#1F3A5F")) +
  scale_fill_gradient(name = "Devices", low = "#dbe9f6", high = "#2b7bba") +
  scale_y_discrete(limits = rev(levels_q)) +
  scale_x_discrete(limits = levels_q) +
  labs(x = "Reporting completeness", y = "Study-design quality") +
  coord_fixed() +
  theme_minimal(base_family = "Arial") +
  theme(
    axis.title.x = element_text(size = 14, face = "bold", margin = margin(t = 10)),
    axis.title.y = element_text(size = 14, face = "bold", margin = margin(r = 10)),
    axis.text = element_text(size = 12, colour = "black"),
    panel.grid = element_blank(),
    legend.title = element_text(size = 12, face = "bold"),
    legend.text = element_text(size = 10)
  )

print(matrix_plot)

# ---- 3. Save ----
dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)
ggsave(file.path(out_dir, "Figure3_design_vs_reporting.png"), matrix_plot, width = 8, height = 6, dpi = 300, bg = "white")
ggsave(file.path(out_dir, "Figure3_design_vs_reporting.pdf"), matrix_plot, width = 8, height = 6, bg = "white", device = cairo_pdf)
cat("Saved to", out_dir, "\n")
